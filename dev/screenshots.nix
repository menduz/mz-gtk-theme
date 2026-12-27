# The screenshots of the theme.
#
# `themes` is a set of built themes. The name of an attribute is the name of
# the theme, the one below `share/themes`. The build takes the screenshots of
# all the themes on one X server that holds only Xfwm4 and one application at a
# time. `desktopThemes` is a set of the same kind: each of these themes gets
# only the screenshot of the desktop, `<name>.png`.
#
# `sheets` gives pictures that hold the desktop of many themes: each name is
# the name of a picture, `<name>.png`, and each value is a list of
# `{ label, name, package }`, a theme and the text below it. The desktops of a
# sheet do not go in the result alone.
#
# The result is a directory of PNG files. `update-screenshots` copies them to
# `screenshots/` in the working tree, and it also updates the icon sheets of
# `icon-sheets.nix`.
{
  lib,
  callPackage,
  runCommand,
  runCommandCC,
  writeShellApplication,
  writeText,
  makeFontsConf,
  pkg-config,
  glib,
  gtk3,
  gtk4,
  libsForQt5,
  qt6Packages,
  dbus,
  xvfb,
  xfwm4,
  xfconf,
  xsetroot,
  xprop,
  xdotool,
  imagemagick,
  adwaita-icon-theme,
  chicago95,
  librsvg,
  liberation_ttf,
  freefont_ttf,
  opensnitch-ui,
  update-icon-sheets,
  themes,
  desktopThemes ? { },
  sheets ? { },

  # The scheme of the screenshots of the demos. AGENTS.md asks for this one.
  demoTheme ? "mz-standard",
}:
let
  # The icon theme of each scheme inherits SE98, and SE98 inherits Chicago95.
  se98 = callPackage ../win98se.nix { };

  # The window with one widget of each kind. The screenshot script starts it.
  showcase =
    runCommandCC "mz-showcase"
      {
        nativeBuildInputs = [ pkg-config ];
        buildInputs = [ gtk3 ];
        meta = {
          description = "Widget showcase window for the screenshots of mz-gtk-theme";
          mainProgram = "showcase";
        };
      }
      ''
        mkdir -p "$out/bin"
        $CC -O2 -Wall -o "$out/bin/showcase" ${./showcase.c} \
          $(pkg-config --cflags --libs gtk+-3.0)
      '';

  disableProgressPulse = runCommandCC "mz-disable-progress-pulse" { } ''
    mkdir -p "$out/lib"
    $CC -shared -fPIC -O2 -Wall -Wextra \
      -o "$out/lib/disable-progress-pulse.so" \
      ${./disable-progress-pulse.c}
  '';

  makeQtShowcase =
    {
      name,
      qtbase,
      stylePlugin,
      wrapQtAppsHook,
      pkgConfigName,
    }:
    runCommandCC name
      {
        nativeBuildInputs = [
          pkg-config
          wrapQtAppsHook
        ];
        buildInputs = [
          qtbase
          stylePlugin
        ];
        meta = {
          description = "Qt widget showcase window for the screenshots of mz-gtk-theme";
          mainProgram = name;
        };
      }
      ''
        mkdir -p "$out/bin"
        $CXX -std=c++17 -fPIC -O2 -Wall -Wextra -o "$out/bin/${name}" \
          ${./qt-showcase.cpp} $(pkg-config --cflags --libs ${pkgConfigName})
        wrapQtApp "$out/bin/${name}"
      '';

  qt5Showcase = makeQtShowcase {
    name = "qt5-showcase";
    inherit (libsForQt5) qtbase wrapQtAppsHook;
    stylePlugin = libsForQt5.qtstyleplugins;
    pkgConfigName = "Qt5Widgets";
  };

  qt6Showcase = makeQtShowcase {
    name = "qt6-showcase";
    inherit (qt6Packages) qtbase wrapQtAppsHook;
    stylePlugin = qt6Packages.qt6gtk2;
    pkgConfigName = "Qt6Widgets";
  };

  # The interface font of the screenshots: FreeSans (GNU FreeFont, from the
  # Nimbus Sans of URW), a Helvetica as the Swis721 of BeOS, antialiased. The
  # pixel font of Windows 9x and Liberation stay beside it.
  msSansSerif = callPackage ../fonts { };

  baseFontsConf = makeFontsConf {
    fontDirectories = [
      freefont_ttf
      msSansSerif
      liberation_ttf
    ];
  };

  # `makeFontsConf` reads the font directories of a package, and not its
  # `etc/fonts/conf.d`. The rule of the font package comes in here, so the
  # screenshots show the text of a session of a user.
  fontsConf = writeText "mz-fonts.conf" ''
    <?xml version="1.0"?>
    <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
    <fontconfig>
      <include>${baseFontsConf}</include>
      <include>${msSansSerif}/etc/fonts/conf.d/60-ms-sans-serif.conf</include>
    </fontconfig>
  '';

  # The X server, the window manager and the applications, with an environment
  # that holds no setting of the user.
  screenshot = writeShellApplication {
    name = "mz-screenshot";
    runtimeInputs = [
      dbus
      xvfb
      xfwm4
      xfconf
      xsetroot
      xprop
      xdotool
      imagemagick
      showcase
      qt5Showcase
      qt6Showcase
      opensnitch-ui
      gtk3.dev # gtk3-widget-factory
      gtk4.dev # gtk4-widget-factory
    ];
    text = ''
      # Xfconf puts its D-Bus service file below share/, and GTK finds the
      # icons and the schemas the same way.
      export XDG_DATA_DIRS=${
        lib.concatStringsSep ":" [
          "${xfconf}/share"
          # SE98 and its fallback themes. The script puts the package of
          # the theme, with the icon theme of the scheme, in front of them.
          # Adwaita stays behind them, as in the profile of a user. A toolkit
          # reads it for an icon that the other themes do not hold.
          "${se98}/share"
          "${chicago95}/share"
          "${adwaita-icon-theme}/share"
          (glib.getSchemaDataDirPath gtk3)
          (glib.getSchemaDataDirPath gtk4)
        ]
      }
      export GSETTINGS_SCHEMA_DIR=${glib.getSchemaPath gtk3}:${glib.getSchemaPath gtk4}
      # The icon of gtk4-widget-factory is an SVG file, and gdk-pixbuf reads
      # SVG with the loader of librsvg.
      export GDK_PIXBUF_MODULE_FILE=${librsvg}/lib/gdk-pixbuf-2.0/2.10.0/loaders.cache
      export FONTCONFIG_FILE=${fontsConf}
      export DBUS_SESSION_CONF=${dbus}/share/dbus-1/session.conf
      # opensnitch-ui comes from the package set, and its wrapper knows the
      # plugins of Qt6 but not the style of this theme. Qt reads the style from
      # this variable, and the wrapper keeps the value.
      export QT_PLUGIN_PATH=${qt6Packages.qt6gtk2}/lib/qt-6/plugins
      export GTK_FACTORY_PULSE_BLOCKER=${disableProgressPulse}/lib/disable-progress-pulse.so
      exec bash ${./screenshot.sh} "$@"
    '';
  };

  dirsOf = lib.mapAttrsToList (name: theme: "${theme}/share/themes/${name}");
  themeDirs =
    dirsOf themes
    ++ lib.optionals (desktopThemes != { }) ([ "--desktop-only" ] ++ dirsOf desktopThemes);
  # The desktops of one sheet, in a directory of their own, then the sheet
  # with four desktops on each row.
  sheetCommands = lib.mapAttrsToList (sheet: entries: ''
    dir=$TMPDIR/sheet-${sheet}
    mz-screenshot "$dir" --desktop-only \
      ${lib.escapeShellArgs (map (e: "${e.package}/share/themes/${e.name}") entries)}
    magick montage -font ${liberation_ttf}/share/fonts/truetype/LiberationSans-Regular.ttf \
      -pointsize 22 -background '#808080' -tile 4x -geometry +6+6 \
      ${
        lib.concatMapStringsSep " " (
          e: "-label ${lib.escapeShellArg e.label} \"$dir\"/${lib.escapeShellArg "${e.name}.png"}"
        ) entries
      } \
      "$out/${sheet}.png"
    magick mogrify -depth 8 -alpha off -strip -define png:exclude-chunks=date "$out/${sheet}.png"
  '') sheets;

  demoArgs = lib.optionals (themes ? ${demoTheme}) [
    "--demos"
    demoTheme
    "${placeholder "out"}/demos"
  ];
