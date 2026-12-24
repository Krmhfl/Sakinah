import AVFoundation
import MediaPlayer
import SwiftUI

enum Atmosphere: String, CaseIterable, Identifiable {
    case rain, thunder, waves, fire, wind, birds
    var id: Self { self }
    var symbol: String {
        switch self {
        case .rain: return "cloud.rain"
        case .thunder: return "cloud.bolt"
        case .waves: return "water.waves"
        case .fire: return "flame"
        case .wind: return "wind"
        case .birds: return "bird"
        }
    }
}

final class AudioSession: NSObject, ObservableObject, AVAudioPlayerDelegate {
    @Published var selection: Int { didSet { UserDefaults.standard.set(selection, forKey: "selection") } }
    @Published var playing = false
    @Published var elapsed = 0.0
    @Published var duration = 0.0
    @Published var volume = UserDefaults.standard.object(forKey: "voiceVolume") as? Double ?? 0.85 {
        didSet { voice?.volume = Float(volume); UserDefaults.standard.set(volume, forKey: "voiceVolume") }
    }
    @Published var levels = UserDefaults.standard.dictionary(forKey: "levels") as? [String: Double] ?? ["rain": 0.25]
    @Published var error: String?
    private let library: LibraryModel
    private var voice: AVAudioPlayer?
    private var beds: [Atmosphere: AVAudioPlayer] = [:]
    private var queue: [Int] = []
    private var timer: Timer?
    private var resumeAfterInterruption = false
    private var ambientOnly = false
    private let system = AVAudioSession.sharedInstance()

    init(library: LibraryModel) {
        self.library = library
        selection = max(1, UserDefaults.standard.integer(forKey: "selection"))
        super.init()
        let commands = MPRemoteCommandCenter.shared()
        commands.playCommand.addTarget { [weak self] _ in self?.resume(); return .success }
        commands.pauseCommand.addTarget { [weak self] _ in self?.pause(); return .success }
        commands.togglePlayPauseCommand.addTarget { [weak self] _ in self?.toggle(); return .success }
        commands.nextTrackCommand.addTarget { [weak self] _ in self?.advance(1); return .success }
        commands.previousTrackCommand.addTarget { [weak self] _ in self?.advance(-1); return .success }
        commands.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let e = event as? MPChangePlaybackPositionCommandEvent else { return .commandFailed }
            self?.seek(e.positionTime)
            return .success
        }
        NotificationCenter.default.addObserver(self, selector: #selector(interruption), name: AVAudioSession.interruptionNotification, object: system)
        NotificationCenter.default.addObserver(self, selector: #selector(routeChanged), name: AVAudioSession.routeChangeNotification, object: system)
    }

    func open(_ id: Int, queue: [Int]) {
        pause()
        voice = nil
        selection = id
        self.queue = queue
        ambientOnly = false
        duration = 0
        elapsed = 0
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
        guard let file = library.files[id] else { return }
        do {
            let player = try AVAudioPlayer(contentsOf: file)
            player.delegate = self
            player.volume = Float(volume)
            voice = player
            duration = player.duration
            if UserDefaults.standard.integer(forKey: "positionTrack") == id {
                seek(min(UserDefaults.standard.double(forKey: "position"), duration))
            }
            resume()
        } catch { self.error = error.localizedDescription }
    }

    func startAmbience() {
        pause()
        voice = nil
        elapsed = 0
        duration = 0
        ambientOnly = true
        if !levels.values.contains(where: { $0 > 0 }) { setLevel(.rain, 0.25) }
        resume()
    }

    func toggle() {
        if playing { pause() }
        else if voice != nil || ambientOnly { resume() }
        else { open(selection, queue: library.surahs.map(\.id)) }
    }

    func resume() {
        guard !playing, voice != nil || ambientOnly else { return }
        do {
            try system.setCategory(.playback, mode: .default)
            try system.setActive(true)
            if let voice, !voice.play() { throw NSError(domain: "Sakinah", code: 1, userInfo: [NSLocalizedDescriptionKey: "This audio file could not play."]) }
            playing = true
            for sound in Atmosphere.allCases { try update(sound) }
            timer?.invalidate()
            timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
                guard let self, let voice = self.voice else { return }
                self.elapsed = voice.currentTime
                self.remember()
            }
            publish()
        } catch { pause(); self.error = error.localizedDescription }
    }

