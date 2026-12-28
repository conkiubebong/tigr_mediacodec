# tigr_mediacodec

H.264 decoding on Android in pure Tigr: the hardware decoder through NDK AMediaCodec
(`libmediandk.so`), and the software decoder of
[tigr_dmiv](https://github.com/conkiubebong/tigr_dmiv) 0.3.17 when the hardware one
cannot be opened or fails mid-stream. Built with DaoMai 0.2.52.

## Install

```
daomai install tigr_mediacodec
```

This also installs `tigr_dmiv` v0.3.17.

## Known limits

- The software fallback decodes 1080p at only 10 to 15 fps (one thread, on the tested device).
- DaoMai 0.2.52 cannot build a program that creates a decoder but never calls `decode`
  (error `unknown field ..._ColocatedMotion.identities`).
- It uses private modules of `tigr_dmiv`, so that dependency is pinned to exactly v0.3.17.
- Not verified: ARMv7 on a device, decoders of other vendors, I420 codec output, a real
  `INSUFFICIENT_RESOURCE` (1100) error, live streams, and Android API 29 itself.
  Hardware decoding has run on one arm64 device only.
## Use

```python
from mediacodec import Frame, I420, split_access_units
from mediacodec.android import open_h264_decoder

decoder = open_h264_decoder(I420)          # or NV12
starts = split_access_units(data)          # data: an Annex B stream
for i in range(len(starts) - 1):
    unit = data[starts[i]:starts[i + 1]]
    for frame in decoder.decode(unit, i * 33333):
        use(frame.y_address(), frame.u_address(), frame.v_address(), frame.pts)
        frame.release()
for frame in decoder.flush():
    frame.release()
print(decoder.backend_name(), decoder.fallbacks, decoder.fallback_reason)
decoder.close()
```

Length-prefixed (AVCC) units: call `decoder.configure_avcc(avcc_record)` or
`decoder.configure_avc(length_size, annexb_parameter_sets)` first.

A complete program, with MP4 input through dmiv's demuxer, is `examples/decode_file.tg`.

## Contract

- One access unit per `decode` call, in decode order. The presentation time (0 or more)
  must be unique among the pictures in flight.
- Pictures come out in display order with the time of their access unit. A codec delays
  output, so a call may return none or several.
- Units before the first IDR are dropped (`dropped`). A stream that only has recovery
  points and no IDR is not decoded.
- Frames are tight: Y rows of `width` bytes, chroma of `(width + 1) // 2` by
  `(height + 1) // 2` samples. Codec stride, slice height and crop are removed. 4:2:0
  H.264 can only crop to even sizes; the converters also handle odd ones.
- `release()` every frame. `close()` stops and deletes the codec.
- Bind each access unit to a variable before passing it (`unit = data[a:b]`): DaoMai 0.2.52
  does not free a slice passed straight as an argument.
- One thread per decoder. A call waits while the codec has no free input buffer.
- `decode` raises `ValueError` for data the software decoder rejects; it resumes at the
  next IDR.

## Fallback

The backend is chosen at the first IDR. If the codec cannot be created, configured or
started (for example `AMediaCodec_start` = 1100, insufficient resources), software takes
over. During decoding the same happens on any codec error, an unusable output format, an
access unit larger than the input buffer, or no progress for 3 seconds.

On a mid-stream failure the access units since the last IDR with undelivered pictures are
decoded again in software, and pictures already returned are suppressed: nothing is lost
or repeated. The call in which this happens is slower (up to one group of pictures).
The units are kept in memory up to `replay_limit` bytes (64 MiB); a larger group cannot be
replayed, decoding then resumes at the next IDR and `gaps` is incremented.

A decoder that has fallen back stays in software. Open a new one to try hardware again.

The software decoder supports less than the hardware one: no interlace, no weighted
prediction in P slices, 8-bit 4:2:0 only (see the tigr_dmiv documentation). After a
fallback such a stream raises `ValueError`.

`is_hardware()` is False for Android's own software codecs (`c2.android.*`,
`OMX.google.*`), which `codec_name` can select.

## Requirements

Android API 29 or later (`libbinder_ndk.so`; the codec calls need 28). Tested on one
arm64 device (Snapdragon, `c2.qti.avc.decoder`, Android API 37). ARMv7 builds but has not
run on a device.

## Speed

One run on the device above, decoding a 1080p MP4 including the conversion and copy to
tight frames, without writing them anywhere:

| Backend | I420 | NV12 |
| --- | --- | --- |
| hardware | 105 to 125 fps | 125 to 145 fps |
| software, one thread | 10 to 15 fps | |

A software fallback therefore does **not** keep up with 1080p30 (it does for 640x360 and,
on this device, 854x480 at 30 fps). The caller has to drop to a lower resolution or
accept the delay; check `is_hardware()`.

## Tests

```
daomai build tests/test_portable.tg --path . --path <modules>/tigr_dmiv -o test
./test tests/data
```

On a device:

```
daomai build examples/decode_file.tg --path . --path <modules>/tigr_dmiv --target android-arm64 -o dec
adb push dec clip.mp4 /data/local/tmp/x/
adb shell "cd /data/local/tmp/x && ./dec clip.mp4 --yuv | md5sum"
ffmpeg -i clip.mp4 -fps_mode passthrough -pix_fmt yuv420p -f md5 -
```

`--stop-at N` makes the codec fail before unit N; `--codec no.such.codec` makes it fail to open.

`tests/data/clip.h264` is FFmpeg `testsrc2` encoded with libx264; `clip.yuv` is FFmpeg's
decoding of it.

## Licence

MIT OR Apache-2.0, at your option: `mediacodec/LICENSE-MIT` and `mediacodec/LICENSE-APACHE`.
