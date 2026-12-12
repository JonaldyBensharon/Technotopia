"""Generate consistent launcher and native splash assets for Technotopia.

Approved artwork:
- app_icon.png: complete launcher tile (rounded navy tile + white T + yellow bar)
- app_icon_foreground.png: mark artwork on a navy field; only the white/yellow
  mark is extracted for Android adaptive-icon foreground to avoid a double tile
  and to keep the mark inside Android's adaptive-icon safe area.
"""

from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
BRANDING = ROOT / "assets" / "branding"
ICON_SOURCE = BRANDING / "app_icon.png"
FOREGROUND_SOURCE = BRANDING / "app_icon_foreground.png"
ANDROID_RES = ROOT / "android" / "app" / "src" / "main" / "res"
IOS_ICONSET = ROOT / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
IOS_LAUNCH = ROOT / "ios" / "Runner" / "Assets.xcassets" / "LaunchImage.imageset"

NAVY = (25, 43, 60, 255)

ANDROID_SIZES = {
    "mipmap-mdpi/ic_launcher.png": 48,
    "mipmap-hdpi/ic_launcher.png": 72,
    "mipmap-xhdpi/ic_launcher.png": 96,
    "mipmap-xxhdpi/ic_launcher.png": 144,
    "mipmap-xxxhdpi/ic_launcher.png": 192,
}

IOS_SIZES = {
    "Icon-App-20x20@1x.png": 20,
    "Icon-App-20x20@2x.png": 40,
    "Icon-App-20x20@3x.png": 60,
    "Icon-App-29x29@1x.png": 29,
    "Icon-App-29x29@2x.png": 58,
    "Icon-App-29x29@3x.png": 87,
    "Icon-App-40x40@1x.png": 40,
    "Icon-App-40x40@2x.png": 80,
    "Icon-App-40x40@3x.png": 120,
    "Icon-App-60x60@2x.png": 120,
    "Icon-App-60x60@3x.png": 180,
    "Icon-App-76x76@1x.png": 76,
    "Icon-App-76x76@2x.png": 152,
    "Icon-App-83.5x83.5@2x.png": 167,
    "Icon-App-1024x1024@1x.png": 1024,
}


def load_square(path: Path) -> Image.Image:
    if not path.exists():
        raise FileNotFoundError(f"Aset ikon tidak ditemukan: {path}")
    image = Image.open(path).convert("RGBA")
    side = max(image.size)
    canvas = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    canvas.alpha_composite(image, ((side - image.width) // 2, (side - image.height) // 2))
    return canvas.resize((1024, 1024), Image.Resampling.LANCZOS)


def make_adaptive_foreground() -> Image.Image:
    """Extract and reduce only the T + yellow bar inside the adaptive safe zone."""
    source = load_square(FOREGROUND_SOURCE)
    pixels = source.load()
    points = []
    for y in range(source.height):
        for x in range(source.width):
            r, g, b, a = pixels[x, y]
            if a > 0 and not (r < 60 and g < 80 and b < 100):
                points.append((x, y))

    if not points:
        raise ValueError("Tidak ditemukan bentuk T dan aksen kuning pada aset foreground.")

    left = min(x for x, _ in points)
    top = min(y for _, y in points)
    right = max(x for x, _ in points) + 1
    bottom = max(y for _, y in points) + 1
    mark = source.crop((left, top, right, bottom))

    # Remove the navy source field while preserving anti-aliased white/yellow edges.
    mark_pixels = mark.load()
    for y in range(mark.height):
        for x in range(mark.width):
            r, g, b, a = mark_pixels[x, y]
            if r < 60 and g < 80 and b < 100:
                mark_pixels[x, y] = (0, 0, 0, 0)

    # Keep the mark comfortably smaller than the 2/3 adaptive-icon safe area.
    target_width = 350
    target_height = round(mark.height * target_width / mark.width)
    mark = mark.resize((target_width, target_height), Image.Resampling.LANCZOS)

    canvas = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
    canvas.alpha_composite(
        mark,
        ((1024 - target_width) // 2, (1024 - target_height) // 2),
    )
    return canvas


def main() -> None:
    master = load_square(ICON_SOURCE)
    adaptive_foreground = make_adaptive_foreground()

    # Android legacy launcher icons use the complete rounded-square tile.
    for relative_path, size in ANDROID_SIZES.items():
        target = ANDROID_RES / relative_path
        target.parent.mkdir(parents=True, exist_ok=True)
        master.resize((size, size), Image.Resampling.LANCZOS).save(target)

    # Android 8+ adaptive icon: navy is the background, T + yellow bar are foreground.
    drawable_dir = ANDROID_RES / "drawable-nodpi"
    drawable_dir.mkdir(parents=True, exist_ok=True)
    adaptive_foreground.save(drawable_dir / "ic_launcher_foreground.png")

    # Pre-Android 12 native splash: complete rounded tile on the cream background.
    master.resize((512, 512), Image.Resampling.LANCZOS).save(
        drawable_dir / "splash_icon.png"
    )

    # Android 12+ native splash: transparent mark on the explicitly navy icon background.
    adaptive_foreground.resize((432, 432), Image.Resampling.LANCZOS).save(
        drawable_dir / "splash_icon_android12.png"
    )

    # iOS launch storyboard uses the complete tile.
    IOS_LAUNCH.mkdir(parents=True, exist_ok=True)
    launch_manifest = IOS_LAUNCH / "Contents.json"
    if not launch_manifest.exists():
        backup_manifest = ROOT / "ios" / "Runner" / "Assets.xcassets" / "LaunchImage.imageset copy" / "Contents.json"
        if backup_manifest.exists():
            launch_manifest.write_text(backup_manifest.read_text(encoding="utf-8"), encoding="utf-8")
    for filename, size in (
        ("LaunchImage.png", 512),
        ("LaunchImage@2x.png", 1024),
        ("LaunchImage@3x.png", 1536),
    ):
        master.resize((size, size), Image.Resampling.LANCZOS).save(IOS_LAUNCH / filename)

    # iOS app icons must be opaque RGB images and live in the root AppIcon set.
    IOS_ICONSET.mkdir(parents=True, exist_ok=True)
    source_manifest = ROOT / "ios" / "Runner" / "Assets.xcassets" / "LaunchImage.imageset" / "AppIcon.appiconset" / "Contents.json"
    if source_manifest.exists():
        (IOS_ICONSET / "Contents.json").write_text(source_manifest.read_text(encoding="utf-8"), encoding="utf-8")
    for filename, size in IOS_SIZES.items():
        image = master.resize((size, size), Image.Resampling.LANCZOS)
        opaque = Image.new("RGB", image.size, NAVY[:3])
        opaque.paste(image, mask=image.getchannel("A"))
        opaque.save(IOS_ICONSET / filename)

    print("Ikon launcher dan aset native splash Android/iOS berhasil diperbarui.")


if __name__ == "__main__":
    main()