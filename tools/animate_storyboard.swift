import AppKit
import AVFoundation
import CoreVideo
import Foundation

guard CommandLine.arguments.count == 9 else {
    fatalError("Usage: animate_storyboard.swift images_dir eye_atlas audio_source output.mp4 width height fps duration")
}

let imagesDirectory = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
let eyeAtlasURL = URL(fileURLWithPath: CommandLine.arguments[2])
let audioURL = URL(fileURLWithPath: CommandLine.arguments[3])
let outputURL = URL(fileURLWithPath: CommandLine.arguments[4])
let width = Int(CommandLine.arguments[5])!
let height = Int(CommandLine.arguments[6])!
let fps = Int32(CommandLine.arguments[7])!
let duration = Double(CommandLine.arguments[8])!

let imageURLs = try FileManager.default.contentsOfDirectory(
    at: imagesDirectory,
    includingPropertiesForKeys: nil
).filter { $0.pathExtension.lowercased() == "png" }.sorted { $0.lastPathComponent < $1.lastPathComponent }
guard !imageURLs.isEmpty else { fatalError("No PNG images found") }

let images: [CGImage] = imageURLs.map { url in
    guard let image = NSImage(contentsOf: url),
          let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
        fatalError("Cannot read \(url.path)")
    }
    return cgImage
}
guard let eyeImage = NSImage(contentsOf: eyeAtlasURL),
      let eyeAtlas = eyeImage.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
    fatalError("Cannot read fog-eye atlas")
}

let focalPoints: [(CGFloat, CGFloat)] = [
    (0.44, 0.48), (0.57, 0.49), (0.43, 0.43), (0.53, 0.50), (0.40, 0.48),
]
let moveDirections: [(CGFloat, CGFloat)] = [
    (0.020, -0.012), (-0.025, 0.010), (0.012, 0.022), (-0.018, -0.010), (0.022, -0.016),
]
let shotSequence = [0, 0, 1, 1, 2, 2, 1, 3, 3, 2, 4, 3, 4, 0, 4]
let variantOffsets: [(CGFloat, CGFloat)] = [
    (0.00, 0.00), (-0.13, 0.03), (0.10, -0.03), (-0.09, 0.06), (0.08, 0.03),
    (-0.07, -0.05), (0.13, 0.02), (-0.11, -0.04), (0.07, 0.06), (0.00, -0.08),
    (-0.10, 0.04), (0.12, -0.02), (0.06, 0.07), (-0.06, -0.06), (0.00, 0.00),
]

func smoothstep(_ value: Double) -> CGFloat {
    let x = max(0.0, min(1.0, value))
    return CGFloat(x * x * (3.0 - 2.0 * x))
}

func draw(_ image: CGImage, in context: CGContext, shot: Int, variation: Int, progress: CGFloat, alpha: CGFloat) {
    let sourceWidth = CGFloat(image.width)
    let sourceHeight = CGFloat(image.height)
    let baseScale = max(CGFloat(width) / sourceWidth, CGFloat(height) / sourceHeight)
    let zoomDirection: CGFloat = variation.isMultiple(of: 3) ? progress : (1.0 - progress)
    let zoom = 1.045 + zoomDirection * 0.085
    let drawWidth = sourceWidth * baseScale * zoom
    let drawHeight = sourceHeight * baseScale * zoom
    let baseFocal = focalPoints[shot % focalPoints.count]
    let offset = variantOffsets[variation % variantOffsets.count]
    let focal = (
        max(0.18, min(0.82, baseFocal.0 + offset.0)),
        max(0.22, min(0.78, baseFocal.1 + offset.1))
    )
    let move = moveDirections[variation % moveDirections.count]
    let extraX = drawWidth - CGFloat(width)
    let extraY = drawHeight - CGFloat(height)
    let focusX = (focal.0 - 0.5) * extraX * 1.6
    let focusY = (focal.1 - 0.5) * extraY * 1.6
    let moveX = move.0 * (progress - 0.5) * extraX
    let moveY = move.1 * (progress - 0.5) * extraY
    let targetX = -extraX * 0.5 - focusX + moveX
    let targetY = -extraY * 0.5 + focusY + moveY
    context.saveGState()
    context.setAlpha(alpha)
    context.interpolationQuality = .high
    context.draw(image, in: CGRect(x: targetX, y: targetY, width: drawWidth, height: drawHeight))
    context.restoreGState()
}

