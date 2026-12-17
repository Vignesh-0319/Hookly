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
    return PhotoStorageService.whiteCutout(image) ?? image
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
