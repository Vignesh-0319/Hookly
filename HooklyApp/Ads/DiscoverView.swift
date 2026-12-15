import SwiftUI

struct DiscoverView: View {
    let useCopy: (String) -> Void
    @State private var model = DiscoverViewModel()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Find an ad idea.").font(.largeTitle.bold())
                    HStack {
                        Picker("Category", selection: $model.category) {
                            Text("All categories").tag(String?.none)
                            ForEach(["Lifestyle", "Skincare"], id: \.self) { Text($0).tag(Optional($0)) }
                        }
                        Spacer()
                        Picker("Platform", selection: $model.platform) {
                            Text("All platforms").tag(InspirationAd.Platform?.none)
                            Text("Facebook").tag(Optional(InspirationAd.Platform.facebook))
                            Text("Instagram").tag(Optional(InspirationAd.Platform.instagram))
                        }
                    }.font(.footnote)
                    HStack {
                        switch model.filteredAds.count {
                        case 0: Text("No sample ads")
                        case 1: Text("1 sample ad")
                        default: Text("\(model.filteredAds.count) sample ads")
                        }
                        Spacer()
                        Button("Reset filters", action: model.resetFilters).bold()
                    }.font(.footnote)
                    ForEach(model.filteredAds) { ad in
                        NavigationLink {
                            VStack(alignment: .leading, spacing: 18) {
                                Text(ad.brandName).font(.largeTitle.bold())
                                Text(ad.headline).font(.title2.bold())
                                Text(ad.suggestedCopy)
                                Text("Why this works").font(.headline)
                                Text(ad.whyThisWorks ?? "")
                                Spacer()
                                Button("Use caption in a new ad") { useCopy(ad.suggestedCopy) }
                                    .buttonStyle(PrimaryButton())
                            }.padding(20).background(Color.canvas).navigationTitle("Ad details")
                        } label: {
                            VStack(alignment: .leading, spacing: 12) {
                                Text(ad.brandName).font(.headline)
                                Text(ad.headline).font(.title2.bold())
                                Text(ad.title ?? "").font(.subheadline)
                                Text("Shop now · Sample CTA").font(.caption)
                            }.card(fill: .mintPanel)
                        }.buttonStyle(.plain)
                    }
                }.padding(20)
            }.background(Color.canvas)
                .navigationTitle("Meta ads").navigationBarTitleDisplayMode(.inline)
                .searchable(text: $model.searchText)
        }
    }
}
