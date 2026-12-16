import SwiftUI

struct ProductArt: View {
  let photo: DraftPhoto
  var thumbnail = false
  var camera = false
  static let names = [
    "Studio headphones", "Ceramic mug", "Product bottle", "Notebook", "Skincare jar", "Sunglasses",
    "Canvas tote", "Desk lamp", "Travel flask",
  ]
  // The exported component masters include white artboards. Cache each isolated product once.
  private static let artwork: [UIImage] = names.indices.map { index in
    guard let image = UIImage(named: "product" + String(index)) else { return UIImage() }
    return PhotoStore.whiteCutout(image) ?? image
  }
  static let colors = [
    0xf7ddc3, 0xe6e8d4, 0xf5e3b6, 0xdce8ee, 0xeddff0, 0xf1e5ce, 0xf3e2d8, 0xdbeae4, 0xf3ddd9,
  ]
  static let original = PhotoBackground(startRGB: 0xfff0d9, endRGB: 0xe9ad83)
  static func index(_ path: String) -> Int? {
    guard path.hasPrefix("product"), let i = Int(path.dropFirst(7)), names.indices.contains(i)
    else { return nil }
    return i
  }
  var body: some View {
    GeometryReader { geo in
      let index = Self.index(photo.imagePath)
      let bg = photo.background ?? Self.original
      ZStack {
        if thumbnail, let index {
          Color(rgb: Self.colors[index])
        } else if index != nil || photo.background != nil {
          LinearGradient(
            colors: [Color(rgb: bg.startRGB), Color(rgb: bg.endRGB)], startPoint: .topLeading,
            endPoint: .bottomTrailing)
        } else {
          Color.mintPanel
        }
        if let index {
          Image(uiImage: Self.artwork[index]).resizable().scaledToFit()
            .frame(
              width: min(
                geo.size.width * (thumbnail ? 1.1 : 1.25), geo.size.height * 1.52,
                camera ? geo.size.width : .infinity)
            )
            .offset(y: camera && index == 0 ? geo.size.height * 0.11 : 0)
            .accessibilityLabel(Self.names[index])
        } else {
          PhotoView(path: photo.imagePath, cutout: !thumbnail && photo.background != nil)
            .frame(width: geo.size.width, height: geo.size.height)
        }
      }.frame(width: geo.size.width, height: geo.size.height).clipped()
    }
  }
}

