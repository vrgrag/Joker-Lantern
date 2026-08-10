"""Cut the bundled fonts down to the glyphs the app can actually display.

The app ships in English only, so the Cyrillic, Greek and Vietnamese coverage
that Google Fonts includes by default is dead weight in every install. Keeping
Latin-1 plus typographic punctuation covers the UI, the festival content and
the diacritics in place names such as Kraków or Curaçao.
"""

from __future__ import annotations

import glob
import os

from fontTools import subset

UNICODES = ",".join(
    [
        "U+0020-007E",  # Basic Latin
        "U+00A0-00FF",  # Latin-1 Supplement: accented place names
        "U+0100-017F",  # Latin Extended-A
        "U+2010-2015",  # dashes
        "U+2018-201F",  # smart quotes
        "U+2020-2022",  # dagger, bullet
        "U+2026",  # ellipsis
        "U+2030",  # per mille
        "U+2039-203A",  # guillemets
        "U+20AC",  # euro
        "U+2122",  # trademark
        "U+2190-2193",  # arrows
        "U+2212",  # minus
        "U+00D7",  # multiplication sign
    ]
)


def main() -> None:
    before = after = 0
    for path in sorted(glob.glob("assets/fonts/*.ttf")):
        before += os.path.getsize(path)
        args = [
            path,
            f"--unicodes={UNICODES}",
            "--layout-features=kern,liga,tnum,onum,frac",
            "--no-hinting",
            "--desubroutinize",
            f"--output-file={path}",
        ]
        subset.main(args)
        size = os.path.getsize(path)
        after += size
        print(f"{os.path.basename(path)}  {size / 1024:.0f} KB")

    print(f"\n{before / 1024:.0f} KB -> {after / 1024:.0f} KB")


if __name__ == "__main__":
    main()
