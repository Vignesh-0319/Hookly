import SwiftUI

struct RootView: View {
    let session: AppSessionViewModel

    var body: some View {
        switch session.route {
        case .signIn, .connectFacebook:
            SignInView(session: session)
        case .chooseAccount:
            AccountSelectionView(session: session)
        case .home(let seller):
            MainTabView(session: session, seller: seller).id(seller.id)
        case .resumeLaunch(let id):
            NavigationStack {
                if let draft = session.resumedDraft, draft.id == id, draft.canPreview {
                    AdPreviewView(draft: draft, service: session.campaigns, finish: session.returnHome)
                        .toolbar { Button("Home", action: session.returnHome) }
                } else {
                    ContentUnavailableView {
                        Label("Finish your ad setup", systemImage: "pencil")
                    } actions: {
                        Button("Return home", action: session.returnHome)
                    }
                }
            }
        }
    }
}

#Preview {
    RootView(session: AppSessionViewModel(defaults: UserDefaults(suiteName: "Preview")!))
}
