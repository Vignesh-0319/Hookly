import AVFoundation
import SwiftUI

struct CameraView: UIViewRepresentable {
  let camera: AdCamera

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

// Session configuration, start/stop and capture are serialized off the main thread.
// Only the preview layer is connected on the main thread, before the session starts.
final class AdCamera: @unchecked Sendable {
  enum State { case idle, ready, denied, unavailable }

  private let queue = DispatchQueue(label: "hookly.camera")
  private let session = AVCaptureSession()
  private let output = AVCapturePhotoOutput()
  private var capture: PhotoCapture?

  @MainActor func attach(to layer: AVCaptureVideoPreviewLayer) {
    layer.session = session
  }

  func start() async -> State {
    guard
      AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) != nil
    else { return .unavailable }
    if AVCaptureDevice.authorizationStatus(for: .video) == .notDetermined {
      guard await AVCaptureDevice.requestAccess(for: .video) else { return .denied }
    }
    guard AVCaptureDevice.authorizationStatus(for: .video) == .authorized else { return .denied }
    guard !Task.isCancelled else { return .idle }
    return await withCheckedContinuation { continuation in
      queue.async { [self] in
        if session.inputs.isEmpty && !configure() {
          continuation.resume(returning: .unavailable)
          return
        }
        if !session.isRunning { session.startRunning() }
        continuation.resume(returning: session.isRunning ? .ready : .unavailable)
      }
    }
  }

  private func configure() -> Bool {
    guard
      let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
      let input = try? AVCaptureDeviceInput(device: device), session.canAddInput(input)
    else { return false }
    session.beginConfiguration()
    defer { session.commitConfiguration() }
    session.sessionPreset = .photo
    session.addInput(input)
    guard session.canAddOutput(output) else {
      session.removeInput(input)
      return false
    }
    session.addOutput(output)
    return true
  }

  func stop() {
    queue.async { [self] in
      if session.isRunning { session.stopRunning() }
    }
  }

  func takePhoto() async -> Data? {
    await withCheckedContinuation { continuation in
      queue.async { [self] in
        guard session.isRunning, !session.isInterrupted, capture == nil,
          let connection = output.connection(with: .video), connection.isActive
        else {
          continuation.resume(returning: nil)
          return
        }
        let delegate = PhotoCapture { [self] data in
          queue.async { [self] in
            capture = nil
            continuation.resume(returning: data)
          }
        }
        capture = delegate
        output.capturePhoto(with: AVCapturePhotoSettings(), delegate: delegate)
      }
    }
  }
}

// A capture can fail before processing. Complete exactly once at the terminal callback.
private final class PhotoCapture: NSObject, AVCapturePhotoCaptureDelegate {
  private let finish: (Data?) -> Void
  private var data: Data?

  init(finish: @escaping (Data?) -> Void) { self.finish = finish }

  func photoOutput(
    _ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?
  ) {
    if error == nil { data = photo.fileDataRepresentation() }
  }

  func photoOutput(
    _ output: AVCapturePhotoOutput,
    didFinishCaptureFor resolvedSettings: AVCaptureResolvedPhotoSettings,
    error: Error?
  ) {
    finish(error == nil ? data : nil)
  }
}
