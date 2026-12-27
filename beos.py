"""Draw the images of the BeOS controls.

    python3 beos.py <colors.json> <output directory>

The shapes are those of the Interface Kit of the Olo desktop
(https://github.com/benmyles/olo, crates/kit/src/widgets): the push button,
the text field, the drop down field with its mark, the slanted folder tabs
of its tab view, and the check box with its marks. The colors come from scheme.nix. The script uses the Python
standard library alone, thus the build needs no image library.

A slant gets the antialiasing of Olo: each pixel takes the part of its area
that the polygon covers, from 8 by 8 samples.
"""

import json
import struct
import sys
import zlib
from pathlib import Path

SAMPLES = 8


def rgba(color):
    h = color.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


def mix(a, b, t):
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


class Canvas:
    def __init__(self, width, height):
        self.width = width
        self.height = height
        self.pixels = [[(0, 0, 0, 0)] * width for _ in range(height)]

    def blend(self, x, y, color, cover):
        if not (0 <= x < self.width and 0 <= y < self.height) or cover <= 0:
            return
        sr, sg, sb, sa = color
        a = sa / 255 * cover
        dr, dg, db, da = self.pixels[y][x]
        da /= 255
        oa = a + da * (1 - a)
        if oa == 0:
            return
        mixc = lambda s, d: round((s * a + d * da * (1 - a)) / oa)
        self.pixels[y][x] = (mixc(sr, dr), mixc(sg, dg), mixc(sb, db), round(oa * 255))

    def rect(self, l, t, r, b, color):
        """Fill the pixels from (l, t) to (r, b), r and b not included."""
        for y in range(max(t, 0), min(b, self.height)):
            for x in range(max(l, 0), min(r, self.width)):
                self.blend(x, y, color, 1)

    def vgradient(self, l, t, r, b, top, bottom):
        rows = b - t
        for y in range(t, b):
            k = (y - t) / (rows - 1) if rows > 1 else 0
            self.rect(l, y, r, y + 1, mix(top, bottom, k))

    def frame(self, l, t, r, b, color):
        self.rect(l, t, r, t + 1, color)
        self.rect(l, b - 1, r, b, color)
        self.rect(l, t + 1, l + 1, b - 1, color)
        self.rect(r - 1, t + 1, r, b - 1, color)

    def bevel(self, l, t, r, b, light, dark):
        """The light on top and left, the dark on bottom and right, as Olo
        draws a bevel: the dark has the two corners at the ends."""
        self.rect(l, t, r - 1, t + 1, light)
        self.rect(l, t + 1, l + 1, b - 1, light)
        self.rect(l, b - 1, r, b, dark)
        self.rect(r - 1, t, r, b - 1, dark)

    def polygon(self, points, color):
        """Fill a convex polygon. The points are on the edges of pixels."""
        xs = [p[0] for p in points]
        ys = [p[1] for p in points]
        n = len(points)
        edges = [(points[i], points[(i + 1) % n]) for i in range(n)]
        # The sign of the area gives the side of each edge that is inside.
        area = sum(a[0] * b[1] - b[0] * a[1] for a, b in edges)
        sign = 1 if area > 0 else -1
        for y in range(max(int(min(ys)), 0), min(int(max(ys)) + 1, self.height)):
            for x in range(max(int(min(xs)), 0), min(int(max(xs)) + 1, self.width)):
                inside = 0
                for j in range(SAMPLES):
                    for i in range(SAMPLES):
                        px = x + (i + 0.5) / SAMPLES
                        py = y + (j + 0.5) / SAMPLES
                        if all(
                            sign * ((b[0] - a[0]) * (py - a[1]) - (b[1] - a[1]) * (px - a[0])) >= 0
                            for a, b in edges
                        ):
                            inside += 1
                self.blend(x, y, color, inside / SAMPLES**2)

    def circle(self, cx, cy, radius, color):
        """Fill a circle, with the antialiasing of `polygon`."""
        r2 = radius * radius
        for y in range(max(int(cy - radius), 0), min(int(cy + radius) + 1, self.height)):
            for x in range(max(int(cx - radius), 0), min(int(cx + radius) + 1, self.width)):
                inside = 0
                for j in range(SAMPLES):
                    for i in range(SAMPLES):
                        dx = x + (i + 0.5) / SAMPLES - cx
                        dy = y + (j + 0.5) / SAMPLES - cy
                        if dx * dx + dy * dy <= r2:
                            inside += 1
                self.blend(x, y, color, inside / SAMPLES**2)

    def faded(self, alpha):
        out = Canvas(self.width, self.height)
        out.pixels = [[(r, g, b, round(a * alpha)) for r, g, b, a in row] for row in self.pixels]
        return out

    def transformed(self, fn, width, height):
        out = Canvas(width, height)
        for y in range(height):
            for x in range(width):
                sx, sy = fn(x, y)
                out.pixels[y][x] = self.pixels[sy][sx]
        return out

    def flipped(self):
        h = self.height
        return self.transformed(lambda x, y: (x, h - 1 - y), self.width, h)

    def turned_left(self):
        """Turn by 90 degrees against the clock: the top goes to the left."""
        w = self.width
        return self.transformed(lambda x, y: (w - 1 - y, x), self.height, w)

    def turned_right(self):
        h = self.height
        return self.transformed(lambda x, y: (y, h - 1 - x), self.height, self.width)

    def save(self, path):
        raw = b"".join(b"\0" + bytes(c for p in row for c in p) for row in self.pixels)

        def chunk(kind, data):
            body = kind + data
            return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body))

        header = struct.pack(">IIBBBBB", self.width, self.height, 8, 6, 0, 0, 0)
        Path(path).write_bytes(
            b"\x89PNG\r\n\x1a\n"
            + chunk(b"IHDR", header)
            + chunk(b"IDAT", zlib.compress(raw, 9))
            + chunk(b"IEND", b"")
        )


