import WidgetKit
import Photos
import MessageUI
import Flutter
import UIKit
import AVFoundation

@main
@objc class AppDelegate: FlutterAppDelegate, MFMessageComposeViewControllerDelegate {
  private let widgetGuide = WidgetGuidePlayer()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    animateLaunchFace()
    if let controller = window?.rootViewController as? FlutterViewController {
      installShare(controller)
      FlutterMethodChannel(name: "izi/app_icon", binaryMessenger: controller.binaryMessenger)
        .setMethodCallHandler { call, result in
          // WidgetKit can display the scheduled expressions while UIKit is suspended.
          let defaults = UserDefaults(suiteName: "group.com.hazirol.mobile")
          if call.method == "scheduleIcons", let deadlines = call.arguments as? [String: Int] {
            defaults?.set(deadlines, forKey: "iconSchedule")
            WidgetCenter.shared.reloadTimelines(ofKind: "StudyWidget")
            result(nil)
            return
          }
          guard call.method == "setIcon", let name = call.arguments as? String,
                ["IziClassic", "IziWink", "IziStar", "IziCool",
                 "IziSad", "IziAngry", "IziSpooky"].contains(name) else {
            result(FlutterMethodNotImplemented)
            return
          }
          if defaults?.object(forKey: "iconSchedule") != nil {
            defaults?.removeObject(forKey: "iconSchedule")
            WidgetCenter.shared.reloadTimelines(ofKind: "StudyWidget")
          }
          let app = UIApplication.shared
          let target = name == "IziClassic" ? nil : name
          guard app.alternateIconName != target else { result(nil); return }
          guard app.supportsAlternateIcons, app.applicationState == .active else {
            result(FlutterError(code: "unavailable", message: nil, details: nil))
            return
          }
          app.setAlternateIconName(target) { error in
            DispatchQueue.main.async {
              if let error {
                result(FlutterError(code: "icon", message: error.localizedDescription, details: nil))
              } else {
                result(nil)
              }
            }
          }
        }
      FlutterMethodChannel(name: "com.hazirol.mobile/widgets", binaryMessenger: controller.binaryMessenger)
        .setMethodCallHandler { [weak controller] call, result in
          switch call.method {
          case "installed":
            WidgetCenter.shared.getCurrentConfigurations { response in
              DispatchQueue.main.async {
                switch response {
                case .success(let widgets):
                  result(widgets.contains { $0.kind == "StudyWidget" })
                case .failure:
                  result(nil)
                }
              }
            }
            return
          case "showGuide":
            guard let controller else { result(false); return }
            self.widgetGuide.start(in: controller.view, completion: result)
            return
          case "stopGuide":
            self.widgetGuide.stop()
            result(nil)
            return
          default: break
          }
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
    registerNotificationCategories()
    UNUserNotificationCenter.current().delegate = self
    application.registerForRemoteNotifications()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  private func installShare(_ controller: FlutterViewController) {
    FlutterMethodChannel(name: "izi/share", binaryMessenger: controller.binaryMessenger)
      .setMethodCallHandler { [weak controller] call, result in
        guard let controller,
              let args = call.arguments as? [String: Any],
              let png = args["png"] as? FlutterStandardTypedData,
              let text = args["text"] as? String else { result("fallback"); return }
        switch call.method {
        case "save":
          PHPhotoLibrary.requestAuthorization(for: .addOnly) { access in
            guard access == .authorized || access == .limited else {
              DispatchQueue.main.async { result("denied") }
              return
            }
            PHPhotoLibrary.shared().performChanges({
              PHAssetCreationRequest.forAsset().addResource(with: .photo, data: png.data, options: nil)
            }) { saved, _ in
              DispatchQueue.main.async {
                if saved { result("saved") }
                else { result(FlutterError(code: "save", message: nil, details: nil)) }
              }
            }
          }
        case "instagram":
          guard let appID = args["metaAppId"] as? String,
                !appID.isEmpty, appID.allSatisfy({ $0.isASCII && $0.isNumber }),
                let url = URL(string: "instagram-stories://share?source_application=\(appID)"),
                UIApplication.shared.canOpenURL(url) else {
            result("fallback")
            return
          }
          UIPasteboard.general.setItems(
            [["com.instagram.sharedSticker.backgroundImage": png.data]],
            options: [.localOnly: true, .expirationDate: Date().addingTimeInterval(300)])
          UIApplication.shared.open(url) { result($0 ? "opened" : "fallback") }
        case "messages":
          guard MFMessageComposeViewController.canSendText(),
                MFMessageComposeViewController.canSendAttachments() else { result("fallback"); return }
          let composer = MFMessageComposeViewController()
          composer.messageComposeDelegate = self
          composer.body = text
          guard composer.addAttachmentData(png.data, typeIdentifier: "public.png", filename: "izi.png")
            else { result("fallback"); return }
          controller.present(composer, animated: true) { result("opened") }
        default:
          // iOS has no public API for selecting another app's share extension.
          let apps = ["whatsapp": ("WhatsApp", "whatsapp://send"),
                      "facebook": ("Facebook", "fb://feed")]
          guard let (name, scheme) = apps[call.method], let url = URL(string: scheme),
                UIApplication.shared.canOpenURL(url) else { result("fallback"); return }
          let alert = UIAlertController(title: name,
            message: "Şəkli kopyalayıb \(name) tətbiqində yapışdıra bilərsən. Mətn və linklə göndərmək üçün paylaşım menyusunu seç.",
            preferredStyle: .alert)
          alert.addAction(UIAlertAction(title: "Kopyala və aç", style: .default) { _ in
            UIPasteboard.general.setItems([["public.png": png.data]],
              options: [.localOnly: true, .expirationDate: Date().addingTimeInterval(300)])
            UIApplication.shared.open(url) { result($0 ? "opened" : "fallback") }
          })
          alert.addAction(UIAlertAction(title: "Paylaşım menyusu", style: .default) { _ in result("fallback") })
          alert.addAction(UIAlertAction(title: "Ləğv et", style: .cancel) { _ in result("cancelled") })
          controller.present(alert, animated: true)
        }
      }
  }

  func messageComposeViewController(_ controller: MFMessageComposeViewController,
                                    didFinishWith result: MessageComposeResult) {
    controller.dismiss(animated: true)
  }

  private func animateLaunchFace() {
    guard !UIAccessibility.isReduceMotionEnabled,
          let controller = window?.rootViewController as? FlutterViewController,
          let splash = UIStoryboard(name: "LaunchScreen", bundle: nil)
            .instantiateInitialViewController()?.view,
          let face = splash.subviews.compactMap({ $0 as? UIImageView }).first,
          let open = face.image?.cgImage else { return }

    guard let wink = UIImage(named: "izi_launch_wink_face")?.cgImage else { return }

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
    hop.beginTime = 0.10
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

  private func registerNotificationCategories() {
    let practice = UNNotificationAction(identifier: "start_practice", title: "Məşqə başla", options: [.foreground])
    let snooze = UNNotificationAction(identifier: "remind_later", title: "Sonra xatırlat", options: [])
    let acceptFriend = UNNotificationAction(identifier: "accept_friend_streak", title: "Qəbul et", options: [.foreground])
    let viewFriend = UNNotificationAction(identifier: "open_friend_streaks", title: "Bax", options: [.foreground])
    let openPost = UNNotificationAction(identifier: "open_post", title: "Paylaşıma bax", options: [.foreground])
    let openComments = UNNotificationAction(identifier: "open_comments", title: "Cavabla", options: [.foreground])
    let openLeaderboard = UNNotificationAction(identifier: "open_leaderboard", title: "Reytinqə bax", options: [.foreground])
    let continueStudy = UNNotificationAction(identifier: "start_practice", title: "Davam et", options: [.foreground])
    let openEnergy = UNNotificationAction(identifier: "open_energy", title: "Bax", options: [.foreground])
    let openStore = UNNotificationAction(identifier: "open_store", title: "Ətraflı", options: [.foreground])
    let openSupport = UNNotificationAction(identifier: "open_support", title: "Bax", options: [.foreground])

    let categories: Set<UNNotificationCategory> = [
      UNNotificationCategory(identifier: "izi_reminder", actions: [practice, snooze], intentIdentifiers: [], options: []),
      UNNotificationCategory(identifier: "izi_push", actions: [practice], intentIdentifiers: [], options: []),
      UNNotificationCategory(identifier: "izi_friend_streak", actions: [acceptFriend, viewFriend, practice], intentIdentifiers: [], options: []),
      UNNotificationCategory(identifier: "izi_social", actions: [openPost, openComments], intentIdentifiers: [], options: []),
      UNNotificationCategory(identifier: "izi_league", actions: [openLeaderboard], intentIdentifiers: [], options: []),
      UNNotificationCategory(identifier: "izi_study", actions: [continueStudy], intentIdentifiers: [], options: []),
      UNNotificationCategory(identifier: "izi_rewards", actions: [openEnergy], intentIdentifiers: [], options: []),
      UNNotificationCategory(identifier: "izi_offers", actions: [openStore], intentIdentifiers: [], options: []),
      UNNotificationCategory(identifier: "izi_system", actions: [openSupport], intentIdentifiers: [], options: []),
    ]
    UNUserNotificationCenter.current().setNotificationCategories(categories)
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
