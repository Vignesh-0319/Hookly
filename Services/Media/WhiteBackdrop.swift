// For catalog shots on white, only clear near-white pixels connected to the edges.
// Preserve enclosed white labels and reject images without a consistent white border.
enum WhiteBackdrop {
  static func clear(_ pixels: UnsafeMutableBufferPointer<UInt8>, width: Int, height: Int) -> Bool {
    let count = width * height
    guard width > 2, height > 2, pixels.count == count * 4 else { return false }
    func white(_ p: Int) -> Bool {
      let i = p * 4
      return pixels[i + 3] != 0 && min(pixels[i], pixels[i + 1], pixels[i + 2]) >= 240
    }
    var border: [Int] = []
    for x in 0..<width {
      border.append(x)
      border.append(count - width + x)
    }
    for y in 1..<(height - 1) {
      border.append(y * width)
      border.append((y + 1) * width - 1)
    }
    guard border.filter(white).count * 100 >= border.count * 95 else { return false }
    var stack: [Int] = []
    func visit(_ p: Int) {
      guard white(p) else { return }
      let i = p * 4
      for j in i..<(i + 4) { pixels[j] = 0 }
      stack.append(p)
    }
    border.forEach(visit)
    var removed = 0
    while let p = stack.popLast() {
      removed += 1
      if p >= width { visit(p - width) }
      if p < count - width { visit(p + width) }
      if p % width > 0 { visit(p - 1) }
      if p % width < width - 1 { visit(p + 1) }
    }
    return removed * 100 < count * 99
  }
}
