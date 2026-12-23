import StoreKit
import StoreKitTest
import XCTest

@testable import FragmentedFour

final class SubscriptionTests: XCTestCase {
    @MainActor
    func testMonthlySubscriptionAndExpiration() async throws {
        let config = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "Daily", withExtension: "storekit"))
        let session = try SKTestSession(contentsOf: config)
        session.resetToDefaultState()
        session.disableDialogs = true
        // Expiring turns off renewal. The current period must still elapse.
        session.timeRate = .oneRenewalEveryTwoSeconds
        session.clearTransactions()
        defer { session.clearTransactions() }

        let store = DailyStore()
        // StoreKit may still be switching the host process to the test storefront.
        var products: [Product] = []
        for _ in 0..<10 {
            products = try await Product.products(for: [DailyStore.productID])
            if !products.isEmpty { break }
            try await Task.sleep(for: .milliseconds(250))
        }
        let plan = try XCTUnwrap(products.first)
        XCTAssertEqual(plan.price, 3)
        XCTAssertEqual(plan.subscription?.subscriptionPeriod.value, 1)
        XCTAssertEqual(plan.subscription?.subscriptionPeriod.unit, .month)
        XCTAssertNil(plan.subscription?.introductoryOffer)
        let price = try await store.price()
        XCTAssertEqual(price, plan.displayPrice)
        try await store.buy()
        let active = await store.entitlement()
        XCTAssertTrue(active.allows(.now))
        try session.expireSubscription(productIdentifier: DailyStore.productID)
        for _ in 0..<45 {
            if !(await store.entitlement()).allows(.now) { return }
            try await Task.sleep(for: .milliseconds(150))
        }
        XCTFail("Expired subscription still grants daily access")
    }
}
