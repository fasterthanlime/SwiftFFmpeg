import Foundation
import SwiftFFmpeg

struct Expectations {
  var runtimeVersion: String?
  var codecs: [String] = []
  var timeBases: [String] = []
  var channelLayouts: [String] = []
  var rotationDegrees: Double?
  var minimumStreamCount = 1
}

enum ProbeError: Error, CustomStringConvertible {
  case usage(String)
  case unmet(String)

  var description: String {
    switch self {
    case .usage(let message), .unmet(let message): message
    }
  }
}

func parseArguments(_ arguments: [String]) throws -> (path: String, expectations: Expectations) {
  guard let path = arguments.first else {
    throw ProbeError.usage(
      "usage: ContinuumFFmpegProbe FILE [--expect-runtime VERSION] "
        + "[--expect-codec NAME] [--expect-time-base N/D] "
        + "[--expect-channel-layout NAME] [--expect-rotation DEGREES] "
        + "[--expect-minimum-stream-count COUNT]"
    )
  }

  var expectations = Expectations()
  var index = 1
  while index < arguments.count {
    let option = arguments[index]
    guard index + 1 < arguments.count else {
      throw ProbeError.usage("missing value for \(option)")
    }
    let value = arguments[index + 1]
    switch option {
    case "--expect-runtime":
      expectations.runtimeVersion = value
    case "--expect-codec":
      expectations.codecs.append(value)
    case "--expect-time-base":
      expectations.timeBases.append(value)
    case "--expect-channel-layout":
      expectations.channelLayouts.append(value)
    case "--expect-rotation":
      guard let rotation = Double(value) else {
        throw ProbeError.usage("invalid rotation: \(value)")
      }
      expectations.rotationDegrees = rotation
    case "--expect-minimum-stream-count":
      guard let count = Int(value), count >= 0 else {
        throw ProbeError.usage("invalid stream count: \(value)")
      }
      expectations.minimumStreamCount = count
    default:
      throw ProbeError.usage("unknown option: \(option)")
    }
    index += 2
  }
  return (path, expectations)
}

func rationalDescription(_ rational: AVRational) -> String {
  "\(rational.num)/\(rational.den)"
}

func probe(path: String, expectations: Expectations) throws {
  AVLog.level = .error

  let runtime = FFmpeg.runtimeInfo
  if let expected = expectations.runtimeVersion, runtime.versionInfo != expected {
    throw ProbeError.unmet(
      "runtime version mismatch: expected \(expected), got \(runtime.versionInfo)"
    )
  }
  let forbiddenRuntimeFragments = ["/opt/homebrew", "/usr/local", "/Users/"]
  for library in runtime.libraries {
    if let fragment = forbiddenRuntimeFragments.first(where: library.configuration.contains) {
      throw ProbeError.unmet("\(library.name) configuration contains host path \(fragment)")
    }
  }

  let context = try AVFormatContext(url: path)
  try context.findStreamInfo()
  let streams = context.streams
  guard streams.count >= expectations.minimumStreamCount else {
    throw ProbeError.unmet(
      "expected at least \(expectations.minimumStreamCount) streams, got \(streams.count)"
    )
  }

  let codecs = streams.map { $0.codecParameters.codecId.name }
  let timeBases = streams.map { rationalDescription($0.timebase) }
  let channelLayouts = streams.compactMap { stream -> String? in
    guard stream.mediaType == .audio else { return nil }
    return stream.codecParameters.channelLayout.description
  }
  let rotations = streams.compactMap { $0.displayMatrix?.rotationDegrees }

  for expected in expectations.codecs where !codecs.contains(expected) {
    throw ProbeError.unmet("missing codec \(expected); found \(codecs.joined(separator: ", "))")
  }
  for expected in expectations.timeBases where !timeBases.contains(expected) {
    throw ProbeError.unmet(
      "missing time base \(expected); found \(timeBases.joined(separator: ", "))"
    )
  }
  for expected in expectations.channelLayouts where !channelLayouts.contains(expected) {
    throw ProbeError.unmet(
      "missing channel layout \(expected); found \(channelLayouts.joined(separator: ", "))"
    )
  }
  if let expected = expectations.rotationDegrees {
    guard rotations.contains(where: { abs($0 - expected) < 0.5 }) else {
      throw ProbeError.unmet("missing rotation \(expected); found \(rotations)")
    }
  }

  print("ffmpeg runtime \(runtime.versionInfo)")
  for library in runtime.libraries {
    print("library \(library.name) \(library.semanticVersion) \(library.license)")
  }
  print("input \(path)")
  print("container \(context.inputFormat?.name ?? "unknown")")
  for stream in streams {
    let parameters = stream.codecParameters
    var fields = [
      "stream \(stream.index)",
      "type=\(stream.mediaType)",
      "codec=\(parameters.codecId.name)",
      "time_base=\(rationalDescription(stream.timebase))",
    ]
    if stream.mediaType == .video {
      fields.append("dimensions=\(parameters.width)x\(parameters.height)")
      fields.append("frame_rate=\(rationalDescription(stream.averageFramerate))")
      if let matrix = stream.displayMatrix {
        let matrixDescription = matrix.values.map { String($0) }.joined(separator: ",")
        let rotationDescription: String
        if let rotation = matrix.rotationDegrees {
          rotationDescription = String(rotation)
        } else {
          rotationDescription = "singular"
        }
        fields.append("display_matrix=\(matrixDescription)")
        fields.append("rotation=\(rotationDescription)")
      }
    } else if stream.mediaType == .audio {
      fields.append("sample_rate=\(parameters.sampleRate)")
      fields.append("channel_layout=\(parameters.channelLayout.description)")
    }
    print(fields.joined(separator: " "))
  }
}

do {
  let parsed = try parseArguments(Array(CommandLine.arguments.dropFirst()))
  try probe(path: parsed.path, expectations: parsed.expectations)
} catch {
  FileHandle.standardError.write(Data("ContinuumFFmpegProbe: \(error)\n".utf8))
  exit(1)
}
