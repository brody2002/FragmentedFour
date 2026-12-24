import Foundation
import Network
import StoreKit

struct Access: Equatable {
    var through: Date?
    func allows(_ date: Date) -> Bool { through.map { $0 > date } ?? false }

    static func resolve(verified: Date?, cached: Date?, offline: Bool, revoked: Bool) -> Access {
        if revoked { return Access() }
        return Access(through: verified ?? (offline ? cached : nil))
    }
}

@MainActor
protocol DailyProviding: AnyObject {
    func entitlement() async -> Access
    func price() async throws -> String
    func buy() async throws
    func restore() async throws
    func observe(_ onChange: @escaping @MainActor () async -> Void) async
}

@MainActor
final class DailyStore: DailyProviding {
    static let productID = "brody.FragmentedFour.daily.monthly"
    private let monitor = NWPathMonitor()
    private let cacheKey = "v2.dailyVerifiedUntil"
    private var product: Product?

    init() {
        monitor.start(queue: DispatchQueue(label: "fragment4.network"))
    }

    deinit { monitor.cancel() }

    func entitlement() async -> Access {
        var verified: Date?
        var revoked = false
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result, transaction.productID == Self.productID else {
                continue
            }
            revoked = transaction.revocationDate != nil || transaction.isUpgraded
            verified = transaction.expirationDate
        }
        if verified == nil, case .verified(let latest) = await Transaction.latest(for: Self.productID) {
            revoked =
                latest.revocationDate != nil || latest.isUpgraded || (latest.expirationDate ?? .distantPast) <= .now
        }
        let access = Access.resolve(
            verified: verified, cached: UserDefaults.standard.object(forKey: cacheKey) as? Date,
            offline: monitor.currentPath.status != .satisfied, revoked: revoked
        )
        UserDefaults.standard.set(access.through, forKey: cacheKey)
        return access
    }

    enum Failure: LocalizedError {
        case unavailable, unverified, pending
        var errorDescription: String? {
            switch self {
            case .unavailable: "The monthly plan is unavailable. Check your connection and try again."
            case .unverified: "Apple couldn’t verify this purchase. Try restoring purchases."
            case .pending: "Your purchase is waiting for approval."
            }
        }
    }

    func price() async throws -> String {
        guard let plan = try await Product.products(for: [Self.productID]).first,
            plan.type == .autoRenewable
        else { throw Failure.unavailable }
        product = plan
        return plan.displayPrice
    }

    func buy() async throws {
        guard let product else { throw Failure.unavailable }
        switch try await product.purchase() {
        case .success(.verified(let transaction)):
            guard transaction.productID == Self.productID else { throw Failure.unverified }
            _ = await entitlement()
            await transaction.finish()
        case .success(.unverified): throw Failure.unverified
        case .pending: throw Failure.pending
        case .userCancelled: break
        @unknown default: throw Failure.unavailable
        }
    }

    func restore() async throws { try await AppStore.sync() }

    func observe(_ onChange: @escaping @MainActor () async -> Void) async {
        for await result in Transaction.updates {
            guard case .verified(let transaction) = result, transaction.productID == Self.productID else {
                continue
            }
            await onChange()
            await transaction.finish()
        }
    }
}
