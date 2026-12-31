import AVFoundation
import Foundation

/// Short synthesized cues. No audio files are required.
@MainActor
final class ProceduralAudio {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private var started = false
    var isEnabled = true

    func prepare() {
        guard !started else { return }
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)

        let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)
        engine.mainMixerNode.outputVolume = 0.9
        do {
            try engine.start()
            player.play()
            started = true
        } catch {
            started = false
        }
    }

    func tap() { play(notes: [740], duration: 0.045, volume: 0.18) }
    func blocked() { play(notes: [180], duration: 0.07, volume: 0.16) }
    func match() { play(notes: [523, 659, 784], duration: 0.09, volume: 0.28) }
    func win() { play(notes: [523, 659, 784, 1046], duration: 0.14, volume: 0.32) }
    func shuffle() { play(notes: [392, 494, 587], duration: 0.08, volume: 0.24) }

    private func play(notes: [Double], duration: Double, volume: Float) {
        guard isEnabled else { return }
        prepare()
        guard started else { return }
        guard let buffer = Self.makeBuffer(notes: notes, duration: duration, volume: volume) else { return }
        player.scheduleBuffer(buffer, completionHandler: nil)
    }

    private static func makeBuffer(notes: [Double], duration: Double, volume: Float) -> AVAudioPCMBuffer? {
        let sampleRate = 44_100.0
        let framesPerNote = Int(sampleRate * duration)
        let frameCount = AVAudioFrameCount(framesPerNote * notes.count)
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let channel = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frameCount

        for (noteIndex, frequency) in notes.enumerated() {
            for frame in 0..<framesPerNote {
                let t = Double(frame) / sampleRate
                let envelope = min(1, t / 0.008) * exp(-t * 7.5)
                let sample = sin(2 * Double.pi * frequency * t) * envelope
                channel[noteIndex * framesPerNote + frame] = Float(sample) * volume
            }
        }
        return buffer
    }
}
