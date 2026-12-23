import AVFoundation
import MediaPlayer

/// נגן הפרקים: ממשיך כשהמסך כבוי, עם כפתורים במסך הנעילה. לא מדלג לבד לפרק הבא.
@MainActor final class Player: NSObject, ObservableObject, AVAudioPlayerDelegate {
    @Published private(set) var playing: Episode?
    @Published private(set) var isPlaying = false
    @Published private(set) var time: Double = 0
    @Published private(set) var duration: Double = 0
    private var audio: AVAudioPlayer?
    private var timer: Timer?
    var onFinish: ((Episode) -> Void)?

    override init() {
        super.init()
        let c = MPRemoteCommandCenter.shared()
        c.playCommand.addTarget { [weak self] _ in Task { @MainActor in self?.resume() }; return .success }
        c.pauseCommand.addTarget { [weak self] _ in Task { @MainActor in self?.pause() }; return .success }
        c.skipBackwardCommand.preferredIntervals = [15]
        c.skipBackwardCommand.addTarget { [weak self] _ in Task { @MainActor in self?.seek((self?.time ?? 0) - 15) }; return .success }
    }

    func load(_ e: Episode, url: URL, week: String) {
        guard playing != e else { return }
        audio?.stop()
        guard let a = try? AVAudioPlayer(contentsOf: url) else { return }
        a.delegate = self
        audio = a; playing = e; duration = a.duration; time = 0; isPlaying = false
        MPNowPlayingInfoCenter.default().nowPlayingInfo = [
            MPMediaItemPropertyTitle: e.title,
            MPMediaItemPropertyArtist: "פרשת \(week) · פרק \(e.n)",
            MPMediaItemPropertyPlaybackDuration: a.duration,
        ]
    }

    func resume() {
        guard let a = audio else { return }
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
        try? AVAudioSession.sharedInstance().setActive(true)
        a.play(); isPlaying = true; sync()
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.time = self?.audio?.currentTime ?? 0 }
        }
    }

    func pause() { audio?.pause(); isPlaying = false; timer?.invalidate(); sync() }
    func toggle() { isPlaying ? pause() : resume() }
    func seek(_ t: Double) { audio?.currentTime = max(0, min(t, duration)); time = audio?.currentTime ?? 0; sync() }
    func stop() { pause(); audio = nil; playing = nil; MPNowPlayingInfoCenter.default().nowPlayingInfo = nil }

    private func sync() {
        MPNowPlayingInfoCenter.default().nowPlayingInfo?[MPNowPlayingInfoPropertyElapsedPlaybackTime] = audio?.currentTime ?? 0
        MPNowPlayingInfoCenter.default().nowPlayingInfo?[MPNowPlayingInfoPropertyPlaybackRate] = isPlaying ? 1.0 : 0.0
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            self.isPlaying = false; self.timer?.invalidate(); self.time = 0; self.sync()
            if let e = self.playing { self.onFinish?(e) }
        }
    }
}