let eyePositions: [(CGFloat, CGFloat, CGFloat, Double)] = [
    (0.09, 0.22, 1.0, 0.0), (0.20, 0.70, 1.5, 0.7), (0.34, 0.15, 0.8, 1.1),
    (0.48, 0.78, 1.2, 1.8), (0.61, 0.28, 0.9, 2.4), (0.73, 0.62, 1.7, 3.1),
    (0.88, 0.18, 1.1, 3.7), (0.93, 0.81, 0.8, 4.2), (0.55, 0.09, 0.7, 4.8),
    (0.14, 0.48, 0.9, 5.3), (0.80, 0.43, 1.0, 5.9), (0.41, 0.56, 0.75, 6.4),
]

func eyeFrame(at phase: Double) -> CGImage? {
    let sequence = [5, 4, 3, 2, 1, 0, 0, 1, 2, 3, 4, 5]
    let index = sequence[Int(phase * 8.0) % sequence.count]
    return eyeAtlas.cropping(to: CGRect(x: index * 32, y: 0, width: 32, height: 32))
}

func drawFogEyes(in context: CGContext, seconds: Double, shot: Int, transitionIndex: Int, localTime: Double) {
    for (index, item) in eyePositions.enumerated() {
        let pulse = 0.5 + 0.5 * sin(seconds * 0.72 + item.3 + Double(shot) * 0.55)
        guard pulse > 0.22, let eye = eyeFrame(at: seconds + item.3) else { continue }
        let fogBoost: CGFloat = (shot == 0 || shot == images.count - 1) ? 1.35 : 0.85
        let size = min(CGFloat(width), CGFloat(height)) * 0.033 * item.2 * fogBoost
        let drift = CGFloat(sin(seconds * 0.19 + Double(index))) * min(CGFloat(width), CGFloat(height)) * 0.012
        let rect = CGRect(
            x: item.0 * CGFloat(width) - size * 0.5 + drift,
            y: item.1 * CGFloat(height) - size * 0.5,
            width: size,
            height: size
        )
        context.saveGState()
        context.setAlpha(CGFloat(0.10 + pulse * 0.24) * fogBoost)
        context.interpolationQuality = .none
        context.draw(eye, in: rect)
        context.restoreGState()
    }

    if transitionIndex > 0 && localTime < dissolveDuration {
        let transition = smoothstep(localTime / dissolveDuration)
        let apparition = sin(transition * .pi)
        if let eye = eyeFrame(at: 5.0 - Double(transition) * 0.7) {
            let size = min(CGFloat(width), CGFloat(height)) * (0.11 + apparition * 0.13)
            let rect = CGRect(
                x: CGFloat(width) * 0.5 - size * 0.5,
                y: CGFloat(height) * 0.5 - size * 0.5,
                width: size,
                height: size
            )
            context.saveGState()
            context.setAlpha(apparition * 0.72)
            context.interpolationQuality = .none
            context.draw(eye, in: rect)
            context.restoreGState()
        }
    }
}

func makePixelBuffer() -> CVPixelBuffer {
    var buffer: CVPixelBuffer?
    let attributes = [
        kCVPixelBufferCGImageCompatibilityKey: true,
        kCVPixelBufferCGBitmapContextCompatibilityKey: true,
    ] as CFDictionary
    guard CVPixelBufferCreate(
        kCFAllocatorDefault, width, height, kCVPixelFormatType_32ARGB, attributes, &buffer
    ) == kCVReturnSuccess, let pixelBuffer = buffer else {
        fatalError("Cannot allocate pixel buffer")
    }
    return pixelBuffer
}

try? FileManager.default.removeItem(at: outputURL)
let silentURL = outputURL.deletingPathExtension().appendingPathExtension("silent.mp4")
try? FileManager.default.removeItem(at: silentURL)

let writer = try AVAssetWriter(outputURL: silentURL, fileType: .mp4)
let settings: [String: Any] = [
    AVVideoCodecKey: AVVideoCodecType.h264,
    AVVideoWidthKey: width,
    AVVideoHeightKey: height,
    AVVideoCompressionPropertiesKey: [
        AVVideoAverageBitRateKey: width > height ? 8_000_000 : 7_000_000,
        AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
        AVVideoMaxKeyFrameIntervalKey: Int(fps) * 2,
    ],
]
let input = AVAssetWriterInput(mediaType: .video, outputSettings: settings)
let adaptor = AVAssetWriterInputPixelBufferAdaptor(
    assetWriterInput: input,
    sourcePixelBufferAttributes: [
        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32ARGB,
        kCVPixelBufferWidthKey as String: width,
        kCVPixelBufferHeightKey as String: height,
    ]
)
guard writer.canAdd(input) else { fatalError("Cannot add video input") }
writer.add(input)
guard writer.startWriting() else { fatalError(writer.error?.localizedDescription ?? "Writer failed") }
writer.startSession(atSourceTime: .zero)

