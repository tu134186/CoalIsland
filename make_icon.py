#!/usr/bin/env python3
"""生成煤球岛 App 图标（2048 超采样 → 1024）"""
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

S = 2048
OUT = 1024
cx, cy = S * 0.5, S * 0.555
ax, ay = S * 0.300, S * 0.292


def to_u8(a):
    return np.clip(a, 0, 255).astype(np.uint8)


# ---------- 背景 ----------
yy = np.linspace(0, 1, S)[:, None]
xx = np.linspace(0, 1, S)[None, :]

top = np.array([0x1F, 0x1F, 0x28], dtype=float)
bot = np.array([0x05, 0x05, 0x09], dtype=float)
bg = top * (1 - yy[..., None]) + bot * yy[..., None]
bg = np.repeat(bg, S, axis=1)

# 中心暖光
dist = np.sqrt((xx - 0.5) ** 2 + (yy - 0.22) ** 2)
glow = np.clip(1 - dist / 0.60, 0, 1) ** 2.2
glow = glow[..., None] * np.array([0x2B, 0x17, 0x10], dtype=float)
# 冷色边光
dist2 = np.sqrt((xx - 0.5) ** 2 + (yy - 0.95) ** 2)
glow2 = np.clip(1 - dist2 / 0.75, 0, 1) ** 2.5
glow2 = glow2[..., None] * np.array([0x08, 0x14, 0x1C], dtype=float)

img = Image.fromarray(to_u8(bg + glow + glow2), "RGB")

# ---------- 煤球轮廓 ----------
pts = []
N = 1440
for i in range(N):
    t = 2 * math.pi * i / N
    ux, uy = math.cos(t), math.sin(t)
    widen = 1.0 + 0.115 * uy      # 下宽上窄
    pts.append((cx + ax * ux * widen, cy + ay * uy))

mask = Image.new("L", (S, S), 0)
ImageDraw.Draw(mask).polygon(pts, fill=255)
mask = mask.filter(ImageFilter.GaussianBlur(S * 0.0015))

# ---------- 煤球填充（偏心径向渐变） ----------
dx = (xx * S - cx) / ax
dy = (yy * S - cy) / ay
rr = np.sqrt((dx + 0.34) ** 2 + (dy + 0.38) ** 2) / 1.55
rr = np.clip(rr, 0, 1)

c_hi = np.array([0x5A, 0x5A, 0x6A], dtype=float)
c_mid = np.array([0x26, 0x26, 0x30], dtype=float)
c_low = np.array([0x06, 0x06, 0x0A], dtype=float)

t1 = np.clip(rr / 0.45, 0, 1)[..., None]
t2 = np.clip((rr - 0.45) / 0.55, 0, 1)[..., None]
body = c_hi * (1 - t1) + c_mid * t1
body = body * (1 - t2) + c_low * t2

img.paste(Image.fromarray(to_u8(body), "RGB"), (0, 0), mask)

# ---------- 边缘光 ----------
edge = mask.filter(ImageFilter.MaxFilter(9 if S > 1000 else 5))
edge = Image.fromarray(np.array(edge) - np.array(mask))
rim = Image.new("RGB", (S, S), (150, 150, 175))
img.paste(rim, (0, 0), edge.point(lambda v: int(v * 0.55)))

# ---------- 顶部高光 ----------
hl = Image.new("L", (S, S), 0)
hld = ImageDraw.Draw(hl)
hld.ellipse(
    [cx - ax * 0.66, cy - ay * 0.80, cx + ax * 0.10, cy - ay * 0.38],
    fill=64,
)
hl = hl.filter(ImageFilter.GaussianBlur(S * 0.032))
hl = Image.fromarray(np.array(hl) & np.array(mask))  # 限制在身体内
img.paste(Image.new("RGB", (S, S), (255, 250, 244)), (0, 0), hl)

# ---------- 顶部边缘光 ----------
from PIL import ImageChops
rimtop = ImageChops.subtract(mask.point(lambda v: 255 if v > 40 else 0),
                             ImageChops.offset(mask.point(lambda v: 255 if v > 40 else 0), 0, int(S * 0.016)))
rimtop = rimtop.filter(ImageFilter.GaussianBlur(S * 0.003))
rimtop = Image.fromarray(np.array(rimtop) & np.array(mask))
img.paste(Image.new("RGB", (S, S), (210, 214, 226)), (0, 0), rimtop.point(lambda v: int(v * 0.55)))

# ---------- 煤渣颗粒 ----------
def dot(px, py, r, alpha, light=True):
    layer = Image.new("L", (S, S), 0)
    ImageDraw.Draw(layer).ellipse([px - r, py - r, px + r, py + r], fill=alpha)
    layer = layer.filter(ImageFilter.GaussianBlur(S * 0.004))
    layer = Image.fromarray(np.array(layer) & np.array(mask))
    color = (255, 255, 255) if light else (0, 0, 0)
    img.paste(Image.new("RGB", (S, S), color), (0, 0), layer)


