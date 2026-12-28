# mediacodec API

- [Use, contract and fallback](../../README.md)
- [Module map](../MODULE_MAP.md)

## Decoder

`from mediacodec.android import MediaCodecBackend, open_h264_decoder`

- `open_h264_decoder(format=I420, codec_name="", replay_limit=67108864) -> H264Decoder`
- `MediaCodecBackend(codec_name="", stall_seconds=3.0)`

`from mediacodec import H264Decoder`

- `H264Decoder(hardware=None, format=I420, replay_limit=67108864, software=None)`
- `decode(access_unit, pts) -> list[Frame]`, `flush() -> list[Frame]`, `reset()`, `close()`
- `configure_avcc(record)`, `configure_avc(length_size, parameter_sets)`
- `backend_name()`, `is_hardware()`
- fields: `fallbacks`, `fallback_reason`, `dropped`, `gaps`

## Frames

- `Frame`: `pts`, `width`, `height`, `format` (`I420` or `NV12`), `address`, `size`
- `y_address()`, `u_address()`, `v_address()`, `chroma_width()`, `chroma_height()`,
  `chroma_stride()`, `bytes()`, `release()`

## Helpers

`split_access_units(data)`, `parse_avcc(record)`, `frame_from_nv12`, `frame_from_i420`,
`Backend`, `SoftwareBackend`, `FramePool`

## Example without a device

```python
import fs
from mediacodec import H264Decoder, split_access_units

data = fs.read_bytes("tests/data/clip.h264")
starts = split_access_units(data)
decoder = H264Decoder()                    # software only
count = 0
for i in range(len(starts) - 1):
    unit = data[starts[i]:starts[i + 1]]
    for frame in decoder.decode(unit, i):
        count += 1
        frame.release()
for frame in decoder.flush():
    count += 1
    frame.release()
decoder.close()
print(count)                               # 24
```
