import StoreKit
import SwiftUI

struct DailyView: View {
    let model: AppModel
    @State
    private var price: String?
    @State
    private var message: String?
    @State
    private var busy = false
    @State
    private var manage = false
    private var active: Bool { model.access.allows(.now) }

    var body: some View {
        Page {
            VStack(spacing: 20) {
                Image(systemName: "sun.max.fill")
                    .font(.system(size: 58, weight: .medium))
                    .foregroundStyle(Color.ink)
                    .frame(width: 112, height: 112).background(Color.lemon, in: Circle())
                    .accessibilityHidden(true)
                Text("Fragment 4 Daily").font(.largeTitle.weight(.medium)).tracking(-1)
                Text("A fresh puzzle every day at midnight UTC. Everyone plays the same board, even offline.")
                    .foregroundStyle(Color.muted)
                Divider().padding(.vertical, 8)
                if active {
                    Text("Your subscription is active.").font(.headline)
                    Button("Play today’s puzzle") {
                        model.path.removeLast()
                        model.openDaily()
                    }.buttonStyle(PrimaryAction(background: .lemon))
                    Button("Manage subscription") { manage = true }
                } else {
                    if let price {
                        Text("\(price) per month").font(.title2.weight(.medium))
                        Text(
                            "Renews automatically each month until canceled. No free trial. Manage or cancel in your Apple Account."
                        )
                        .font(.subheadline).foregroundStyle(Color.muted)
                        Button("Subscribe · \(price) / month") { Task { await purchase(restore: false) } }
                            .buttonStyle(PrimaryAction(background: .lemon)).disabled(busy)
                    } else if !busy {
                        Button("Retry price") { Task { await load() } }.buttonStyle(.bordered)
                    }
                    Button("Restore purchases") { Task { await purchase(restore: true) } }.disabled(busy)
                    Text("All 25 pack levels are free.").font(.footnote).foregroundStyle(Color.muted)
                }
                if busy { ProgressView() }
                if let message { Text(message).font(.subheadline) }
                NavigationLink("Privacy and data", value: Route.privacy)
                if let terms = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/") {
                    Link("Terms of use", destination: terms)
                }
            }
            .multilineTextAlignment(.center).frame(maxWidth: .infinity)
        }
        .task { if !active { await load() } }
        .manageSubscriptionsSheet(isPresented: $manage)
    }

    private func load() async {
        busy = true
        message = nil
        defer { busy = false }
        do { price = try await model.store.price() } catch { message = error.localizedDescription }
    }

    private func purchase(restore: Bool) async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        message = nil
        do {
            if restore { try await model.store.restore() } else { try await model.store.buy() }
            await model.refreshAccess()
            if restore && !active { message = "No active subscription found." }
        } catch { message = error.localizedDescription }
    }
}