    func pause() {
        voice?.pause()
        for bed in beds.values { bed.pause() }
        timer?.invalidate()
        timer = nil
        playing = false
        remember()
        publish()
        try? system.setActive(false, options: .notifyOthersOnDeactivation)
    }

    func seek(_ time: Double) {
        voice?.currentTime = time
        elapsed = time
        remember()
        publish()
    }

    private func remember() {
        guard let voice else { return }
        UserDefaults.standard.set(selection, forKey: "positionTrack")
        UserDefaults.standard.set(voice.currentTime, forKey: "position")
    }

    func setLevel(_ sound: Atmosphere, _ level: Double) {
        levels[sound.rawValue] = level
        UserDefaults.standard.set(levels, forKey: "levels")
        do { try update(sound) } catch { self.error = error.localizedDescription }
    }

    private func update(_ sound: Atmosphere) throws {
        let level = levels[sound.rawValue] ?? 0
        guard level > 0, playing else { beds[sound]?.pause(); return }
        if beds[sound] == nil, let url = Bundle.main.url(forResource: sound.rawValue, withExtension: "m4a") {
            beds[sound] = try AVAudioPlayer(contentsOf: url)
            beds[sound]?.numberOfLoops = -1
        }
        beds[sound]?.volume = Float(level)
        if beds[sound]?.isPlaying == false { beds[sound]?.play() }
    }

    func advance(_ direction: Int) {
        let available = queue.filter { library.files[$0] != nil }
        guard let index = available.firstIndex(of: selection), available.indices.contains(index + direction) else {
            if direction > 0 { pause(); seek(0) }
            else { seek(0) }
            return
        }
        open(available[index + direction], queue: queue)
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        guard player === voice else { return }
        if flag { advance(1) } else { pause(); error = "Playback stopped before the end of the file." }
    }

    private func publish() {
        let center = MPNowPlayingInfoCenter.default()
        guard voice != nil || ambientOnly else { center.nowPlayingInfo = nil; return }
        let title = ambientOnly ? "Ambience" : library.surahs.first(where: { $0.id == selection })?.name ?? "Sakinah"
        var info: [String: Any] = [MPMediaItemPropertyTitle: title,
                                    MPMediaItemPropertyArtist: ambientOnly ? "Sakinah" : library.reciter,
                                    MPNowPlayingInfoPropertyPlaybackRate: playing ? 1.0 : 0.0]
        if let voice {
            info[MPMediaItemPropertyPlaybackDuration] = voice.duration
            info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = voice.currentTime
        }
        center.nowPlayingInfo = info
        let remote = MPRemoteCommandCenter.shared()
        remote.changePlaybackPositionCommand.isEnabled = voice != nil
        remote.nextTrackCommand.isEnabled = !ambientOnly && queue.drop(while: { $0 != selection }).dropFirst().contains { library.files[$0] != nil }
        remote.previousTrackCommand.isEnabled = voice != nil
    }

    @objc private func interruption(_ note: Notification) {
        guard let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: raw) else { return }
        if type == .began { resumeAfterInterruption = playing; pause() }
        else if resumeAfterInterruption {
            resumeAfterInterruption = false
            let options = AVAudioSession.InterruptionOptions(rawValue: note.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0)
            if options.contains(.shouldResume) { resume() }
        }
    }

    @objc private func routeChanged(_ note: Notification) {
        if (note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt) == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue { pause() }
    }
}
