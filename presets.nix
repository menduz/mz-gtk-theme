# Color schemes for the win98 theme. Each value is a system color of Windows.
# The source of the colors is this gist:
# https://gist.github.com/zaxbux/64b5a88e2e390fb8f8d24eb1736f71e0
#
# lib.nix gives the colors of a preset to `mkScheme`, and `mkThemeFrom` takes a
# preset for each scheme. The set is also available as `presets` of lib.nix.
#
# This table shows the Windows name of each color of the theme:
#
# | Theme color         | Windows color           |
# | ------------------- | ----------------------- |
# | bgcolor             | Control                 |
# | fgcolor             | ControlText             |
# | border              | ControlDarkDark         |
# | selectedbg          | Highlight               |
# | selectedtext        | HighlightText           |
# | activetitle         | ActiveCaption           |
# | activetitle1        | GradientActiveCaption   |
# | activetitletext     | ActiveCaptionText       |
# | inactivetitle       | InactiveCaption         |
# | inactivetitletext   | InactiveCaptionText     |
# | basecolor           | Window                  |
# | basefg              | WindowText              |
# | buttonscolor        | ControlText             |
# | desktop             | Desktop                 |
# | highlight           | ControlLightLight       |
# | shadow              | ControlDark             |
# | disabledfg          | GrayText                |
#
# Windows has more colors than the theme. The theme uses one color for the
# window frame and for the dark edge of a widget, so `border` takes
# ControlDarkDark. The theme has no second color for the inactive title bar, so
# GradientInactiveCaption is not in use. The Windows presets do not give
# `tooltipbg` or `tooltipfg`, so these schemes keep the same warm tool tip. Give
# these two colors in `colors` to use Info and InfoText.
#
# A preset gives `highlight`, `shadow` and `disabledfg`, because Windows gives
# these three colors. The build then does not calculate them from `bgcolor`.
{
  # The first two schemes of the Appearance dialog of Windows.
  # Windows XP "Classic (Classic)", the scheme of Windows 95 and of Windows 98.
  windows-classic = {
    bgcolor = "#c0c0c0";
    fgcolor = "#000000";
    border = "#000000";
    selectedbg = "#000080";
    selectedtext = "#ffffff";
    activetitle = "#000080";
    activetitle1 = "#1084d0";
    activetitletext = "#ffffff";
    inactivetitle = "#808080";
    inactivetitletext = "#c0c0c0";
    basecolor = "#ffffff";
    basefg = "#000000";
    buttonscolor = "#000000";
    desktop = "#3a6ea5";
    highlight = "#ffffff";
    shadow = "#808080";
    disabledfg = "#808080";
  };
  # Windows XP "Classic (Standard)", the scheme of Windows 2000 and of Windows XP.
  windows-standard = {
    bgcolor = "#d4d0c8";
    fgcolor = "#000000";
    border = "#404040";
    selectedbg = "#0a246a";
    selectedtext = "#ffffff";
    activetitle = "#0a246a";
    activetitle1 = "#a6caf0";
    activetitletext = "#ffffff";
    inactivetitle = "#808080";
    inactivetitletext = "#d4d0c8";
    basecolor = "#ffffff";
    basefg = "#000000";
    buttonscolor = "#000000";
    desktop = "#3a6ea5";
    highlight = "#ffffff";
    shadow = "#808080";
    disabledfg = "#808080";
  };

  # The dark scheme of this theme, the "Dusk Red" colors. It is
  # the scheme that `scheme.nix` builds without colors. Windows has no dark
  # scheme, so this one gives no `highlight`, no `shadow` and no `disabledfg`:
  # the build calculates the three from `bgcolor`.
  dark = {
    bgcolor = "#303131";
    fgcolor = "#dddddd";
    border = "#060606";
    selectedbg = "#6c2525";
    selectedtext = "#dddddd";
    activetitle = "#6c2525";
    activetitle1 = "#6c2525";
    activetitletext = "#dddddd";
    inactivetitle = "#434444";
    inactivetitletext = "#8d8d8d";
    basecolor = "#1e2426";
    basefg = "#dddddd";
    buttonscolor = "#dddddd";
    desktop = "#29272b";
  };

  # The scheme of the sandbox "code": "teal-dark" is "dark" with 20 more
  # chroma (LCh), so its grays become teal. Pure grays (the text, the border)
  # do not change. The 3D edges and the disabled text have the same change,
  # so the build does not calculate them from bgcolor. The desktop of "dark"
  # has a violet tint, thus it becomes violet. White text on its selection
  # has a contrast of 4.12, below the 4.5 of dev/contrast.py, and the scheme
  # keeps that color. The title bar has the gradient of Windows XP "Teal".
  #
  # "teal" is the light scheme for it: the hues of the dark scheme with
  # the lightness of a light scheme (LCh). The controls are at L 82, the
  # window at L 97, the inactive title bar at L 55 and the border at L 27.
  # The desktop and the title bar do not change. The selection has the teal
  # of the dark scheme, darker until white text has a contrast of 4.5.
  teal = {
    bgcolor = "#b5d1d4";
    fgcolor = "#000000";
    border = "#1f4649";
    selectedbg = "#008489";
    selectedtext = "#ffffff";
    activetitle = "#008080";
    activetitle1 = "#00ccd8";
    activetitletext = "#ffffff";
    inactivetitle = "#638a8f";
    inactivetitletext = "#ffffff";
    basecolor = "#f2f7fe";
    basefg = "#000000";
    buttonscolor = "#000000";
    desktop = "#331c54";
  };
  teal-dark = {
    bgcolor = "#003c41";
    fgcolor = "#dddddd";
    border = "#060606";
    selectedbg = "#008b90";
    selectedtext = "#ffffff";
    activetitle = "#008080";
    activetitle1 = "#00ccd8";
    activetitletext = "#ffffff";
    inactivetitle = "#005155";
    inactivetitletext = "#8d8d8d";
    basecolor = "#002d48";
    basefg = "#dddddd";
    buttonscolor = "#dddddd";
    desktop = "#331c54";
    highlight = "#00666a";
    shadow = "#002c32";
    disabledfg = "#01979a";
  };

  # Five schemes with a light and a dark version: <name> is the light scheme
  # and <name>-dark is the dark scheme. The flake builds the package <name>
  # with the two schemes in one theme. The title bar has the same colors in
  # the two versions. These schemes give the tool tip colors: Info and
  # InfoText of Windows in the light version, and the warm tool tip of
  # "dark" in the dark version. The build calculates the 3D edges and the
  # disabled text from bgcolor. The border of a light version is half of the
  # color of its inactive title bar. With the inactive title bar color, the
  # border and the calculated shadow had almost the same color, and a button
  # had no dark outer edge.

  # "Midnight Professional", the light version.
  midnight-professional = {
    bgcolor = "#d0d6de";
    fgcolor = "#172536";
    border = "#444b53";
    selectedbg = "#b7cbe4";
    selectedtext = "#172536";
    activetitle = "#102858";
    activetitle1 = "#426c9b";
    activetitletext = "#ffffff";
    inactivetitle = "#8996a6";
    inactivetitletext = "#ffffff";
    basecolor = "#f0f3f7";
    basefg = "#172536";
    tooltipbg = "#ffffe1";
    tooltipfg = "#000000";
    buttonscolor = "#172536";
    desktop = "#6683a2";
  };
  # "Midnight Professional", the dark version.
  midnight-professional-dark = {
    bgcolor = "#41464e";
    fgcolor = "#e2e5ea";
    border = "#171b20";
    selectedbg = "#355987";
    selectedtext = "#e2e5ea";
    activetitle = "#102858";
    activetitle1 = "#426c9b";
    activetitletext = "#ffffff";
    inactivetitle = "#171b20";
    inactivetitletext = "#b0b0b0";
    basecolor = "#242830";
    basefg = "#e2e5ea";
    tooltipbg = "#ffe0a8";
    tooltipfg = "#000000";
    buttonscolor = "#e2e5ea";
    desktop = "#182432";
  };
  # "NT Graphite", the light version.
  nt-graphite = {
    bgcolor = "#c8c8c8";
    fgcolor = "#202020";
    border = "#404040";
    selectedbg = "#b0b0b0";
    selectedtext = "#202020";
    activetitle = "#333333";
    activetitle1 = "#646464";
    activetitletext = "#ffffff";
    inactivetitle = "#808080";
    inactivetitletext = "#ffffff";
    basecolor = "#f2f2f2";
    basefg = "#202020";
    tooltipbg = "#ffffe1";
    tooltipfg = "#000000";
    buttonscolor = "#202020";
    desktop = "#808080";
  };
  # "NT Graphite", the dark version.
  nt-graphite-dark = {
    bgcolor = "#414141";
    fgcolor = "#dddddd";
    border = "#171717";
    selectedbg = "#555555";
    selectedtext = "#dddddd";
    activetitle = "#333333";
    activetitle1 = "#646464";
    activetitletext = "#ffffff";
    inactivetitle = "#171717";
    inactivetitletext = "#b0b0b0";
    basecolor = "#262626";
    basefg = "#dddddd";
    tooltipbg = "#ffe0a8";
    tooltipfg = "#000000";
    buttonscolor = "#dddddd";
    desktop = "#171717";
  };
  # "Black Mesa", the light version.
  black-mesa = {
    bgcolor = "#d0d2bf";
    fgcolor = "#303523";
    border = "#4a4c40";
    selectedbg = "#c5cca5";
    selectedtext = "#303523";
    activetitle = "#444b29";
    activetitle1 = "#737c46";
    activetitletext = "#ffffff";
    inactivetitle = "#949981";
    inactivetitletext = "#ffffff";
    basecolor = "#f0f1e6";
    basefg = "#303523";
    tooltipbg = "#ffffe1";
    tooltipfg = "#000000";
    buttonscolor = "#303523";
    desktop = "#808767";
  };
  # "Black Mesa", the dark version.
  black-mesa-dark = {
    bgcolor = "#424538";
    fgcolor = "#dcdec8";
    border = "#1b1d16";
    # Darker than the olive of the design, #626b3d: the selected text then
    # has a contrast of 4.5.
    selectedbg = "#5b6437";
    selectedtext = "#dcdec8";
    activetitle = "#444b29";
    activetitle1 = "#737c46";
    activetitletext = "#ffffff";
    inactivetitle = "#1b1d16";
    inactivetitletext = "#b0b0b0";
    basecolor = "#292c23";
    basefg = "#dcdec8";
    tooltipbg = "#ffe0a8";
    tooltipfg = "#000000";
    buttonscolor = "#dcdec8";
    desktop = "#24251d";
  };
  # "Eggplant", the light version.
  eggplant = {
    bgcolor = "#d9d0e0";
    fgcolor = "#36263e";
    border = "#514a58";
    selectedbg = "#d1bbdf";
    selectedtext = "#36263e";
    activetitle = "#432957";
    activetitle1 = "#80638e";
    activetitletext = "#ffffff";
    inactivetitle = "#a395b0";
    inactivetitletext = "#ffffff";
    basecolor = "#f5eff8";
    basefg = "#36263e";
    tooltipbg = "#ffffe1";
    tooltipfg = "#000000";
    buttonscolor = "#36263e";
    desktop = "#8b789e";
  };
  # "Eggplant", the dark version.
  eggplant-dark = {
    bgcolor = "#483f50";
    fgcolor = "#e4dbeb";
    border = "#1e1825";
    selectedbg = "#634a76";
    selectedtext = "#e4dbeb";
    activetitle = "#432957";
    activetitle1 = "#80638e";
    activetitletext = "#ffffff";
    inactivetitle = "#1e1825";
    inactivetitletext = "#b0b0b0";
    basecolor = "#2c2633";
    basefg = "#e4dbeb";
    tooltipbg = "#ffe0a8";
    tooltipfg = "#000000";
    buttonscolor = "#e4dbeb";
    desktop = "#211b2b";
  };
  # "Industrial Amber", the light version.
  industrial-amber = {
    bgcolor = "#ddd2be";
    fgcolor = "#392d1d";
    border = "#544d41";
    selectedbg = "#dfc498";
    selectedtext = "#392d1d";
    activetitle = "#62431e";
    activetitle1 = "#a2773c";
    activetitletext = "#ffffff";
    inactivetitle = "#a99a82";
    inactivetitletext = "#ffffff";
    basecolor = "#f6f0e5";
    basefg = "#392d1d";
    tooltipbg = "#ffffe1";
    tooltipfg = "#000000";
    buttonscolor = "#392d1d";
    desktop = "#a48b65";
  };
  # "Industrial Amber", the dark version.
  industrial-amber-dark = {
    bgcolor = "#49443c";
    fgcolor = "#e7dbc9";
    border = "#1b1814";
    selectedbg = "#76582f";
    selectedtext = "#e7dbc9";
    activetitle = "#62431e";
    activetitle1 = "#a2773c";
    activetitletext = "#ffffff";
    inactivetitle = "#1b1814";
    inactivetitletext = "#b0b0b0";
    basecolor = "#2c2924";
    basefg = "#e7dbc9";
    tooltipbg = "#ffe0a8";
    tooltipfg = "#000000";
    buttonscolor = "#e7dbc9";
    desktop = "#211e19";
  };

  # The other classic schemes of Windows XP, in alphabetical order.
  # Windows XP "Brick".
  brick = {
    bgcolor = "#c2bfa5";
    fgcolor = "#000000";
    border = "#000000";
    selectedbg = "#8d8961";
    selectedtext = "#ffffff";
    activetitle = "#800000";
    activetitle1 = "#b07440";
    activetitletext = "#e1e0d2";
    inactivetitle = "#8d8961";
    inactivetitletext = "#e1e0d2";
    basecolor = "#ffffff";
    basefg = "#000000";
    buttonscolor = "#000000";
    desktop = "#420000";
    highlight = "#e1e0d2";
    shadow = "#8d8961";
    disabledfg = "#8d8961";
  };
  # Windows XP "Desert".
  desert = {
    bgcolor = "#d5ccbb";
    fgcolor = "#000000";
    border = "#000000";
    selectedbg = "#008080";
    selectedtext = "#ffffff";
    activetitle = "#008080";
    activetitle1 = "#84bdaa";
    activetitletext = "#ffffff";
    inactivetitle = "#a28d68";
    inactivetitletext = "#ffffff";
    basecolor = "#ffffff";
    basefg = "#000000";
    buttonscolor = "#000000";
    desktop = "#a28d68";
    highlight = "#eae6dd";
    shadow = "#a28d68";
    disabledfg = "#a28d68";
  };
  # Windows XP "Lilac".
  lilac = {
    bgcolor = "#aea8d9";
    fgcolor = "#000000";
    border = "#000000";
    selectedbg = "#5a4eb1";
    selectedtext = "#ffffff";
    activetitle = "#5a4eb1";
    activetitle1 = "#b68fcb";
    activetitletext = "#ffffff";
    inactivetitle = "#808080";
    inactivetitletext = "#ffffff";
    basecolor = "#ffffff";
    basefg = "#000000";
    buttonscolor = "#000000";
    desktop = "#000000";
    highlight = "#d8d5ec";
    shadow = "#5a4eb1";
    disabledfg = "#5a4eb1";
  };
  # Windows XP "Maple".
  maple = {
    bgcolor = "#e6d8ae";
    fgcolor = "#000000";
    border = "#000000";
    selectedbg = "#c6a646";
    selectedtext = "#000000";
    activetitle = "#800000";
    activetitle1 = "#c09c38";
    activetitletext = "#ffffff";
    inactivetitle = "#c6a646";
    inactivetitletext = "#f2ecd7";
    basecolor = "#ffffff";
    basefg = "#000000";
    buttonscolor = "#000000";
    desktop = "#000000";
    highlight = "#f2ecd7";
    shadow = "#c6a646";
    disabledfg = "#c6a646";
  };
  # Windows XP "Marine".
  marine = {
    bgcolor = "#88c0b8";
    fgcolor = "#000000";
    border = "#000000";
    selectedbg = "#000080";
    selectedtext = "#ffffff";
    activetitle = "#000080";
    activetitle1 = "#18b4c0";
    activetitletext = "#ffffff";
    inactivetitle = "#489088";
    inactivetitletext = "#c0c0c0";
    basecolor = "#c8e0d8";
    basefg = "#000000";
    buttonscolor = "#000000";
    desktop = "#2c4e47";
    highlight = "#c8e0d8";
    shadow = "#489088";
    disabledfg = "#489088";
  };
  # Windows XP "Plum".
  plum = {
    bgcolor = "#a89890";
    fgcolor = "#000000";
    border = "#000000";
    selectedbg = "#008080";
    selectedtext = "#d8d0c8";
    activetitle = "#484060";
    activetitle1 = "#a084b8";
    activetitletext = "#ffffff";
    inactivetitle = "#786058";
    inactivetitletext = "#a89890";
    basecolor = "#d8d0c8";
    basefg = "#000000";
    buttonscolor = "#000000";
    desktop = "#402840";
    highlight = "#d8d0c8";
    shadow = "#786058";
    disabledfg = "#786058";
  };
  # Windows XP "Pumpkin".
  pumpkin = {
    bgcolor = "#ecd59d";
    fgcolor = "#000000";
    border = "#000000";
    selectedbg = "#800080";
    selectedtext = "#ffffff";
    activetitle = "#d7a52f";
    activetitle1 = "#e0cc88";
    activetitletext = "#ffffff";
    inactivetitle = "#a0a0a4";
    inactivetitletext = "#f5eacf";
    basecolor = "#ffffff";
    basefg = "#000000";
    buttonscolor = "#000000";
    desktop = "#420042";
    highlight = "#f5eacf";
    shadow = "#d7a52f";
    disabledfg = "#d7a52f";
  };
  # Windows XP "Rainy Day".
  rainy-day = {
    bgcolor = "#8399b1";
    fgcolor = "#000000";
    border = "#000000";
    selectedbg = "#4f657d";
    selectedtext = "#ffffff";
    activetitle = "#4f657d";
    activetitle1 = "#80b4d0";
    activetitletext = "#ffffff";
    inactivetitle = "#808080";
    inactivetitletext = "#c1ccd9";
    basecolor = "#ffffff";
    basefg = "#000000";
    buttonscolor = "#000000";
    desktop = "#000000";
    highlight = "#c1ccd9";
    shadow = "#4f657d";
    disabledfg = "#4f657d";
  };
  # Windows XP "Red White Blue".
  red-white-blue = {
    bgcolor = "#c0c0c0";
    fgcolor = "#000000";
    border = "#000000";
    selectedbg = "#800000";
    selectedtext = "#ffffff";
    activetitle = "#800000";
    activetitle1 = "#0010a8";
    activetitletext = "#ffffff";
    inactivetitle = "#808080";
    inactivetitletext = "#c0c0c0";
    basecolor = "#ffffff";
    basefg = "#000000";
    buttonscolor = "#000000";
    desktop = "#000042";
    highlight = "#ffffff";
    shadow = "#808080";
    disabledfg = "#808080";
  };
  # Windows XP "Rose".
  rose = {
    bgcolor = "#cfafb7";
    fgcolor = "#000000";
    border = "#000000";
    selectedbg = "#9f6070";
    selectedtext = "#ffffff";
    activetitle = "#9f6070";
    activetitle1 = "#d8ccd0";
    activetitletext = "#ffffff";
    inactivetitle = "#a0a0a4";
    inactivetitletext = "#7d7d7d";
    basecolor = "#ffffff";
    basefg = "#000000";
    buttonscolor = "#000000";
    desktop = "#808080";
    highlight = "#e7d8dc";
    shadow = "#9f6070";
    disabledfg = "#9f6070";
  };
  # Windows XP "Slate".
  slate = {
    bgcolor = "#9db9c8";
    fgcolor = "#000000";
    border = "#000000";
    selectedbg = "#558097";
    selectedtext = "#ffffff";
    activetitle = "#558097";
    activetitle1 = "#88b8d8";
    activetitletext = "#ffffff";
    inactivetitle = "#808080";
    inactivetitletext = "#c0c0c0";
    basecolor = "#ffffff";
    basefg = "#000000";
    buttonscolor = "#000000";
    desktop = "#414141";
    highlight = "#cedce3";
    shadow = "#558097";
    disabledfg = "#558097";
  };
  # Windows XP "Spruce".
  spruce = {
    bgcolor = "#a2c8a9";
    fgcolor = "#000000";
    border = "#000000";
    selectedbg = "#599764";
    selectedtext = "#ffffff";
    activetitle = "#599764";
    activetitle1 = "#98c8e8";
    activetitletext = "#ffffff";
    inactivetitle = "#808080";
    inactivetitletext = "#d0e3d3";
    basecolor = "#ffffff";
    basefg = "#000000";
    buttonscolor = "#000000";
    desktop = "#213f21";
    highlight = "#d0e3d3";
    shadow = "#599764";
    disabledfg = "#599764";
  };
  # Windows XP "Storm".
  storm = {
    bgcolor = "#c0c0c0";
    fgcolor = "#000000";
    border = "#000000";
    selectedbg = "#800080";
    selectedtext = "#ffffff";
    activetitle = "#800080";
    activetitle1 = "#388cb0";
    activetitletext = "#ffffff";
    inactivetitle = "#808080";
    inactivetitletext = "#c0c0c0";
    basecolor = "#ffffff";
    basefg = "#000000";
    buttonscolor = "#000000";
    desktop = "#000000";
    highlight = "#ffffff";
    shadow = "#808080";
    disabledfg = "#808080";
  };
  # Windows XP "Wheat".
  wheat = {
    bgcolor = "#dedea0";
    fgcolor = "#000000";
    border = "#000000";
    selectedbg = "#808000";
    selectedtext = "#ffffff";
    activetitle = "#808000";
    activetitle1 = "#c8b048";
    activetitletext = "#ffffff";
    inactivetitle = "#bcbc41";
    inactivetitletext = "#ffffff";
    basecolor = "#ffffff";
    basefg = "#000000";
    buttonscolor = "#000000";
    desktop = "#00401d";
    highlight = "#eeeed0";
    shadow = "#bcbc41";
    disabledfg = "#bcbc41";
  };

  # The three Luna schemes of Windows XP.
  # Windows XP "Luna", the blue scheme.
  luna = {
    bgcolor = "#ece9d8";
    fgcolor = "#000000";
    border = "#716f64";
    selectedbg = "#316ac5";
    selectedtext = "#ffffff";
    activetitle = "#0054e3";
    activetitle1 = "#3d95ff";
    activetitletext = "#ffffff";
    inactivetitle = "#7a96df";
    inactivetitletext = "#d8e4f8";
    basecolor = "#ffffff";
    basefg = "#000000";
    buttonscolor = "#000000";
    desktop = "#004e98";
    highlight = "#ffffff";
    shadow = "#aca899";
    disabledfg = "#aca899";
  };
  # Windows XP "Luna (Silver)", the gray scheme.
  luna-silver = {
    bgcolor = "#e0dfe3";
    fgcolor = "#000000";
    border = "#716f64";
    selectedbg = "#b2b4bf";
    selectedtext = "#000000";
    activetitle = "#c0c0c0";
    activetitle1 = "#c8c8c8";
    activetitletext = "#0e1010";
    inactivetitle = "#ffffff";
    inactivetitletext = "#a2a1a1";
    basecolor = "#ffffff";
    basefg = "#000000";
    buttonscolor = "#000000";
    desktop = "#585768";
    highlight = "#ffffff";
    shadow = "#9d9da1";
    disabledfg = "#aca899";
  };
  # Windows XP "Luna (Olive Green)", the green scheme.
  luna-olive = {
    bgcolor = "#ece9d8";
    fgcolor = "#000000";
    border = "#716f64";
    selectedbg = "#93a070";
    selectedtext = "#ffffff";
    activetitle = "#8ba169";
    activetitle1 = "#c6d2a2";
    activetitletext = "#ffffff";
    inactivetitle = "#d4d6ba";
    inactivetitletext = "#ffffff";
    basecolor = "#ffffff";
    basefg = "#000000";
    buttonscolor = "#000000";
    desktop = "#9dacbd";
    highlight = "#ffffff";
    shadow = "#aca899";
    disabledfg = "#aca899";
  };

  # BeOS R5, as the look "beos" of the Olo desktop draws it
  # (https://github.com/benmyles/olo, crates/theme/src/lib.rs). The title bar
  # is the yellow of the window tab. A selected row of a list is gray with
  # black text, as in BeOS R5 (the Be Book). `accent` is the blue of the
  # controls (Olo's `control_highlight`): the filled part of a slider.
  # "beos-dark" is the dark palette of Olo, with the shadow and the border one
  # step darker for dev/contrast.py.
  beos = {
    bgcolor = "#d8d8d8";
    fgcolor = "#000000";
    border = "#606060";
    selectedbg = "#b0b0b0";
    selectedtext = "#000000";
    accent = "#6698cb";
    activetitle = "#ffcb00";
    activetitle1 = "#ffe680";
    activetitletext = "#000000";
    inactivetitle = "#e8e8e8";
    inactivetitletext = "#505050";
    basecolor = "#ffffff";
    basefg = "#000000";
    tooltipbg = "#ffffd6";
    tooltipfg = "#000000";
    buttonscolor = "#000000";
    desktop = "#336698";
    highlight = "#ffffff";
    shadow = "#989898";
    focuscolor = "#0000e5";
    # The fill of a progress bar is the blue of BeOS. Black text has a better
    # contrast than white over all of the fill.
    statusbar = "#3296ff";
    statusbartext = "#000000";
    # The selected item of a menu. White text on the gray of Olo has a
    # contrast of 2.9, thus the text is black, as in BeOS R5.
    menuselectedbg = "#989898";
    menuselectedtext = "#000000";
  };
  beos-dark = {
    bgcolor = "#2b2b2b";
    fgcolor = "#e0e0e0";
    border = "#000000";
    selectedbg = "#484848";
    selectedtext = "#ffffff";
    accent = "#5082be";
    activetitle = "#e8b400";
    activetitle1 = "#fad046";
    activetitletext = "#000000";
    inactivetitle = "#464646";
    inactivetitletext = "#bebebe";
    basecolor = "#1c1c1c";
    basefg = "#e6e6e6";
    tooltipbg = "#464636";
    tooltipfg = "#f0f0e6";
    buttonscolor = "#e0e0e0";
    desktop = "#1f3347";
    highlight = "#5a5a5a";
    shadow = "#1a1a1a";
    focuscolor = "#6090ff";
    statusbar = "#3c8ce6";
    statusbartext = "#000000";
    menubg = "#323232";
    menuselectedbg = "#5a5a5a";
    menuselectedtext = "#ffffff";
  };
}
# The themes of the Olo desktop, light and dark: olo-<theme>, olo-<theme>-dark.
// import ./olo.nix
