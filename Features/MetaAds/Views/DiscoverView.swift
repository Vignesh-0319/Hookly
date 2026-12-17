import SwiftUI

struct DiscoverView: View {
  let seller: UserProfile
  let profile: () -> Void
  let drafts: [AdDraft]
  let use: (AdDraft, InspirationAd) -> Void
  @State private var model = DiscoverViewModel()
  @State private var detail: InspirationAd?
  @State private var selection: (AdDraft, InspirationAd)?
  @Environment(\.colorScheme) private var scheme
  private let colors = [
    0xdfeadf, 0xefe6db, 0xe9d5bb, 0xe7e2ec, 0xdee7e5, 0xe3e6d7, 0xf2e4c3, 0xe9dee5,
  ]

  var body: some View {
    ScrollView {
      LazyVStack(alignment: .leading, spacing: 20) {
        NavigationHeader(seller: seller, profile: profile).padding(.top, 8)
        Text("Find an ad idea.").adTitle()
        HStack(spacing: 12) {
          Menu {
            Button("All ads") { model.category = nil }
            Button("Issues, elections or politics") {
              model.category = "Issues, elections or politics"
            }
          } label: {
            filter(model.category ?? "All ads")
          }
          Menu {
            Button("All platforms") { model.platform = nil }
            Button("Facebook") { model.platform = .facebook }
            Button("Instagram") { model.platform = .instagram }
          } label: {
            filter(model.platform?.rawValue.capitalized ?? "All platforms")
          }
        }
        HStack(spacing: 6) {
          let n = model.filteredAds.count
          Text(
            n == 0 ? "No sample ads in this category" : n == 1 ? "1 sample ad" : "\(n) sample ads")
          Text("·")
          Button("Reset filters", action: model.resetFilters)
        }.font(.footnote).foregroundStyle(Color.adMuted).frame(minHeight: 20)
        ForEach(model.filteredAds) { ad in
          let tint = Color(rgb: colors[(model.ads.firstIndex(of: ad) ?? 0) % colors.count])
          VStack(alignment: .leading, spacing: 16) {
            Text(ad.brandName).font(.footnote.weight(.semibold))
            Text(ad.displayHeadline).adTitle(28).frame(minHeight: 68, alignment: .topLeading)
            Text("Shop now · Sample CTA").font(.caption).foregroundStyle(Color.adMuted)
            Text(ad.title ?? "")
            Text("Facebook · Instagram · Sample").font(.caption).foregroundStyle(Color.adMuted)
            Button("View ad details") { detail = ad }.buttonStyle(
              AdButton(fill: .panel, text: .ink))
          }.padding(.horizontal, 16).padding(.top, 24).padding(.bottom, 20)
            .background(
              scheme == .light ? tint : tint.opacity(0.13), in: RoundedRectangle(cornerRadius: 18)
            )
            .contentShape(Rectangle()).onTapGesture { detail = ad }
        }
      }.padding(.horizontal, 20).padding(.bottom, 16)
    }.adScreen()
      .fullScreenCover(
        item: $detail,
        onDismiss: {
          if let (draft, ad) = selection {
            selection = nil
            use(draft, ad)
          }
        }
      ) { ad in
        InspirationDetail(ad: ad, drafts: drafts.filter { $0.format == .dynamicVideo }) { draft in
          selection = (draft, ad)
          detail = nil
        }
      }
  }
  func filter(_ label: String) -> some View {
    HStack {
      Text(label).multilineTextAlignment(.leading).lineLimit(2).minimumScaleFactor(0.85)
      Spacer()
      Image(systemName: "chevron.down").font(.caption2.bold())
    }.font(.footnote).padding(.horizontal, 14).frame(maxWidth: .infinity, minHeight: 44)
      .background(Color(uiColor: .systemGray5), in: RoundedRectangle(cornerRadius: 20))
  }
}

extension InspirationAd {
  fileprivate var displayHeadline: String {
    ["Dew & Day", "Sunday Objects", "Good Ground"].contains(brandName)
      ? headline.replacingOccurrences(of: ". ", with: ".\n").replacingOccurrences(
        of: "corner of", with: "corner\nof") : headline
  }
}

private struct InspirationDetail: View {
  let ad: InspirationAd
  let drafts: [AdDraft]
  let use: (AdDraft) -> Void
  @State private var target: AdDraft?
  @State private var choose = false

  var body: some View {
    VStack(spacing: 0) {
      Capsule().fill(Color.adMuted.opacity(0.5)).frame(width: 36, height: 5).padding(.top, 8)
      HStack {
        AdBack(action: target == nil ? nil : { target = nil })
        Spacer()
      }.padding(.horizontal, 20)
      ScrollView {
        VStack(alignment: .leading, spacing: 20) {
          if let target {
            Text("Use this idea in your ad?").adTitle()
            Text(
              "Only the script changes. Your photo, background, voice, music and caption stay as they are."
            ).font(.footnote).foregroundStyle(Color.adMuted)
            VStack(alignment: .leading, spacing: 12) {
              field("Current script", target.videoSettings?.script ?? "—")
              field("New inspiration", ad.suggestedCopy)
            }.card(fill: .mintPanel)
            Button("Keep current script") { self.target = nil }.buttonStyle(AdButton.secondary)
            Text("You can restore your previous script in the editor.").font(.footnote)
              .foregroundStyle(Color.adMuted)
          } else {
            Text("Ad details").adTitle()
            VStack(alignment: .leading, spacing: 12) {
              Text(ad.brandName).font(.footnote.bold())
              Text(ad.displayHeadline).adTitle(28)
              Text("Shop now · Sample CTA").font(.footnote)
            }.card(fill: .mintPanel)
            Text("\(ad.brandName) · \(ad.category)").font(.footnote).foregroundStyle(Color.adMuted)
            Text(ad.title ?? "").font(.title2.bold())
            Text("Sample ad · Curated inspiration").card()
            field("Primary text", ad.suggestedCopy)
            field("Headline", ad.headline)
            field("Call to action", ad.callToAction ?? "")
            field("Example destination", ad.destinationLabel ?? "")
            field("Why this works", ad.whyThisWorks ?? "")
            Button("Use as inspiration →") {
              if drafts.isEmpty { target = AdDraft(format: .dynamicVideo) } else { choose = true }
            }.buttonStyle(AdButton())
          }
        }.padding(20)
      }
      if let target {
        Button("Use this script") { use(target) }.buttonStyle(AdButton()).dockAction()
      }
    }.adScreen()
      .confirmationDialog("Choose a video", isPresented: $choose, titleVisibility: .visible) {
        Button("New video") { target = AdDraft(format: .dynamicVideo) }
        ForEach(drafts) { draft in
          Button(draft.productName.isEmpty ? "Untitled video" : draft.productName) {
            target = draft
          }
        }
      }
  }
  @ViewBuilder func field(_ title: String, _ value: String) -> some View {
    Text(title).font(.caption).foregroundStyle(Color.adMuted)
    Text(value).fixedSize(horizontal: false, vertical: true)
  }
}
