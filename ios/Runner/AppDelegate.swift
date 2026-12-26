import WidgetKit
import Flutter
import UIKit
import AVFoundation

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    animateLaunchFace()
    if let controller = window?.rootViewController as? FlutterViewController {
      FlutterMethodChannel(name: "com.hazirol.mobile/widgets", binaryMessenger: controller.binaryMessenger)
        .setMethodCallHandler { call, result in
          guard call.method == "refresh", let data = call.arguments as? [String: Int] else {
            result(FlutterMethodNotImplemented)
            return
          }
          UserDefaults(suiteName: "group.com.hazirol.mobile")?.set(data, forKey: "study")
          WidgetCenter.shared.reloadTimelines(ofKind: "StudyWidget")
          result(nil)
        }
    }
    installSounds()
    installNotifications()
    UNUserNotificationCenter.current().delegate = self
    application.registerForRemoteNotifications()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  private func animateLaunchFace() {
    guard !UIAccessibility.isReduceMotionEnabled,
          let controller = window?.rootViewController as? FlutterViewController,
          let splash = UIStoryboard(name: "LaunchScreen", bundle: nil)
            .instantiateInitialViewController()?.view,
          let face = splash.subviews.compactMap({ $0 as? UIImageView }).first,
          let open = face.image?.cgImage else { return }

    let key = FlutterDartProject.lookupKey(forAsset: "assets/images/izi_wink.png")
    guard let path = Bundle.main.path(forResource: key, ofType: nil),
          let wink = UIImage(contentsOfFile: path)?.cgImage else { return }

    // Flutter removes its own splash on the first frame, even mid-wink.
    // Let rendering and the storyboard animation finish in either order.
    controller.view.backgroundColor = splash.backgroundColor
    controller.splashScreenView = nil
    splash.frame = controller.view.bounds
    splash.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    controller.view.addSubview(splash)
    let ready = DispatchGroup()
    ready.enter()
    controller.setFlutterViewDidRenderCallback { ready.leave() }

    let hop = CAKeyframeAnimation(keyPath: "transform")
    hop.keyTimes = [0, 0.18, 0.46, 0.78, 1]
    hop.values = [
      CATransform3DIdentity,
      CATransform3DScale(CATransform3DMakeTranslation(0, 4, 0), 1.03, 0.94, 1),
      CATransform3DRotate(CATransform3DMakeTranslation(0, -10, 0), -.pi / 36, 0, 0, 1),
      CATransform3DScale(CATransform3DMakeTranslation(0, 2, 0), 1.02, 0.97, 1),
      CATransform3DIdentity
    ].map { NSValue(caTransform3D: $0) }
    hop.timingFunctions = Array(repeating: CAMediaTimingFunction(name: .easeInEaseOut), count: 4)

    let blink = CAKeyframeAnimation(keyPath: "contents")
    blink.calculationMode = .discrete
    blink.keyTimes = [0, 0.30, 0.66, 1]
    blink.values = [open, wink, open]
    // Use the group's local clock so startup work before the first commit
    // can't consume the pause or the wink.
    let motion = CAAnimationGroup()
    hop.beginTime = 0.25
    hop.duration = 0.65
    blink.beginTime = hop.beginTime
    blink.duration = hop.duration
    motion.duration = hop.beginTime + hop.duration
    motion.animations = [hop, blink]
    ready.enter()
    CATransaction.begin()
    CATransaction.setCompletionBlock { ready.leave() }
    face.layer.add(motion, forKey: "iziLaunch")
    CATransaction.commit()
    ready.notify(queue: .main) {
      UIView.animate(withDuration: 0.15, animations: {
        splash.alpha = 0
      }, completion: { _ in splash.removeFromSuperview() })
    }
  }

  private var sounds = [String: AVAudioPlayer]()

  private func installSounds() {
    guard let controller = window?.rootViewController as? FlutterViewController else { return }
    let channel = FlutterMethodChannel(name: "hazirol/sounds", binaryMessenger: controller.binaryMessenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { result(nil); return }
      if call.method == "stopAll" {
        self.sounds.values.forEach { $0.stop() }
        result(nil)
        return
      }
      guard let asset = call.arguments as? String, asset.hasPrefix("assets/sounds/") else {
        result(FlutterMethodNotImplemented)
        return
      }
      func loadPlayer() throws -> AVAudioPlayer? {
        if let existing = self.sounds[asset] {
          return existing
        }
        let key = FlutterDartProject.lookupKey(forAsset: asset)
        guard let url = Bundle.main.url(forResource: key, withExtension: nil) else {
          return nil
        }
        let session = AVAudioSession.sharedInstance()
        if session.category != .ambient { try session.setCategory(.ambient) }
        let player = try AVAudioPlayer(contentsOf: url)
        player.prepareToPlay()
        self.sounds[asset] = player
        return player
      }

      if call.method == "stop" {
        self.sounds[asset]?.stop()
        self.sounds[asset]?.currentTime = 0
      } else if call.method == "preload" {
        _ = try? loadPlayer()
      } else if call.method == "play" || call.method == "loop" {
        do {
          guard let player = try loadPlayer() else {
            result(FlutterError(code: "asset", message: asset, details: nil))
            return
          }
          player.numberOfLoops = call.method == "loop" ? -1 : 0
          player.currentTime = 0
          player.play()
        } catch {
          result(FlutterError(code: "audio", message: error.localizedDescription, details: nil))
          return
        }
      } else {
        result(FlutterMethodNotImplemented)
        return
      }
      result(nil)
    }
  }

  private func installNotifications() {
    guard let controller = window?.rootViewController as? FlutterViewController else { return }
    let channel = FlutterMethodChannel(name: "hazirol/notifications", binaryMessenger: controller.binaryMessenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "stageNotificationBanner":
        result(self.stageNotificationBanner())
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// Copies the bundled Flutter banner asset into a fresh temporary file because
  /// UNNotificationAttachment moves the file into the system store upon creation.
  private func stageNotificationBanner() -> String? {
    let key = FlutterDartProject.lookupKey(forAsset: "assets/images/izi_notif_banner.png")
    guard let sourceUrl = Bundle.main.url(forResource: key, withExtension: nil) else {
      return nil
    }
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent("izi_notif", isDirectory: true)
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    let destUrl = dir.appendingPathComponent("izi_banner_\(UUID().uuidString).png")
    do {
      try FileManager.default.copyItem(at: sourceUrl, to: destUrl)
      return destUrl.path
    } catch {
      return nil
    }
  }
}
