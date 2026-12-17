import SwiftUI

struct AdPreviewView: View {
  let draft: AdDraft
  let service: DemoCampaignService
  var home: (() -> Void)? = nil
  let finish: () -> Void
  @State private var checkout = false
  var body: some View {
    let page = AdSetupViewModel.pages.first { $0.id == draft.pageID }?.name ?? "Your business"
    VStack(spacing: 0) {
      ScrollView {
        VStack(alignment: .leading, spacing: 12) {
          if let home { AdBack(action: home) } else { AdBack() }
          Text("Ad preview").adTitle(30)
          HStack {
            Text("Facebook Feed")
            Spacer()
            Text(
              draft.format == .carousel
                ? "Carousel" : draft.format == .dynamicVideo ? "Dynamic video" : "Single photo")
          }.font(.subheadline).foregroundStyle(Color.adMuted).padding(.bottom, 6)
          VStack(alignment: .leading, spacing: 0) {
            HStack {
              Text(String(page.prefix(1))).bold().frame(width: 40, height: 40).background(
                Color.mintPanel, in: Circle())
              VStack(alignment: .leading, spacing: 4) {
                Text(page).font(.headline)
                Text("Sponsored").font(.footnote).foregroundStyle(Color.adMuted)
              }
            }.padding(14)
            Text(draft.caption).font(.subheadline).padding(.horizontal, 14).padding(.bottom, 12)
            CreativeMedia(draft: draft).aspectRatio(353 / 233.0, contentMode: .fit)
            HStack {
              Text(draft.destinationText).lineLimit(2).font(.footnote).foregroundStyle(
                Color.adMuted)
              Spacer()
              Text(draft.cta).font(.subheadline.bold()).padding(10).background(
                Color.mintPanel, in: RoundedRectangle(cornerRadius: 10))
            }.padding(14)
          }.background(Color.panel, in: RoundedRectangle(cornerRadius: 20))
        }.padding(.horizontal, 20).padding(.top, 6)
      }
      Button("Continue to payment") { checkout = true }.buttonStyle(AdButton()).dockAction()
    }.adScreen().fullScreenCover(isPresented: $checkout) {
      CheckoutView(draft: draft, service: service, finish: finish)
    }
  }
}
