#!/usr/bin/env python3
"""NetTara simgesini bütün platformlar için üretir.

    python3 brand/make_icons.py [yellow|sky]

Kaynak çizim bu dosyadaki ızgaradır (`NtLogo` ile aynı): 4×4 port karesi,
yananlar N harfini çizer. Renkler `lib/ui/design/nt_colors.dart` içindeki
`NtBrand` ile aynı tutulur. Yalnız Pillow gerekir.
"""

import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw

BRANDS = {
    # ad: (zemin, sönük kare)
    "yellow": ("#FFC400", "#E3AE00"),
    "sky": ("#7CCBFF", "#5BB3EE"),
}
INK = "#16191B"
ROOT = Path(__file__).resolve().parent.parent

GAP = 0.07  # karelerin arası, işaretin genişliğine oranla
CELL = (1 - 3 * GAP) / 4
RADIUS = 0.2 * CELL


def cells():
    """(x, y, yanıyor mu) — birim karede."""
    for row in range(4):
        for col in range(4):
            lit = col in (0, 3) or row == col
            yield col * (CELL + GAP), row * (CELL + GAP), lit


def render(size, brand, mark=0.58, corner=0.0, margin=0.0):
    """Tek bir kare simge. `corner` ve `margin` kenara oranlıdır."""
    field, unlit = BRANDS[brand]
    scale = 8 if size < 128 else 4
    s = size * scale
    image = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    inset = s * margin
    draw.rounded_rectangle(
        (inset, inset, s - inset - 1, s - inset - 1), s * corner, fill=field
    )
    side = (s - 2 * inset) * mark
    origin = (s - side) / 2
    for x, y, lit in cells():
        # 16-20 pikselde sönük kareler lekeye döner; yalnız N kalsın.
        if not lit and size < 24:
            continue
        box = (
            origin + x * side,
            origin + y * side,
            origin + (x + CELL) * side,
            origin + (y + CELL) * side,
        )
        draw.rounded_rectangle(box, RADIUS * side, fill=INK if lit else unlit)
    return image.resize((size, size), Image.LANCZOS)


def save(image, path, opaque=False):
    path = ROOT / path
    path.parent.mkdir(parents=True, exist_ok=True)
    (image.convert("RGB") if opaque else image).save(path, optimize=True)


def svg(brand):
    field, unlit = BRANDS[brand]
    side, origin = 0.58 * 512, 0.21 * 512
    rects = "\n".join(
        f'  <rect x="{origin + x * side:.2f}" y="{origin + y * side:.2f}" '
        f'width="{CELL * side:.2f}" height="{CELL * side:.2f}" '
        f'rx="{RADIUS * side:.2f}" fill="{INK if lit else unlit}"/>'
        for x, y, lit in cells()
    )
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">\n'
        f'  <rect width="512" height="512" rx="112" fill="{field}"/>\n{rects}\n</svg>\n'
    )


def vector(brand, mono=False, box=108, side=50):
    """Android vektörü. Uyarlanır simgede güvenli alan ortadaki 66 dp'dir."""
    _, unlit = BRANDS[brand]
    origin = (box - side) / 2
    r = RADIUS * side
    w = CELL * side - 2 * r
    paths = []
    for x, y, lit in cells():
        if mono and not lit:
            continue
        color = "#FFFFFFFF" if mono else (INK if lit else unlit)
        x0, y0 = origin + x * side + r, origin + y * side
        arc = f"a{r:.3f},{r:.3f} 0 0 1"
        data = (
            f"M{x0:.3f},{y0:.3f}h{w:.3f}{arc} {r:.3f},{r:.3f}v{w:.3f}"
            f"{arc} {-r:.3f},{r:.3f}h{-w:.3f}{arc} {-r:.3f},{-r:.3f}v{-w:.3f}"
            f"{arc} {r:.3f},{-r:.3f}z"
        )
        paths.append(
            f'    <path android:fillColor="{color}" android:pathData="{data}"/>'
        )
    return (
        '<?xml version="1.0" encoding="utf-8"?>\n'
        "<!-- brand/make_icons.py üretir, elle değiştirme. -->\n"
        '<vector xmlns:android="http://schemas.android.com/apk/res/android"\n'
        f'    android:width="{box}dp" android:height="{box}dp"\n'
        f'    android:viewportWidth="{box}" android:viewportHeight="{box}">\n'
        + "\n".join(paths)
        + "\n</vector>\n"
    )


def write(path, text):
    path = ROOT / path
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8")


def android(brand):
    res = Path("android/app/src/main/res")
    for name, size in [
        ("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192),
    ]:
        save(render(size, brand, corner=0.22), res / f"mipmap-{name}/ic_launcher.png")
    write(res / "drawable/ic_launcher_foreground.xml", vector(brand))
    write(res / "drawable/ic_launcher_monochrome.xml", vector(brand, mono=True))
    write(res / "drawable/launch_mark.xml", vector(brand, box=96, side=96))
    write(
        res / "mipmap-anydpi-v26/ic_launcher.xml",
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@color/brand"/>\n'
        '    <foreground android:drawable="@drawable/ic_launcher_foreground"/>\n'
        '    <monochrome android:drawable="@drawable/ic_launcher_monochrome"/>\n'
        "</adaptive-icon>\n",
    )
    write(
        res / "values/colors.xml",
        '<?xml version="1.0" encoding="utf-8"?>\n<resources>\n'
        f'    <color name="brand">{BRANDS[brand][0]}</color>\n</resources>\n',
    )


def apple(brand):
    base = Path("ios/Runner/Assets.xcassets/AppIcon.appiconset")
    for item in json.loads((ROOT / base / "Contents.json").read_text())["images"]:
        points = float(item["size"].split("x")[0])
        pixels = round(points * int(item["scale"][0]))
        # App Store saydam simgeyi geri çevirir; köşeyi iOS kendisi yuvarlar.
        save(render(pixels, brand), base / item["filename"], opaque=True)
    base = Path("macos/Runner/Assets.xcassets/AppIcon.appiconset")
    for size in (16, 32, 64, 128, 256, 512, 1024):
        save(
            render(size, brand, corner=0.18, margin=0.09 if size > 32 else 0.03),
            base / f"app_icon_{size}.png",
        )


def windows(brand):
    sizes = [16, 20, 24, 32, 40, 48, 64, 128, 256]
    images = [render(s, brand, mark=0.66 if s < 32 else 0.6, corner=0.18) for s in sizes]
    images[-1].save(
        ROOT / "windows/runner/resources/app_icon.ico",
        sizes=[(s, s) for s in sizes],
        append_images=images[:-1],
    )


def web(brand):
    save(render(32, brand, mark=0.66, corner=0.18), "web/favicon.png")
    for size in (192, 512):
        save(render(size, brand, corner=0.2), f"web/icons/Icon-{size}.png")
        save(render(size, brand, mark=0.5), f"web/icons/Icon-maskable-{size}.png")


def main():
    brand = sys.argv[1] if len(sys.argv) > 1 else "yellow"
    write("brand/icon.svg", svg(brand))
    save(render(1024, brand, corner=0.22), "brand/icon.png")
    android(brand)
    apple(brand)
    windows(brand)
    web(brand)


if __name__ == "__main__":
    main()
