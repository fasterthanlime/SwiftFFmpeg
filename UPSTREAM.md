# SwiftFFmpeg provenance

This directory is Continuum's owned fork of
[sunlubo/SwiftFFmpeg](https://github.com/sunlubo/SwiftFFmpeg).

| Field | Value |
| --- | --- |
| Owned repository | `https://github.com/fasterthanlime/SwiftFFmpeg.git` |
| Maintained branch | `continuum` |
| Initial hosted fork revision | `af83d82499dedfe995861fd68c195499f6db55c4` |
| Upstream repository | `https://github.com/sunlubo/SwiftFFmpeg.git` |
| Imported revision | `38d3da7f51df372b1e47a7d42cdcff3c5ddff301` |
| Upstream revision date | `2025-11-30T20:33:08+08:00` |
| Upstream revision subject | `FFmpeg 8.0 support` |
| License | Apache License 2.0; preserved verbatim in `LICENSE` |

The import contains the buildable Swift package source, tests, examples, and
upstream helper scripts. It deliberately omits upstream's checked-in prebuilt
`xcframework/*.zip` archives, generated `.swiftpm` Xcode state, and the empty
dependency lockfile. Continuum will build and pin its own FFmpeg artifacts
rather than inherit opaque binaries.

Continuum changes are developed directly in this directory and published to
the owned repository's `continuum` branch. Files changed from the imported
revision carry a Continuum modification notice where the file format permits
one. The hosted branch history remains the authoritative diff from the imported
revision above.