def inset(points, distances):
    """Move each edge of a convex polygon inwards by its distance. Edge i goes
    from point i to point i + 1."""
    n = len(points)
    area = sum(
        points[i][0] * points[(i + 1) % n][1] - points[(i + 1) % n][0] * points[i][1]
        for i in range(n)
    )
    sign = 1 if area > 0 else -1
    lines = []
    for i in range(n):
        (ax, ay), (bx, by) = points[i], points[(i + 1) % n]
        dx, dy = bx - ax, by - ay
        length = (dx * dx + dy * dy) ** 0.5
        # The normal that points inside.
        nx, ny = -dy / length * sign, dx / length * sign
        d = distances[i]
        lines.append(((ax + nx * d, ay + ny * d), (dx, dy)))
    out = []
    for i in range(n):
        (p, r), (q, s) = lines[i - 1], lines[i]
        cross = r[0] * s[1] - r[1] * s[0]
        t = ((q[0] - p[0]) * s[1] - (q[1] - p[1]) * s[0]) / cross
        out.append((p[0] + r[0] * t, p[1] + r[1] * t))
    return out


def face(c, width, height, top, bottom, border, light, dark):
    """A raised face: the border, the bevel inside it, and a gradient."""
    c.vgradient(1, 1, width - 1, height - 1, top, bottom)
    c.frame(0, 0, width, height, border)
    c.bevel(1, 1, width - 1, height - 1, light, dark)


def chevron(c, cx, cy, color):
    """The mark of a drop down field: (cx, cy) is the middle of its top
    edge's row."""
    c.polygon([(cx - 4, cy - 2), (cx + 4, cy - 2), (cx, cy + 2.5)], color)


# The check mark on whole pixels, with no antialiasing: a stroke of 2 pixels
# down and up, the shape of the stroke of Olo.
CHECK_MARK = [
    "....##",
    "...##.",
    "#.##..",
    "###...",
    ".#....",
]


