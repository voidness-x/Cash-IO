"""Generates anti-aliased Cash-IO Circle-and-Dot (VaultOMark) launcher icons
in the default Lavender Obsidian theme (#0B0F17 / #9D8DF1 / #C4B5FD)
for Android, iOS, and Web.
"""

import math
import os
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# Default Cash-IO Lavender Obsidian theme palette
BG_OBSIDIAN = (11, 15, 23, 255)        # #0B0F17
BG_SURFACE = (20, 26, 38, 255)         # #141A26 subtle inner depth
ACCENT_LAVENDER = (157, 141, 241, 255) # #9D8DF1 primary ring
ACCENT_LIGHT = (196, 181, 253, 255)    # #C4B5FD highlight arc & center dot


def draw_rounded_arc(
    draw: ImageDraw.ImageDraw,
    cx: float,
    cy: float,
    radius: float,
    start_rad: float,
    sweep_rad: float,
    stroke_w: float,
    color: tuple[int, int, int, int],
) -> None:
    """Draws a smooth thick circular arc with crisp rounded endcaps using polyline + end circles."""
    steps = max(120, int(abs(sweep_rad) * 160))
    pts = []
    for i in range(steps + 1):
        ang = start_rad + sweep_rad * (i / steps)
        pts.append((cx + radius * math.cos(ang), cy + radius * math.sin(ang)))

    # Draw thick ribbon via overlapping circles along the arc for ultra-smooth uniform width
    cap_r = stroke_w / 2.0
    for x, y in pts:
        draw.ellipse((x - cap_r, y - cap_r, x + cap_r, y + cap_r), fill=color)


def render_cashio_icon(size: int, *, maskable_padding: bool = False, opaque_rgb: bool = False) -> Image.Image:
    """Renders the Cash-IO VaultOMark icon at 4x supersampling and downscales with LANCZOS."""
    scale = 4
    canvas_sz = size * scale
    img = Image.new("RGBA", (canvas_sz, canvas_sz), BG_OBSIDIAN)
    cx = cy = canvas_sz / 2.0

    # 1. Subtle radial ambient lavender halo behind the circle-and-dot mark
    halo = Image.new("RGBA", (canvas_sz, canvas_sz), (0, 0, 0, 0))
    hdraw = ImageDraw.Draw(halo)
    halo_r = canvas_sz * (0.36 if maskable_padding else 0.42)
    hdraw.ellipse(
        (cx - halo_r, cy - halo_r, cx + halo_r, cy + halo_r),
        fill=(157, 141, 241, 52),
    )
    halo = halo.filter(ImageFilter.GaussianBlur(radius=canvas_sz * 0.11))
    img = Image.alpha_composite(img, halo)

    # 2. Subtle inner circular vault disc for depth
    disc_layer = Image.new("RGBA", (canvas_sz, canvas_sz), (0, 0, 0, 0))
    ddraw = ImageDraw.Draw(disc_layer)
    mark_fraction = 0.50 if maskable_padding else 0.62
    mark_size = canvas_sz * mark_fraction
    stroke_w = mark_size * 0.14
    ring_radius = (mark_size - stroke_w) / 2.0

    disc_r = ring_radius + stroke_w * 0.85
    ddraw.ellipse(
        (cx - disc_r, cy - disc_r, cx + disc_r, cy + disc_r),
        fill=(20, 26, 38, 175),
        outline=(157, 141, 241, 36),
        width=max(2, int(canvas_sz * 0.006)),
    )
    img = Image.alpha_composite(img, disc_layer)

    # 3. Crisp VaultOMark ring arcs + center focal dot (matching lib/core/widgets/cashio_logo.dart)
    mark_layer = Image.new("RGBA", (canvas_sz, canvas_sz), (0, 0, 0, 0))
    mdraw = ImageDraw.Draw(mark_layer)

    # 250-degree main lavender arc with crisp breathing gaps at both ends
    draw_rounded_arc(
        mdraw, cx, cy, ring_radius,
        start_rad=0.48, sweep_rad=4.34,
        stroke_w=stroke_w, color=ACCENT_LAVENDER,
    )

    # 52-degree luminous highlight arc separated cleanly from the main arc
    draw_rounded_arc(
        mdraw, cx, cy, ring_radius,
        start_rad=5.32, sweep_rad=0.88,
        stroke_w=stroke_w, color=ACCENT_LIGHT,
    )

    # Center focal pivot dot
    dot_r = stroke_w * 0.68
    mdraw.ellipse(
        (cx - dot_r, cy - dot_r, cx + dot_r, cy + dot_r),
        fill=ACCENT_LIGHT,
    )

    # Soft glow under the mark
    mark_glow = mark_layer.filter(ImageFilter.GaussianBlur(radius=canvas_sz * 0.018))
    img = Image.alpha_composite(img, mark_glow)
    img = Image.alpha_composite(img, mark_layer)

    out = img.resize((size, size), Image.Resampling.LANCZOS)
    if opaque_rgb:
        return out.convert("RGB")
    return out


