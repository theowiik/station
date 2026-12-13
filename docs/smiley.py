# Prints the smiley as an n by n pixel ball in SVG, like paintFace in Smiley.qml.
# Usage: python3 smiley.py <skin #rrggbb> <ink #rrggbb> [n]
# At 16 pixels the eyes slant and it looks angry. 14 is friendly.
import math
import sys


def rgb(hex_color):
    h = hex_color.lstrip("#")
    return tuple(int(h[i : i + 2], 16) / 255 for i in (0, 2, 4))


def on_feature(x, y, half):
    """Whether (x, y) on the face, -1 to 1 with y down, is an eye or the mouth."""
    for ex in (-0.28, 0.28):
        dx = (x - ex) / 0.1
        dy = (y + 0.28) / 0.24
        if dx * dx + dy * dy <= 1:
            return True
    angle = math.atan2(y, x)
    if abs(math.hypot(x, y) - 0.6) <= half and 0.436 <= angle <= 2.705:
        return True
    ax = abs(x)
    if math.hypot(ax - 0.544, y - 0.254) <= half:
        return True
    t = max(0, min(1, ((ax - 0.48) * 0.12 + (y - 0.2) * 0.11) / 0.0265))
    return math.hypot(ax - 0.48 - 0.12 * t, y - 0.2 - 0.11 * t) <= half


def pixel(i, j, n, skin, ink):
    """The color of pixel (i, j) as 0-255 values, or None outside the ball."""
    u = (i + 0.5) / n * 2 - 1
    v = (j + 0.5) / n * 2 - 1
    r2 = u * u + v * v
    if r2 > 1:
        return None
    z = math.sqrt(1 - r2)
    if on_feature(u, v, max(0.05, 1.1 / n)):
        color = ink
    else:
        light = max(0, -0.45 * u - 0.55 * v + 0.7 * z)
        shade = round((0.75 + 0.25 * light) * 10) / 10
        spot = -0.45 * u - 0.6 * v + 0.661 * z
        shine = 0.25 if spot > 0.993 else 0.12 if spot > 0.975 else 0
        color = [c * shade + (1 - c * shade) * shine for c in skin]
    return tuple(round(c * 255) for c in color)


def svg(n, skin, ink):
    print(
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {n} {n}" '
        'shape-rendering="crispEdges">'
    )
    for j in range(n):
        i = 0
        while i < n:
            color = pixel(i, j, n, skin, ink)
            w = 1
            while i + w < n and pixel(i + w, j, n, skin, ink) == color:
                w += 1
            if color:
                fill = "#%02x%02x%02x" % color
                print(f'<rect x="{i}" y="{j}" width="{w}" height="1" fill="{fill}"/>')
            i += w
    print("</svg>")


def main():
    skin, ink = rgb(sys.argv[1]), rgb(sys.argv[2])
    n = int(sys.argv[3]) if len(sys.argv) > 3 else 14
    svg(n, skin, ink)


main()