in
{
  inherit showcase screenshot;

  screenshots =
    runCommand "mz-screenshots"
      {
        nativeBuildInputs = [
          screenshot
          imagemagick
        ];
        meta.description = "Screenshots of mz-gtk-theme";
      }
      ''
        mz-screenshot ${lib.escapeShellArgs demoArgs} "$out" \
          ${lib.escapeShellArgs themeDirs}
        ${lib.concatStringsSep "\n" sheetCommands}
      '';

  # `update-screenshots` in the development shell. It builds the screenshots
  # and puts them in the working tree.
  update = writeShellApplication {
    name = "update-screenshots";
    runtimeInputs = [ update-icon-sheets ];
    text = ''
      if [ ! -e ./lib.nix ] || [ ! -e ./presets.nix ]; then
        echo "update-screenshots: run this in the directory of the theme" >&2
        exit 1
      fi
      if ! out=$(nix build --no-link --print-out-paths .#screenshots); then
        echo "update-screenshots: the build failed. Nix reads the files that" >&2
        echo "Git tracks, so a new file needs 'git add' first." >&2
        exit 1
      fi
      mkdir -p screenshots demos
      install -m 644 "$out"/*.png screenshots/
      install -m 644 "$out"/demos/*.png demos/
      echo "update-screenshots: wrote"
      ls -1 screenshots/ demos/
      update-icon-sheets
    '';
  };
}
