# mz-gtk-theme

The controls of BeOS R5 for GTK2, GTK3, GTK4, Qt5 and Qt6, as the
[Olo desktop](https://github.com/benmyles/olo) draws them: raised buttons with
a gradient face, sunken wells for text and lists, the window frame of 5 pixels,
slanted folder tabs, gray list selections, and antialiased Helvetica text.
The colors come from presets: BeOS, the 27 other themes of Olo, and the
Windows schemes of the theme that this one comes from,
[win-classic-theme](https://github.com/menduz/win-classic-theme).

All the images are made in the Nix build, from the colors of the preset.
[DEVELOPMENT.md](DEVELOPMENT.md) tells how.

## Screenshots

### `beos`

![The beos scheme: a window with its menu open](screenshots/mz-beos.png)

![The GTK3 widgets of the beos scheme](screenshots/mz-beos-widgets.png)

![The Qt5 widgets of the beos scheme](screenshots/mz-beos-widgets-qt5.png)

### `beos-dark`

![The GTK3 widgets of the beos-dark scheme](screenshots/mz-beos-dark-widgets.png)

### The themes of Olo

![The light scheme of each theme of Olo](screenshots/mz-olo-light.png)

## Presets

Build a preset with its name:

```bash
nix build .#beos
```

| Preset                | Scheme                                                  |
| --------------------- | ------------------------------------------------------- |
| `beos`, `beos-dark`   | BeOS R5, light and dark                                 |
| `olo-<theme>`         | a theme of Olo, and `olo-<theme>-dark`: `olo-classic`, `olo-platinum`, `olo-amiga`, `olo-aqua`, `olo-nord`, `olo-dracula`, `olo-solarized`, ... |
| `windows-standard`    | Windows 2000 and XP                                     |
| `windows-classic`     | Windows 95 and 98                                       |
| `dark`, `teal`, `luna`, ... | the other Windows schemes of `presets.nix`        |

The theme below `share/themes` is `mz-<preset>`. The package of a preset with
a dark preset holds `mz-<preset>-light`, `mz-<preset>-dark`, and
`mz-<preset>` with both schemes in one GTK4 style sheet. `nix build .#default`
builds `mz`, with a light, a dark and a high contrast scheme.

## Colors

`.override` changes the colors of a package. A color here has priority over the
color of the preset:

```nix
mz-gtk-theme.packages.${system}.beos.override (old: {
  name = "mz-beos-green";
  colors = old.colors // {
    activetitle = "#4caf50";
    activetitle1 = "#81c784";
  };
})
```

The main colors:

| Name                | Function                                          |
| ------------------- | ------------------------------------------------- |
| `bgcolor`, `fgcolor` | the window and its text                          |
| `basecolor`, `basefg` | text boxes and lists, and their text            |
| `selectedbg`, `selectedtext` | a selected row and selected text         |
| `border`, `highlight`, `shadow` | the outline and the two 3D edges      |
| `activetitle`, `activetitle1`, `activetitletext` | the active title bar |
| `inactivetitle`, `inactivetitletext` | the inactive title bar           |
| `buttonface`        | the face of a button                              |
| `accent`            | the filled part of a slider                       |
| `focuscolor`        | the keyboard focus                                |
| `statusbar`         | the fill of a progress bar                        |
| `menubg`, `menuselectedbg`, `menuselectedtext` | menus                 |
| `tooltipbg`, `tooltipfg` | tool tips                                    |

Give each color as `#rrggbb`. A color that a preset does not give takes a value
from the other colors. `dev/contrast.py` checks the contrast of each preset.

## NixOS and Home Manager

A session has a system part and a user part, so the flake gives two modules
with the same options below `programs.mz-gtk-theme`. Give the same block to
both:

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager.url = "github:nix-community/home-manager";
    mz-gtk-theme.url = "github:menduz/mz-gtk-theme";
  };

  outputs =
    { nixpkgs, home-manager, mz-gtk-theme, ... }:
    let
      theme = {
        enabled = true;
        variant = "light";
        light.preset = "beos";
        dark.preset = "beos-dark";
      };
    in
    {
      nixosConfigurations.desktop = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [
          mz-gtk-theme.nixosModules.default
          home-manager.nixosModules.home-manager
          (
            { pkgs, ... }:
            {
              programs.mz-gtk-theme = theme;

              # The theme installs no font: it takes the first family of
              # this list. FreeSans is a Helvetica, as the Swis721 of BeOS.
              fonts.packages = [ pkgs.freefont_ttf ];
              fonts.fontconfig.defaultFonts.sansSerif = [ "FreeSans" ];

              home-manager.users.alice = {
                imports = [ mz-gtk-theme.homeManagerModules.default ];
                programs.mz-gtk-theme = theme // { installPackages = false; };
              };
            }
          )
        ];
      };
    };
}
```

| Module                       | What it writes                                                        |
| ---------------------------- | --------------------------------------------------------------------- |
| `nixosModules.default`       | the theme, `/etc/xdg/gtk-{3,4}.0/settings.ini`                         |
| `homeManagerModules.default` | the GTK files of the user, `~/.gtkrc-2.0` for Qt, the cursor, GSettings |

`light`, `dark` and `contrast` take a `preset` and single `colors`. `variant`
gives the scheme at the start of a session; `gsettings set
org.gnome.desktop.interface gtk-theme mz-dark` changes it while the session
runs. `baseFontSize` (9) gives the size of the text, in points.
[DEVELOPMENT.md](DEVELOPMENT.md) gives the other options.

The overlay puts `mz-gtk-theme` in `pkgs`:

```nix
{ nixpkgs.overlays = [ mz-gtk-theme.overlays.default ]; }
```

## License

GPL 3, refer to `LICENSE`. The images and the style sheets come from
win-classic-theme and from Redmond97 SE by Sliver X.

The look of the controls and the palettes of `olo.nix` come from the Olo
desktop, under the MIT license: `LICENSE.olo` holds its notice.

`icons/SE98kde/` holds the action icons of
[SE98KDE](https://github.com/Dejweed/SE98KDE) by Dejweed, under the GPL 2, with
the license and the readme of the author. `fonts/` holds "MS Sans Serif" by
"lou", under the
[Creative Commons Attribution Share Alike 3.0](http://creativecommons.org/licenses/by-sa/3.0/)
license, with the license and the readme of the author. The SE98 package
copies the symbolic icons of Papirus (GPL 3) into a fallback theme.
