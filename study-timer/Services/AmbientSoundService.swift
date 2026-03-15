//
//  AmbientSoundService.swift
//  study-timer
//
//  Focus Study Timer – Ambient background sounds during sessions.
//

import AVFoundation
import Combine

/// Available ambient sounds.
enum AmbientSound: String, CaseIterable, Identifiable, Codable {
    case none
    case rain
    case ocean
    case forest
    case fireplace
    case whiteNoise
    case cafe
    case lofi

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .none:       return "None"
        case .rain:       return "Rain"
        case .ocean:      return "Ocean Waves"
        case .forest:     return "Forest"
        case .fireplace:  return "Fireplace"
        case .whiteNoise: return "White Noise"
        case .cafe:       return "Café"
        case .lofi:       return "Lo-fi"
        }
    }

    var icon: String {
        switch self {
        case .none:       return "speaker.slash"
        case .rain:       return "cloud.rain.fill"
        case .ocean:      return "water.waves"
        case .forest:     return "leaf.fill"
        case .fireplace:  return "flame.fill"
        case .whiteNoise: return "waveform"
        case .cafe:       return "cup.and.saucer.fill"
        case .lofi:       return "headphones"
        }
    }

    /// Bundled .m4a filename (no extension). nil = synthesizer fallback.
    var fileName: String? {
        switch self {
        case .none:       return nil
        case .rain:       return "rain"
        case .ocean:      return "waves"
        case .forest:     return "birds"
        case .fireplace:  return "fireplace"
        case .whiteNoise: return "whitenoise"
        case .cafe:       return "library"
        case .lofi:       return nil
        }
    }

    /// Synthesizer fallback params (used only when no bundled file is available).
    var generatorParams: AmbientGenerator.Params {
        switch self {
        case .none:       return .init(type: .silence)
        case .rain:       return .init(type: .noise, filterFreq: 3000, amplitude: 0.45)
        case .ocean:      return .init(type: .noise, filterFreq: 600, amplitude: 0.50, modRate: 0.08)
        case .forest:     return .init(type: .noise, filterFreq: 5000, amplitude: 0.30, modRate: 0.3)
        case .fireplace:  return .init(type: .noise, filterFreq: 2000, amplitude: 0.40, modRate: 3.0)
        case .whiteNoise: return .init(type: .noise, filterFreq: 20000, amplitude: 0.35)
        case .cafe:       return .init(type: .noise, filterFreq: 2500, amplitude: 0.35, modRate: 0.6)
        case .lofi:       return .init(type: .tone, filterFreq: 440, amplitude: 0.15, modRate: 0.25)
        }
    }
}

/// Simple real-time audio generator using AVAudioEngine.
final class AmbientGenerator {
    struct Params {
        enum GenerationType { case silence, noise, tone }
        let type: GenerationType
        var filterFreq: Float = 1000
        var amplitude: Float = 0.2
        var modRate: Float = 0       // slow amplitude modulation (Hz)
    }

    private var engine: AVAudioEngine?
    private var playerNode: AVAudioPlayerNode?
    private var isPlaying = false

