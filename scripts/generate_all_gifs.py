from pathlib import Path
import re
from PIL import Image

BASE_DIR = Path(__file__).resolve().parent
REPO_DIR = BASE_DIR.parent
MAPS_DIR = REPO_DIR / "maps"

FRAME_DURATION_MS = 1000
LOOP_FOREVER = 0  # 0 = loop forever

# Extract temperature from filenames like world_map_5.0.png
TEMP_RE = re.compile(r"_map_(\d+\.\d)\.png$")


def build_gif(folder: Path) -> None:
    pngs = sorted(folder.glob(f"{folder.name}_map_*.png"))

    # Sort by numeric temperature
    def temp_key(p: Path):
        m = TEMP_RE.search(p.name)
        return float(m.group(1)) if m else 9999.0

    pngs = sorted(pngs, key=temp_key)

    if not pngs:
        print(f"[WARN] No PNG found in {folder}")
        return

    frames = [Image.open(p).convert("P", palette=Image.Palette.ADAPTIVE) for p in pngs]

    gif_path = folder / f"{folder.name}_map_all.gif"
    if gif_path.exists():
        gif_path.unlink()

    frames[0].save(
        gif_path,
        save_all=True,
        append_images=frames[1:],
        duration=FRAME_DURATION_MS,  # ms per frame
        loop=LOOP_FOREVER,
        optimize=False,
        disposal=2,
    )

    print(f"[OK] GIF saved: {gif_path}  ({len(frames)} frames, {FRAME_DURATION_MS} ms/frame)")


if __name__ == "__main__":
    if not MAPS_DIR.exists():
        raise FileNotFoundError(f"Missing maps folder: {MAPS_DIR}")

    for sub in ["world", "us", "asia", "europe"]:
        folder = MAPS_DIR / sub
        if folder.is_dir():
            build_gif(folder)
        else:
            print(f"[WARN] Missing folder: {folder}")