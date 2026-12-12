"""Generate aset ikon aplikasi Technotopia (Android mipmap + iOS AppIcon).

Desain: latar krem penuh, kotak navy membulat di tengah, huruf T putih
secara geometris, dan aksen oranye di bawahnya. Master dirender pada
resolusi tinggi lalu diperkecil agar tepi tetap halus.
"""

from pathlib import Path

from PIL import Image, ImageDraw

# Palet merek Technotopia (lib/utils/app_colors.dart)
CREAM = (255, 253, 208, 255)  # 0xFFFFFDD0 background
NAVY = (24, 43, 58, 255)  # 0xFF182B3A primary
WHITE = (255, 255, 255, 255)  # 0xFFFFFFFF onPrimary
ORANGE = (249, 194, 60, 255)  # 0xFFF9C23C coin

BASE = 1024
SUPERSAMPLE = 4

REPO_ROOT = Path(__file__).resolve().parents[1]
ANDROID_RES = REPO_ROOT / "android" / "app" / "src" / "main" / "res"
IOS_ICONSET = (
    REPO_ROOT / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
)
MASTER_PATH = REPO_ROOT / "assets" / "icon" / "app_icon.png"

# Ukuran piksel per nama berkas Android
ANDROID_TARGETS = {
    "mipmap-mdpi/ic_launcher.png": 48,
    "mipmap-hdpi/ic_launcher.png": 72,
    "mipmap-xhdpi/ic_launcher.png": 96,
    "mipmap-xxhdpi/ic_launcher.png": 144,
    "mipmap-xxxhdpi/ic_launcher.png": 192,
}

# Ukuran piksel per nama berkas iOS (sesuai Contents.json)
IOS_TARGETS = {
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


def render_master() -> Image.Image:
    """Render master 1024x1024 dengan supersampling lalu perkecil."""
    size = BASE * SUPERSAMPLE
    s = SUPERSAMPLE  # penskalaan koordinat desain

    img = Image.new("RGBA", (size, size), CREAM)
    draw = ImageDraw.Draw(img)

    # Kotak navy membulat di tengah (sisi 640, radius 140 pada kanvas 1024)
    navy = 192 * s
    side = 640 * s
    radius = 140 * s
    draw.rounded_rectangle(
        [navy, navy, navy + side, navy + side], radius=radius, fill=NAVY
    )

    # Komposisi T + aksen dipusatkan vertikal di dalam kotak navy
    bar_h = 72 * s
    stem_w = 72 * s
    stem_h = 210 * s
    gap = 40 * s
    accent_h = 36 * s
    total_h = bar_h + stem_h + gap + accent_h
    center = 512 * s
    top = center - total_h // 2

    # Bilah horizontal huruf T
    top_bar_w = 300 * s
    draw.rounded_rectangle(
        [center - top_bar_w // 2, top, center + top_bar_w // 2, top + bar_h],
        radius=12 * s,
        fill=WHITE,
    )

    # Batang vertikal huruf T
    stem_top = top + bar_h
    draw.rounded_rectangle(
        [center - stem_w // 2, stem_top, center + stem_w // 2, stem_top + stem_h],
        radius=12 * s,
        fill=WHITE,
    )

    # Aksen oranye di bawah huruf T
    accent_top = stem_top + stem_h + gap
    accent_w = 170 * s
    draw.rounded_rectangle(
        [
            center - accent_w // 2,
            accent_top,
            center + accent_w // 2,
            accent_top + accent_h,
        ],
        radius=18 * s,
        fill=ORANGE,
    )

    return img.resize((BASE, BASE), Image.LANCZOS)


def save_targets(master: Image.Image) -> None:
    """Simpan master dan seluruh ukuran target Android/iOS."""
    MASTER_PATH.parent.mkdir(parents=True, exist_ok=True)
    master.save(MASTER_PATH)
    print(f"master: {MASTER_PATH.relative_to(REPO_ROOT)}")

    for rel, px in ANDROID_TARGETS.items():
        path = ANDROID_RES / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        master.resize((px, px), Image.LANCZOS).save(path)
        print(f"android {px:>4}px: {rel}")

    # iOS menolak kanal alpha, jadi simpan sebagai RGB murni
    for name, px in IOS_TARGETS.items():
        path = IOS_ICONSET / name
        rgb = master.resize((px, px), Image.LANCZOS).convert("RGB")
        rgb.save(path)
        print(f"ios     {px:>4}px: {name}")


def main() -> None:
    master = render_master()
    save_targets(master)
    print("Selesai.")


if __name__ == "__main__":
    main()
