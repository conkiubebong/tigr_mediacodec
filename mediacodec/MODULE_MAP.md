# tigr_mediacodec module map

| Path | Responsibility |
| --- | --- |
| `__init__.tg` | Public import `mediacodec` (portable) |
| `_decoder.tg` | `H264Decoder`: access-unit intake, backend choice, replay log, fallback |
| `_backend.tg` | `Backend`, the interface a decoding backend implements |
| `_software.tg` | Software backend on the tigr_dmiv decoder |
| `_frame.tg` | `Frame`, `FramePool`, copies from NV12 and I420 sources |
| `_convert.tg` | Plane copy, chroma split and merge on DaoMai `mem` kernels |
| `_bitstream.tg` | Annex B and AVCC splitting and conversion, SPS size |
| `android/__init__.tg` | `MediaCodecBackend`, `open_h264_decoder` |
| `android/_ffi.tg` | `libmediandk.so` and `libbinder_ndk.so` declarations |

## Dependencies

`tigr_dmiv` exactly v0.3.17, used by:

- `_software.tg`: `dmiv._vendor.h264.decode.decoder`, `.display_queue`, `.state`
- `_bitstream.tg`: `dmiv._vendor.h264.bitstream.reader`, `.parameters`, `.decode.state`
- `examples/decode_file.tg`: `dmiv` (MP4 demuxing) and `dmiv._avc`

These are private paths: dmiv has no public incremental decoder API. Any other
dmiv version has to be re-tested before the pin moves.

Licence: MIT OR Apache-2.0 (`LICENSE-MIT`, `LICENSE-APACHE`). No system code is vendored; the Android part calls the NDK libraries of the device.
