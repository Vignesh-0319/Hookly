import AVFoundation
import SwiftUI

struct CameraView: UIViewRepresentable {
  let camera: CameraService

  final class Viewfinder: UIView {
    override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
    var preview: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
  }

  func makeUIView(context: Context) -> Viewfinder {
    let view = Viewfinder()
    view.backgroundColor = .black
    view.preview.videoGravity = .resizeAspectFill
    camera.attach(to: view.preview)
    return view
  }

  func updateUIView(_ view: Viewfinder, context: Context) {}
}