def check_mark(c, l, t, color):
    """Put the check mark with its top left corner at (l, t)."""
    for y, row in enumerate(CHECK_MARK):
        for x, cell in enumerate(row):
            if cell == "#":
                c.rect(l + x, t + y, l + x + 1, t + y + 1, color)


def check_box(colors, dark, state, mark):
    """A check box of Olo (buttons.rs, `mark_well` and `check_mark_at`): a
    well of 12 by 12 pixels in an image of 15 by 15, the size of the node.
    The well is 1 pixel from the left, and 2 pixels from the top, as Olo
    puts it half a pixel below the middle of the label."""
    g = colors.get
    c = Canvas(15, 15)
    x, y, size = 1, 2, 12
    fill = {"normal": "basecolor", "pressed": "checkpressed", "disabled": "bgcolor"}[state]
    c.rect(x, y, x + size, y + size, g(fill))
    c.bevel(x, y, x + size, y + size, g("checkouter"), g("checkouterfar"))
    if state == "disabled" and dark:
        c.frame(x + 1, y + 1, x + size - 1, y + size - 1, g("checkdisabled"))
    else:
        c.bevel(x + 1, y + 1, x + size - 1, y + size - 1, g("checkinner"), g("checkinnerfar"))
    ink = g("checkdisabled" if state == "disabled" else "checkmark")
    if mark == "checked":
        check_mark(c, x + 3, y + 3, ink)
    elif mark == "mixed":
        c.rect(x + 3, y + 5, x + size - 3, y + 7, ink)
    # A light look fades a disabled control as a whole.
    if state == "disabled" and not dark:
        c = c.faded(0.5)
    return c


def menu_mark(ink, mark):
    """The mark of a check menu item, with no box (menu.rs, `menu_check`),
    in the middle of the image."""
    c = Canvas(15, 15)
    if mark == "checked":
        check_mark(c, 5, 5, ink)
    else:
        c.rect(4, 7, 11, 9, ink)
    return c


def folder(c, height, width, fill, light, dark, outline, rows):
    """A slanted folder tab, open at the bottom, as Olo's strip draws it.
    `rows` is the height of the polygon; the image keeps `height` rows."""
    k = 8
    outer = [(0, rows), (k, 0), (width - k, 0), (width, rows)]
    c.polygon(outer, outline)
    c.polygon(inset(outer, [1, 1, 1, 0]), light)
    c.polygon(inset(outer, [2, 2, 1, 0]), dark)
    c.polygon(inset(outer, [2, 2, 2, 0]), fill)


def radio(c, cx, cy, shine, shadow, rim, fill, dot, dot_shine, mixed):
    """A radio button as Olo's draws it: the ring of the well, dark on the
    top left and light on the bottom right, the rim, the face and the dot
    with a small highlight. A mixed radio button has a dash in place of the
    dot, as the mixed check box of Olo."""
    c.circle(cx + 0.5, cy + 0.5, 6.5, shine)
    c.circle(cx - 0.3, cy - 0.3, 6.5, shadow)
    c.circle(cx, cy, 6.5, rim)
    c.circle(cx, cy, 5.5, fill)
    if mixed:
        c.rect(round(cx - 2.5), round(cy - 0.5), round(cx + 2.5), round(cy + 1.5), dot)
    elif dot:
        c.circle(cx, cy, 3.0, dot)
        if dot_shine:
            c.circle(cx - 1, cy - 1, 0.9, dot_shine)
