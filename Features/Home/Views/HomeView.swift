import SwiftUI

struct HomeView: View {
    let seller: UserProfile
    let service: DemoCampaignService
    let profile: () -> Void
    let create: () -> Void
    let manage: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(spacing: 12) {
                    NavigationHeader(seller: seller, profile: profile)
                    VStack(spacing: 16) {
                        Color.clear.aspectRatio(353.0 / 246, contentMode: .fit)
                            .overlay(alignment: .top) {
                                Image("studio").resizable().aspectRatio(353.0 / 330, contentMode: .fill)
                            }.clipped().accessibilityElement(children: .ignore)
                            .accessibilityLabel("Your product. Your story. Ad studio.")
                        Button("Create ad", action: create).buttonStyle(PrimaryButton(light: true))
                            .padding(.horizontal, 20).padding(.bottom, 20)
                    }.background(
                        Color(red: 0.094, green: 0.247, blue: 0.184), in: RoundedRectangle(cornerRadius: 24))
                }
                if !service.campaignRecords.isEmpty || !service.drafts.isEmpty || !service.accountErrors.isEmpty {
                    Button(action: manage) {
                        HStack {
                            VStack(alignment: .leading) {
                                Text("Your campaigns").font(.headline)
                                Text(
                                    "\(service.campaignRecords.count) campaigns · \(service.drafts.count) drafts · \(service.accountErrors.count) account errors"
                                )
                                .font(.footnote)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                        }.card()
                    }
                }
                AnalyticsView()
            }.padding(.horizontal, 20).padding(.vertical, 8)
        }.background(Color.canvas)
    }
}

#Preview {
    HomeView(
        seller: UserProfile(displayName: "Vignesh Bhargava"), service: DemoCampaignService(),
        profile: {}, create: {}, manage: {})
}
