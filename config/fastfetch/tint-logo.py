#!/usr/bin/env python3
"""Tint the gold metallic half of the Fastfetch logo to match a target #RRGGBB accent color."""

import colorsys
import os
import sys
import tempfile

from PIL import Image


def parse_hex(color: str) -> tuple[float, float, float]:
    c = color.strip().lstrip("#")
    if len(c) != 6:
        raise ValueError(f"Expected 6-digit hex color, got: {color!r}")
    return int(c[0:2], 16) / 255.0, int(c[2:4], 16) / 255.0, int(c[4:6], 16) / 255.0


def tint_numpy(im: Image.Image, th: float, ts: float) -> Image.Image:
    import numpy as np

    arr = np.asarray(im, dtype=np.float32) / 255.0
    r, g, b = arr[..., 0], arr[..., 1], arr[..., 2]

    cmax = np.maximum(np.maximum(r, g), b)
    cmin = np.minimum(np.minimum(r, g), b)
    delta = cmax - cmin

    s = np.where(cmax > 1e-6, delta / np.maximum(cmax, 1e-6), 0.0)
    v = cmax

    # Smooth mask isolating the gold half while leaving grey/silver metal & outer ring untouched
    weight = np.clip((s - 0.10) / 0.16, 0.0, 1.0)
    s_new = np.clip(s * (ts / 0.55), 0.0, 0.92)
    h_new = np.full_like(s, th)

    i = np.floor(h_new * 6.0).astype(np.int32)
    f = (h_new * 6.0) - i
    p = v * (1.0 - s_new)
    q = v * (1.0 - s_new * f)
    t = v * (1.0 - s_new * (1.0 - f))
    i = i % 6

    nr = np.select([i == 0, i == 1, i == 2, i == 3, i == 4, i == 5], [v, q, p, p, t, v])
    ng = np.select([i == 0, i == 1, i == 2, i == 3, i == 4, i == 5], [t, v, v, q, p, p])
    nb = np.select([i == 0, i == 1, i == 2, i == 3, i == 4, i == 5], [p, p, t, v, v, q])

    out = np.empty_like(arr)
    out[..., 0] = r * (1.0 - weight) + nr * weight
    out[..., 1] = g * (1.0 - weight) + ng * weight
    out[..., 2] = b * (1.0 - weight) + nb * weight

    return Image.fromarray((np.clip(out, 0.0, 1.0) * 255.0).astype(np.uint8), "RGB")


def tint_pure_pil(im: Image.Image, th: float, ts: float) -> Image.Image:
    out = im.copy()
    px = out.load()
    w, h = out.size
    sat_scale = ts / 0.55
    for y in range(h):
        for x in range(w):
            r, g, b = px[x, y]
            rf, gf, bf = r / 255.0, g / 255.0, b / 255.0
            _, s, v = colorsys.rgb_to_hsv(rf, gf, bf)
            if s <= 0.10:
                continue
            weight = min(1.0, (s - 0.10) / 0.16)
            s_new = min(0.92, max(0.0, s * sat_scale))
            nr, ng, nb = colorsys.hsv_to_rgb(th, s_new, v)
            inv = 1.0 - weight
            px[x, y] = (
                int((rf * inv + nr * weight) * 255.0 + 0.5),
                int((gf * inv + ng * weight) * 255.0 + 0.5),
                int((bf * inv + nb * weight) * 255.0 + 0.5),
            )
    return out


def main() -> int:
    if len(sys.argv) != 4:
        print(f"Usage: {sys.argv[0]} <source.png> <#RRGGBB> <output.png>", file=sys.stderr)
        return 2

    src_path, hex_color, dst_path = sys.argv[1], sys.argv[2], sys.argv[3]
    tr, tg, tb = parse_hex(hex_color)
    th, ts, _ = colorsys.rgb_to_hsv(tr, tg, tb)

    im = Image.open(src_path).convert("RGB")
    try:
        res = tint_numpy(im, th, ts)
    except ImportError:
        res = tint_pure_pil(im, th, ts)

    dst_dir = os.path.dirname(os.path.abspath(dst_path))
    os.makedirs(dst_dir, exist_ok=True)
    fd, tmp_path = tempfile.mkstemp(prefix=".logo-", suffix=".png", dir=dst_dir)
    os.close(fd)
    try:
        res.save(tmp_path, format="PNG")
        os.replace(tmp_path, dst_path)
    except Exception:
        if os.path.exists(tmp_path):
            os.unlink(tmp_path)
        raise
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