def progress(g, save):
    """The progress bar of GTK2 (BStatusBar). The bar goes 1 pixel inside the
    trough. Its top row and its left column are the inner lines of the well,
    its bottom row the inner bottom line: the fill has 2 lines of the well on
    each side, as BeOS (Olo puts the fill on the inner bottom line)."""
    c = Canvas(8, 8)
    c.rect(0, 0, 8, 8, g("progressground"))
    c.bevel(0, 0, 8, 8, g("progressouter"), g("progressouterfar"))
    c.bevel(1, 1, 7, 7, g("progressinner"), g("progressinnerfar"))
    save(c, "progress_trough")

    w, h = 8, 20
    c = Canvas(w, h)
    c.vgradient(0, 1, w, h - 1, g("progressfill"), g("progressfilllower"))
    c.rect(0, 1, w, 2, g("progressgloss"))
    c.rect(0, 0, w, 1, g("progressinner"))
    c.rect(0, 0, 1, h - 1, g("progressinner"))
    c.rect(0, h - 1, w, h, g("progressinnerfar"))
    save(c, "progress_bar_horiz")
    save(c.transformed(lambda x, y: (y, x), h, w), "progress_bar_vert")

    # The bar of a tree view cell goes 2 pixels inside the trough.
    c = Canvas(w, h)
    c.vgradient(0, 0, w, h, g("progressfill"), g("progressfilllower"))
    c.rect(0, 0, w, 1, g("progressgloss"))
    save(c, "progress_cell")
def transposed(c):
    """Swap the rows and the columns: a horizontal part becomes vertical, and
    the light stays on top and left."""
    return c.transformed(lambda x, y: (y, x), c.height, c.width)


def half(c):
    """The image at half opacity, as Olo draws a control that is not
    sensitive."""
    out = Canvas(c.width, c.height)
    out.pixels = [[(r, g, b, round(a / 2)) for r, g, b, a in row] for row in c.pixels]
    return out


def luminance(color):
    f = lambda v: v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4
    r, g, b = (f(v / 255) for v in color[:3])
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def readable(fg, bg, ratio):
    """Olo's `readable`: fg, or the smallest step of it to black or white
    that gives the contrast ratio on bg."""
    contrast = lambda a, b: (max(luminance(a), luminance(b)) + 0.05) / (min(luminance(a), luminance(b)) + 0.05)
    if contrast(fg, bg) >= ratio:
        return fg
    toward = (0, 0, 0, 255) if luminance(bg) > 0.18 else (255, 255, 255, 255)
    for i in range(1, 21):
        c = mix(fg, toward, i / 20)
        if contrast(c, bg) >= ratio:
            return c
    return toward


def rounded(c, l, t, r, b, radius, color):
    """Fill a rectangle with round corners, with antialiasing."""
    for y in range(t, b):
        for x in range(l, r):
            inside = 0
            for j in range(SAMPLES):
                for i in range(SAMPLES):
                    px = x + (i + 0.5) / SAMPLES
                    py = y + (j + 0.5) / SAMPLES
                    dx = max(l + radius - px, px - (r - radius), 0)
                    dy = max(t + radius - py, py - (b - radius), 0)
                    if dx * dx + dy * dy <= radius * radius:
                        inside += 1
            c.blend(x, y, color, inside / SAMPLES**2)


