"""Export the native launch-screen artwork for iOS and Android.

The native launch screen is deliberately just the brand background plus the
emblem: it must render identically in portrait and landscape and on every
device, which full-bleed artwork cannot do inside a static storyboard. The
Flutter boot screen then fades the stage artwork in over the same background,
so the handoff reads as one continuous animation rather than a flash.
"""

from __future__ import annotations

import os

from PIL import Image

EMBLEM = "assets/source/logo_alpha.png"
FOREGROUND = "assets/source/lantern_alpha.png"
NIGHT = (29, 13, 40)

IOS_LAUNCH = "ios/Runner/Assets.xcassets/LaunchImage.imageset"
ANDROID_RES = "android/app/src/main/res"

# Android density buckets for a 96dp asset.
ANDROID_DENSITIES = {
    "mdpi": 96,
    "hdpi": 144,
    "xhdpi": 192,
    "xxhdpi": 288,
    "xxxhdpi": 384,
}


def trimmed(path: str) -> Image.Image:
    im = Image.open(path).convert("RGBA")
    box = im.split()[3].getbbox()
    return im.crop(box) if box else im


def square(im: Image.Image, size: int) -> Image.Image:
    fitted = im.copy()
    fitted.thumbnail((size, size), Image.LANCZOS)
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    canvas.paste(fitted, ((size - fitted.width) // 2, (size - fitted.height) // 2), fitted)
    return canvas


def export_ios(emblem: Image.Image) -> None:
    for suffix, size in [("", 120), ("@2x", 240), ("@3x", 360)]:
        out = f"{IOS_LAUNCH}/LaunchImage{suffix}.png"
        square(emblem, size).save(out)
        print(f"{out}  {size}x{size}")


def export_android(emblem: Image.Image) -> None:
    for bucket, size in ANDROID_DENSITIES.items():
        folder = f"{ANDROID_RES}/drawable-{bucket}"
        os.makedirs(folder, exist_ok=True)
        out = f"{folder}/launch_emblem.png"
        square(emblem, size).save(out)
        print(f"{out}  {size}x{size}")


def export_adaptive_foreground(lantern: Image.Image, pad: float = 0.24) -> None:
    """Android draws the adaptive foreground at 108dp but only the central
    72dp survives the launcher mask. Sizing the lantern to about half the
    canvas leaves a comfortable margin inside that window on every mask shape.
    """
    out = "assets/source/icon_foreground.png"
    inner = square(lantern, round(1024 * (1 - pad * 2)))
    canvas = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
    canvas.paste(inner, ((1024 - inner.width) // 2, (1024 - inner.height) // 2), inner)
    canvas.save(out)
    print(f"{out}  subject height {inner.height / 1024:.0%} of canvas")


def preview_masks(out_path: str = ".icon_preview.png") -> None:
    """Render the adaptive icon the way a launcher actually shows it.

    Adaptive layers are 108dp but only the central 72dp survives the mask, so
    the preview crops to that region first. Skipping the crop is what makes an
    icon look fine in a design tool and clipped on a real home screen.
    """
    from PIL import ImageDraw

    fg = Image.open("assets/source/icon_foreground.png").convert("RGBA")
    base = Image.new("RGBA", fg.size, NIGHT + (255,))
    base.alpha_composite(fg)

    visible = round(base.width * 72 / 108)
    inset = (base.width - visible) // 2
    base = base.crop((inset, inset, inset + visible, inset + visible))

    tile = 340
    shots = []
    for kind in ("circle", "squircle", "square"):
        mask = Image.new("L", (visible, visible), 0)
        draw = ImageDraw.Draw(mask)
        if kind == "circle":
            draw.ellipse((0, 0, visible - 1, visible - 1), fill=255)
        elif kind == "squircle":
            draw.rounded_rectangle(
                (0, 0, visible - 1, visible - 1), radius=visible // 4, fill=255
            )
        else:
            draw.rectangle((0, 0, visible - 1, visible - 1), fill=255)
        shot = Image.new("RGBA", (visible, visible), (0, 0, 0, 0))
        shot.paste(base, (0, 0), mask)
        shots.append(shot.resize((tile, tile), Image.LANCZOS))

    strip = Image.new("RGBA", (tile * 3 + 40, tile), (18, 8, 23, 255))
    for i, shot in enumerate(shots):
        strip.alpha_composite(shot, (i * (tile + 20), 0))
    strip.save(out_path)
    print(out_path)


if __name__ == "__main__":
    emblem = trimmed(EMBLEM)
    export_ios(emblem)
    export_android(emblem)
    export_adaptive_foreground(trimmed(FOREGROUND))
    preview_masks()
