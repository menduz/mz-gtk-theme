"""Check the contrast of the colors of each preset.

    python3 contrast.py <colors.json>

The file holds the colors of each preset, with the colors that the build
calculates (`passthru.colors` of scheme.nix). The contrast is the contrast
ratio of WCAG 2: from 1 (the same color) to 21 (black on white).

A text color must be legible on its background. The title bar must have two
colors, but in "dark". The 3D edges of a widget must
go from light to dark in this order: highlight, bgcolor, shadow, border. Each
step must be visible, else a button has no outer edge or no inner shadow.

The script prints each pair that is below its limit and exits with 1.
"""

import json
import sys

# (color, background, minimum contrast, reason)
TEXT = [
    ("fgcolor", "bgcolor", 4.5, "text on 3D objects"),
    ("basefg", "basecolor", 4.5, "text in text boxes and lists"),
    ("selectedtext", "selectedbg", 4.5, "selected text"),
    ("menuselectedtext", "menuselectedbg", 4.5, "selected menu item"),
    ("fgcolor", "menuground", 4.5, "text in menus"),
    ("menudisabled", "menuground", 1.4, "disabled menu item"),
    ("tooltipfg", "tooltipbg", 4.5, "tool tip text"),
    ("buttonscolor", "bgcolor", 4.5, "window button glyphs"),
    # The title is bold.
    ("activetitletext", "activetitle", 3.0, "active title text"),
    # An inactive title is not as bright as an active one, but stays legible.
    ("inactivetitletext", "inactivetitle", 2.5, "inactive title text"),
    # Disabled text is not as bright as text, but stays visible. The bar of
    # kwm shows the tags without windows in this color, on basecolor.
    ("disabledfg", "bgcolor", 1.4, "disabled text"),
    ("disabledfg", "basecolor", 1.4, "disabled text in a list, empty tags"),
    # A selected row must show in a list.
    ("selectedbg", "basecolor", 1.3, "selection in a list"),
]

# (lighter, darker, minimum contrast)
# A window this dark (relative luminance) has no room for a shadow and a
# border that are darker by 1.2 each: its light edge alone gives the 3D shape,
# and the two dark edges are not checked.
NEAR_BLACK = 0.025
# A window this light has no room for a light edge that is lighter by 1.15:
# its dark edges give the 3D shape, and the light edge is not checked.
NEAR_WHITE = 0.863

EDGES = [
    ("highlight", "bgcolor", 1.15),
    # The shadow of "dark" is 1.22 darker than its bgcolor.
    ("bgcolor", "shadow", 1.2),
    ("shadow", "border", 1.2),
]

# Pairs of TEXT that are below their limit, and that the presets keep. Windows
# gives the colors of all of them but "teal-dark", the scheme of the sandbox
# "code" before the light "teal".
EXCEPTIONS = {
    "brick": {("selectedtext", "selectedbg")},
    "luna": {("inactivetitletext", "inactivetitle")},
    "luna-olive": {
        ("selectedtext", "selectedbg"),
        ("activetitletext", "activetitle"),
        ("inactivetitletext", "inactivetitle"),
    },
    "maple": {("inactivetitletext", "inactivetitle")},
    "marine": {("inactivetitletext", "inactivetitle")},
    "plum": {("selectedtext", "selectedbg"), ("inactivetitletext", "inactivetitle")},
    "pumpkin": {
        ("activetitletext", "activetitle"),
        ("inactivetitletext", "inactivetitle"),
    },
    "rainy-day": {("inactivetitletext", "inactivetitle")},
    "red-white-blue": {("inactivetitletext", "inactivetitle")},
    "rose": {("inactivetitletext", "inactivetitle")},
    "slate": {("selectedtext", "selectedbg"), ("inactivetitletext", "inactivetitle")},
    "spruce": {("selectedtext", "selectedbg")},
    "storm": {("inactivetitletext", "inactivetitle")},
    "teal-dark": {("selectedtext", "selectedbg")},
    "wheat": {("selectedtext", "selectedbg"), ("inactivetitletext", "inactivetitle")},
    "windows-classic": {("inactivetitletext", "inactivetitle")},
}


def luminance(color):
    def channel(value):
        c = value / 255
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

    r, g, b = (channel(int(color[i : i + 2], 16)) for i in (1, 3, 5))
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast(a, b):
    high, low = sorted((luminance(a), luminance(b)), reverse=True)
    return (high + 0.05) / (low + 0.05)


def check(name, colors):
    faults = []
    known = EXCEPTIONS.get(name, set())
    for color, background, minimum, reason in TEXT:
        ratio = contrast(colors[color], colors[background])
        # A preset with no menu colors has the selection in its menus.
        if (color, background) == ("menuselectedtext", "menuselectedbg") and (
            colors[color],
            colors[background],
        ) == (colors["selectedtext"], colors["selectedbg"]):
            continue
        if (color, background) in known:
            if ratio >= minimum:
                faults.append(
                    f"{color} on {background} is {ratio:.2f}: remove it from EXCEPTIONS"
                )
            continue
        if ratio < minimum:
            faults.append(
                f"{color} {colors[color]} on {background} {colors[background]}: "
                f"{ratio:.2f}, minimum {minimum} ({reason})"
            )
    if contrast(colors["disabledfg"], colors["bgcolor"]) >= contrast(
        colors["fgcolor"], colors["bgcolor"]
    ):
        faults.append("disabledfg is not dimmer than fgcolor on bgcolor")
    # The title bar of every scheme but "dark" is a gradient of two colors.
    # "dark" keeps its title bar of one color.
    if name != "dark" and colors["activetitle"] == colors["activetitle1"]:
        faults.append("the title bar has one color: activetitle1 is activetitle")
    for lighter, darker, minimum in EDGES:
        window = luminance(colors["bgcolor"])
        if lighter != "highlight" and window < NEAR_BLACK:
            continue
        if lighter == "highlight" and window > NEAR_WHITE:
            continue
        ratio = contrast(colors[lighter], colors[darker])
        if luminance(colors[lighter]) <= luminance(colors[darker]) or ratio < minimum:
            faults.append(
                f"3D edge: {lighter} {colors[lighter]} must be lighter than "
                f"{darker} {colors[darker]} by {minimum}: {ratio:.2f}"
            )
    return faults


def main():
    with open(sys.argv[1]) as f:
        presets = json.load(f)
    failed = False
    for name in sorted(presets):
        for fault in check(name, presets[name]):
            print(f"{name}: {fault}")
            failed = True
    unknown = set(EXCEPTIONS) - set(presets)
    if unknown:
        print(f"EXCEPTIONS names presets that do not exist: {', '.join(sorted(unknown))}")
        failed = True
    if failed:
        sys.exit(1)
    print(f"contrast: {len(presets)} presets pass")


if __name__ == "__main__":
    main()
