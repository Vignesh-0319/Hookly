import SwiftUI

struct MainTabView: View {
  enum Tab: String, CaseIterable {
    case home = "Home"
    case discover = "Meta ads"
    case ads = "My ads"
    var icon: String {
      switch self {
      case .home: "house"
      case .discover: "sparkle"
      case .ads: "list.bullet.rectangle.portrait"
      }
    }
  }
  let session: AppSessionViewModel
  let seller: UserProfile
  @State private var tab = Tab.home
  @State private var editing: AdDraft?
  @State private var profileOpen = false
  @State private var idea: InspirationAd?

  var body: some View {
    TabView(selection: $tab) {
      HomeView(
        seller: seller, service: session.campaigns, profile: { profileOpen = true },
        create: { editing = AdDraft() }, manage: { tab = .ads }
      )
      .toolbar(.hidden, for: .tabBar).tag(Tab.home)
      DiscoverView(
        seller: seller, profile: { profileOpen = true }, drafts: session.campaigns.drafts
      ) { draft, inspiration in
        idea = inspiration
        editing = draft
      }.toolbar(.hidden, for: .tabBar).tag(Tab.discover)
      MyAdsView(seller: seller, profile: { profileOpen = true }, service: session.campaigns) {
        editing = $0
      }
      .toolbar(.hidden, for: .tabBar).tag(Tab.ads)
    }
    .safeAreaInset(edge: .bottom, spacing: 0) {
      HStack(spacing: 0) {
        ForEach(Tab.allCases, id: \.self) { item in
          Button {
            tab = item
          } label: {
            VStack(spacing: 4) {
              Image(systemName: item.icon).font(.system(size: 18))
              Text(item.rawValue).font(.system(size: 10, weight: .medium))
            }.frame(maxWidth: .infinity, minHeight: 56)
              .background(tab == item ? Color.mintPanel : .clear, in: Capsule())
          }.accessibilityAddTraits(tab == item ? .isSelected : [])
        }
      }.foregroundStyle(Color.ink).padding(.vertical, 5).padding(.horizontal, 6)
        .background(Color.panel, in: Capsule()).shadow(
          color: .black.opacity(0.08), radius: 10, y: 4
        )
        .padding(.horizontal, 10).padding(.top, 8)
    }
    .background(Color.canvas)
    .preferredColorScheme(seller.theme == .system ? nil : seller.theme == .dark ? .dark : .light)
    .sheet(isPresented: $profileOpen) { ProfileView(session: session, seller: seller) }
    .fullScreenCover(item: $editing, onDismiss: { idea = nil }) { draft in
      AdComposerView(draft: draft, seller: seller, service: session.campaigns, idea: idea) {
        editing = nil
        tab = .ads
      }
    }
  }
}