let frameCount = Int(duration * Double(fps))
let shotDuration = duration / Double(shotSequence.count)
let dissolveDuration = 0.32

for frame in 0..<frameCount {
    while !input.isReadyForMoreMediaData { Thread.sleep(forTimeInterval: 0.002) }
    let seconds = Double(frame) / Double(fps)
    let shotPosition = seconds / shotDuration
    let sequenceIndex = min(Int(shotPosition), shotSequence.count - 1)
    let shot = shotSequence[sequenceIndex]
    let localTime = seconds - Double(sequenceIndex) * shotDuration
    let progress = smoothstep(localTime / shotDuration)
    let pixelBuffer = makePixelBuffer()
    CVPixelBufferLockBaseAddress(pixelBuffer, [])
    guard let context = CGContext(
        data: CVPixelBufferGetBaseAddress(pixelBuffer), width: width, height: height,
        bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(pixelBuffer),
        space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue
    ) else { fatalError("Cannot create frame context") }
    context.setFillColor(NSColor.black.cgColor)
    context.fill(CGRect(x: 0, y: 0, width: width, height: height))

    if sequenceIndex > 0 && localTime < dissolveDuration {
        let mix = smoothstep(localTime / dissolveDuration)
        let previousShot = shotSequence[sequenceIndex - 1]
        draw(images[previousShot], in: context, shot: previousShot, variation: sequenceIndex - 1, progress: 1.0, alpha: 1.0)
        draw(images[shot], in: context, shot: shot, variation: sequenceIndex, progress: progress, alpha: mix)
    } else {
        draw(images[shot], in: context, shot: shot, variation: sequenceIndex, progress: progress, alpha: 1.0)
    }
    drawFogEyes(in: context, seconds: seconds, shot: shot, transitionIndex: sequenceIndex, localTime: localTime)

    let vignetteColors = [NSColor.clear.cgColor, NSColor(calibratedWhite: 0, alpha: 0.28).cgColor] as CFArray
    let locations: [CGFloat] = [0.55, 1.0]
    if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: vignetteColors, locations: locations) {
        context.drawRadialGradient(
            gradient,
            startCenter: CGPoint(x: width / 2, y: height / 2), startRadius: 0,
            endCenter: CGPoint(x: width / 2, y: height / 2), endRadius: hypot(CGFloat(width), CGFloat(height)) * 0.58,
            options: [.drawsAfterEndLocation]
        )
    }
    CVPixelBufferUnlockBaseAddress(pixelBuffer, [])
    let time = CMTime(value: CMTimeValue(frame), timescale: fps)
    guard adaptor.append(pixelBuffer, withPresentationTime: time) else {
        fatalError(writer.error?.localizedDescription ?? "Failed at frame \(frame)")
    }
    if frame % 150 == 0 { print("Rendered frame \(frame)/\(frameCount)") }
}

input.markAsFinished()
let writeSemaphore = DispatchSemaphore(value: 0)
writer.finishWriting { writeSemaphore.signal() }
writeSemaphore.wait()
guard writer.status == .completed else { fatalError(writer.error?.localizedDescription ?? "Video write failed") }

let composition = AVMutableComposition()
let videoAsset = AVURLAsset(url: silentURL)
let audioAsset = AVURLAsset(url: audioURL)
guard let sourceVideo = videoAsset.tracks(withMediaType: .video).first,
      let targetVideo = composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid) else {
    fatalError("Cannot build composition")
}
try targetVideo.insertTimeRange(CMTimeRange(start: .zero, duration: videoAsset.duration), of: sourceVideo, at: .zero)
if let sourceAudio = audioAsset.tracks(withMediaType: .audio).first,
   let targetAudio = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid) {
    try targetAudio.insertTimeRange(
        CMTimeRange(start: .zero, duration: CMTimeMinimum(audioAsset.duration, videoAsset.duration)),
        of: sourceAudio,
        at: .zero
    )
}

guard let exporter = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetPassthrough) else {
    fatalError("Cannot create exporter")
}
exporter.outputURL = outputURL
exporter.outputFileType = .mp4
exporter.shouldOptimizeForNetworkUse = true
let exportSemaphore = DispatchSemaphore(value: 0)
exporter.exportAsynchronously { exportSemaphore.signal() }
exportSemaphore.wait()
guard exporter.status == .completed else { fatalError(exporter.error?.localizedDescription ?? "Export failed") }
try? FileManager.default.removeItem(at: silentURL)
print("Created \(outputURL.path)")
