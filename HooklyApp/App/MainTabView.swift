import SwiftUI

struct MainTabView: View {
    enum Tab { case home, discover, ads }
    let session: AppSessionViewModel
    let seller: UserProfile
    @State private var tab = Tab.home
    @State private var editing: AdDraft?
    @State private var profileOpen = false

    var body: some View {
        TabView(selection: $tab) {
            HomeView(
                seller: seller, service: session.campaigns,
                profile: { profileOpen = true }, create: { editing = AdDraft() },
                manage: { tab = .ads }
            )
            .tabItem { Label("Home", systemImage: "house") }.tag(Tab.home)
            DiscoverView { copy in
                var draft = AdDraft()
                draft.caption = copy
                editing = draft
            }.tabItem { Label("Meta ads", systemImage: "sparkles") }.tag(Tab.discover)
            MyAdsView(service: session.campaigns) { editing = $0 }
                .tabItem { Label("My ads", systemImage: "list.bullet.rectangle") }.tag(Tab.ads)
        }
        .preferredColorScheme(seller.theme == .system ? nil : seller.theme == .dark ? .dark : .light)
        .sheet(isPresented: $profileOpen) {
            ProfileView(session: session, seller: seller)
        }
        .fullScreenCover(item: $editing) { draft in
            AdComposerView(draft: draft, seller: seller, service: session.campaigns) {
                editing = nil
                tab = .ads
            }
        }
    }
}
