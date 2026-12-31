#!/usr/bin/env python3
"""NetTara simgesini bütün platformlar için üretir.

    python3 brand/make_icons.py

Kaynak çizim bu dosyadaki dört noktadır (`NtLogo` ile aynı): çizgi N harfini
yazar, uçlardaki iki renkli nokta haritadaki kamera ve seçili cihazdır.
Renkler `lib/ui/design/nt_colors.dart` ile aynı tutulur. Yalnız Pillow
gerekir.
"""

import json
from pathlib import Path

from PIL import Image, ImageDraw

FIELD = "#12264A"
LINE = "#F3F7FF"
SKY = "#63C7FF"
CORAL = "#FF7E5F"
ROOT = Path(__file__).resolve().parent.parent

# İşaret birim karededir; y aşağı doğru artar.
POINTS = [(0.17, 0.83), (0.17, 0.17), (0.83, 0.83), (0.83, 0.17)]
COLORS = [SKY, LINE, LINE, CORAL]
STROKE = 0.12
DOT = 0.16
GAP = 0.2  # noktanın çevresindeki boşlukla birlikte yarıçapı


def render(size, mark=0.66, corner=0.0, margin=0.0):
    """Tek bir kare simge. `corner` ve `margin` kenara oranlıdır."""
    scale = 8 if size < 128 else 4
    s = size * scale
    image = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    inset = s * margin
    draw.rounded_rectangle(
        (inset, inset, s - inset - 1, s - inset - 1), s * corner, fill=FIELD
    )
    side = (s - 2 * inset) * mark
    origin = (s - side) / 2
    points = [(origin + x * side, origin + y * side) for x, y in POINTS]
    small = size < 40
    # Küçük boyda boşluk ve ince çizgi kaybolur: çizgi kalınlaşır.
    draw.line(points, fill=LINE, width=round((0.16 if small else STROKE) * side))

    def dot(center, radius, color):
        x, y = center
        r = radius * side
        draw.ellipse((x - r, y - r, x + r, y + r), fill=color)

    for center, color in zip(points, COLORS):
        if not small:
            dot(center, GAP, FIELD)
        dot(center, 0.19 if small else DOT, color)
    return image.resize((size, size), Image.LANCZOS)


def save(image, path, opaque=False):
    path = ROOT / path
    path.parent.mkdir(parents=True, exist_ok=True)
    (image.convert("RGB") if opaque else image).save(path, optimize=True)


def shapes(side, origin):
    """Vektör çizimleri için çizgi ve daireler: (x, y, yarıçap, renk)."""
    points = [(origin + x * side, origin + y * side) for x, y in POINTS]
    circles = []
    for (x, y), color in zip(points, COLORS):
        circles.append((x, y, GAP * side, None))
        circles.append((x, y, DOT * side, color))
    return points, circles


def svg():
    side = 0.66 * 512
    points, circles = shapes(side, (512 - side) / 2)
    line = " ".join(f"{x:.2f},{y:.2f}" for x, y in points)
    dots = "\n".join(
        f'  <circle cx="{x:.2f}" cy="{y:.2f}" r="{r:.2f}" fill="{color or FIELD}"/>'
        for x, y, r, color in circles
    )
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">\n'
        f'  <rect width="512" height="512" rx="112" fill="{FIELD}"/>\n'
        f'  <polyline points="{line}" fill="none" stroke="{LINE}" '
        f'stroke-width="{STROKE * side:.2f}" stroke-linejoin="round"/>\n'
        f"{dots}\n</svg>\n"
    )


