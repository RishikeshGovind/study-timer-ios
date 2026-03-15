//
//  BackgroundAudioService.swift
//  study-timer
//
//  Focus Study Timer – Keeps a silent audio session active so the
//  timer continues running in the background.
//

import AVFoundation

/// Manages a background audio session to prevent the app from being suspended.
final class BackgroundAudioService {
    static let shared = BackgroundAudioService()
    private var audioPlayer: AVAudioPlayer?
    private var isActive = false

    private init() {}

    /// Activate the audio session and start playing silence.
    func start() {
        guard !isActive else { return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: .mixWithOthers)
            try session.setActive(true)

            // Generate a tiny silent WAV in memory
            audioPlayer = try Self.makeSilentPlayer()
            audioPlayer?.numberOfLoops = -1 // loop forever
            audioPlayer?.volume = 0
            audioPlayer?.play()
            isActive = true
        } catch {
            print("BackgroundAudioService start error: \(error)")
        }
    }

    /// Stop the silent audio player. Does not deactivate the audio session
    /// because ambient sounds may still be playing.
    func stop() {
        guard isActive else { return }
        audioPlayer?.stop()
        audioPlayer = nil
        isActive = false
    }

    // MARK: - Generate silent audio data

    private static func makeSilentPlayer() throws -> AVAudioPlayer {
        // 1-second silent WAV: 44-byte header + 44100 zero samples (16-bit mono)
        let sampleRate: UInt32 = 44100
        let numSamples: UInt32 = sampleRate // 1 second
        let bitsPerSample: UInt16 = 16
        let numChannels: UInt16 = 1
        let dataSize = numSamples * UInt32(bitsPerSample / 8) * UInt32(numChannels)
        let fileSize = 36 + dataSize

        var data = Data()
        // RIFF header
        data.append(contentsOf: "RIFF".utf8)
        data.append(contentsOf: withUnsafeBytes(of: fileSize.littleEndian) { Array($0) })
        data.append(contentsOf: "WAVE".utf8)
        // fmt sub-chunk
        data.append(contentsOf: "fmt ".utf8)
        data.append(contentsOf: withUnsafeBytes(of: UInt32(16).littleEndian) { Array($0) }) // chunk size
        data.append(contentsOf: withUnsafeBytes(of: UInt16(1).littleEndian) { Array($0) })  // PCM
        data.append(contentsOf: withUnsafeBytes(of: numChannels.littleEndian) { Array($0) })
        data.append(contentsOf: withUnsafeBytes(of: sampleRate.littleEndian) { Array($0) })
        let byteRate = sampleRate * UInt32(numChannels) * UInt32(bitsPerSample / 8)
        data.append(contentsOf: withUnsafeBytes(of: byteRate.littleEndian) { Array($0) })
        let blockAlign = numChannels * (bitsPerSample / 8)
        data.append(contentsOf: withUnsafeBytes(of: blockAlign.littleEndian) { Array($0) })
        data.append(contentsOf: withUnsafeBytes(of: bitsPerSample.littleEndian) { Array($0) })
        // data sub-chunk
        data.append(contentsOf: "data".utf8)
        data.append(contentsOf: withUnsafeBytes(of: dataSize.littleEndian) { Array($0) })
        data.append(Data(count: Int(dataSize))) // silence

        return try AVAudioPlayer(data: data)
    }
}
