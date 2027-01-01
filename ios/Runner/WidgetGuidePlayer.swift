import AVKit
import Flutter

/// A user-started, silent installation guide. The Home gesture stays with iOS.
final class WidgetGuidePlayer: NSObject, AVPictureInPictureControllerDelegate {
  private var player: AVQueuePlayer?
  private var loop: AVPlayerLooper?
  private var layer: AVPlayerLayer?
  private var pip: AVPictureInPictureController?
  private var readiness: NSKeyValueObservation?
  private var pending: FlutterResult?

  func start(in view: UIView, completion: @escaping FlutterResult) {
    let key = FlutterDartProject.lookupKey(forAsset: "assets/widget_guide.mp4")
    guard AVPictureInPictureController.isPictureInPictureSupported(),
          !UIAccessibility.isReduceMotionEnabled,
          let url = Bundle.main.url(forResource: key, withExtension: nil)
    else { completion(false); return }
    stop()
    let player = AVQueuePlayer()
    player.isMuted = true
    let layer = AVPlayerLayer(player: player)
    guard let pip = AVPictureInPictureController(playerLayer: layer) else {
      completion(false)
      return
    }
    do {
      let session = AVAudioSession.sharedInstance()
      try session.setCategory(.playback, mode: .moviePlayback, options: .mixWithOthers)
      try session.setActive(true)
    } catch {
      try? AVAudioSession.sharedInstance().setCategory(.ambient)
      completion(false)
      return
    }
    self.pip = pip
    self.player = player
    self.layer = layer
    self.pending = completion
    self.loop = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: url))
    pip.delegate = self
    let height = min(view.bounds.height * 0.42, 390)
    layer.bounds = CGRect(x: 0, y: 0, width: height * 264 / 496, height: height)
    layer.position = CGPoint(x: view.bounds.midX, y: view.bounds.midY)
    view.layer.addSublayer(layer)
    readiness = pip.observe(\.isPictureInPicturePossible, options: [.initial, .new]) {
      [weak self] controller, _ in
      DispatchQueue.main.async {
        guard let self, self.pip === controller, self.readiness != nil,
              controller.isPictureInPicturePossible else { return }
        self.readiness = nil
        controller.startPictureInPicture()
      }
    }
    player.play()
    DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [weak self, weak pip] in
      guard let self, self.pip === pip, self.pending != nil else { return }
      self.stop()
    }
  }

  func pictureInPictureControllerDidStartPictureInPicture(_ controller: AVPictureInPictureController) {
    guard pip === controller else { return }
    pending?(true)
    pending = nil
  }

  func pictureInPictureController(_ controller: AVPictureInPictureController,
                                  failedToStartPictureInPictureWithError error: Error) {
    if pip === controller { stop() }
  }

  func pictureInPictureControllerDidStopPictureInPicture(_ controller: AVPictureInPictureController) {
    if pip === controller { stop() }
  }

  func stop() {
    guard let controller = pip else { return }
    readiness = nil
    pip = nil
    controller.delegate = nil
    if controller.isPictureInPictureActive { controller.stopPictureInPicture() }
    loop?.disableLooping()
    player?.pause()
    layer?.removeFromSuperlayer()
    loop = nil
    player = nil
    layer = nil
    try? AVAudioSession.sharedInstance().setCategory(.ambient)
    pending?(false)
    pending = nil
  }
}
