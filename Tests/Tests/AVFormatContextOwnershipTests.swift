import Foundation
import XCTest

@testable import SwiftFFmpeg

final class AVFormatContextOwnershipTests: XCTestCase {
  func testChannelLayoutNameInitializerRecognizesValidAndInvalidNames() throws {
    let stereo = try XCTUnwrap(AVChannelLayout(name: "stereo"))
    XCTAssertEqual(stereo.channelCount, 2)
    XCTAssertEqual(stereo.description, "stereo")
    XCTAssertNil(AVChannelLayout(name: "definitely not a channel layout"))
  }

  func testRuntimeIdentityComesFromEveryLinkedLibrary() {
    let runtime = FFmpeg.runtimeInfo
    XCTAssertFalse(runtime.versionInfo.isEmpty)
    XCTAssertEqual(
      runtime.libraries.map(\.name),
      ["avutil", "avcodec", "avformat", "avfilter", "swresample", "swscale"]
    )
    for library in runtime.libraries {
      XCTAssertGreaterThan(library.version, 0)
      XCTAssertFalse(library.configuration.isEmpty)
      XCTAssertFalse(library.license.isEmpty)
    }
  }

  func testAllocatedContextCloseIsIdempotent() {
    let context = AVFormatContext()
    XCTAssertEqual(context.ownership, .allocated)

    context.close()
    XCTAssertEqual(context.ownership, .closed)

    context.close()
    XCTAssertEqual(context.ownership, .closed)
  }

  func testInputContextUsesInputOwnershipAndClosesIdempotently() throws {
    let fixture = URL(fileURLWithPath: #filePath)
      .deletingLastPathComponent()
      .deletingLastPathComponent()
      .deletingLastPathComponent()
      .appendingPathComponent("Fixtures/silence.flac")
    let context = try AVFormatContext(url: fixture.path)
    XCTAssertEqual(context.ownership, .input)

    context.close()
    XCTAssertEqual(context.ownership, .closed)

    context.close()
    XCTAssertEqual(context.ownership, .closed)
  }

  func testOutputContextOwnsAndClosesOpenedIO() throws {
    let output = FileManager.default.temporaryDirectory.appendingPathComponent(
      "swiftffmpeg-output-\(UUID().uuidString).mov"
    )
    defer {
      if FileManager.default.fileExists(atPath: output.path) {
        try? FileManager.default.removeItem(at: output)
      }
    }

    let context = try AVFormatContext(format: nil, filename: output.path)
    XCTAssertEqual(context.ownership, .output)
    try context.openOutput(url: output.path, flags: .write)
    XCTAssertTrue(FileManager.default.fileExists(atPath: output.path))

    context.close()
    XCTAssertEqual(context.ownership, .closed)

    context.close()
    XCTAssertEqual(context.ownership, .closed)
  }

  func testInterruptTokenIsRetainedAndObservedByNativeCallback() throws {
    let context = AVFormatContext()
    let token = AVIOInterruptToken()
    context.setInterruptToken(token)

    var callback = context.interruptCallback
    let function = try XCTUnwrap(callback.callback)
    XCTAssertEqual(function(callback.opaque), 0)

    token.interrupt()
    XCTAssertEqual(function(callback.opaque), 1)

    context.clearInterruptHandler()
    callback = context.interruptCallback
    XCTAssertNil(callback.callback)
    XCTAssertNil(callback.opaque)
  }
}
