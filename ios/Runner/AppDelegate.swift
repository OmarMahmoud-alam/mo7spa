import Flutter
import UIKit
import Vision
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Show reminder notifications while the app is in the foreground.
    UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "SecureScreen") {
      SecureScreen.shared.register(messenger: registrar.messenger())
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "TextScanner") {
      TextScanner.shared.register(messenger: registrar.messenger())
    }
  }
}

/// Vault screen protection: while enabled, an opaque cover hides the window
/// in the app switcher and whenever the screen is being recorded/mirrored.
final class SecureScreen {
  static let shared = SecureScreen()

  private var enabled = false
  private var coverView: UIView?
  private var observers: [NSObjectProtocol] = []

  func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "mo7spa/secure_screen", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "enable":
        self?.setEnabled(true)
        result(nil)
      case "disable":
        self?.setEnabled(false)
        result(nil)
      case "excludeFromBackup":
        if let args = call.arguments as? [String: Any], let path = args["path"] as? String {
          var url = URL(fileURLWithPath: path)
          var values = URLResourceValues()
          values.isExcludedFromBackup = true
          try? url.setResourceValues(values)
        }
        result(nil)
      case "markClipboardSensitive":
        result(nil)  // Android only.
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func setEnabled(_ value: Bool) {
    guard value != enabled else { return }
    enabled = value
    let center = NotificationCenter.default
    if value {
      observers = [
        center.addObserver(forName: UIApplication.willResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
          self?.showCover()
        },
        center.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
          self?.hideCoverUnlessCaptured()
        },
        center.addObserver(forName: UIScreen.capturedDidChangeNotification, object: nil, queue: .main) { [weak self] _ in
          self?.hideCoverUnlessCaptured()
        },
      ]
      if UIScreen.main.isCaptured { showCover() }
    } else {
      observers.forEach { center.removeObserver($0) }
      observers = []
      hideCover()
    }
  }

  private func hideCoverUnlessCaptured() {
    if UIScreen.main.isCaptured {
      showCover()
    } else {
      hideCover()
    }
  }

  private func keyWindow() -> UIWindow? {
    return UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
      .first { $0.isKeyWindow } ?? UIApplication.shared.windows.first
  }

  private func showCover() {
    guard enabled, coverView == nil, let window = keyWindow() else { return }
    let cover = UIView(frame: window.bounds)
    cover.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    cover.backgroundColor = .black
    window.addSubview(cover)
    coverView = cover
  }

  private func hideCover() {
    coverView?.removeFromSuperview()
    coverView = nil
  }
}

/// On-device OCR with Vision. Never logs the recognised text.
final class TextScanner {
  static let shared = TextScanner()

  func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "mo7spa/text_scan", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "recognize" || call.method == "barcodes" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let args = call.arguments as? [String: Any], let path = args["path"] as? String else {
        result(FlutterError(code: "bad_args", message: "path is required", details: nil))
        return
      }
      if call.method == "barcodes" {
        DispatchQueue.global(qos: .userInitiated).async {
          let codes = self?.barcodes(path: path)
          DispatchQueue.main.async {
            if let codes = codes {
              result(codes)
            } else {
              result(FlutterError(code: "barcode_failed", message: "scan failed", details: nil))
            }
          }
        }
        return
      }
      DispatchQueue.global(qos: .userInitiated).async {
        let lines = self?.recognize(path: path)
        DispatchQueue.main.async {
          if let lines = lines {
            result(lines)
          } else {
            result(FlutterError(code: "ocr_failed", message: "recognition failed", details: nil))
          }
        }
      }
    }
  }

  /// Raw payloads of QR codes in the image (Vision, on-device).
  private func barcodes(path: String) -> [String]? {
    let handler = VNImageRequestHandler(url: URL(fileURLWithPath: path), options: [:])
    let request = VNDetectBarcodesRequest()
    request.symbologies = [.qr]
    do {
      try handler.perform([request])
    } catch {
      return nil
    }
    return (request.results ?? []).compactMap { $0.payloadStringValue }
  }

  /// Lines with pixel boxes (origin top-left). Vision's boundingBox is
  /// normalized with a bottom-left origin, so y is flipped.
  private func recognize(path: String) -> [[String: Any]]? {
    let size = UIImage(contentsOfFile: path)?.size ?? CGSize(width: 1, height: 1)
    let handler = VNImageRequestHandler(url: URL(fileURLWithPath: path), options: [:])
    let request = VNRecognizeTextRequest()
    request.recognitionLevel = .accurate
    request.usesLanguageCorrection = false
    var languages = ["en-US"]
    if let supported = try? request.supportedRecognitionLanguages(),
      supported.contains(where: { $0 == "ar" || $0.hasPrefix("ar-") })
    {
      languages.insert(supported.contains("ar") ? "ar" : (supported.first { $0.hasPrefix("ar-") } ?? "ar"), at: 0)
    }
    request.recognitionLanguages = languages
    do {
      try handler.perform([request])
    } catch {
      return nil
    }
    let observations = request.results ?? []
    return observations.compactMap { obs -> [String: Any]? in
      guard let text = obs.topCandidates(1).first?.string else { return nil }
      let b = obs.boundingBox
      return [
        "text": text,
        "l": b.minX * size.width,
        "r": b.maxX * size.width,
        "t": (1 - b.maxY) * size.height,
        "b": (1 - b.minY) * size.height,
      ]
    }
  }
}