dot(cx - ax * 0.52, cy + ay * 0.10, S * 0.016, 26)
dot(cx + ax * 0.58, cy + ay * 0.26, S * 0.022, 60)
dot(cx + ax * 0.30, cy - ay * 0.56, S * 0.011, 20)
dot(cx - ax * 0.66, cy - ay * 0.28, S * 0.013, 16)
dot(cx + ax * 0.62, cy - ay * 0.40, S * 0.010, 18)

# ---------- 腮红 ----------
blush = Image.new("L", (S, S), 0)
bd = ImageDraw.Draw(blush)
for sx in (-1, 1):
    px = cx + sx * ax * 0.50
    py = cy + ay * 0.36
    bd.ellipse([px - S * 0.055, py - S * 0.030, px + S * 0.055, py + S * 0.030], fill=95)
blush = blush.filter(ImageFilter.GaussianBlur(S * 0.022))
blush = Image.fromarray(np.array(blush) & np.array(mask))
img.paste(Image.new("RGB", (S, S), (255, 143, 163)), (0, 0), blush)

# ---------- 眼睛 ----------
EYE_W, EYE_H = ax * 0.400, ay * 0.452
eye_y = cy - ay * 0.03
for sx in (-1, 1):
    ex = cx + sx * ax * 0.285
    # 眼白
    e = Image.new("L", (S, S), 0)
    ImageDraw.Draw(e).ellipse(
        [ex - EYE_W / 2, eye_y - EYE_H / 2, ex + EYE_W / 2, eye_y + EYE_H / 2], fill=255
    )
    e = e.filter(ImageFilter.GaussianBlur(S * 0.0012))
    img.paste(Image.new("RGB", (S, S), (242, 238, 228)), (0, 0), e)

    # 瞳孔
    pr = EYE_W * 0.29
    py = eye_y + EYE_H * 0.10
    p = Image.new("L", (S, S), 0)
    ImageDraw.Draw(p).ellipse([ex - pr, py - pr, ex + pr, py + pr], fill=255)
    p = p.filter(ImageFilter.GaussianBlur(S * 0.0008))
    img.paste(Image.new("RGB", (S, S), (13, 13, 18)), (0, 0), p)

    # 瞳孔高光
    gr = EYE_W * 0.125
    gx, gy = ex - EYE_W * 0.17, py - EYE_H * 0.17
    g = Image.new("L", (S, S), 0)
    ImageDraw.Draw(g).ellipse([gx - gr, gy - gr, gx + gr, gy + gr], fill=245)
    g = g.filter(ImageFilter.GaussianBlur(S * 0.0006))
    img.paste(Image.new("RGB", (S, S), (255, 255, 255)), (0, 0), g)

# ---------- 呆毛 ----------
tuft = Image.new("L", (S, S), 0)
td = ImageDraw.Draw(tuft)
# 主呆毛：用实心多边形画一条平滑的锥形曲线（避免线段的珠串感）
def smooth_tuft(start, ctrl, end, w0, w1, n=80):
    left, right = [], []
    for i in range(n + 1):
        t = i / n
        px = (1 - t) ** 2 * start[0] + 2 * (1 - t) * t * ctrl[0] + t * t * end[0]
        py = (1 - t) ** 2 * start[1] + 2 * (1 - t) * t * ctrl[1] + t * t * end[1]
        # 切线
        dx = 2 * (1 - t) * (ctrl[0] - start[0]) + 2 * t * (end[0] - ctrl[0])
        dy = 2 * (1 - t) * (ctrl[1] - start[1]) + 2 * t * (end[1] - ctrl[1])
        ln = math.hypot(dx, dy) or 1.0
        nx, ny = -dy / ln, dx / ln
        w = (w0 * (1 - t) + w1 * t) / 2.0
        left.append((px + nx * w, py + ny * w))
        right.append((px - nx * w, py - ny * w))
    poly = left + right[::-1]
    td.polygon(poly, fill=255)
    # 圆头
    r = w1 / 2.0
    td.ellipse([end[0] - r, end[1] - r, end[0] + r, end[1] + r], fill=255)

smooth_tuft((cx + ax * 0.02, cy - ay * 0.975),
            (cx + ax * 0.13, cy - ay * 1.16),
            (cx - ax * 0.06, cy - ay * 1.21),
            S * 0.023, S * 0.007)

smooth_tuft((cx + ax * 0.19, cy - ay * 0.965),
            (cx + ax * 0.26, cy - ay * 1.02),
            (cx + ax * 0.28, cy - ay * 1.06),
            S * 0.012, S * 0.004)

tuft = tuft.filter(ImageFilter.GaussianBlur(S * 0.0012))
img.paste(Image.new("RGB", (S, S), (86, 86, 102)), (0, 0), tuft)

# ---------- 输出 ----------
img = img.resize((OUT, OUT), Image.LANCZOS)
img.save("/var/minis/workspace/islandpet/Resources/Assets.xcassets/AppIcon.appiconset/icon-1024.png")
print("saved", img.size)