def vector(mono=False, box=108, side=54):
    """Android vektörü. Uyarlanır simgede güvenli alan ortadaki 66 dp'dir."""
    points, circles = shapes(side, (box - side) / 2)
    parts = []
    if mono:
        # Tek renkte boşluk çizilemez; çizgi noktaların kenarında biter.
        segments = []
        for (x0, y0), (x1, y1) in zip(points, points[1:]):
            length = ((x1 - x0) ** 2 + (y1 - y0) ** 2) ** 0.5
            k = GAP * side / length
            dx, dy = (x1 - x0) * k, (y1 - y0) * k
            segments.append(
                f"M{x0 + dx:.3f},{y0 + dy:.3f}L{x1 - dx:.3f},{y1 - dy:.3f}"
            )
        path = "".join(segments)
    else:
        path = "M" + "L".join(f"{x:.3f},{y:.3f}" for x, y in points)
    line = "#FFFFFFFF" if mono else LINE
    parts.append(
        f'    <path android:pathData="{path}" android:strokeColor="{line}"\n'
        f'        android:strokeWidth="{STROKE * side:.3f}" '
        'android:strokeLineJoin="round"/>'
    )
    for x, y, r, color in circles:
        if mono and color is None:
            continue
        fill = "#FFFFFFFF" if mono else (color or FIELD)
        data = (
            f"M{x - r:.3f},{y:.3f}a{r:.3f},{r:.3f} 0 1,0 {2 * r:.3f},0"
            f"a{r:.3f},{r:.3f} 0 1,0 {-2 * r:.3f},0z"
        )
        parts.append(f'    <path android:fillColor="{fill}" android:pathData="{data}"/>')
    return (
        '<?xml version="1.0" encoding="utf-8"?>\n'
        "<!-- brand/make_icons.py üretir, elle değiştirme. -->\n"
        '<vector xmlns:android="http://schemas.android.com/apk/res/android"\n'
        f'    android:width="{box}dp" android:height="{box}dp"\n'
        f'    android:viewportWidth="{box}" android:viewportHeight="{box}">\n'
        + "\n".join(parts)
        + "\n</vector>\n"
    )


def write(path, text):
    path = ROOT / path
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8")


def android():
    res = Path("android/app/src/main/res")
    for name, size in [
        ("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192),
    ]:
        save(render(size, corner=0.22), res / f"mipmap-{name}/ic_launcher.png")
    write(res / "drawable/ic_launcher_foreground.xml", vector())
    write(res / "drawable/ic_launcher_monochrome.xml", vector(mono=True))
    write(res / "drawable/launch_mark.xml", vector(box=120, side=100))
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
        f'    <color name="brand">{FIELD}</color>\n</resources>\n',
    )


def apple():
    base = Path("ios/Runner/Assets.xcassets/AppIcon.appiconset")
    for item in json.loads((ROOT / base / "Contents.json").read_text())["images"]:
        points = float(item["size"].split("x")[0])
        pixels = round(points * int(item["scale"][0]))
        # App Store saydam simgeyi geri çevirir; köşeyi iOS kendisi yuvarlar.
        save(render(pixels), base / item["filename"], opaque=True)
    base = Path("macos/Runner/Assets.xcassets/AppIcon.appiconset")
    for size in (16, 32, 64, 128, 256, 512, 1024):
        save(
            render(size, corner=0.18, margin=0.09 if size > 32 else 0.03),
            base / f"app_icon_{size}.png",
        )


def windows():
    sizes = [16, 20, 24, 32, 40, 48, 64, 128, 256]
    images = [render(s, mark=0.72 if s < 40 else 0.66, corner=0.18) for s in sizes]
    images[-1].save(
        ROOT / "windows/runner/resources/app_icon.ico",
        sizes=[(s, s) for s in sizes],
        append_images=images[:-1],
    )


def web():
    save(render(32, mark=0.72, corner=0.18), "web/favicon.png")
    for size in (192, 512):
        save(render(size, corner=0.2), f"web/icons/Icon-{size}.png")
        save(render(size, mark=0.56), f"web/icons/Icon-maskable-{size}.png")


def main():
    write("brand/icon.svg", svg())
    save(render(1024, corner=0.22), "brand/icon.png")
    android()
    apple()
    windows()
    web()


if __name__ == "__main__":
    main()