def sliders(g, save):
    """The slider of Olo (crates/kit/src/widgets/slider.rs): a sunken bar of
    6 pixels, filled to the thumb, and a raised block thumb of 11 by 17 with
    a grip line and a soft shadow."""
    bg = g("bgcolor")
    dark = sum(bg[:3]) < 384

    def tint(color, t):
        return mix(color, (0, 0, 0, 255), min(t - 1, 1)) if t >= 1 else mix(color, (255, 255, 255, 255), 1 - t)

    def shade(color, t):
        return tint(color, 1 + (t - 1) * 1.9 if dark and t > 1 else t)

    # The thumb. In a dark scheme the face is the button face a part of the
    # way to the text, and stays at a contrast of 3 on the window.
    base = g("sliderface")
    face = lambda k, ratio: readable(mix(base, g("fgcolor"), k), bg, ratio)
    if dark:
        mid = face(0.28, 2.6)
        high = mix(face(0.38, 3.0), (255, 255, 255, 255), 0.3)
        low = mix(mid, (0, 0, 0, 255), 0.3)
        grip = mix(mid, (0, 0, 0, 255), 0.45)
        normal = (face(0.38, 3.0), mid)
        pressed = (mid, face(0.22, 2.3))
    else:
        high, low, grip = g("highlight"), shade(base, 1.2), shade(base, 1.35)
        normal = (tint(base, 0.8), shade(base, 1.06))
        pressed = (shade(base, 1.15), shade(base, 1.08))
    shadow = (0, 0, 0, 90 if dark else 40)

    def thumb(top, bottom):
        w, h = 11, 17
        c = Canvas(w + 1, h + 1)
        rounded(c, 1, 1, w + 1, h + 1, 1, shadow)
        c.vgradient(1, 1, w - 1, h - 1, top, bottom)
        c.frame(0, 0, w, h, g("sliderborder"))
        c.bevel(1, 1, w - 1, h - 1, high, low)
        c.rect(4, 4, 5, h - 4, grip)
        c.rect(5, 4, 6, h - 4, high)
        return c

    for name, colors in [("", normal), ("_pressed", pressed)]:
        c = thumb(*colors)
        save(c, f"slider_horz{name}")
        save(transposed(c), f"slider_vert{name}")
    c = thumb(*normal)
    save(half(c), "slider_horz_disabled")
    save(half(transposed(c)), "slider_vert_disabled")

    # The bar (GTK2): the bar is on rows 8 to 13 from the top of the trough,
    # and the transparent row 14 stretches. The trough of GTK2 has the 23
    # rows of the slider, thus the bar is on the rows 6 to 11 of the thumb,
    # as in Olo. Qt makes the trough 21 rows for a slider with no tick marks
    # and 26 rows for tick marks on one side, thus there the bar is 1 row
    # higher or lower. `lower` is the part before the thumb, filled; `upper`
    # the part after it.
    def bar(fill_top, fill_bottom, well, light, inner, part):
        w, h, t = 16, 16, 8
        c = Canvas(w, h)
        c.rect(1, t + 1, w - 1, t + 5, inner)
        if part == "lower":
            c.vgradient(1, t + 1, w - 1, t + 5, fill_top, fill_bottom)
        c.bevel(0, t, w, t + 6, well, light)
        # The thumb covers the end at the thumb: it has no side line.
        if part == "lower":
            c = c.transformed(lambda x, y: (min(x, w - 2), y), w, h)
        elif part == "upper":
            c = c.transformed(lambda x, y: (max(x, 1), y), w, h)
        return c

    for suffix, colors in [
        ("", ("sliderfilltop", "sliderfillbottom", "sliderwell", "highlight", "sliderbar")),
        ("_disabled", ("sliderfilldisabled", "sliderfilldisabled", "sliderwelldisabled", "sliderlightdisabled", "sliderbardisabled")),
    ]:
        for part in ("trough", "lower", "upper"):
            c = bar(*(g(k) for k in colors), part)
            save(c, f"scale_{part}_horz{suffix}")
            save(transposed(c), f"scale_{part}_vert{suffix}")


