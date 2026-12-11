# Prints Station as an n by n pixel ball, like paintFace in StationSmiley.qml:
# half blocks for the terminal, an SVG with --svg, or spinning with --spin.
# Usage: python3 station-smiley.py [--svg|--spin] <skin #rrggbb> <ink #rrggbb> [n]
# --spin fills the terminal and ignores n.
# At 16 pixels his eyes slant and he looks angry. 14 is friendly.
import math
import select
import shutil
import sys
import termios
import tty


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


def pixel(i, j, n, skin, ink, yaw=0.0):
    """The color of pixel (i, j) as 0-255 values, or None outside the ball.
    yaw turns him sideways; like the greeter, he has a face on the back too."""
    u = (i + 0.5) / n * 2 - 1
    v = (j + 0.5) / n * 2 - 1
    r2 = u * u + v * v
    if r2 > 1:
        return None
    z = math.sqrt(1 - r2)
    x1 = u * math.cos(yaw) - z * math.sin(yaw)
    z1 = u * math.sin(yaw) + z * math.cos(yaw)
    if on_feature(x1 if z1 > 0 else -x1, v, max(0.05, 1.1 / n)):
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


def frame(n, skin, ink, yaw=0.0):
    """The terminal lines, two pixels per character."""
    lines = []
    for j in range(0, n, 2):
        line = ""
        for i in range(n):
            top = pixel(i, j, n, skin, ink, yaw)
            bottom = pixel(i, j + 1, n, skin, ink, yaw)
            if top and bottom:
                line += "\x1b[38;2;%d;%d;%dm\x1b[48;2;%d;%d;%dm▀" % (top + bottom)
            elif top:
                line += "\x1b[49;38;2;%d;%d;%dm▀" % top
            elif bottom:
                line += "\x1b[49;38;2;%d;%d;%dm▄" % bottom
            else:
                line += "\x1b[0m "
        lines.append(line + "\x1b[0m")
    return lines


def spin(skin, ink):
    """Spins him, centered, until a key is pressed."""
    fd = sys.stdin.fileno()
    old = termios.tcgetattr(fd)
    size = None
    yaw = 0.0
    try:
        tty.setcbreak(fd)
        # Alternate screen, so the scrollback comes back afterwards.
        sys.stdout.write("\x1b[?1049h\x1b[?25l")
        while True:
            cols, rows = shutil.get_terminal_size()
            if (cols, rows) != size:
                size = (cols, rows)
                sys.stdout.write("\x1b[2J")
            # Half of what fits, but at least 14 pixels where there's room.
            fit = min(cols, rows * 2)
            n = min(fit, max(14, fit // 2)) // 2 * 2
            top = (rows - n // 2) // 2 + 1
            left = (cols - n) // 2 + 1
            for k, line in enumerate(frame(n, skin, ink, yaw)):
                sys.stdout.write("\x1b[%d;%dH%s" % (top + k, left, line))
            sys.stdout.flush()
            if select.select([sys.stdin], [], [], 1 / 30)[0]:
                sys.stdin.read(1)
                break
            yaw += 2 * math.pi / 90
    except KeyboardInterrupt:
        pass
    finally:
        termios.tcsetattr(fd, termios.TCSADRAIN, old)
        sys.stdout.write("\x1b[?25h\x1b[?1049l")
        sys.stdout.flush()


def main():
    args = sys.argv[1:]
    mode = args.pop(0) if args[:1] in (["--svg"], ["--spin"]) else None
    skin, ink = rgb(args[0]), rgb(args[1])
    n = int(args[2]) if len(args) > 2 else 14
    if mode == "--svg":
        svg(n, skin, ink)
    elif mode == "--spin":
        spin(skin, ink)
    else:
        print("\n".join(frame(n, skin, ink)))


main()
