{
  description = "mz-gtk-theme: the controls of BeOS, as the Olo desktop draws them, for GTK2, GTK3, GTK4, Qt, Xfwm4, KWin and Plasma";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs =
    { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;

      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forEachSystem = f: lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});

      presets = import ./presets.nix;

      # The name of the theme that a preset builds. The name below share/themes
      # is not the name of the Windows scheme.
      themeName =
        preset:
        {
          windows-classic = "mz-98";
          windows-standard = "mz-standard";
        }
        .${preset} or "mz-${preset}";

      # The schemes that the screenshots show. The first two are also the
      # light and the dark scheme of the icon sheets.
      shown = [
        "windows-standard"
        "dark"
        "beos"
      ];

      # The schemes of Windows 95, 98 and 2000. screenshots/mz.png
      # shows the desktop of each one.
      classic = [
        "windows-classic"
        "windows-standard"
        "brick"
        "desert"
        "lilac"
        "maple"
        "marine"
        "plum"
        "pumpkin"
        "rainy-day"
        "red-white-blue"
        "rose"
        "slate"
        "spruce"
        "storm"
        "wheat"
      ];

      # The presets with a light and a dark scheme. The screenshots show the
      # desktop with the two schemes of each one. The themes of Olo are in two
      # sheets of their own: `oloSheets`.
      isOlo = lib.hasPrefix "olo-";
      pairs = lib.filter (preset: presets ? "${preset}-dark" && !isOlo preset) (lib.attrNames presets);
      oloThemes = lib.filter (preset: isOlo preset && presets ? "${preset}-dark") (lib.attrNames presets);

      winLibFor = pkgs: pkgs.callPackage ./lib.nix { };

      # One package for each preset: one scheme. A preset <name> with a preset
      # <name>-dark gives a theme with the two schemes: <name> is the light
      # scheme and <name>-dark is the dark scheme.
      themesFor =
        pkgs:
        lib.mapAttrs (
          preset: colors:
          if presets ? "${preset}-dark" then
            (winLibFor pkgs).mkThemeFrom {
              name = themeName preset;
              colorSchemes = {
                light.preset = preset;
                dark.preset = "${preset}-dark";
              };
            }
          else
            (winLibFor pkgs).mkScheme {
              inherit colors;
              name = themeName preset;
            }
        ) presets;

      # The icon sheets show the icons of the light scheme and of the dark
      # scheme of the screenshots.
      iconSheetsFor =
        pkgs:
        let
          themes = themesFor pkgs;
          scheme = preset: {
            inherit preset;
            package = themes.${preset};
            name = themeName preset;
          };
        in
        pkgs.callPackage ./dev/icon-sheets.nix {
          light = scheme (lib.elemAt shown 0);
          dark = scheme (lib.elemAt shown 1);
        };
    in
    {
      # One package for each preset, plus the screenshots.
      packages = forEachSystem (
        pkgs:
        let
          themes = themesFor pkgs;
          icons = iconSheetsFor pkgs;

          # The light scheme and the dark scheme of the screenshots in one
          # theme. The presets hold no high contrast scheme, so the third
          # scheme is "windows-classic": the checks then read three blocks.
          mz-gtk-theme = (winLibFor pkgs).mkTheme {
            name = "mz";
            light = themes.windows-standard;
            dark = themes.dark;
            contrast = themes.windows-classic;
          };

          # A shown preset with a dark preset also shows all the widgets of
          # its dark scheme.
          shotThemes = lib.listToAttrs (
            map (preset: lib.nameValuePair (themeName preset) themes.${preset}) shown
            ++ map (preset: lib.nameValuePair "${themeName preset}-dark" themes.${preset}) (
              lib.filter (preset: lib.elem preset pairs) shown
            )
          );

          shots = pkgs.callPackage ./dev/screenshots.nix {
            themes = shotThemes;
            desktopThemes = removeAttrs (lib.listToAttrs (
              lib.concatMap (
                preset:
                map (scheme: lib.nameValuePair "${themeName preset}-${scheme}" themes.${preset}) [
                  "light"
                  "dark"
                ]
              ) pairs
            )) (lib.attrNames shotThemes);
            sheets = {
              mz = map (preset: {
                label = preset;
                name = themeName preset;
                package = themes.${preset};
              }) classic;
            }
            // lib.listToAttrs (
              map
                (
                  scheme:
                  lib.nameValuePair "mz-olo-${scheme}" (
                    map (preset: {
                      label = preset;
                      name = "${themeName preset}-${scheme}";
                      package = themes.${preset};
                    }) oloThemes
                  )
                )
                [
                  "light"
                  "dark"
                ]
            );
            update-icon-sheets = icons.update;
          };
        in
        themes
        // {
          default = mz-gtk-theme;
          inherit mz-gtk-theme;
          inherit (shots) screenshots showcase;
          icon-sheets = icons.sheets;
          # The interface font of Windows 9x. The modules install no font: they
          # read the family of `fonts.fontconfig.defaultFonts.sansSerif`, so a
          # configuration puts this package in `fonts.packages` and the name
          # "MS Sans Serif" in that list.
          ms-sans-serif = pkgs.callPackage ./fonts { };
          # The icon theme that the icon theme of each scheme inherits. It inherits
          # Chicago95.
          se98 = pkgs.callPackage ./win98se.nix { };
        }
      );

      devShells = forEachSystem (
        pkgs:
        let
          icons = iconSheetsFor pkgs;
          shots = pkgs.callPackage ./dev/screenshots.nix {
            themes = { }; # the shell makes the screenshots with `nix build`
            update-icon-sheets = icons.update;
          };
        in
        {
          default = pkgs.callPackage ./dev/shell.nix {
            inherit (shots) screenshot showcase;
            update-icon-sheets = icons.update;
            update-screenshots = shots.update;
          };
        }
      );

      # `nix flake check` reads the style sheets with the parser of GTK.
      # `callPackage` puts `override` beside the checks, and that one is no
      # derivation.
      checks = forEachSystem (
        pkgs:
        lib.filterAttrs (_: lib.isDerivation) (
          pkgs.callPackage ./dev/checks.nix {
            theme = self.packages.${pkgs.system}.windows-standard;
            themeName = themeName "windows-standard";
            combined = self.packages.${pkgs.system}.mz-gtk-theme;
            # The build is not necessary: the colors are an attribute of the
            # derivation.
            presetColors = lib.mapAttrs (
              preset: colors:
              ((winLibFor pkgs).mkScheme {
                inherit colors;
                name = themeName preset;
              }).colors
            ) presets;
          }
        )
      );

      # `nix fmt` gives its shape to a Nix file. The style sheets have no
      # formatter: prettier wrote the style properties of GTK3
      # (`-GtkTreeView-expander-size`) in lower case, and GTK3 then ignored them.
      formatter = forEachSystem (
        pkgs:
        pkgs.writeShellApplication {
          name = "mz-fmt";
          runtimeInputs = [
            pkgs.nixfmt-rfc-style
            pkgs.findutils
          ];
          text = ''
            if [ "$#" -eq 0 ]; then
              set -- .
            fi
            find "$@" -name '*.nix' -not -path '*/.git/*' -exec nixfmt {} +
          '';
        }
      );

      # The system part and the user part of a session. A configuration that
      # uses Home Manager imports both, and declares the same
      # `programs.mz-gtk-theme` block in each one.
      # The functions that build the theme. Refer to lib.nix.
      lib = forEachSystem winLibFor;

      nixosModules.default = import ./nixos-module.nix;
      homeManagerModules.default = import ./home-manager-module.nix;

      # `pkgs.mz-gtk-theme` and `pkgs.ms-sans-serif` in another flake. See
      # the README.
      overlays.default = final: prev: {
        mz-gtk-theme = (final.callPackage ./lib.nix { }).mkThemeFrom { };
        ms-sans-serif = final.callPackage ./fonts { };
        se98 = final.callPackage ./win98se.nix { };
      };
    };
}