def main():
    colors = {k: rgba(v) for k, v in json.loads(Path(sys.argv[1]).read_text()).items()}
    out = Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    g = colors.get

    def save(canvas, name):
        canvas.save(out / f"beos_{name}.png")

    # Push buttons (GTK2): 3 pixels of each edge stay, the rest stretches.
    for name, top, bottom, light, dark, border in [
        ("button", "buttontop", "buttonbottom", "highlight", "buttonbevel", "buttonborder"),
        ("button_hover", "buttonhovertop", "buttonhoverbottom", "highlight", "buttonbevel", "buttonborder"),
        ("button_pressed", "buttonpressedtop", "buttonpressedbottom", "buttonpressedshadow", "buttonpressedlight", "buttonborder"),
        ("button_disabled", "buttontop", "buttonbottom", "highlight", "buttonbevel", "buttondisabledborder"),
    ]:
        c = Canvas(16, 22)
        face(c, 16, 22, g(top), g(bottom), g(border), g(light), g(dark))
        save(c, name)

    # Text fields (GTK2): the sunken well. `entry2` is the field of a combo
    # box with an entry: the button closes its right side.
    for name, fill, right in [
        ("entry", "basecolor", True),
        ("entry_ins", "bgcolor", True),
        ("entry2", "basecolor", False),
        ("entry2_ins", "bgcolor", False),
    ]:
        w = 8
        c = Canvas(w, 8)
        c.rect(0, 0, w, 8, g(fill))
        c.bevel(0, 0, w, 8, g("wellouter"), g("wellouterfar"))
        c.bevel(1, 1, w - 1, 7, g("wellinner"), g("wellinnerfar"))
        if not right:
            c = c.transformed(lambda x, y: (min(x, 4), y), w, 8)
        save(c, name)

    # The drop down field, and its mark at its own size (GTK3 and GTK4 draw
    # it as the icon of the arrow node, GTK2 as the arrow).
    for name, top, bottom, border, light, dark in [
        ("field", "fieldtop", "fieldbottom", "fieldborder", "highlight", "fieldbevel"),
        ("field_pressed", "buttonpressedtop", "buttonpressedbottom", "fieldborder", "buttonpressedshadow", "buttonpressedlight"),
        ("field_disabled", "fieldtop", "fieldbottom", "buttondisabledborder", "highlight", "fieldbevel"),
    ]:
        c = Canvas(16, 22)
        face(c, 16, 22, g(top), g(bottom), g(border), g(light), g(dark))
        save(c, name)
    for name, ink in [("chevron", "fgcolor"), ("chevron_ins", "disabledfg")]:
        c = Canvas(16, 17)
        chevron(c, 8, 9, g(ink))
        save(c, name)

    # The page of a notebook: the frame, lit on top and left.
    c = Canvas(8, 8)
    c.rect(0, 0, 8, 8, g("bgcolor"))
    c.frame(0, 0, 8, 8, g("border"))
    c.bevel(1, 1, 7, 7, g("tablight"), g("tabshadow"))
    save(c, "notebook")

    # The gap of the page under the selected tab (GTK2). Qt puts the first
    # tab on the edge of the page, thus the ends keep the line of the frame.
    c = Canvas(5, 2)
    c.rect(0, 0, 5, 2, g("bgcolor"))
    c.rect(0, 0, 1, 2, g("border"))
    c.rect(4, 0, 5, 2, g("border"))
    save(c, "tab_gap_top")
    save(c.flipped(), "tab_gap_bottom")
    save(c.turned_left(), "tab_gap_left")
    save(c.turned_right(), "tab_gap_right")

    # Folder tabs. A tab behind ends on the line of the page. The selected
    # tab is 2 rows longer: it is drawn on the line and the light of the
    # page, and the light of the page runs into the light of the tab either
    # side. GTK3 and GTK4 put the first tab 8 pixels from the edge of the
    # page, as Olo does. Qt puts it on the edge, thus in the tab of GTK2
    # the line of the frame goes on at the ends.
    w, h = 23, 22
    back = Canvas(w, h)
    folder(back, h, w, g("tabbehind"), g("tabbehindlight"), g("tabbehindshadow"), g("tabbehindborder"), h + 1)

    def selected(ends):
        c = Canvas(w, h + 2)
        c.rect(0, h, w, h + 1, g("border"))
        c.rect(0, h + 1, w, h + 2, g("tablight"))
        folder(c, h + 2, w, g("bgcolor"), g("tablight"), g("tabshadow"), g("border"), h + 2)
        c.rect(0, h + 1, 1, h + 2, g(ends))
        c.rect(w - 1, h + 1, w, h + 2, g(ends))
        return c

    for name, tab in [
        ("tab", back),
        ("tab_checked", selected("tablight")),
        ("tab_checked_gtk2", selected("border")),
    ]:
        save(tab, f"{name}_top")
        save(tab.flipped(), f"{name}_bottom")
        save(tab.turned_left(), f"{name}_left")
        save(tab.turned_right(), f"{name}_right")

    # Radio buttons, at the size of the images of the classic theme.
    enabled = (g("highlight"), g("radioshadow"), g("radiorim"))
    disabled = (g("radioshinedisabled"), g("radioshadowdisabled"), g("radiorimdisabled"))
    for name, ring, fill, dot, dot_shine, mixed in [
        ("radio", enabled, "basecolor", None, None, False),
        ("radio_pressed", enabled, "radiopressed", None, None, False),
        ("radio_checked", enabled, "basecolor", "radiodot", "radiodotshine", False),
        ("radio_checked_pressed", enabled, "radiopressed", "radiodot", "radiodotshine", False),
        ("radio_mixed", enabled, "basecolor", "radiodot", None, True),
        ("radio_mixed_pressed", enabled, "radiopressed", "radiodot", None, True),
        ("radio_ins", disabled, "radiofacedisabled", None, None, False),
        ("radio_ins_checked", disabled, "radiofacedisabled", "radiodotdisabled", None, False),
        ("radio_ins_mixed", disabled, "radiofacedisabled", "radiodotdisabled", None, True),
    ]:
        c = Canvas(15, 15)
        radio(c, 7.5, 7.5, *ring, g(fill), g(dot), g(dot_shine), mixed)
        save(c, name)
    progress(g, save)
    # Check boxes, and the marks of check menu items.
    dark = sum(g("bgcolor")[:3]) < 384
    for state, suffix in [("normal", ""), ("pressed", "_pressed"), ("disabled", "_ins")]:
        for mark, name in [("none", ""), ("checked", "_checked"), ("mixed", "_mixed")]:
            save(check_box(colors, dark, state, mark), f"check{suffix}{name}")
    for ink, suffix in [("fgcolor", ""), ("checkmenuhover", "_hover"), ("disabledfg", "_ins")]:
        for mark in ["checked", "mixed"]:
            save(menu_mark(g(ink), mark), f"menu_{mark}{suffix}")
    save(Canvas(15, 15), "menu_none")
    sliders(g, save)
    frames(g, save)
    grid_views(g, save)


