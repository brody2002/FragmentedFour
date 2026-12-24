import AuthenticationServices
import SwiftUI

struct SettingsView: View {
    let model: AppModel
    @AppStorage("v2.sound")
    private var sound = true
    @Environment(\.colorScheme)
    private var scheme
    @State
    private var support = false

    var body: some View {
        Form {
            Section {
                if model.signedIn {
                    Label("Signed in with Apple", systemImage: "apple.logo")
                    Button("Sign out") { model.signOut() }
                } else {
                    SignInWithAppleButton(.signIn) { request in
                        request.requestedScopes = []
                    } onCompletion: { result in
                        switch result {
                        case .success(let authorization):
                            if let credential = authorization.credential as? ASAuthorizationAppleIDCredential {
                                model.signIn(credential.user)
                            }
                        case .failure(let error):
                            if (error as? ASAuthorizationError)?.code != .canceled {
                                model.status = "Apple sign-in failed. You can still play locally."
                            }
                        }
                    }
                    .signInWithAppleButtonStyle(scheme == .dark ? .white : .black)
                    .frame(height: 52)
                }
            } header: {
                Text("Progress")
            } footer: {
                Text(
                    model.signedIn
                        ? "Progress syncs when iCloud is available. Use the same Apple and iCloud accounts after reinstalling."
                        : "Play as a guest on this device or sign in to merge progress with your iCloud saves.")
            }
            Section {
                Toggle(isOn: $sound) { Label("Sound effects", systemImage: "speaker.wave.2") }
                NavigationLink(value: Route.daily) { Label("Fragment 4 Daily", systemImage: "sun.max") }
                NavigationLink(value: Route.guide) { Label("How to play", systemImage: "questionmark.circle") }
            }
            Section {
                Button {
                    support = true
                } label: {
                    Label("Customer support", systemImage: "lifepreserver")
                }
                if let url = URL(string: "https://github.com/brody2002/FragmentedFour/issues/new?title=Feedback") {
                    Link(destination: url) { Label("Send feedback on GitHub", systemImage: "bubble.left") }
                }
                NavigationLink(value: Route.privacy) { Label("Privacy and data", systemImage: "hand.raised") }
                LabeledContent("App version", value: version)
            }
        }
        .tint(Color.accentInk)
        .navigationTitle("Settings")
        .scrollContentBackground(.hidden).background(Color.paper)
        .navigationDestination(isPresented: $support) {
            Page {
                Text("Customer support").font(.largeTitle.weight(.medium))
                Text(
                    "Missing a purchase? Open Fragment 4 Daily in Settings and choose Restore purchases with the Apple Account used to subscribe."
                )
                Text(
                    "Missing puzzle progress? Check iCloud is enabled, then sign in with the same Apple Account you used to save your game."
                )
                Text(
                    "For bugs, share your version and steps to reproduce. GitHub issues are public. Leave out personal or payment information."
                )
                if let url = URL(string: "https://github.com/brody2002/FragmentedFour/issues/new?title=Support") {
                    Link("Open a support issue", destination: url).buttonStyle(PrimaryAction())
                }
            }
        }
    }

    private var version: String {
        let info = Bundle.main.infoDictionary
        return
            "\(info?["CFBundleShortVersionString"] as? String ?? "") (\(info?["CFBundleVersion"] as? String ?? ""))"
    }
}

struct PrivacyView: View {
    let model: AppModel
    @State
    private var confirm = false

    var body: some View {
        Page {
            Text("Privacy and data").font(.largeTitle.weight(.medium))
            Text(
                "Guest progress and sound preferences stay on this device. Fragment 4 includes no ads or analytics."
            )
            Text(
                "Sign in with Apple provides an app-specific identifier. We don’t request your name or email. While signed in, your words, scores and unlocks sync through your iCloud account. We keep the last 30 daily boards you played."
            )
            Text(
                "Apple manages billing. This device remembers your subscription expiration for offline access. Erasing game progress won’t cancel billing."
            )
            Text("Version 2 starts a fresh set of levels. Earlier saves don’t carry over.")
            Button("Erase game progress", role: .destructive) { confirm = true }
                .buttonStyle(.bordered).controlSize(.large)
        }
        .confirmationDialog(
            "Erase all progress for this profile\(model.signedIn ? " including synced saves" : "")?",
            isPresented: $confirm, titleVisibility: .visible
        ) {
            Button("Erase progress", role: .destructive) { model.erase() }
        }
    }
}
