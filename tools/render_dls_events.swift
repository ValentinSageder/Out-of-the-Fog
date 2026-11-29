// Render a JSON note timeline with macOS's built-in General MIDI DLS samples.
import AVFoundation
import Foundation

struct Instrument: Decodable {
    let name: String
    let program: Int
    let pan: Float
    let gain: Float
    let percussion: Bool
}

struct Event: Decodable {
    let time: Double
    let instrument: String
    let note: Int
    let velocity: Int
    let on: Bool
}

struct Score: Decodable {
    let seconds: Double
    let instruments: [Instrument]
    let events: [Event]
}

guard CommandLine.arguments.count == 3 else {
    fatalError("Usage: swift render_dls_events.swift score.json output.wav")
}

let scoreURL = URL(fileURLWithPath: CommandLine.arguments[1])
let outputURL = URL(fileURLWithPath: CommandLine.arguments[2])
let score = try JSONDecoder().decode(Score.self, from: Data(contentsOf: scoreURL))
let bankURL = URL(fileURLWithPath:
    "/System/Library/Components/CoreAudio.component/Contents/Resources/gs_instruments.dls")
let engine = AVAudioEngine()
let renderingFormat = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 2)!
var samplers: [String: AVAudioUnitSampler] = [:]

for instrument in score.instruments {
    let sampler = AVAudioUnitSampler()
    engine.attach(sampler)
    engine.connect(sampler, to: engine.mainMixerNode, format: renderingFormat)
    try sampler.loadSoundBankInstrument(
        at: bankURL,
        program: UInt8(instrument.program),
        bankMSB: instrument.percussion ? 0x78 : 0x79,
        bankLSB: 0
    )
    sampler.pan = instrument.pan
    sampler.volume = instrument.gain
    samplers[instrument.name] = sampler
}

try engine.enableManualRenderingMode(
    .offline, format: renderingFormat, maximumFrameCount: 4096)
var output: AVAudioFile? = try AVAudioFile(forWriting: outputURL, settings: renderingFormat.settings)
let buffer = AVAudioPCMBuffer(pcmFormat: engine.manualRenderingFormat,
                              frameCapacity: 4096)!
try engine.start()

let events = score.events.sorted { lhs, rhs in
    if lhs.time != rhs.time { return lhs.time < rhs.time }
    return !lhs.on && rhs.on
}
let sampleRate = 44_100.0
let totalFrames = AVAudioFramePosition((score.seconds * sampleRate).rounded())
var renderedFrames: AVAudioFramePosition = 0
var eventIndex = 0

while renderedFrames < totalFrames {
    while eventIndex < events.count,
          AVAudioFramePosition((events[eventIndex].time * sampleRate).rounded()) <= renderedFrames {
        let event = events[eventIndex]
        guard let sampler = samplers[event.instrument] else {
            fatalError("Missing sampler \(event.instrument)")
        }
        if event.on {
            sampler.startNote(UInt8(event.note), withVelocity: UInt8(event.velocity), onChannel: 0)
        } else {
            sampler.stopNote(UInt8(event.note), onChannel: 0)
        }
        eventIndex += 1
    }

    let nextEventFrame = eventIndex < events.count
        ? AVAudioFramePosition((events[eventIndex].time * sampleRate).rounded())
        : totalFrames
    let framesUntilEvent = max(1, nextEventFrame - renderedFrames)
    let framesToRender = AVAudioFrameCount(min(4096, totalFrames - renderedFrames, framesUntilEvent))
    let status = try engine.renderOffline(framesToRender, to: buffer)
    switch status {
    case .success:
        try output!.write(from: buffer)
        renderedFrames += AVAudioFramePosition(buffer.frameLength)
    case .cannotDoInCurrentContext:
        continue
    case .insufficientDataFromInputNode:
        fatalError("Insufficient audio input data")
    case .error:
        fatalError("Audio render error")
    @unknown default:
        fatalError("Unknown audio render status")
    }
}

engine.stop()
output = nil  // Flush and finalize the WAV header before the next process opens it.
print("Rendered \(score.seconds)s of sampled instruments to \(outputURL.path)")