# The latch of a tree (BOutlineListView, Olo's `style::latch`) on whole
# pixels, in the middle of an image of 10 by 10: it points right when its
# row is closed and down when it is open.
LATCH = [
    "..........",
    "...#......",
    "...##.....",
    "...###....",
    "...####...",
    "...####...",
    "...###....",
    "...##.....",
    "...#......",
    "..........",
]

# The sort arrow of a column heading (list.rs, `sort_arrow`), pointing up.
SORT_ARROW = [
    ".......",
    "...#...",
    "..###..",
    ".#####.",
    "#######",
    ".......",
    ".......",
]


def pixel_map(rows, color):
    c = Canvas(len(rows[0]), len(rows))
    for y, row in enumerate(rows):
        for x, cell in enumerate(row):
            if cell == "#":
                c.rect(x, y, x + 1, y + 1, color)
    return c


def grid_views(g, save):
    """The column heading of Olo's list (list.rs, `header`): a gradient, a
    light line on the left of each title, a dark divider on its right that
    stops 2 pixels from the top and from the rule, and the rule below. A
    pressed title is flat. Then the latch of a tree and the sort arrow."""
    shine, divider, rule = g("highlight"), g("headingdivider"), g("headingrule")

    # GTK2 (the style sheet draws it for GTK3 and GTK4): the face, with a
    # border of 2 1 2 3 pixels. Qt draws a section 1 pixel to the left of
    # its place and clips it, thus the light line is in the second column.
    w, h = 16, 18
    for name, pressed in [("heading_gtk2", False), ("heading_pressed_gtk2", True)]:
        c = Canvas(w, h)
        if pressed:
            c.rect(0, 0, w, h - 1, g("headingpressed"))
        else:
            c.vgradient(0, 0, w, h - 1, g("headingtop"), g("headingbottom"))
        c.rect(1, 0, 2, h - 1, shine)
        c.rect(w - 1, 2, w, h - 3, divider)
        c.rect(0, h - 1, w, h, rule)
        save(c, name)

    closed = lambda color: pixel_map(LATCH, color)
    for suffix, ink in [("", "latch"), ("_selected", "latchselected")]:
        c = closed(g(ink))
        save(c, f"latch_closed{suffix}")
        save(c.transformed(lambda x, y: (9 - x, y), 10, 10), f"latch_closed_rtl{suffix}")
        save(c.transformed(lambda x, y: (y, x), 10, 10), f"latch_open{suffix}")

    up = pixel_map(SORT_ARROW, g("fgcolor"))
    save(up, "sort_up")
    save(up.transformed(lambda x, y: (x, 6 - y), 7, 7), "sort_down")
    menus(g, save)


