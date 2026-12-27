# Development

This file is for the persons who change the theme or build their own scheme.
[README.md](README.md) gives the presets, the colors and the usual examples.

## The development shell

`flake.nix` gives one package for each preset, the screenshots, and a shell
with the commands to make them.

```bash
nix develop
```

| Command                     | What it does                                     |
| --------------------------- | ------------------------------------------------ |
| `nix build .#<preset>`      | build one scheme, for example `.#luna`           |
| `nix build .#screenshots`   | make the screenshots in the sandbox              |
| `update-screenshots`        | make them and copy them to `screenshots/` and `demos/` |
| `update-icon-sheets`        | draw all the icons of SE98 in `screenshots/icons-*.png` |
| `preview-theme <preset>`    | open the showcase window with a scheme, on your own display |
| `mz-screenshot`    | the screenshot script, on a theme that is already built |
| `nix fmt`                   | format the Nix files                             |

The name of a package is the name of the preset. `nix build .#default` builds
a theme with three schemes, `mz`.

`preview-theme` takes a command after the preset. Thus
`preview-theme luna gtk3-widget-factory` opens the widget factory in place of
the showcase window.

The icon sheets show each icon of a theme at 16 pixels, first on the light
scheme and then on the dark scheme. A sheet holds 32 rows of 32 icons, thus a
theme has one or more sheets. `screenshots/icons-<theme>.txt` gives the
order of the icons. A new icon goes at the end, and a removed icon keeps an
empty cell, so the other icons stay in their position for a visual diff.
`update-screenshots` also updates the icon sheets.

Nix reads the files that Git tracks. A new file that is not in the index gives
the error "is not tracked by Git" on the next `nix build`.

## How the build makes the images

The directory `images/` holds one directory for each widget. Each widget
directory holds a stack of gray layers, for example `c_box_background.png`,
`c_box_highlight.png` and `c_box_border.png`. Every layer uses the color
`#ff00fa` as a placeholder.

The build gives one color of the scheme to each layer. It then puts the layers
one on the other. This table shows the color of each layer:

| Layer            | Color                                              |
| ---------------- | -------------------------------------------------- |
| `*background`    | `bgcolor`                                          |
| `*highlight`     | `highlight`, the light edge                        |
| `*shadow`        | `shadow`, the dark edge                            |
| `*border`        | `border`                                           |
| `*base`          | `basecolor`, or `bgcolor` for an insensitive widget |
| `*check`         | `basefg`                                           |
| `*_aa`           | `bgcolor`                                          |
| `*_text`         | `fgcolor`                                          |
| `*_text_disabled`| `disabledfg`, the disabled text                    |

The build then makes the arrows, the scroll bar buttons, the tabs and the
switches from these images. The images do not go in Git. The directory
`images/` is the only source.

## How the build makes the style sheets

The style sheets, the resource files and the window button glyphs hold `@name@`
tokens. The build replaces each token with a color. These files hold tokens:

| File                                            | Tokens                          |
| ----------------------------------------------- | ------------------------------- |
| `gtk-3.0/gtk.css`                                | all colors                      |
| `gtk-2.0/gtkrc`                                  | the GTK2 color scheme           |
| `gtk-3.0/settings.ini`, `gtk-4.0/settings.ini`   | `decorationlayout`              |
| `xfwm4/themerc`                                  | title bar and bar colors, `xfwmbuttons` |
| `xfwm4/*.xpm`                                    | `buttonscolor`                  |
| `index.theme`                                    | `themename`                     |
| `rofi/mz.rasi`                          | the menu and text box colors    |

`aurorae.nix` makes the KWin decoration, an Aurorae theme. It holds no token.
`pixelmap.nix` writes each SVG file from pixel maps, with one character for
each pixel, and the file takes the colors from the scheme. The pixel maps are those of `xfwm4/`:
a frame of 5 pixels, a title bar of 18 rows and buttons of 16 by 14 pixels.
Thus the two window managers draw the same title bar.

