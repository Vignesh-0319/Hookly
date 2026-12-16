import SwiftUI

struct CreativeMedia: View {
  let draft: AdDraft
  var focus: Binding<UUID?>? = nil
  @State private var current: UUID?
  @State var audio = AdAudio()
  private var playing: Bool { audio.playing }
  var body: some View {
    ZStack {
      if let photo = draft.photos.first {
        if draft.photos.count == 1 {
          ProductArt(photo: photo).scaleEffect(playing ? 1.12 : 1)
            .animation(
              playing ? .easeInOut(duration: 4).repeatForever(autoreverses: true) : .default,
              value: playing)
          if draft.format == .dynamicVideo {
            Button {
              if playing {
                audio.stop()
              } else if let settings = draft.videoSettings {
                audio.play(settings)
              }
            } label: {
              Image(systemName: playing ? "pause.fill" : "play.fill").foregroundStyle(.white)
                .padding().background(.black.opacity(0.45), in: Circle())
            }.accessibilityLabel("Play or pause demo video")
          }
        } else {
          TabView(selection: focus ?? $current) {
            ForEach(draft.photos) { item in ProductArt(photo: item).tag(Optional(item.id)) }
          }.tabViewStyle(.page).onAppear { current = photo.id }
        }
      } else {
        Color.mintPanel.overlay { Text("Choose a photo") }
      }
    }.clipped()
      .onDisappear { audio.stop() }
      .alert(
        "Audio preview unavailable",
        isPresented: Binding(
          get: { audio.playbackError != nil }, set: { if !$0 { audio.playbackError = nil } }
        )
      ) {
        Button("OK") {}
      } message: {
        Text(audio.playbackError ?? "")
      }
  }
}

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

private struct CheckoutView: View {
  @State private var launch: CampaignLaunchViewModel
  @Environment(\.dismiss) private var dismiss
  let finish: () -> Void

  init(draft: AdDraft, service: DemoCampaignService, finish: @escaping () -> Void) {
    _launch = State(initialValue: CampaignLaunchViewModel(draft: draft, service: service))
    self.finish = finish
  }
  private var total: String {
    let value = (launch.draft.dailyBudgetPaise ?? 0).multipliedReportingOverflow(
      by: launch.draft.durationDays ?? 0)
    return value.overflow ? "Invalid budget" : amount(value.partialValue)
  }
  var body: some View {
    VStack {
      ScrollView {
        VStack(alignment: .leading, spacing: 20) {
          AdBack(action: launch.result == nil ? nil : finish)
          if launch.result != nil {
            Text("Payment confirmed.").adTitle()
            Text("Ready to activate. Your ad isn’t live yet.").font(.footnote).foregroundStyle(
              Color.adMuted)
            Image(systemName: "checkmark").font(.system(size: 54)).padding(.vertical, 14)
            VStack(alignment: .leading, spacing: 14) {
              Text("Paused").font(.headline)
              Text("Actual spend ₹0").font(.footnote)
            }.card()
            VStack(alignment: .leading, spacing: 12) {
              ForEach(
                [
                  "Campaign created", "Added to My ads", "Ready to activate · Paused",
                  "Not live yet",
                ], id: \.self
              ) { line in
                Text("•  " + line)
                Divider()
              }
            }.card()
          } else {
            Text("Stripe checkout").adTitle()
            if launch.checkoutFailure == .cardDeclined {
              Text("Sample checkout · No real charge.").font(.footnote)
              Text(total + " INR").adTitle()
              VStack(alignment: .leading, spacing: 12) {
                Text("Payment could not be completed.").font(.title3.bold()).foregroundStyle(.red)
                Text("This card was declined. Choose another card to continue.")
              }.card()
              Button(
                launch.sampleCard == .approved
                  ? "Sample card · ending 4242" : "Use another sample card"
              ) { launch.sampleCard = .approved }.buttonStyle(AdButton.secondary)
            } else {
              Text("stripe  Link").font(.title2.bold()).foregroundStyle(Color(rgb: 0x6953d1))
              Text("Hookly").font(.footnote).foregroundStyle(Color.adMuted)
              Text("Prepaid campaign budget")
              Text(total + " INR").adTitle()
              VStack(alignment: .leading, spacing: 14) {
                Text("Email").font(.caption).foregroundStyle(Color.adMuted)
                Text("vignesh@example.com")
                Menu {
                  Button("Approved · 4242") { launch.sampleCard = .approved }
                  Button("Declined · 0002") { launch.sampleCard = .declined }
                } label: {
                  Text(
                    "Stripe Link · ending \(launch.sampleCard == .approved ? "4242":"0002") (sample)"
                  ).font(.subheadline)
                }
              }.card()
              Text("Sample checkout · No real charge.").font(.footnote).foregroundStyle(
                Color.adMuted)
              Button("Back to summary") { dismiss() }.buttonStyle(AdButton.secondary)
              if let error = launch.message { Text(error).foregroundStyle(.red) }
            }
          }
        }.padding(.horizontal, 20).padding(.top, 6)
      }
      Group {
        if launch.result != nil {
          Button("See my ads", action: finish).buttonStyle(AdButton())
        } else if launch.checkoutFailure == .cardDeclined {
          Button("Try again", action: launch.checkout).buttonStyle(AdButton())
        } else {
          Button("Pay " + total, action: launch.checkout).buttonStyle(
            AdButton(fill: Color(rgb: 0x6654ca)))
        }
      }.dockAction()
    }.adScreen()
  }
}