def frames(g, save):
    """The frames (GTK2): the sunken well of a scrolled view, the raised edge,
    the etched line of a group box and the etched line turned over. The
    middle stays clear. The two strips of the top edge go either side of the
    gap of the label."""
    for name, outer, inner in [
        ("in", ("wellouter", "wellouterfar"), ("wellinner", "wellinnerfar")),
        ("out", ("highlight", "raisedshadow"), None),
        ("etched_in", ("etchdark", "highlight"), ("highlight", "etchdark")),
        ("etched_out", ("highlight", "etchdark"), ("etchdark", "highlight")),
    ]:
        c = Canvas(6, 6)
        c.bevel(0, 0, 6, 6, g(outer[0]), g(outer[1]))
        if inner:
            c.bevel(1, 1, 5, 5, g(inner[0]), g(inner[1]))
        save(c, f"frame_{name}")
        save(c.transformed(lambda x, y: (x, y), 4, 2), f"frame_{name}_gap_start")
        save(c.transformed(lambda x, y: (x + 2, y), 4, 2), f"frame_{name}_gap_end")



# The triangle of an item that opens a submenu, on whole pixels.
MENU_ARROW = [
    "#...",
    "##..",
    "###.",
    "####",
    "###.",
    "##..",
    "#...",
]


def menus(g, save):
    """The menus of Olo (crates/kit/src/menu.rs): the frame of a menu, the
    menu bar, the selected item, the groove of a separator and the triangle
    of a submenu."""
    # The frame (GTK2): an outer line, a light line on the top and left and
    # the far line on the bottom and right. The light lines have the corners.
    c = Canvas(8, 8)
    c.rect(0, 0, 8, 8, g("menuground"))
    c.frame(0, 0, 8, 8, g("border"))
    c.rect(1, 6, 7, 7, g("menufar"))
    c.rect(6, 1, 7, 7, g("menufar"))
    c.rect(1, 1, 7, 2, g("highlight"))
    c.rect(1, 1, 2, 7, g("highlight"))
    save(c, "menu")

    # The menu bar (GTK2): a light line on the top and left, and a dark foot.
    c = Canvas(8, 8)
    c.rect(0, 0, 8, 8, g("menubar"))
    c.rect(0, 0, 8, 1, g("highlight"))
    c.rect(0, 0, 1, 8, g("highlight"))
    c.rect(0, 7, 8, 8, g("menubarshadow"))
    save(c, "menubar")

    c = Canvas(4, 4)
    c.rect(0, 0, 4, 4, g("menuselectedbg"))
    save(c, "menuitem")

    c = Canvas(8, 2)
    c.rect(0, 0, 8, 1, g("menugroove"))
    c.rect(0, 1, 8, 2, g("highlight"))
    save(c, "menu_hline")

    # The triangle in an image of the height of a label.
    for ink, suffix in [("fgcolor", ""), ("menuselectedtext", "_hover"), ("menudisabled", "_ins")]:
        c = Canvas(12, 12)
        for y, row in enumerate(MENU_ARROW):
            for x, cell in enumerate(row):
                if cell == "#":
                    c.rect(4 + x, 2 + y, 5 + x, 3 + y, g(ink))
        save(c, f"menu_arrow_right{suffix}")
        save(c.transformed(lambda x, y: (11 - x, y), 12, 12), f"menu_arrow_left{suffix}")


if __name__ == "__main__":
    main()