`plasma.nix` makes the Plasma style the same way: the panel, the task buttons,
the frame of a pop-up window and the tool tip. The task manager fills the full
height of the panel, thus each task button holds its gaps in its own frame. The
button of the active window is pressed, with a pattern of highlight and window
color. The file `colors` gives the colors of the text and of the lists. Plasma
takes a part that the style does not hold from its default style.

Do not change a color in a style sheet by hand. The build ignores your change
on the next build of a different scheme. Add a token in its place.

The SVG icons of `icons/SE98kde/` hold no token. Each icon holds a style sheet
with the id `current-color-scheme`, and its paths take `currentColor` from the
classes of that style sheet. KDE replaces the style sheet at run time. GTK and
Qt draw it as it is, thus the build writes the colors of the scheme in it:

| Class                                                       | Color        |
| ----------------------------------------------------------- | ------------ |
| `ColorScheme-Text`                                          | `fgcolor`    |
| `ColorScheme-Highlight`                                     | `selectedbg` |
| `ColorScheme-NegativeText`, `-NeutralText`, `-PositiveText` | `fgcolor`    |

These are the colors that `plasma.nix` gives to KDE. GTK draws an icon whose
name ends in `-symbolic` in the color of the text of its widget, and it ignores
the style sheet. The build stops if an icon keeps a color that is not in the
scheme. The icons stay as their author made them: do not change them by hand.

The build removes the icons of the window buttons, `window-*`. SE98 draws them
at more sizes and with smaller glyphs, and GTK selects a size only in the first
theme that holds the icon.

## The interface font

BeOS draws its interface with Swis721, the Helvetica of Bitstream, at 12
pixels and with antialiasing. The screenshots use FreeSans of GNU FreeFont
(`pkgs.freefont_ttf`), which comes from the Nimbus Sans of URW, a Helvetica,
at 9 points (12 pixels at 96 dots per inch), antialiased. A configuration gets
the same text with `fonts.packages = [ pkgs.freefont_ttf ]` and the name
"FreeSans" first in `fonts.fontconfig.defaultFonts.sansSerif`. `baseFontSize`
is 9 for that reason.

The font of Windows 9x is still in the repository:

`fonts/` holds the two files of the FontStruction "MS Sans Serif" by "lou",
each one with the license and the readme of the author. `fonts/default.nix`
makes the package, and the flake gives it as `packages.<system>.ms-sans-serif`.
The theme itself holds no font: the package of a scheme and the package of the
font are two different packages.

The modules install no font either. They read the first family of
`fonts.fontconfig.defaultFonts.sansSerif` and write it in the GTK settings, so
a configuration that wants this font puts the package in `fonts.packages` and
the name "MS Sans Serif" in that list. The Home Manager module reads the list
of the user first, then the list of the system through the special argument
`osConfig`, and `sans-serif` at the end.

The bold file gives itself the family "MS Sans Serif Bold" and the style
"Regular". A toolkit that asks for bold text then draws a fake bold of the
regular file. `fonts/name-bold.py` writes the name table of that file again in
the build: the family becomes "MS Sans Serif" and the style becomes "Bold".
Thus the two files make one family with two styles, and a description such as
`MS Sans Serif Bold 8` finds the second file. The files in Git stay as the
author made them.

The font puts each line of a glyph on a whole pixel at 8 points and 96 dpi,
which is the size of the interface of Windows 9x. Set `baseFontSize` to 8 for
it.

An antialiased line gets a gray edge, thus the text of a pixel font becomes
blurry. `fonts/60-ms-sans-serif.conf` stops the antialiasing of this family
alone, and the font package puts that file in `etc/fonts/conf.d`. fontconfig
reads that directory of each package of `fonts.packages`, so the rule comes to
every toolkit. A GTK program also reads the keys of `fontRendering`, but a Qt
program reads fontconfig alone: without this file the text of a Qt6 window is
blurry and the text of a GTK window is sharp.

## The look of BeOS and the themes of Olo

