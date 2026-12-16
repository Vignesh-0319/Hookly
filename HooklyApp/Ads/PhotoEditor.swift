import SwiftUI

struct ProductArt: View {
  let photo: DraftPhoto
  var thumbnail = false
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
                geo.size.width * (thumbnail ? 1.1 : 1.25), geo.size.height * 1.52)
            )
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
  @GestureState(resetTransaction: Transaction(animation: .snappy(duration: 0.26)))
  private var swipe: CGFloat = 0
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  private var photos: [DraftPhoto] { composer.draft.photos }
  private var index: Int { photos.firstIndex { $0.id == composer.focusedPhotoID } ?? 0 }
  var body: some View {
    GeometryReader { geo in
      let height = max(160, geo.size.height - (palette ? (photos.count > 1 ? 336 : 286) : 96))
      ScrollView {
        VStack(spacing: 6) {
          if photos.indices.contains(index) {
            let item = photos[index]
            let available = geo.size.width - 40
            let width =
              palette ? min(available * (photos.count > 1 ? 0.76 : 1), height * 0.795) : available
            if photos.count > 1 {
              carousel(width: width, height: height, available: available)
              HStack(spacing: 0) {
                ForEach(photos) { photo in
                  let selected = photo.id == item.id
                  Button {
                    focus(photo.id)
                  } label: {
                    Circle().fill(selected ? Color.forest : Color.adMuted.opacity(0.42))
                      .frame(width: selected ? 10 : 8, height: selected ? 10 : 8)
                      .frame(width: 28, height: 32).contentShape(Rectangle())
                  }.buttonStyle(.plain)
                    .accessibilityLabel(
                      "Photo \((photos.firstIndex(of: photo) ?? 0) + 1) of \(photos.count)"
                    )
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
              }
            } else {
              card(item, width: width, height: height)
            }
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

  private func focus(_ id: UUID) {
    guard photos.contains(where: { $0.id == id }) else { return }
    withAnimation(reduceMotion ? nil : .snappy(duration: 0.26)) {
      composer.focusedPhotoID = id
    }
  }

  private func carousel(width: CGFloat, height: CGFloat, available: CGFloat) -> some View {
    let stride = width + 10
    return ZStack {
      ForEach(photos) { photo in
        let slot = photos.firstIndex(where: { $0.id == photo.id }) ?? index
        let relative = CGFloat(slot - index) + swipe
        let depth = palette && !reduceMotion ? min(1, abs(relative)) : 0
        card(photo, width: width, height: height)
          .contentShape(Rectangle())
          .onTapGesture { if slot != index { focus(photo.id) } }
          .rotation3DEffect(
            .degrees(Double(relative.sign == .minus ? depth : -depth) * 24),
            axis: (x: 0, y: 1, z: 0)
          )
          .scaleEffect(1 - depth * 0.12)
          .opacity(1 - depth * 0.35)
          .offset(x: relative * stride)
          .accessibilityHidden(slot != index)
      }
    }
    .frame(width: available, height: height)
    .clipped()
    .contentShape(Rectangle())
    .simultaneousGesture(
      DragGesture(minimumDistance: 12, coordinateSpace: .global)
        .updating($swipe) { value, progress, transaction in
          let movement = value.translation
          guard abs(movement.width) > abs(movement.height) else { return }
          transaction.animation = nil
          let fraction = max(-1, min(1, movement.width / stride))
          let atEdge = (index == 0 && fraction > 0) || (index == photos.count - 1 && fraction < 0)
          progress = atEdge ? fraction * 0.12 : fraction
        }
        .onEnded { value in
          let movement = value.translation
          guard abs(movement.width) > abs(movement.height) else { return }
          let projected = value.predictedEndTranslation.width
          let flick = projected.sign == movement.width.sign && abs(projected) > stride * 0.42
          guard abs(movement.width) > stride * 0.22 || flick else { return }
          let target = index + (movement.width < 0 ? 1 : -1)
          if photos.indices.contains(target) { focus(photos[target].id) }
        })
  }

  private func card(_ photo: DraftPhoto, width: CGFloat, height: CGFloat) -> some View {
    ProductArt(photo: photo).frame(width: width, height: height)
      .clipShape(RoundedRectangle(cornerRadius: 18))
      .overlay(alignment: .topTrailing) {
        if photo.id == (composer.focusedPhotoID ?? photos.first?.id) {
          Button {
            composer.remove(photo.id)
            if photos.isEmpty { empty() }
          } label: {
            Image(systemName: "minus.circle.fill").font(.system(size: 22))
              .symbolRenderingMode(.palette)
              .foregroundStyle(.white, .red).frame(width: 44, height: 44)
          }.accessibilityLabel("Remove photo")
        }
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
