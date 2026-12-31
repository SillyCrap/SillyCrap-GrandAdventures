"""Compare actual native imported foliage data and native rendered frames."""
from pathlib import Path
import argparse
import math
import numpy as np
from PIL import Image


def load(path, mode):
    return np.array(Image.open(path).convert(mode), dtype=np.float32)


def psnr(delta):
    return 20 * math.log10(255 / math.sqrt(max(1e-20, np.square(delta).mean())))


def texture(a, b):
    if a.shape != b.shape:
        raise ValueError("different source atlas size")
    old, new = a[:, :, 3] >= 115, b[:, :, 3] >= 115
    d = np.abs(a - b)
    return dict(mae=float(d.mean()), psnr=psnr(d), alpha_mae=float(d[:, :, 3].mean()),
                coverage_old=float(old.mean()), coverage_new=float(new.mean()),
                alpha_cutoff_disagreement=float((old != new).mean()),
                opaque_rgb_mae=float(d[:, :, :3][old & new].mean()))


def render(a, b):
    if a.shape != b.shape:
        raise ValueError("different native rendered size")
    colors, counts = np.unique(a.reshape(-1, 3), axis=0, return_counts=True)
    sky = colors[counts.argmax()]
    old, new = np.max(np.abs(a - sky), axis=2) > 1, np.max(np.abs(b - sky), axis=2) > 1
    d = np.abs(a - b)
    union = d[old | new]
    return dict(foreground_old=float(old.mean()), foreground_new=float(new.mean()),
                silhouette_disagreement=float((old != new).mean()),
                foreground_rgb_mae=float(union.mean()), foreground_psnr=psnr(union),
                full_psnr=psnr(d))


def main():
    p = argparse.ArgumentParser()
    p.add_argument("captures", type=Path, help="folder containing baseline/candidate/astc/close-baseline/close-candidate")
    args = p.parse_args()
    root = args.captures
    for n in ("plants-data", "old_leaves-data"):
        a = load(root / "baseline" / (n + ".png"), "RGBA")
        for kind in ("candidate", "astc"):
            result = texture(a, load(root / kind / (n + ".png"), "RGBA"))
            print(n, kind, result)
            assert result["alpha_cutoff_disagreement"] < .001 and result["opaque_rgb_mae"] < 2
    for n in ("plants-view", "old-view"):
        result = render(load(root / "close-baseline" / (n + ".png"), "RGB"),
                        load(root / "close-candidate" / (n + ".png"), "RGB"))
        print(n, "close", result)
        assert result["silhouette_disagreement"] < .001 and result["foreground_rgb_mae"] < 2


if __name__ == "__main__":
    main()