The controls of this theme have the look of BeOS, as the Olo desktop
(https://github.com/benmyles/olo) draws it. `beos.py` draws their images in the
build with the Python standard library, from the colors of the attribute set
`beos` of `scheme.nix`, which follow the color functions of Olo (`tint`,
`shade`, `mix`). The GTK2 images are also what Qt5 and Qt6 draw with.

`olo.nix` holds the themes of Olo as presets, `olo-<theme>` and
`olo-<theme>-dark`, and `presets.nix` takes them in. Do not change `olo.nix` by
hand. To write it again from a new version of Olo:

1. Copy `crates/theme` of Olo to `dev/olo-dump/olo-theme/`, and put
   `dev/olo-dump/olo-theme.Cargo.toml` in it as its `Cargo.toml`.
2. In `dev/olo-dump/`, `cargo run --release > olo-themes.json` prints the
   palettes of all the themes, light and dark.
3. `python3 -I dev/olo-presets.py olo-themes.json > olo.nix`.

`dev/olo-presets.py` moves a color of Olo that is below a limit of
`dev/contrast.py` to black or to white, and stops if a preset still fails. A
selected row of a list has the list selection of Olo, gray in BeOS.
`screenshots/mz-olo-light.png` and `mz-olo-dark.png` show
the desktop of each theme of Olo.

## How the build makes the screenshots

`dev/screenshot.sh` starts one X server with Xvfb and one D-Bus session for
all the schemes. For each scheme it writes the settings files of GTK2, GTK3
and GTK4, starts Xfwm4 with the theme, and starts each application with
`GTK_THEME`. Xfwm4 starts again for each scheme, because it reads the icon
theme of the window icons only when it starts. An application reads the
theme when it starts, and it stops after its screenshot, thus one application
is on the screen at a time. ImageMagick takes the screenshot. The script uses
a home directory that holds nothing but the themes. Thus the settings of the
user do not come into the screenshot. `dev/screenshots.nix` gives the script
its programs and its fonts, and runs it one time in the sandbox for all the
schemes. A theme after `--desktop-only` gets only the desktop screenshot.

The application in the first screenshot is `dev/showcase.c`. It is a GTK3
window with one widget of each kind. It opens the first menu. It then writes
the file in `READY_FILE` to show that the screenshot is ready. The menu opens
above the list on the left. Thus it hides no important widget.

![The showcase window with the windows-standard scheme](screenshots/mz-standard.png)

![The showcase window with the dark scheme](screenshots/mz-dark.png)

`demos/` holds the windows of three demos of each toolkit, from `gtk3-demo` and
`gtk4-demo`. The script takes them with the `windows-standard` scheme, which
AGENTS.md asks for. `demos` in `dev/screenshot.sh` holds the names of the demos.

- `builder` shows the widgets of a window. Xfwm4 draws its frame, and the
  screenshot holds the window without the frame.
- `headerbar` shows a window with client side decorations. The theme draws its
  frame, outside the window geometry, as on Wayland. Xfwm4 is a compositing
  manager for this screenshot. Without compositing, GTK draws the frame with
  the `solid-csd` style. The frame must be the same as the frame of Xfwm4 in
  `screenshots/`. GTK4 puts a transparent border around the frame for the
  resize, and the script removes it.
- `sidebar` shows a stack sidebar, a list of the pages of a stack.

To add a scheme to `screenshots/`, add its preset to `shown` in `flake.nix`.
Then run `update-screenshots`. Each preset that has a `-dark` preset gets one
screenshot of each of its two schemes, the desktop with the inactive window:
`mz-<preset>-light.png` and `mz-<preset>-dark.png`. The
screenshots of the widgets show only the schemes of `shown`.

`screenshots/mz.png` shows the desktop of each scheme of Windows 95,
98 and 2000 in one picture, with the name of the preset below it. `classic` in
`flake.nix` gives these presets, and `sheets` in `dev/screenshots.nix` makes
the picture.

For each scheme, two screenshots show `gtk3-widget-factory` and
`gtk4-widget-factory`. GTK4 reads the style sheet from
`gtk-4.0/gtk.css` in the configuration directory, and the script writes that
file. GTK4 also looks for a Vulkan device and for the GStreamer elements of
its video widget. The X server of the script has neither, so the script asks
for the cairo renderer and for no media backend.

For each scheme, two more screenshots show `dev/qt-showcase.cpp`, built with
Qt5 and Qt6. The Qt5 program uses `qtstyleplugins`, and the Qt6 program uses
`qt6gtk2`. Both plugins read the GTK2 style sheet of the built theme.

The last two screenshots of a scheme show `opensnitch-ui`, a program of PyQt6.
They are a reference for the widgets that no showcase here holds: a tool box, a
tab bar with icons and a table of events. `<name>-opensnitch.png` holds the
main window and `<name>-opensnitch-prefs.png` holds the Preferences dialog. No
daemon runs in the sandbox, thus the window shows no event and no node.

The program keeps its window in the system tray, and it shows that window when
a second program of the same name asks for it through its local socket. The
script starts a second one for that reason. It then opens the Preferences
dialog with a click on the second button of the tool bar. `prefs_button_x` and
`prefs_button_y` in `dev/screenshot.sh` give the place of that button. The
script waits for the dialog, so the build stops if the button moves.

The screenshot command disables the timed progress indicators in the two
widget factories. Thus repeated builds produce the same pixels. `nix build
--rebuild .#screenshots` compares a second build with the first one.

The files of this section are not part of the theme. `scheme.nix` takes only
the files of the theme into its source. Thus a new screenshot does not build
the theme again.

## How the build makes the theme with three schemes

`lib.nix` holds the functions of the build. Each file below gives one of them;
callPackage gives the build tools, and the result is a function:

| File         | Function                                  | Result                                     |
| ------------ | ----------------------------------------- | ------------------------------------------ |
| `scheme.nix` | `mkScheme { name, colors }`               | one scheme: the GTK theme and the KDE themes |
| `icons.nix`  | `mkIcons { name, fgcolor, selectedbg }`   | the icon theme of a scheme                 |
| `theme.nix`  | `mkTheme { name, light, dark, contrast }` | three schemes in one theme                 |
| `lib.nix`    | `mkThemeFrom { name, colorSchemes }`      | a theme from presets and colors            |

`mkScheme` knows no preset: it takes the colors alone. A color that is not
given takes the value of the default scheme. Each scheme links the icon theme
of `mkIcons`, thus a change to a style sheet does not build the icons again.

`mkTheme` takes three results of `mkScheme`, and puts them in one package as
`<name>-light`, `<name>-dark` and `<name>-contrast`. A scheme can be in more
than one place: the build copies it and replaces its name in the files and in
the file names. `mkThemeFrom` gives the colors of the presets, fills in a
scheme that is not given, and builds two schemes with the same colors one time.

The theme `<name>` is a copy of the light scheme. `merge-css.py` writes its
GTK4 style sheet:

1. It puts the text of each `@import` in place of the import. GTK4 reads no
   `@import` in an `@media` block.
2. It writes each relative `url()` relative to `gtk-4.0/`. The GTK files of the
   dark and of the contrast scheme are copies in `<name>/dark/` and
   `<name>/contrast/`, thus the theme points to no other directory.
3. It puts the dark scheme in `@media (prefers-color-scheme: dark)`, and the
   contrast scheme in `@media (prefers-contrast: more)`. Without a contrast
   scheme, the style sheet has no contrast block.
4. GTK reads `@define-color` only outside an `@media` block. Thus each color of
   a block gets a prefix, for example `@scheme_dark_bg_color`, and its
   definition goes before the block. The script stops if a definition keeps a
   name without the prefix: that definition would replace a color of the light
   scheme.

The same script writes `<name>/gtk-3.0/gtk-dark.css` from the dark scheme.
`checks.css-combined` reads both style sheets with the parsers of GTK3 and
GTK4.

## The modules in detail

### The three schemes

A theme holds a light scheme, a dark scheme and a high contrast scheme:

```nix
programs.mz-gtk-theme = {
  enabled = true;
  name = "mz";
  variant = "dark";

  light.preset = "windows-standard"; # Windows XP "Windows Standard"
  dark.preset = "dark"; # Redmond97 SE "Dusk Red"
  contrast = null;
};
```

A scheme takes two keys:

| Key      | Meaning                                                  |
| -------- | -------------------------------------------------------- |
| `preset` | the name of a scheme in `presets.nix`                    |
| `colors` | single colors, which win over the same color of `preset` |

A scheme that is null takes the colors of another one. A configuration that
gives only `dark` gets the dark scheme in all three. When `contrast` is null,
the high contrast scheme follows the color scheme.

The theme has these directories below `share/themes`:

| Name                    | Contents                                                       |
| ----------------------- | -------------------------------------------------------------- |
| `mz-light`     | the light scheme                                               |
| `mz-dark`      | the dark scheme                                                |
| `mz-contrast`  | the high contrast scheme                                       |
| `mz`           | the three schemes in one GTK4 style sheet; else the light one  |

GTK2, GTK3, GTK4, Xfwm4 and rofi select a scheme by its name. The GTK4 style
sheet of `mz` holds a block for `@media (prefers-color-scheme: dark)`
and one for `@media (prefers-contrast: more)`. Thus a program with that theme
follows the color scheme and the contrast of the desktop, also while it runs.

The theme of each scheme also holds an icon theme below `share/icons/<name>`:
the action icons of SE98kde in the colors of the scheme. The icons of the window
buttons come from SE98. The theme inherits SE98, which looks for missing icons
in Chicago95, then Papirus symbolic icons, then Adwaita.

A scheme can also start from a preset and change single colors:

```nix
dark = {
  preset = "dark";
  colors = {
    activetitle = "#1a3a6c";
    activetitle1 = "#2a5a9c";
  };
};
```

### A program that libadwaita draws

libadwaita reads a theme only from `GTK_THEME`. Give it the theme with the
three schemes, for that program alone:

```sh
GTK_THEME=mz ghostty
```

Do not set `GTK_THEME` for the session. GTK3 and GTK4 then read no theme from
GSettings, and stay on one scheme.

### The scheme of a running session

`variant` gives the scheme of a new session. A running session takes another
scheme from these values, and none of them needs a rebuild:

| Value                                              | Who reads it                                |
| -------------------------------------------------- | ------------------------------------------- |
| `org.gnome.desktop.interface gtk-theme`            | GTK3, GTK4, kwm and rofi                    |
| `org.gnome.desktop.interface icon-theme`           | GTK3 and GTK4                               |
| `org.gnome.desktop.interface color-scheme`         | libadwaita, a program that follows dark     |
| `org.gnome.desktop.a11y.interface high-contrast`   | libadwaita, through the settings portal     |

A script that changes to the light scheme sets the four:

```sh
gsettings set org.gnome.desktop.interface gtk-theme mz-light
gsettings set org.gnome.desktop.interface icon-theme mz-light
gsettings set org.gnome.desktop.interface color-scheme prefer-light
gsettings set org.gnome.desktop.a11y.interface high-contrast false
```

A GTK3 or GTK4 program that runs takes the new scheme at once. GTK finds a
theme in `$XDG_DATA_DIRS/themes`, so the theme must be in a profile.
`installPackages` puts it there.

GTK 4.22 reads the color scheme from the settings portal at the start, but
applies it to `@media (prefers-color-scheme)` only after the first change. A
GTK4 program without libadwaita that starts with the dark scheme thus shows the
light rules of `mz`. libadwaita gives the color scheme to GTK itself,
so a libadwaita program has no such fault. A GTK4 program without libadwaita
reads the theme of its scheme by name, and does not use `mz`.

### Options

| Option                      | Default            | Meaning                                            |
| --------------------------- | ------------------ | -------------------------------------------------- |
| `enabled`                   | `false`            | whether the module writes anything                  |
| `name`                      | `"mz"`    | the name of the theme below `share/themes`          |
| `light`, `dark`, `contrast` | `null`             | the schemes; refer to "The three schemes"           |
| `variant`                   | `"dark"`           | `light`, `dark` or `contrast`: the start scheme     |
| `titlebarButtons`           | all                | the buttons of a title bar                          |
| `decorationLayout`          | that of the theme  | `gtk-decoration-layout`, the buttons that GTK draws |
| `windowManagerButtonLayout` | that of the theme  | the buttons that the window manager draws           |
| `baseFontSize`              | `9`                | the size of the interface font, in points           |
| `iconTheme`                 | that of the scheme | SE98, Chicago95, Papirus symbolic, then Adwaita     |
| `cursorTheme`               | Adwaita 16         | the cursor theme                                    |
| `fontRendering`             | 96 dpi, hintslight | antialias, hinting, subpixel order and dpi          |
| `gtk3Settings`              | `{ }`              | keys to add to the GTK3 settings, or to replace     |
| `gtk4Settings`              | `{ }`              | keys to add to the GTK4 settings, or to replace     |
| `extraCss`                  | `""`               | style sheet rules below the theme                   |
| `installPackages`           | `true`             | whether the theme goes into the profile             |

Xfwm4 reads the theme by name. Set the same name in the property
`/general/theme` of the channel `xfwm4`.

KWin reads the decoration from `share/aurorae/themes/<name>`. Select it in
System Settings, or write these keys in `~/.config/kwinrc`:

```ini
[org.kde.kdecoration2]
library=org.kde.kwin.aurorae.v2
theme=__aurorae__svg__mz-standard
ButtonsOnLeft=M
ButtonsOnRight=IAX
```

Plasma reads the panel style from `share/plasma/desktoptheme/<name>`. Select
it in System Settings, or write these keys in `~/.config/plasmarc`:

```ini
[Theme]
name=mz-standard
```

### The interface font

The theme names no font and installs none. It takes the first family of
`fonts.fontconfig.defaultFonts.sansSerif` and writes it in the GTK settings, in
`~/.gtkrc-2.0` for the GTK2 style of Qt, and in the title bar of a GTK4
program. `baseFontSize` gives the size, in points. Thus a program that reads a
GTK setting and a program that asks fontconfig alone draw with one font.

Windows 9x draws its interface with MS Sans Serif at 8 points. `fonts/` holds
that font, and the flake gives it as `packages.<system>.ms-sans-serif`:

```nix
{
  fonts.packages = [ mz-gtk-theme.packages.x86_64-linux.ms-sans-serif ];
  fonts.fontconfig.defaultFonts.sansSerif = [ "MS Sans Serif" ];
}
```

The font draws a pixel grid, so a web page and a document also get that grid. A
configuration that wants that grid in the interface alone names another family
in the list, and the theme then follows it:

```nix
{ fonts.fontconfig.defaultFonts.sansSerif = [ "DejaVu Sans" ]; }
```

A standalone Home Manager reads no NixOS option. It gets the family of
`osConfig` when Home Manager runs as a NixOS module, and `sans-serif` when it
runs alone; fontconfig then selects the font.

### A program that draws its own scroll bar

GTK4 draws a scroll bar on top of the content. The theme paints the trough with
a dither image, which then hides the text below the bar.
`config.programs.mz-gtk-theme.scrollbarCss` is a style sheet that shows
the slider alone. Give the file to such a program, for example with the
`gtk-custom-css` key of Ghostty.

### rofi

Each scheme has a rofi theme with the menu style: a raised 3D frame, a sunken
text box and the selection color on the selected row. The file is
`share/themes/<name>/rofi/mz.rasi` in the package of the scheme. The
theme gives no font, so rofi uses its own `font` setting.

```nix
programs.rofi.theme =
  "${mz-gtk-theme.packages.${system}.dark}/share/themes/mz-dark/rofi/mz.rasi";
```

## More options

[README.md](README.md) gives the option `colors`. These are the three other
options of `mkScheme`.

### name

The name of the theme. It sets the directory below `share/themes` and the value
of `gtk-theme-name`. The default is `mz-gtk-theme`.

The flake gives a different name to each preset package. The name is
`mz-<preset>`. The two exceptions are `mz-98` for
`windows-classic` and `mz-standard` for `windows-standard`.

### Calculated colors

The build calculates three more colors from `bgcolor`. It multiplies each
channel, then it adds a gain. Change the multipliers and the gains in the same
`colors` set:

| Name                   | Default         | Function             |
| ---------------------- | --------------- | -------------------- |
| `highlightMultiplier`  | `1.3`           | light edge           |
| `shadowMultiplier`     | `0.7`           | dark edge            |
| `disabledFgMultiplier` | `0.8`           | disabled text        |
| `highlightGain`        | `[ 0.1 0.1 0.1 ]` | red, green and blue to add to the light edge |
| `shadowGain`           | `[ 0.0 0.0 0.0 ]` | red, green and blue to add to the dark edge  |

A gain of `0.1` adds 10 percent of full intensity. A negative gain removes
intensity. The build limits each channel to the range 0 to 255.

With the default `bgcolor`, the build calculates `#575858` for the light edge,
`#212222` for the dark edge and `#262727` for the disabled text.

A Windows scheme holds these three colors. Thus you can give them in `colors`
and stop the calculation. Each preset does this:

| Name         | Windows color     | Function      |
| ------------ | ----------------- | ------------- |
| `highlight`  | ControlLightLight | light edge    |
| `shadow`     | ControlDark       | dark edge     |
| `disabledfg` | GrayText          | disabled text |

The build also calculates `chromiumbase`, the address bar of Chromium, and
`chromiumframe`, its tab strip. Refer
to [Chromium and Brave](#chromium-and-brave).

The bar of kwm takes four colors from `xfwm4/themerc`. The build calculates
each one that `colors` does not give:

| Name            | Default        | Function                         |
| --------------- | -------------- | -------------------------------- |
| `barbg`         | `basecolor`    | bar background                   |
| `barfg`         | `basefg`       | bar text                         |
| `barselectedfg` | `barfg`        | selected tag, focused title      |
| `baremptyfg`    | `disabledfg`   | tags without windows             |

### titlebarButtons

An attribute set with two boolean values. Both are `true` by default.

| Name       | Function                    |
| ---------- | --------------------------- |
| `minimize` | show the minimize button    |
| `maximize` | show the maximize button    |

The option sets `gtk-decoration-layout` for GTK and `button_layout` for Xfwm4.
The attribute `passthru.decorationLayout` holds the GTK value. Use it if you
must set the same order at another place.

## More examples

### Example 1: the default scheme

```bash
nix build .#default
```

The default package is a theme with three schemes, `mz`: the light
scheme is "Windows Standard", the dark scheme is "Dusk Red", and the contrast
scheme is "windows-classic". It has all the title bar buttons.

### Example 2: a scheme of Windows

Build the package of a preset. This is the gray scheme of Windows 95 and of
Windows 98:

```bash
nix build .#windows-classic
```

The name of this theme is `mz-98`. The face color is `#c0c0c0`. The
title bar is navy `#000080`. The light edge is white and the dark edge is gray
`#808080`.

### Example 3: the colors of Luna

```bash
nix build .#luna
```

The face color is `#ece9d8` and the title bar is blue `#0054e3`. Build
`.#luna-silver` for the gray Luna. Build `.#luna-olive` for the green Luna.

### Example 4: one color of a preset

The values in `colors` have priority over the values of the preset. This
example takes Luna and makes the title bar red:

```nix
inputs.mz-gtk-theme.packages.${system}.luna.override (old: {
  name = "win-luna-red";
  colors = old.colors // {
    activetitle = "#6c2525";
    activetitle1 = "#6c2525";
  };
})
```

The result keeps the face color `#ece9d8` of Luna.

### Example 5: a tiling window manager

A tiling window manager does not use the minimize button or the maximize
button. Remove them:

```nix
pkgs.mz-gtk-theme.override {
  titlebarButtons = {
    minimize = false;
    maximize = false;
  };
}
```

The theme then holds `gtk-decoration-layout=icon:close` and `button_layout=O|C`.
To keep only the minimize button, set `maximize = false` alone. The result is
`icon:minimize,close` and `O|HC`.

### Example 6: a different accent color

Change one color and keep the other defaults:

```nix
pkgs.mz-gtk-theme.override {
  name = "mz-teal";
  colors = {
    selectedbg = "#1c6664";
    activetitle = "#1c6664";
    activetitle1 = "#1c6664";
  };
}
```

### Example 7: flat edges

Set both multipliers to `1.0` and both gains to zero. The light edge and the
dark edge then get the color of `bgcolor`. The widgets become flat:

```nix
pkgs.mz-gtk-theme.override {
  colors = {
    highlightMultiplier = 1.0;
    shadowMultiplier = 1.0;
    highlightGain = [ 0.0 0.0 0.0 ];
    shadowGain = [ 0.0 0.0 0.0 ];
  };
}
```

### Example 8: a stronger 3D edge

Increase the difference between the two edges:

```nix
pkgs.mz-gtk-theme.override {
  colors = {
    highlightMultiplier = 1.8;
    shadowMultiplier = 0.4;
  };
}
```

## What the package contains

```
share/themes/<name>/
├── gtk-2.0/    resource files and images
├── gtk-3.0/    style sheets, settings.ini and images
├── gtk-4.0/    style sheets and settings.ini
├── xfwm4/      window decorations
├── wine/       a registry file with the same colors
├── rofi/       a rofi theme with the menu style
├── index.theme
└── LICENSE
share/aurorae/themes/<name>/
                the KWin decoration
share/plasma/desktoptheme/<name>/
                the Plasma style
share/icons/<name>/
                the icon theme, the action icons of SE98kde (a link to
                the result of mkIcons)
```

This is one scheme, the result of `mkScheme`. A result of `mkTheme` holds the
same files for `<name>-light`, `<name>-dark` and `<name>-contrast`, and the
theme `<name>` with the three schemes in its GTK4 style sheet.

## Chromium and Brave

Chromium reads its colors from the theme when its appearance setting is "GTK".
It reads no palette. For each color it makes a chain of CSS nodes, draws the
background, the text or the border of the chain and takes the average of the
pixels. It adds the class `chromium` to each node, thus a rule with this class
applies only to Chromium. `gtk-3.0/gtk-chromium.css` holds these rules.

`chromium-colors` in the development shell does the same steps and prints each
color with its node. Use it after a change to the style sheets:

```bash
preview-theme dark chromium-colors
```

| Part of the browser      | Node                            | Color of the scheme    |
| ------------------------ | ------------------------------- | ---------------------- |
| tab strip                | `menubar`, `menubar:backdrop`   | `chromiumframe`        |
| inactive tab text        | `menubar label.title`           | `fgcolor`              |
| toolbar and active tab   | `window.background`             | `bgcolor`              |
| toolbar text and icons   | `label`                         | `fgcolor`              |
| address bar              | `textview.view`                 | `chromiumbase`         |
| address bar text         | `textview.view text`            | `basefg`               |
| menus                    | `menu`, `menuitem:hover`        | `bgcolor`, `selectedbg` |
| disabled text            | `label:disabled`                | `disabledfg`           |

The table is for "Use system title bar and borders". Without that setting,
Chromium draws its own frame from `decoration` and `headerbar.titlebar`, as a
GTK window with client side decorations. The `menubar` of a GTK program
keeps `bgcolor`.

Chromium draws the address bar with no 3D edge. A dark text box on a dark
window then looks the same as the active tab. Thus `chromiumbase` is
`basecolor` at 40 percent when `basecolor` is darker than `bgcolor`, and
`basecolor` in all other schemes. Give `chromiumbase` in `colors` to set a
different color.

Brave paints the top corners of the toolbar in the header color of its own
palette, `kColorSysHeader`, also in the "GTK" appearance. No style sheet can
change that color. Thus `chromiumframe` is that color, and the tab strip and
the corners are the same: `#1f1f23` when `basecolor` is darker than
`bgcolor`, else `#e4e4e5`. These two values are correct only when Brave has
no theme color. A theme color in brave://settings/appearance changes the
corners and not the tab strip.

Brave also takes its focus ring and its toggle buttons from its own theme
color, not from GTK.

## Notes

- GTK3 reads `settings.ini` from the theme directory. GTK4 does not. A user
  file in `~/.config/gtk-3.0/settings.ini` has priority over the theme.
- The GTK4 style sheet comes to the applications through
  `~/.config/gtk-4.0/gtk.css`, because GTK4 does not apply a theme by name.
  Home Manager writes that file.
- The image `menu_side.png` is for the Xfce4 whisker menu. This build makes it
  without a text label, because the label needs the font Lucida Sans.
