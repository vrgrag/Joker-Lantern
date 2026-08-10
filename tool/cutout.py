"""Key the painted transparency checkerboard out of generated artwork.

The image generator draws the "transparent background" pattern into the pixels
instead of writing an alpha channel. The pattern is always light and
desaturated, so it can be separated by colour and then constrained to the
region connected to the image border, which protects white highlights inside
the subject.
"""

from __future__ import annotations

import sys

import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

LIGHTNESS_FLOOR = 200  # checkerboard squares never go darker than this
SATURATION_CEILING = 22  # ...and are close to neutral grey


def cutout(path_in: str, path_out: str, feather: float = 1.0) -> None:
    rgb = np.asarray(Image.open(path_in).convert("RGB")).astype(np.int16)
    lo = rgb.min(axis=2)
    hi = rgb.max(axis=2)

    candidate = (lo >= LIGHTNESS_FLOOR) & ((hi - lo) <= SATURATION_CEILING)

    # Keep only the candidate region that touches the border, so specular
    # highlights on the subject survive.
    labels, count = ndimage.label(candidate)
    border = set(labels[0].tolist()) | set(labels[-1].tolist())
    border |= set(labels[:, 0].tolist()) | set(labels[:, -1].tolist())
    border.discard(0)
    background = np.isin(labels, list(border))

    alpha = np.where(background, 0, 255).astype(np.uint8)
    alpha_img = Image.fromarray(alpha, mode="L")
    if feather > 0:
        alpha_img = alpha_img.filter(ImageFilter.GaussianBlur(feather))

    out = Image.open(path_in).convert("RGBA")
    out.putalpha(alpha_img)

    kept = float((alpha > 0).mean())
    print(f"{path_out}  regions={count}  subject={kept:.1%}")
    out.save(path_out)


if __name__ == "__main__":
    cutout(sys.argv[1], sys.argv[2])
