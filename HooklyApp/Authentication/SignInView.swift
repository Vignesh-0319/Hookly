import SwiftUI

struct SignInView: View {
    let session: AppSessionViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var floating = false
    @State private var error: String?

    private var connecting: Binding<Bool> {
        Binding(
            get: {
                if case .connectFacebook = session.route { return true }
                return false
            },
            set: { show in
                if !show, case .connectFacebook = session.route { session.returnHome() }
            })
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("hookly.").font(.headline).padding(.vertical, 16)
                Text("Make an ad\nfrom one photo.").font(.largeTitle.bold()).tracking(-1)
                HStack(spacing: 16) {
                    Image("cup").resizable().scaledToFill().frame(width: 112, height: 144)
                        .clipShape(.rect(cornerRadius: 16))
                        .offset(y: floating && !reduceMotion ? -4 : 0)
                        .onAppear {
                            if !reduceMotion {
                                withAnimation(.easeInOut(duration: 2).repeatForever()) { floating = true }
                            }
                        }.accessibilityLabel("Olive ceramic mug")
                    Text("Your product.\nYour ad.").font(.title2.weight(.semibold)).foregroundStyle(.white)
                }.card(fill: Color(red: 0.118, green: 0.227, blue: 0.184))
                Text("Connect the Facebook Page you use for your business.").font(.footnote)
                Button("Continue with Facebook") {
                    do { try session.signInForDemo(displayName: "Vignesh Bhargava") } catch {
                        self.error = error.localizedDescription
                    }
                }.buttonStyle(PrimaryButton())
                if let error { Text(error).foregroundStyle(.red) }
                VStack(alignment: .leading, spacing: 10) {
                    Text("New to Meta ads?").font(.headline)
                    Text("Choose the account you need to set up.").font(.footnote)
                    setupLink("Create a Facebook account", "https://www.facebook.com/reg/")
                    setupLink("Set up a Meta ad account", "https://business.facebook.com/settings/ad-accounts")
                }.card(fill: .mintPanel)
            }.padding(.horizontal, 20).padding(.bottom)
        }.background(Color.canvas)
            .sheet(isPresented: connecting) {
                ConnectFacebookView(session: session)
                    .presentationDetents([.fraction(0.66), .large])
                    .presentationDragIndicator(.visible)
            }
    }

    private func setupLink(_ title: String, _ address: String) -> some View {
        Link(destination: URL(string: address)!) {
            Label(title, systemImage: "arrow.up.right").font(.footnote.bold())
                .frame(maxWidth: .infinity, minHeight: 44).background(Color.panel, in: Capsule())
        }
    }
}

struct ConnectFacebookView: View {
    let session: AppSessionViewModel

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Choose your business accounts").font(.title2.weight(.semibold))
                    Text(
                        "Your Page appears on your ad. Your ad account sets the budget. This is a demo connection."
                    )
                    .font(.footnote).foregroundStyle(.secondary)
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Basic profile")
                        Divider()
                        Text("Pages you manage")
                        Divider()
                        Text("Ad accounts you use")
                    }.card()
                }.padding(20)
            }
            .safeAreaInset(edge: .bottom) {
                Button("Continue") { session.confirmFacebookConnection() }
                    .buttonStyle(PrimaryButton()).padding(20)
            }
            .background(Color.canvas)
            .navigationTitle("Connect Facebook").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { session.returnHome() } } }
        }
    }
}
