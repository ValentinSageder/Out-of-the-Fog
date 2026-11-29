import AVFoundation
import AppKit
import Foundation

guard CommandLine.arguments.count >= 4 else {
    fputs("Usage: extract_storyboard_frames <input-video> <output-dir> <time> [time ...]\n", stderr)
    exit(2)
}

let inputURL = URL(fileURLWithPath: CommandLine.arguments[1])
let outputURL = URL(fileURLWithPath: CommandLine.arguments[2], isDirectory: true)
let times = CommandLine.arguments.dropFirst(3).compactMap(Double.init)

try FileManager.default.createDirectory(at: outputURL, withIntermediateDirectories: true)

let asset = AVURLAsset(url: inputURL)
let generator = AVAssetImageGenerator(asset: asset)
generator.appliesPreferredTrackTransform = true
generator.requestedTimeToleranceBefore = .zero
generator.requestedTimeToleranceAfter = .zero

for (index, seconds) in times.enumerated() {
    let time = CMTime(seconds: seconds, preferredTimescale: 600)
    let image = try generator.copyCGImage(at: time, actualTime: nil)
    let bitmap = NSBitmapImageRep(cgImage: image)
    guard let data = bitmap.representation(using: .png, properties: [:]) else {
        throw NSError(domain: "StoryboardExtractor", code: 1)
    }
    let filename = String(format: "source_%02d_%04.1fs.png", index + 1, seconds)
    try data.write(to: outputURL.appendingPathComponent(filename))
    print(filename)
}