    func start(params: Params, volume: Float) {
        stop()
        guard params.type != .silence else { return }

        // Configure audio session so sound persists across tab switches & background
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: .mixWithOthers)
            try session.setActive(true)
        } catch {
            print("AmbientGenerator audio session error: \(error)")
        }

        let engine = AVAudioEngine()
        let player = AVAudioPlayerNode()
        engine.attach(player)

        let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!
        engine.connect(player, to: engine.mainMixerNode, format: format)
        engine.mainMixerNode.outputVolume = volume

        self.engine = engine
        self.playerNode = player

        do {
            try engine.start()
            player.play()
            scheduleBuffer(params: params, format: format)
            isPlaying = true
        } catch {
            print("AmbientGenerator start error: \(error)")
        }
    }

    func setVolume(_ volume: Float) {
        engine?.mainMixerNode.outputVolume = volume
    }

    func stop() {
        playerNode?.stop()
        engine?.stop()
        engine = nil
        playerNode = nil
        isPlaying = false
    }

    private func scheduleBuffer(params: Params, format: AVAudioFormat) {
        guard let player = playerNode else { return }

        let sampleRate = Float(format.sampleRate)

        // Noise: 30-second buffer so the randomised pattern repeats too infrequently
        // to be perceived. Tone: 8 seconds is an exact whole number of cycles for
        // 440 Hz and its harmonics (1.25×, 1.5×) AND modRate 0.25 Hz, giving a
        // perfectly phase-coherent loop with no click.
        let bufferDuration: Float = params.type == .tone ? 8.0 : 30.0
        let frameCount = AVAudioFrameCount(sampleRate * bufferDuration)

        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return }
        buffer.frameLength = frameCount

        guard let channelData = buffer.floatChannelData?[0] else { return }

        let dt = 1.0 / sampleRate
        let rc = 1.0 / (2.0 * Float.pi * params.filterFreq)
        let alpha = dt / (rc + dt)
        var filterState: Float = 0

        for i in 0..<Int(frameCount) {
            let t = Float(i) / sampleRate
            var sample: Float

            switch params.type {
            case .silence:
                sample = 0
            case .noise:
                let whiteNoise = Float.random(in: -1...1)
                filterState = filterState + alpha * (whiteNoise - filterState)
                let gain = 1.0 / max(sqrt(alpha), 0.1)
                sample = filterState * gain * params.amplitude
            case .tone:
                // Pleasant chord: fundamental + major third + fifth
                let f = params.filterFreq
                sample = (sin(2 * .pi * f * t)
                        + 0.6 * sin(2 * .pi * f * 1.25 * t)
                        + 0.4 * sin(2 * .pi * f * 1.5 * t)) / 2.0
                sample *= params.amplitude
            }

            if params.modRate > 0 {
                let mod = 0.65 + 0.35 * sin(2.0 * .pi * params.modRate * t)
                sample *= mod
            }

            sample = tanh(sample)
            channelData[i] = sample
        }

        // Seamless loop crossfade: blend the tail of the buffer toward the head so
        // that when the loop restarts the transition is imperceptible.
        // (Previous approach faded both endpoints to zero, creating an audible dip.)
        let crossfadeSamples = min(Int(sampleRate * 0.08), Int(frameCount) / 4) // 80ms
        for i in 0..<crossfadeSamples {
            let fade = Float(i) / Float(crossfadeSamples) // 0 → 1
            let tailIdx = Int(frameCount) - crossfadeSamples + i
            // Gradually replace the tail with the head so the transition is silent
            channelData[tailIdx] = channelData[tailIdx] * (1.0 - fade) + channelData[i] * fade
        }

        player.scheduleBuffer(buffer, at: nil, options: .loops)
    }
}

/// Manages ambient sound playback.
/// Uses AVAudioPlayer with bundled .m4a files for gapless looping.
/// Falls back to the synthesizer for any sound without a bundled file (Lo-fi).
@MainActor
final class AmbientSoundService: ObservableObject {
    static let shared = AmbientSoundService()

    @Published var currentSound: AmbientSound {
        didSet { UserDefaults.standard.set(currentSound.rawValue, forKey: "ambientSound") }
    }
    @Published var volume: Float {
        didSet {
            UserDefaults.standard.set(volume, forKey: "ambientVolume")
            filePlayer?.volume = volume
            generator.setVolume(volume)
        }
    }
    @Published var isPlaying: Bool = false

    private var filePlayer: AVAudioPlayer?
    private let generator = AmbientGenerator()  // fallback for Lo-fi / missing files

    private init() {
        let savedSound = UserDefaults.standard.string(forKey: "ambientSound") ?? AmbientSound.none.rawValue
        self.currentSound = AmbientSound(rawValue: savedSound) ?? .none
        self.volume = UserDefaults.standard.object(forKey: "ambientVolume") as? Float ?? 0.5
    }

    func play() {
        guard currentSound != .none else { return }
        stopAll()
        configureAudioSession()

        if let fileName = currentSound.fileName,
           let url = Bundle.main.url(forResource: fileName, withExtension: "m4a") {
            do {
                let player = try AVAudioPlayer(contentsOf: url)
                player.numberOfLoops = -1   // infinite gapless loop
                player.volume = volume
                player.prepareToPlay()
                player.play()
                filePlayer = player
            } catch {
                print("AVAudioPlayer error for \(fileName): \(error) — falling back to synthesizer")
                generator.start(params: currentSound.generatorParams, volume: volume)
            }
        } else {
            // No bundled file — use synthesizer (Lo-fi)
            generator.start(params: currentSound.generatorParams, volume: volume)
        }
        isPlaying = true
    }

    func stop() {
        stopAll()
        isPlaying = false
    }

    func selectSound(_ sound: AmbientSound) {
        currentSound = sound
        if sound == .none {
            stop()
        } else if isPlaying {
            play()
        }
    }

    private func stopAll() {
        filePlayer?.stop()
        filePlayer = nil
        generator.stop()
    }

    private func configureAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: .mixWithOthers)
            try session.setActive(true)
        } catch {
            print("AmbientSoundService audio session error: \(error)")
        }
    }
}