struct PhotoEditor: View {
  @Bindable var composer: AdComposerViewModel
  let empty: () -> Void
  @State private var palette = false
  @State private var end = false
  @State private var drag: CGFloat = 0
  private var photos: [DraftPhoto] { composer.draft.photos }
  private var index: Int { photos.firstIndex { $0.id == composer.focusedPhotoID } ?? 0 }
  var body: some View {
    GeometryReader { geo in
      let height = max(160, geo.size.height - (palette ? (photos.count > 1 ? 336 : 286) : 96))
      ScrollView {
        VStack(spacing: 6) {
          if photos.indices.contains(index) {
            let item = photos[index]
            let width = palette ? min(geo.size.width - 40, height * 0.795) : geo.size.width - 16
            ZStack {
              if palette && photos.count > 1 {
                ForEach([-1, 1], id: \.self) { sign in
                  ProductArt(photo: photos[(index + sign + photos.count) % photos.count])
                    .frame(width: width * 0.85, height: height * 0.8).clipShape(
                      RoundedRectangle(cornerRadius: 16)
                    )
                    .rotation3DEffect(.degrees(Double(-sign) * 25), axis: (x: 0, y: 1, z: 0))
                    .opacity(0.55).offset(x: CGFloat(sign) * geo.size.width * 0.22, y: 10)
                    .onTapGesture { shift(sign) }
                }
              }
              ProductArt(photo: item).frame(width: width, height: height)
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .overlay(alignment: .topTrailing) {
                  Button {
                    composer.remove(item.id)
                    if photos.isEmpty { empty() }
                  } label: {
                    Image(systemName: "minus.circle.fill").font(.system(size: 22))
                      .symbolRenderingMode(.palette)
                      .foregroundStyle(.white, .red).frame(width: 44, height: 44)
                  }.accessibilityLabel("Remove photo")
                }.offset(x: drag).simultaneousGesture(
                  DragGesture(minimumDistance: 20).onChanged { value in
                    if photos.count > 1 { drag = value.translation.width * 0.4 }
                  }.onEnded { value in
                    if abs(value.translation.width) > 35 {
                      shift(value.translation.width < 0 ? 1 : -1)
                    }
                    withAnimation { drag = 0 }
                  })
            }.frame(width: geo.size.width - 40)
            HStack(spacing: 16) {
              if photos.count > 1 {
                ForEach(photos) { p in
                  Button {
                    composer.focusedPhotoID = p.id
                  } label: {
                    Circle().fill(p.id == item.id ? Color.forest : Color.adMuted).frame(
                      width: p.id == item.id ? 10 : 8, height: p.id == item.id ? 10 : 8)
                  }.accessibilityLabel("Photo \((photos.firstIndex(of:p) ?? 0)+1)")
                }
              }
            }.frame(height: 32)
            if palette {
              HStack(spacing: 0) {
                ForEach([false, true], id: \.self) { value in
                  Button(value ? "End colour" : "Start colour") { end = value }
                    .font(.footnote.weight(.semibold)).frame(maxWidth: .infinity, minHeight: 30)
                    .background(value == end ? Color.panel : .clear, in: Capsule())
                }
              }.padding(3).background(Color.mintPanel, in: RoundedRectangle(cornerRadius: 12))
              spectrum(false).frame(height: 110)
              spectrum(true).frame(height: 19).padding(.vertical, 3)
              if photos.count > 1 {
                Button("Apply to all") { try? composer.applyBackgroundToAll() }.buttonStyle(
                  AdButton.chip())
              }
            }
            HStack {
              let bg = item.background ?? ProductArt.original
              Circle().fill(
                LinearGradient(
                  colors: [Color(rgb: bg.startRGB), Color(rgb: bg.endRGB)], startPoint: .leading,
                  endPoint: .trailing)
              ).frame(width: 20, height: 20)
              Text("Background").font(.subheadline.bold())
              Spacer()
              Image(systemName: palette ? "chevron.down" : "chevron.up").font(.caption)
            }.padding(.horizontal, 12).frame(height: 44).background(
              Color.panel, in: RoundedRectangle(cornerRadius: 12)
            )
            .contentShape(Rectangle()).onTapGesture { withAnimation { palette.toggle() } }
            .accessibilityAddTraits(.isButton)
          }
        }.padding(.horizontal, 20)
      }.scrollBounceBehavior(.basedOnSize)
    }
  }

  func shift(_ step: Int) {
    guard !photos.isEmpty else { return }
    withAnimation(.easeInOut(duration: 0.2)) {
      composer.focusedPhotoID = photos[(index + step + photos.count) % photos.count].id
    }
  }
  func spectrum(_ grey: Bool) -> some View {
    GeometryReader { geo in
      LinearGradient(
        colors: grey ? [.white, .black] : [.red, .yellow, .green, .cyan, .blue, .purple, .red],
        startPoint: .leading, endPoint: .trailing
      )
      .overlay {
        if !grey {
          LinearGradient(colors: [.white, .clear, .black], startPoint: .top, endPoint: .bottom)
        }
      }
      .clipShape(RoundedRectangle(cornerRadius: 8))
      .gesture(
        DragGesture(minimumDistance: 0).onChanged { value in
          guard photos.indices.contains(index) else { return }
          let x = min(1, max(0, value.location.x / geo.size.width))
          let y = min(1, max(0, value.location.y / geo.size.height))
          let color =
            grey
            ? UIColor(white: 1 - x, alpha: 1)
            : UIColor(hue: x, saturation: min(1, 2 * y), brightness: min(1, 2 - 2 * y), alpha: 1)
          var r: CGFloat = 0
          var g: CGFloat = 0
          var b: CGFloat = 0
          color.getRed(&r, green: &g, blue: &b, alpha: nil)
          let rgb = Int(r * 255) * 65536 + Int(g * 255) * 256 + Int(b * 255)
          var bg = photos[index].background ?? ProductArt.original
          if end { bg.endRGB = rgb } else { bg.startRGB = rgb }
          try? composer.background(bg)
        })
    }
  }
}
