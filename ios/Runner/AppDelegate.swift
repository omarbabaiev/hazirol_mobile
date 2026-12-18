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
    installSounds()
    UNUserNotificationCenter.current().delegate = self
    application.registerForRemoteNotifications()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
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
      if call.method == "stop" {
        self.sounds[asset]?.stop()
      } else if call.method == "play" {
        do {
          if self.sounds[asset] == nil {
            let key = FlutterDartProject.lookupKey(forAsset: asset)
            guard let url = Bundle.main.url(forResource: key, withExtension: nil) else {
              result(FlutterError(code: "asset", message: asset, details: nil))
              return
            }
            let session = AVAudioSession.sharedInstance()
            if session.category != .ambient { try session.setCategory(.ambient) }
            self.sounds[asset] = try AVAudioPlayer(contentsOf: url)
          }
          let player = self.sounds[asset]
          player?.currentTime = 0
          player?.play()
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
}