def main() -> None:
    # Master asset
    master_dir = os.path.join(ROOT, "assets", "images")
    os.makedirs(master_dir, exist_ok=True)
    master = render_cashio_icon(1024, maskable_padding=False, opaque_rgb=True)
    master.save(os.path.join(master_dir, "cashio_app_icon.png"), "PNG")
    print("Generated assets/images/cashio_app_icon.png")

    # Android mipmaps
    android_sizes = {
        "mipmap-mdpi": 48,
        "mipmap-hdpi": 72,
        "mipmap-xhdpi": 96,
        "mipmap-xxhdpi": 144,
        "mipmap-xxxhdpi": 192,
    }
    for folder, sz in android_sizes.items():
        path = os.path.join(ROOT, "android", "app", "src", "main", "res", folder, "ic_launcher.png")
        os.makedirs(os.path.dirname(path), exist_ok=True)
        render_cashio_icon(sz, maskable_padding=False, opaque_rgb=False).save(path, "PNG")
        print(f"Generated android/.../{folder}/ic_launcher.png ({sz}x{sz})")

    # iOS AppIcon.appiconset (strictly opaque RGB, no alpha)
    ios_dir = os.path.join(ROOT, "ios", "Runner", "Assets.xcassets", "AppIcon.appiconset")
    ios_specs = [
        ("Icon-App-20x20@1x.png", 20),
        ("Icon-App-20x20@2x.png", 40),
        ("Icon-App-20x20@3x.png", 60),
        ("Icon-App-29x29@1x.png", 29),
        ("Icon-App-29x29@2x.png", 58),
        ("Icon-App-29x29@3x.png", 87),
        ("Icon-App-40x40@1x.png", 40),
        ("Icon-App-40x40@2x.png", 80),
        ("Icon-App-40x40@3x.png", 120),
        ("Icon-App-60x60@2x.png", 120),
        ("Icon-App-60x60@3x.png", 180),
        ("Icon-App-76x76@1x.png", 76),
        ("Icon-App-76x76@2x.png", 152),
        ("Icon-App-83.5x83.5@2x.png", 167),
        ("Icon-App-1024x1024@1x.png", 1024),
    ]
    for filename, sz in ios_specs:
        path = os.path.join(ios_dir, filename)
        render_cashio_icon(sz, maskable_padding=False, opaque_rgb=True).save(path, "PNG")
    print(f"Generated {len(ios_specs)} iOS AppIcon PNGs")

    # Web icons + favicon
    web_dir = os.path.join(ROOT, "web")
    web_icons = os.path.join(web_dir, "icons")
    os.makedirs(web_icons, exist_ok=True)
    render_cashio_icon(64, maskable_padding=False, opaque_rgb=False).save(
        os.path.join(web_dir, "favicon.png"), "PNG"
    )
    render_cashio_icon(192, maskable_padding=False, opaque_rgb=False).save(
        os.path.join(web_icons, "Icon-192.png"), "PNG"
    )
    render_cashio_icon(512, maskable_padding=False, opaque_rgb=False).save(
        os.path.join(web_icons, "Icon-512.png"), "PNG"
    )
    render_cashio_icon(192, maskable_padding=True, opaque_rgb=True).save(
        os.path.join(web_icons, "Icon-maskable-192.png"), "PNG"
    )
    render_cashio_icon(512, maskable_padding=True, opaque_rgb=True).save(
        os.path.join(web_icons, "Icon-maskable-512.png"), "PNG"
    )
    print("Generated web/favicon.png & web/icons/Icon-*.png")


if __name__ == "__main__":
    main()
