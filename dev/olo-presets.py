"""Write olo.nix: the themes of the Olo desktop as presets.

    python3 -I dev/olo-presets.py <olo-themes.json> > olo.nix

The JSON holds the palettes of all the themes of Olo
(https://github.com/benmyles/olo, crates/theme), light and dark. dev/olo-dump/
prints it. Each theme gives the preset `olo-<id>` and its dark scheme
`olo-<id>-dark`. The theme "beos" is not here: it is the preset `beos`.

A color of Olo that is below a limit of dev/contrast.py moves to black or to
white in steps of 5 percent until it passes, as `readable` of Olo does. The
script stops if a preset still fails.
"""

import importlib.util
import json
import sys
from pathlib import Path

sys.dont_write_bytecode = True

spec = importlib.util.spec_from_file_location("contrast", Path(__file__).with_name("contrast.py"))
contrast_py = importlib.util.module_from_spec(spec)
spec.loader.exec_module(contrast_py)
contrast, luminance, check = contrast_py.contrast, contrast_py.luminance, contrast_py.check

BLACK, WHITE = "#000000", "#ffffff"


def rgb(c):
    return [int(c[i : i + 2], 16) for i in (1, 3, 5)]


def hexc(v):
    return "#" + "".join(f"{max(0, min(255, round(x))):02x}" for x in v)


def mix(a, b, t):
    return hexc([x + (y - x) * t for x, y in zip(rgb(a), rgb(b))])


def opaque(c):
    return c[:7]


def readable(fg, bg, ratio):
    """Move `fg` away from `bg` until the contrast is `ratio`."""
    if contrast(fg, bg) >= ratio:
        return fg
    toward = BLACK if luminance(bg) > 0.18 else WHITE
    for i in range(1, 21):
        c = mix(fg, toward, i / 20)
        if contrast(c, bg) >= ratio:
            return c
    other = WHITE if toward == BLACK else BLACK
    return toward if contrast(toward, bg) >= contrast(other, bg) else other


def apart(c, ground, ratio, lighter):
    """Move `c` to white (lighter) or to black until it is `ratio` from the
    ground, on the side that `lighter` gives."""
    toward = WHITE if lighter else BLACK
    for i in range(0, 21):
        d = mix(c, toward, i / 20)
        side = luminance(d) > luminance(ground) if lighter else luminance(d) < luminance(ground)
        if side and contrast(d, ground) >= ratio:
            return d
    return toward


def menu_ground(menubg, fg, dark):
    return mix(menubg, fg, 0.06) if dark else mix(menubg, WHITE, 0.35)


def preset(p):
    c = {k: opaque(v) for k, v in p.items() if isinstance(v, str) and v.startswith("#")}
    frame = [opaque(x) for x in p["frame_focused"]]
    bg, fg = c["panel_background"], c["panel_text"]
    dark = sum(rgb(bg)) < 384
    near_black = luminance(bg) < contrast_py.NEAR_BLACK

    s = {
        "bgcolor": bg,
        "fgcolor": readable(fg, bg, 4.5),
        "basecolor": c["document_background"],
        "basefg": readable(c["document_text"], c["document_background"], 4.5),
        "activetitle": c["tab_focused"],
        "activetitle1": c["tab_focused_light"],
        "inactivetitle": c["tab_unfocused"],
        "tooltipbg": c["tooltip_background"],
        "buttonface": c["control_background"],
        "focuscolor": c["keyboard_navigation"],
        "accent": c["control_highlight"],
        "statusbar": c["status_bar"],
        "menubg": c["menu_background"],
        "menuselectedbg": c["menu_selected_background"],
        "desktop": mix(c["control_highlight"], BLACK, 0.5 if dark else 0.25),
    }
    s["buttonscolor"] = s["fgcolor"]
    if s["activetitle"] == s["activetitle1"]:
        s["activetitle1"] = mix(s["activetitle"], WHITE, 0.3)
    s["activetitletext"] = readable(c["tab_text_focused"], s["activetitle"], 3.0)
    s["inactivetitletext"] = readable(c["tab_text_unfocused"], s["inactivetitle"], 2.5)
    s["tooltipfg"] = readable(c["tooltip_text"], s["tooltipbg"], 4.5)
    s["statusbartext"] = BLACK if contrast(BLACK, s["statusbar"]) >= contrast(WHITE, s["statusbar"]) else WHITE

    # A selected row of a list, as in BeOS: the list selection of Olo.
    sel = c["list_selected_background"]
    if contrast(sel, s["basecolor"]) < 1.3:
        sel = apart(sel, s["basecolor"], 1.3, luminance(s["basecolor"]) < 0.18)
    s["selectedbg"] = sel
    s["selectedtext"] = readable(c["list_selected_item_text"], sel, 4.5)
    s["menuselectedtext"] = readable(c["menu_selected_item_text"], s["menuselectedbg"], 4.5)
    ground = menu_ground(s["menubg"], s["fgcolor"], dark)
    s["fgcolor"] = readable(s["fgcolor"], ground, 4.5)
    s["buttonscolor"] = s["fgcolor"]

    # The 3D edges: the light edge, the shadow and the border of Olo's frame.
    s["highlight"] = apart(c["shine"], bg, 1.15, True)
    if near_black:
        s["shadow"] = frame[4]
        s["border"] = c["control_border"]
    else:
        s["shadow"] = apart(frame[4], bg, 1.2, False)
        s["border"] = apart(c["control_border"], s["shadow"], 1.2, False)

    # Disabled text: half way from the text to the window, as scheme.nix
    # calculates it, nearer to the text where that is too faint.
    for t in [0.5, 0.45, 0.4, 0.35, 0.3, 0.25, 0.2]:
        d = mix(s["fgcolor"], bg, t)
        if contrast(d, bg) >= 1.4 and contrast(d, s["basecolor"]) >= 1.4:
            break
    s["disabledfg"] = d
    return s


def full(s):
    """The colors that dev/contrast.py reads, with the ones that scheme.nix
    calculates."""
    dark = sum(rgb(s["bgcolor"])) < 384
    ground = menu_ground(s["menubg"], s["fgcolor"], dark)
    return s | {"menuground": ground, "menudisabled": mix(s["fgcolor"], ground, 0.5)}


def main():
    themes = json.loads(Path(sys.argv[1]).read_text())
    out = [
        "# The themes of the Olo desktop (https://github.com/benmyles/olo,",
        "# crates/theme/src/looks.rs), light and dark. dev/olo-presets.py writes",
        "# this file: do not change it by hand.",
        "{",
    ]
    faults = []
    for t in themes:
        if t["id"] == "beos":
            continue
        for mode, suffix in [("light", ""), ("dark", "-dark")]:
            name = f"olo-{t['id']}{suffix}"
            s = preset(t[mode])
            faults += [f"{name}: {f}" for f in check(name, full(s))]
            label = t["name"] + (" Dark" if suffix else "")
            about = " ".join(t["about"].split())
            out.append(f"  # {label}: {about}".rstrip())
            out.append(f"  {name} = {{")
            out += [f'    {k} = "{v}";' for k, v in s.items()]
            out.append("  };")
    out.append("}")
    if faults:
        sys.exit("\n".join(faults))
    print("\n".join(out))


if __name__ == "__main__":
    main()
