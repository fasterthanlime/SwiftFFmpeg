//
//  CType.swift
//  SwiftFFmpeg
//
//  Created by sunlubo on 2018/7/4.
//

import CFFmpeg

// MARK: - AVMediaType

public enum AVMediaType: Int32 {
  /// Usually treated as `data`
  case unknown = -1
  case video
  case audio
  /// Opaque data information usually continuous
  case data
  case subtitle
  /// Opaque data information usually sparse
  case attachment

  var native: CFFmpeg.AVMediaType {
    CFFmpeg.AVMediaType(rawValue)
  }

  init(native: CFFmpeg.AVMediaType) {
    guard let type = AVMediaType(rawValue: native.rawValue) else {
      fatalError("Unknown media type: \(native)")
    }
    self = type
  }
}

// MARK: - AVMediaType + CustomStringConvertible

extension AVMediaType: CustomStringConvertible {

  public var description: String {
    String(cString: av_get_media_type_string(native)) ?? "unknown"
  }
}

public enum FFmpeg {

  /// Runtime identity for one linked FFmpeg library.
  public struct LibraryRuntimeInfo: Equatable, Sendable {
    public let name: String
    public let version: UInt32
    public let configuration: String
    public let license: String

    public var majorVersion: UInt32 { version >> 16 }
    public var minorVersion: UInt32 { (version >> 8) & 0xff }
    public var microVersion: UInt32 { version & 0xff }

    public var semanticVersion: String {
      "\(majorVersion).\(minorVersion).\(microVersion)"
    }
  }

  /// Runtime identity of every FFmpeg library linked into this process.
  public struct RuntimeInfo: Equatable, Sendable {
    public let versionInfo: String
    public let libraries: [LibraryRuntimeInfo]

    public subscript(library name: String) -> LibraryRuntimeInfo? {
      libraries.first { $0.name == name }
    }
  }

  /// Queries the libraries actually linked into the current process.
  public static var runtimeInfo: RuntimeInfo {
    RuntimeInfo(
      versionInfo: String(cString: av_version_info()),
      libraries: [
        libraryInfo(
          name: "avutil",
          version: avutil_version(),
          configuration: avutil_configuration(),
          license: avutil_license()
        ),
        libraryInfo(
          name: "avcodec",
          version: avcodec_version(),
          configuration: avcodec_configuration(),
          license: avcodec_license()
        ),
        libraryInfo(
          name: "avformat",
          version: avformat_version(),
          configuration: avformat_configuration(),
          license: avformat_license()
        ),
        libraryInfo(
          name: "avfilter",
          version: avfilter_version(),
          configuration: avfilter_configuration(),
          license: avfilter_license()
        ),
        libraryInfo(
          name: "swresample",
          version: swresample_version(),
          configuration: swresample_configuration(),
          license: swresample_license()
        ),
        libraryInfo(
          name: "swscale",
          version: swscale_version(),
          configuration: swscale_configuration(),
          license: swscale_license()
        ),
      ]
    )
  }

  private static func libraryInfo(
    name: String,
    version: UInt32,
    configuration: UnsafePointer<CChar>,
    license: UnsafePointer<CChar>
  ) -> LibraryRuntimeInfo {
    LibraryRuntimeInfo(
      name: name,
      version: version,
      configuration: String(cString: configuration),
      license: String(cString: license)
    )
  }

  /// Do global initialization of network libraries.
  /// This is optional, and not recommended anymore.
  ///
  /// This functions only exists to work around thread-safety issues
  /// with older GnuTLS or OpenSSL libraries. If libavformat is linked
  /// to newer versions of those libraries, or if you do not use them,
  /// calling this function is unnecessary. Otherwise, you need to call
  /// this function before any other threads using them are started.
  ///
  /// This function will be deprecated once support for older GnuTLS and
  /// OpenSSL libraries is removed, and this function has no purpose
  /// anymore.
  public static func networkInit() throws {
    try throwIfFail(avformat_network_init())
  }

  /// Undo the initialization done by `networkInit()`.
  /// Call it only once for each time you called `networkInit()`.
  public static func networkDeinit() {
    avformat_network_deinit()
  }
}
