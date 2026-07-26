# SwiftFFmpeg probe fixtures

These short, silent files exercise the owned in-process demux boundary without
touching a physical audio device:

- `silence-vorbis.ogg` — Ogg container, Vorbis audio, 48 kHz stereo
- `silence-opus.opus` — Ogg container, Opus audio, 48 kHz stereo
- `silence.flac` — native FLAC container, 48 kHz stereo

They were generated once with FFmpeg 8.1.2 from a finite `anullsrc` filter.
The production probe reads them through `SwiftFFmpeg`; it never invokes an
FFmpeg executable.
