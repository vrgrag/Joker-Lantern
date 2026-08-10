"""Fit the generated launch artwork to real device aspect ratios.

The generator emits fixed 9:16 and 16:9 frames, but phones are closer to
19.5:9 and the original brief targeted 1080x2400. Scaling to cover would crop
away the gilded columns that frame the composition, so instead the canvas is
extended along the short axis with a gradient derived from the edge pixels.
The extended region reads as the tent receding into darkness rather than as
padding.
"""

from __future__ import annotations

import numpy as np
from PIL import Image, ImageFilter

def _edge_ramp(
    sharp: np.ndarray, blurred: np.ndarray, length: int, axis: int, falloff: float
) -> np.ndarray:
    """Fade a sampled edge line out to darkness over `length` pixels.

    The line starts as the exact edge pixels, so the join is seamless, and
    dissolves into the blurred version with distance, so no feature of the
    artwork is stretched into a visible streak.
    """
    t = np.linspace(0, 1, length, dtype=np.float32)
    mix = np.clip(t * 6, 0, 1)[:, None, None]
    line = sharp[None, :, :] * (1 - mix) + blurred[None, :, :] * mix
    fade = ((1 - t**0.85) + t**0.85 * falloff)[:, None, None]
    ramp = line * fade
    return ramp if axis == 0 else np.transpose(ramp, (1, 0, 2))


def _sample_edge(img: Image.Image, side: str, smooth: float) -> np.ndarray:
    """Read one line of pixels along an edge, blurred along its own length.

    Without the blur, a bright feature on the edge — the lit stage floor, for
    instance — is stretched into a hard streak across the whole extension.
    """
    strip = {
        "top": img.crop((0, 0, img.width, 1)),
        "left": img.crop((0, 0, 1, img.height)).rotate(90, expand=True),
        "right": img.crop((img.width - 1, 0, img.width, img.height)).rotate(
            90, expand=True
        ),
    }[side]
    strip = strip.filter(ImageFilter.GaussianBlur(smooth))
    return np.asarray(strip, dtype=np.float32)[0]


def extend_top(
    src: str,
    out: str,
    width: int,
    height: int,
    smooth: float = 24,
    falloff: float = 0.22,
) -> None:
    img = Image.open(src).convert("RGB")
    scaled = img.resize((width, round(img.height * width / img.width)), Image.LANCZOS)
    grow = height - scaled.height
    if grow <= 0:
        scaled.crop((0, scaled.height - height, width, scaled.height)).save(out)
        return

    ramp = _edge_ramp(
        _sample_edge(scaled, "top", 0),
        _sample_edge(scaled, "top", smooth),
        grow,
        0,
        falloff,
    )[::-1]
    canvas = Image.new("RGB", (width, height))
    canvas.paste(Image.fromarray(ramp.astype(np.uint8)), (0, 0))
    canvas.paste(scaled, (0, grow))
    canvas.save(out)
    print(f"{out}  {width}x{height}  extended top by {grow}px")


def extend_sides(
    src: str,
    out: str,
    width: int,
    height: int,
    smooth: float = 140,
    falloff: float = 0.10,
) -> None:
    img = Image.open(src).convert("RGB")
    scaled = img.resize((round(img.width * height / img.height), height), Image.LANCZOS)
    grow = (width - scaled.width) // 2
    canvas = Image.new("RGB", (width, height))
    if grow > 0:
        left = _edge_ramp(
            _sample_edge(scaled, "left", 0),
            _sample_edge(scaled, "left", smooth),
            grow,
            1,
            falloff,
        )
        right = _edge_ramp(
            _sample_edge(scaled, "right", 0),
            _sample_edge(scaled, "right", smooth),
            grow,
            1,
            falloff,
        )
        canvas.paste(Image.fromarray(left[:, ::-1].astype(np.uint8)), (0, 0))
        canvas.paste(Image.fromarray(right.astype(np.uint8)), (grow + scaled.width, 0))
    canvas.paste(scaled, (max(grow, 0), 0))
    canvas.save(out)
    print(f"{out}  {width}x{height}  extended sides by {grow}px each")


if __name__ == "__main__":
    extend_top(
        "assets/source/loading_portrait_src.png",
        "assets/source/loading_portrait_fit.png",
        1170,
        2600,
    )
    extend_sides(
        "assets/source/loading_landscape_src.png",
        "assets/source/loading_landscape_fit.png",
        2400,
        1080,
    )
