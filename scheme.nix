# One color scheme as a complete theme: share/themes/<name>, the KDE themes,
# and the icon theme share/icons/<name> of icons.nix.
#
# callPackage gives the build tools. The result is a function that takes the
# colors of the scheme. It knows no preset: lib.nix gives the colors of a
# preset.
{
  lib,
  stdenv,
  callPackage,
  imagemagick,
  python3,
}:
let
  mkIcons = callPackage ./icons.nix { };
in
{
  name ? "mz-gtk-theme",

  # System colors of Windows. A color that is not here takes the value of the
  # default scheme below ("Dusk Red").
  colors ? { },

  titlebarButtons ? {
    minimize = true;
    maximize = true;
  },

  # Style sheet rules that go at the end of the GTK3 style sheet of the theme.
  extraGtk3Css ? "",
}:
let
  cfg = {
    # 3D objects
    bgcolor = "#303131";
    fgcolor = "#dddddd";
    border = "#060606";

    # Highlight
    selectedbg = "#6c2525";
    selectedtext = "#dddddd";

    # Active title bar
    activetitle = "#6c2525";
    activetitle1 = "#6c2525";
    activetitletext = "#dddddd";

    # Inactive title bar
    inactivetitle = "#434444";
    inactivetitletext = "#8d8d8d";

    # Text view boxes
    basecolor = "#1e2426";
    basefg = "#dddddd";

    # Tool tips. A tool tip is a light box in every scheme, as in Windows.
    tooltipbg = "#ffe0a8";
    tooltipfg = "#000000";

    # Window button glyphs
    buttonscolor = "#dddddd";

    # The desktop below the windows. Only a window manager that reads
    # xfwm4/themerc (kwm) and Wine use it.
    desktop = "#29272b";

    # The 3D edges and the disabled text are calculated from bgcolor. A scheme
    # that gives `highlight`, `shadow` or `disabledfg` stops the calculation of
    # that color.
    highlightMultiplier = 1.3;
    shadowMultiplier = 0.7;

    # Amount of each channel to add to the calculated edges. Range -1 to 1.
    highlightGain = [
      0.1
      0.1
      0.1
    ];
    shadowGain = [
      0.0
      0.0
      0.0
    ];
  }
  // colors;

  hexValue = {
    "0" = 0;
    "1" = 1;
    "2" = 2;
    "3" = 3;
    "4" = 4;
    "5" = 5;
    "6" = 6;
    "7" = 7;
    "8" = 8;
    "9" = 9;
    "a" = 10;
    "b" = 11;
    "c" = 12;
    "d" = 13;
    "e" = 14;
    "f" = 15;
    "A" = 10;
    "B" = 11;
    "C" = 12;
    "D" = 13;
    "E" = 14;
    "F" = 15;
  };

  toRgb =
    hex:
    let
      h = lib.removePrefix "#" hex;
      nibble = i: hexValue.${builtins.substring i 1 h};
    in
    [
      (nibble 0 * 16 + nibble 1)
      (nibble 2 * 16 + nibble 3)
      (nibble 4 * 16 + nibble 5)
    ];

  toHex =
    n:
    let
      digits = "0123456789abcdef";
    in
    builtins.substring (n / 16) 1 digits + builtins.substring (lib.mod n 16) 1 digits;

  toColor = rgb: "#" + lib.concatMapStrings toHex rgb;

  # Truncate towards zero.
  trunc = x: if x < 0 then 0 - builtins.floor (0 - x) else builtins.floor x;
  cap =
    n:
    if n > 255 then
      255
    else if n < 1 then
      0
    else
      n;

  bgRgb = toRgb cfg.bgcolor;

  # A 3D edge is the window color at a different brightness, plus a gain.
  edge =
    multiplier: gain:
    toColor (
      lib.zipListsWith (ch: g: cap (cap (trunc (ch * multiplier)) + trunc (255 * g))) bgRgb gain
    );

  # Windows gives these three colors, so a scheme can give them too. The build
  # calculates a color that the scheme does not give.
  highlight = cfg.highlight or (edge cfg.highlightMultiplier cfg.highlightGain);
  shadow = cfg.shadow or (edge cfg.shadowMultiplier cfg.shadowGain);
  # Disabled text sits between the text and the window, thus it stays legible
  # on a light window and on a dark one.
  disabledfg =
    cfg.disabledfg or (toColor (lib.zipListsWith (a: b: (a + b) / 2) (toRgb cfg.fgcolor) bgRgb));
  # Chromium draws its address bar with no 3D edge. A dark text box on a dark
  # window then looks the same as the tabs, so the address bar of a dark
  # scheme gets a darker box.
  sum = lib.foldl' builtins.add 0;
  darkBase = sum (toRgb cfg.basecolor) < sum bgRgb;
  chromiumbase =
    cfg.chromiumbase
      or (if darkBase then toColor (map (ch: trunc (ch * 0.4)) (toRgb cfg.basecolor)) else cfg.basecolor);
  # Brave paints the corners of its toolbar in the header color of its own
  # palette, and no theme can change that color. The tab strip gets the same
  # color, so that the corners do not show. These are the colors of Brave with
  # no theme color, in the dark mode and in the light mode.
  chromiumframe = cfg.chromiumframe or (if darkBase then "#1f1f23" else "#e4e4e5");
  # The bar of a window manager that draws its own bar (kwm) has the colors of
  # a text box. Tags without windows have the color of disabled text.
  barbg = cfg.barbg or cfg.basecolor;
  barfg = cfg.barfg or cfg.basefg;
  barselectedfg = cfg.barselectedfg or barfg;
  baremptyfg = cfg.baremptyfg or disabledfg;

  # The colors of the BeOS controls, as the Olo desktop calculates them
  # (crates/theme of https://github.com/benmyles/olo). `tint` above 1 goes
  # to black, below 1 to white. A dark scheme darkens more with `shade`.
  isDark = sum bgRgb < 384;
  round = x: builtins.floor (x + 0.5);
  mixRgb =
    a: b: t:
    lib.zipListsWith (x: y: lib.max 0 (lib.min 255 (round (x + (y - x) * t)))) a b;
  tint =
    rgb: t:
    if t >= 1 then
      mixRgb rgb [ 0 0 0 ] (lib.min (t - 1.0) 1.0)
    else
      mixRgb rgb [ 255 255 255 ] (1.0 - t);
  shade = rgb: t: tint rgb (if isDark && t > 1 then 1 + (t - 1) * 1.9 else t);

  fgRgb = toRgb cfg.fgcolor;
  baseRgb = toRgb cfg.basecolor;
  highlightRgb = toRgb highlight;
  selectedRgb = toRgb cfg.selectedbg;
  # The color of the controls: the filled part of a slider.
  accentRgb = toRgb (cfg.accent or cfg.selectedbg);
  # A button is lighter than the window: #f5f5f5 on #d8d8d8 in BeOS.
  faceRgb =
    if cfg ? buttonface then
      toRgb cfg.buttonface
    else
      mixRgb bgRgb highlightRgb (if isDark then 0.32 else 0.74);
  pressedTopRgb = if isDark then baseRgb else shade faceRgb 1.24;
  # The rim of a radio button: lighter than the window in a dark scheme.
  radioRimRgb = if isDark then mixRgb bgRgb fgRgb 0.42 else shade bgRgb 1.55;
  # The fill of a progress bar: the `status_bar` color of Olo in a BeOS
  # scheme, else the selection.
  statusbarRgb = toRgb (cfg.statusbar or cfg.selectedbg);
  trackRgb = mixRgb bgRgb [ 0 0 0 ] 0.35;
  rimRgb = mixRgb bgRgb fgRgb 0.42;
  sidebarRgb = shade bgRgb 1.04;
  # The menus. The menu bar has the color of the menu of Olo, and a menu is a
  # step lighter: to white in a light scheme, to the text in a dark one.
  menuRgb = toRgb (cfg.menubg or cfg.bgcolor);
  menuGroundRgb = if isDark then mixRgb menuRgb fgRgb 0.06 else mixRgb menuRgb [ 255 255 255 ] 0.35;
  menuselectedbg = cfg.menuselectedbg or cfg.selectedbg;
  menuselectedtext = cfg.menuselectedtext or cfg.selectedtext;

  beos = lib.mapAttrs (_: toColor) {
    buttontop = tint faceRgb 0.85;
    buttonbottom = shade faceRgb 1.06;
    buttonhovertop = tint faceRgb 0.7;
    buttonhoverbottom = shade faceRgb 1.02;
    buttonpressedtop = pressedTopRgb;
    buttonpressedbottom = if isDark then mixRgb baseRgb faceRgb 0.25 else shade faceRgb 1.14;
    buttonbevel = shade faceRgb 1.2;
    buttonpressedshadow = if isDark then mixRgb pressedTopRgb [ 0 0 0 ] 0.7 else shade faceRgb 1.38;
    buttonpressedlight = if isDark then mixRgb faceRgb fgRgb 0.22 else highlightRgb;
    buttonborder = shade bgRgb 1.6;
    buttondisabledborder = shade bgRgb 1.3;
    defaultring = shade bgRgb 1.06;
    defaultringshadow = if isDark then mixRgb bgRgb fgRgb 0.42 else shade bgRgb 1.3;
    wellouter = tint bgRgb 1.147;
    # BeOS R5 draws the outer bottom and right edge of a well in the light
    # color. Olo's darker gray beside the gray inner edge looks like a soft
    # double edge.
    wellouterfar = highlightRgb;
    wellinner = tint bgRgb 1.55;
    wellinnerfar = tint bgRgb 1.06;
    # The frame of an inactive window is lighter.
    inactiveborder = mixRgb (toRgb cfg.border) bgRgb 0.25;
    inactiveshadow = mixRgb (toRgb shadow) bgRgb 0.25;
    # The drop down field.
    fieldtop = tint bgRgb 0.82;
    fieldbottom = shade bgRgb 1.05;
    fieldborder = shade bgRgb 1.55;
    fieldbevel = shade bgRgb 1.2;
    # The notebook: the selected tab and the page, then the tabs behind it.
    tablight = mixRgb bgRgb [ 255 255 255 ] (if isDark then 0.17 else 0.6);
    tabshadow = mixRgb bgRgb [ 0 0 0 ] (if isDark then 0.25 else 0.1);
    tabbehind = mixRgb bgRgb [ 0 0 0 ] (if isDark then 0.34 else 0.04);
    tabbehindlight = mixRgb bgRgb [ 255 255 255 ] (if isDark then 0.12 else 0.8);
    tabbehindshadow = mixRgb bgRgb [ 0 0 0 ] (if isDark then 0.3 else 0.13);
    tabbehindborder = mixRgb (toRgb cfg.border) bgRgb (if isDark then 0.25 else 0.4);
    tabbehindtext = mixRgb fgRgb bgRgb 0.15;
    # The radio button: the ring, the face and the dot. A disabled radio
    # button of a light scheme has each color half way to the window. A
    # disabled one of a dark scheme has the face of the window, and the
    # rim and the dot of the disabled text.
    radioshadow = shade bgRgb 1.25;
    radiorim = radioRimRgb;
    radiopressed = shade baseRgb 1.12;
    radiodot = toRgb cfg.basefg;
    radiodotshine = map (v: lib.min 255 (builtins.floor (v * 1.4))) (toRgb cfg.basefg);
    radioshinedisabled = mixRgb bgRgb highlightRgb 0.5;
    radioshadowdisabled = mixRgb bgRgb (shade bgRgb 1.25) 0.5;
    radiorimdisabled = if isDark then toRgb disabledfg else mixRgb bgRgb radioRimRgb 0.5;
    radiofacedisabled = if isDark then bgRgb else mixRgb bgRgb baseRgb 0.5;
    radiodotdisabled = if isDark then toRgb disabledfg else mixRgb bgRgb (toRgb cfg.basefg) 0.5;
    # The progress bar and the level bar (BStatusBar). A light scheme has the
    # well of a text field. A dark scheme has a light rim, a ground darker
    # than the window and a shade on the inner top and left.
    progressouter = if isDark then rimRgb else tint bgRgb 1.147;
    progressouterfar = if isDark then rimRgb else highlightRgb;
    progressinner = if isDark then mixRgb trackRgb [ 0 0 0 ] 0.45 else tint bgRgb 1.55;
    progressinnerfar = if isDark then trackRgb else tint bgRgb 1.06;
    progressground = if isDark then trackRgb else baseRgb;
    # The fill goes to 0.8 of its color at the bottom, with the gloss of Olo
    # (white at 70/255, 40/255 in a dark scheme) on its top line.
    progressfill = statusbarRgb;
    progressfilllower = map (ch: round (ch * 0.8)) statusbarRgb;
    progressgloss = mixRgb statusbarRgb [ 255 255 255 ] ((if isDark then 40 else 70) / 255.0);
    progresstext = toRgb (cfg.statusbartext or cfg.selectedtext);
    # The check box: the well of Olo's `check_well`, and the marks.
    checkouter = shade bgRgb 1.18;
    checkouterfar = highlightRgb;
    checkinner = if isDark then mixRgb bgRgb fgRgb 0.42 else shade bgRgb 1.6;
    checkinnerfar = if isDark then mixRgb bgRgb fgRgb 0.42 else shade bgRgb 1.08;
    checkpressed = shade baseRgb 1.12;
    checkmark = toRgb cfg.basefg;
    checkdisabled = mixRgb fgRgb bgRgb (if isDark then 0.6 else 0.5);
    checkmenuhover = toRgb menuselectedtext;
    # The slider: the sunken bar, its filled part and the block thumb. A
    # slider that is not sensitive is all at half opacity on the window.
    sliderbar = shade bgRgb 1.08;
    sliderwell = shade bgRgb 1.45;
    sliderfilltop = accentRgb;
    sliderfillbottom = map (ch: round (ch * 0.85)) accentRgb;
    sliderface = faceRgb;
    sliderborder = shade bgRgb 1.6;
    sliderbardisabled = mixRgb (shade bgRgb 1.08) bgRgb 0.5;
    sliderwelldisabled = mixRgb (shade bgRgb 1.45) bgRgb 0.5;
    sliderlightdisabled = mixRgb highlightRgb bgRgb 0.5;
    sliderfilldisabled = mixRgb (shade bgRgb 1.25) bgRgb 0.5;
    # The frames: the dark line of the etched frame of a group box, and the
    # dark edge of a raised frame. The light line is `highlight`.
    etchdark = shade bgRgb 1.22;
    raisedshadow = tint bgRgb 1.3;
    # The sidebar: the window a shade darker, with a line on the edge to the
    # content. A selected row, and a row below the pointer, go to the text
    # color. A selected row in a list without the keyboard goes less far.
    sidebarbg = sidebarRgb;
    sidebaredge = shade bgRgb 1.25;
    sidebarhover = mixRgb sidebarRgb fgRgb 0.045;
    sidebarselected = mixRgb sidebarRgb fgRgb (if isDark then 0.087 else 0.08);
    sidebarselectedfocus = mixRgb sidebarRgb fgRgb (if isDark then 0.174 else 0.125);
    sidebarheading = mixRgb fgRgb bgRgb (if isDark then 0.37 else 0.42);
    # Grid views: the column heading (`column_heading` of Olo), the grid
    # line between rows (wrap_table.rs), the selected row of a view in an
    # inactive window (a light scheme goes about 6 units of lightness to the
    # selection, a dark one half way), the edge of the plate of a selected
    # icon (`selection_edge`), and the tree latch.
    headingtop = tint bgRgb 0.8;
    headingbottom = shade bgRgb 1.04;
    headingrule = shade bgRgb 1.45;
    headingdivider = shade bgRgb 1.3;
    headingpressed = shade bgRgb 1.1;
    gridline = shade baseRgb 1.12;
    selectionunfocused = mixRgb baseRgb selectedRgb (if isDark then 0.5 else 0.12);
    selectionedge = mixRgb selectedRgb (
      if isDark then
        [
          255
          255
          255
        ]
      else
        [
          0
          0
          0
        ]
    ) 0.25;
    latch = toRgb cfg.basefg;
    latchselected = toRgb cfg.selectedtext;
    # The menus: the menu bar with its dark foot, the ground of a menu, the
    # far edge of its frame, the dark line of a separator, and the text of
    # an item that is not sensitive.
    menubar = menuRgb;
    menubarshadow = tint menuRgb 1.4;
    menuground = menuGroundRgb;
    menufar = if isDark then mixRgb menuGroundRgb highlightRgb 0.8 else tint menuGroundRgb 1.12;
    menugroove = shade menuGroundRgb 1.16;
    menudisabled = mixRgb fgRgb menuGroundRgb 0.5;
    menuselectedbg = toRgb menuselectedbg;
    menuselectedtext = toRgb menuselectedtext;
  };
  # The color of the keyboard focus.
  focuscolor = cfg.focuscolor or cfg.selectedbg;

  buttons = {
    minimize = true;
    maximize = true;
  }
  // titlebarButtons;

  decorationLayout =
    "icon:"
    + lib.concatStringsSep "," (
      lib.optional buttons.minimize "minimize" ++ lib.optional buttons.maximize "maximize" ++ [ "close" ]
    );

  # Xfwm4 names the buttons with letters: O menu, H hide, M maximize, C close.
  xfwmButtons =
    "O|" + lib.optionalString buttons.minimize "H" + lib.optionalString buttons.maximize "M" + "C";

  # Every `@name@` token that the theme sources contain.
  tokens = {
    inherit (cfg)
      bgcolor
      fgcolor
      border
      selectedbg
      selectedtext
      activetitle
      activetitle1
      activetitletext
      inactivetitle
      inactivetitletext
      basecolor
      basefg
      tooltipbg
      tooltipfg
      buttonscolor
      desktop
      ;
    inherit
      highlight
      shadow
      disabledfg
      chromiumbase
      chromiumframe
      barbg
      barfg
      barselectedfg
      baremptyfg
      focuscolor
      ;
    themename = name;
    decorationlayout = decorationLayout;
    xfwmbuttons = xfwmButtons;
  }
  // beos;

  substFlags = lib.concatStringsSep " " (
    lib.mapAttrsToList (token: value: "--subst-var-by ${token} '${value}'") tokens
  );

  # Wine wants decimal triplets.
  wine = hex: lib.concatMapStringsSep " " toString (toRgb hex);

  wineReg = ''
    Windows Registry Editor Version 5.00
    [HKEY_CURRENT_USER\Control Panel\Colors]
    "ActiveTitle"="${wine cfg.activetitle}"
    "Background"="${wine cfg.desktop}"
    "Hilight"="${wine cfg.selectedbg}"
    "HilightText"="${wine cfg.selectedtext}"
    "TitleText"="${wine cfg.activetitletext}"
    "Window"="${wine cfg.basecolor}"
    "WindowText"="${wine cfg.basefg}"
    "Scrollbar"="${wine shadow}"
    "InactiveTitle"="${wine cfg.inactivetitle}"
    "Menu"="${wine cfg.bgcolor}"
    "WindowFrame"="${wine cfg.border}"
    "MenuText"="${wine cfg.fgcolor}"
    "ActiveBorder"="${wine cfg.bgcolor}"
    "InactiveBorder"="${wine cfg.bgcolor}"
    "ButtonFace"="${wine cfg.bgcolor}"
    "ButtonShadow"="${wine shadow}"
    "GrayText"="${wine cfg.inactivetitletext}"
    "ButtonText"="${wine cfg.fgcolor}"
    "InactiveTitleText"="${wine cfg.inactivetitletext}"
    "ButtonHilight"="${wine highlight}"
    "ButtonDkShadow"="${wine shadow}"
    "ButtonLight"="${wine cfg.bgcolor}"
    "InfoText"="${wine cfg.tooltipfg}"
    "InfoWindow"="${wine cfg.tooltipbg}"
    "GradientActiveTitle"="${wine cfg.activetitle}"
    "GradientInactiveTitle"="${wine cfg.inactivetitle}"
  '';

  schemeColors = cfg // {
    inherit
      highlight
      shadow
      disabledfg
      menuselectedbg
      menuselectedtext
      ;
    inherit (beos) menuground menudisabled;
  };

  aurorae = import ./aurorae.nix {
    inherit lib name;
    colors = schemeColors;
  };

  plasma = import ./plasma.nix {
    inherit lib name;
    colors = schemeColors;
  };

  icons = mkIcons {
    inherit name;
    inherit (cfg) fgcolor selectedbg;
  };

  # Write a set of generated files below a directory.
  installFiles =
    dir: files:
    lib.concatStrings (
      lib.mapAttrsToList (file: text: ''
        install -D -m 644 ${builtins.toFile (baseNameOf file) text} ${dir}/${lib.escapeShellArg file}
      '') files
    );
in
stdenv.mkDerivation {
  pname = name;
  version = "20260803";

  # The theme is the images, the style sheets and the metadata. Only these go
  # into the source. Thus a new screenshot, a new line in the README or a
  # change to the icons does not build the theme again.
  src = builtins.path {
    name = "mz-gtk-theme";
    path = ./.;
    filter =
      path: type:
      let
        top = lib.head (lib.splitString "/" (lib.removePrefix (toString ./. + "/") (toString path)));
      in
      builtins.elem top [
        "gtk-2.0"
        "gtk-3.0"
        "gtk-4.0"
        "images"
        "index.theme"
        "LICENSE"
        "LICENSE.olo"
        "beos.py"
        "rofi"
        "xfwm4"
      ];
  };

  nativeBuildInputs = [
    imagemagick
    python3
  ];

  postPatch = ''
    find . -xtype l -delete
    for file in gtk-2.0/gtkrc gtk-3.0/gtk.css gtk-3.0/settings.ini gtk-4.0/settings.ini \
                index.theme xfwm4/themerc xfwm4/*.xpm rofi/mz.rasi; do
      substituteInPlace "$file" ${substFlags}
    done
  '';

  # Each widget in images/ is a stack of grayscale layers. Every layer uses
  # #ff00fa as the placeholder color, and gets one color of the scheme.
  buildPhase = ''
    runHook preBuild

    bgcolor='${cfg.bgcolor}'
    fgcolor='${cfg.fgcolor}'
    basecolor='${cfg.basecolor}'
    basefg='${cfg.basefg}'
    selectedbg='${cfg.selectedbg}'
    activetitle='${cfg.activetitle}'
    activetitle1='${cfg.activetitle1}'
    border='${cfg.border}'
    highlight='${highlight}'
    shadow='${shadow}'
    disabledfg='${disabledfg}'

    # paint <glob> <color> <output>. Does nothing if the layer is absent.
    paint() {
      local src="" candidate
      for candidate in $1; do
        if [ -e "$candidate" ]; then src=$candidate; break; fi
      done
      [ -n "$src" ] || return 0
      magick "$src" -fuzz 15% -fill "$2" -opaque '#ff00fa' "$3"
      layers+=(-page +0+0 "$3")
    }

    cd images
    for dir in */; do
      name=''${dir%/}
      # These three hold finished images, not layers.
      case "$name" in assets | progressbar | null) continue ;; esac

      cd "$name"
      layers=()
      # An `ins` widget is insensitive. It uses the window color, not the base color.
      case "$name" in
        *ins*) fillbase="$bgcolor" ;;
        *) fillbase="$basecolor" ;;
      esac
      # The call order is the stack order.
      paint '*background.png'     "$bgcolor"    background.png
      paint '*highlight.png'      "$highlight"  highlight.png
      paint '*shadow.png'         "$shadow"     shadow.png
      paint '*border.png'         "$border"     border.png
      paint '*base.png'           "$fillbase"   base.png
      paint '*check.png'          "$basefg"     check.png
      paint '*_aa.png'            "$bgcolor"    aa.png
      paint '*_text.png'          "$fgcolor"    text.png
      paint '*_text_disabled.png' "$disabledfg" text_disabled.png
      magick -background none "''${layers[@]}" -layers flatten "../assets/$name.png"
      cd ..
    done

    cd assets
    # The layers are grayscale. Make the results RGB to stop ImageMagick warnings.
    magick mogrify -colorspace sRGB -colors 256 *.png

    # One arrow gives the four directions.
    magick arrow.png       -rotate 90 arrow_right.png
    magick arrow_right.png -rotate 90 arrow_down.png
    magick arrow_down.png  -rotate 90 arrow_left.png
    magick arrow_left.png  -rotate 90 arrow_up.png
    rm arrow.png
    for arrow in arrow*.png; do
      magick "$arrow" -fuzz 15% -fill "$disabledfg" -opaque "$basefg" "''${arrow%.*}_ins.png"
    done

    # The caret of the drop down button. GTK draws an icon at the size of its
    # box, thus the image has the size of the box that gtk-arrows.css gives.
    magick arrow_down.png     -crop 15x17+1+0 +repage caret_down.png
    magick arrow_down_ins.png -crop 15x17+1+0 +repage caret_down_ins.png

    for direction in up right down left; do
      magick -background none -page +0+0 scrollbar_button.png \
        -page +0+0 "arrow_$direction.png" -layers flatten "scroll_''${direction}_button.png"
      magick -background none -page +0+0 scrollbar_button_active.png \
        -page +0+0 "arrow_$direction.png" -layers flatten "scroll_''${direction}_button_active.png"
    done

    # The top tab gives the other three sides.
    magick tab.png                -flip tab_left.png
    magick tab_checked.png        -flip tab_left_checked.png
    magick tab_gap.png            -flip tab_gap_left.png
    magick tab_left.png           -rotate 90 tab_left.png
    magick tab_left_checked.png   -rotate 90 tab_left_checked.png
    magick tab_gap_left.png       -rotate 90 tab_gap_left.png
    cp tab_gap_left.png tab_gap_right.png
    magick tab_bottom.png         -flip tab_right.png
    magick tab_bottom_checked.png -flip tab_right_checked.png
    magick tab_right.png          -rotate 90 tab_right.png
    magick tab_right_checked.png  -rotate 90 tab_right_checked.png
    mv tab.png tab_top.png
    mv tab_checked.png tab_top_checked.png
    cp tab_gap.png tab_gap_top.png
    mv tab_gap.png tab_gap_bottom.png

    magick -background none -page +0+0 switch_button.png     -page +0+0 switch_off.png -layers flatten switch.png
    magick -background none -page +0+0 switch_button_ins.png -page +0+0 switch_off.png -layers flatten switch_ins.png
    magick -background none -page +0+0 switch_button.png     -page +0+0 switch_on.png  -layers flatten switch_checked.png
    magick -background none -page +0+0 switch_button_ins.png -page +0+0 switch_on.png  -layers flatten switch_ins_checked.png
    rm switch_off.png switch_on.png switch_button.png switch_button_ins.png
    cd ..

    cp progressbar/*.png assets/
    cp assets/progressbar_horiz.png assets/menuitem.png
    cp null/null_image.png assets/null.png
    for selected in menuitem progressbar_horiz progressbar_vert; do
      magick "assets/$selected.png" -fuzz 15% -fill "$selectedbg" -opaque '#ff00fa' "assets/$selected.png"
    done

    # Side bar of the Xfce4 whisker menu.
    magick -size 27x1200 canvas:"$activetitle1" assets/side_canvas.png
    magick -size 27x600 gradient:"$activetitle"-"$activetitle1" assets/side_gradient.png
    magick -background none -page +0+0 assets/side_canvas.png -page +0+0 assets/side_gradient.png \
      -layers flatten assets/menu_side.png

    # The BeOS controls: python3 draws them from the colors.
    python3 ../beos.py ${
      builtins.toFile "beos-colors.json" (
        builtins.toJSON (
          beos
          // {
            inherit (cfg)
              bgcolor
              fgcolor
              basecolor
              border
              ;
            inherit highlight disabledfg;
          }
        )
      )
    } assets

    cd assets
    gtk3=../../gtk-3.0/assets
    mkdir -p "$gtk3" ../../gtk-2.0/assets
    cp tab*.png menu_side.png scrollbar_trough.png radio*.png c_box*.png arrow*.png \
       caret*.png switch*.png scroll_*_button.png warning.png beos_*.png "$gtk3"/
    cp menubar.png "$gtk3"/toolbar.png
    cp close_normal.png close_normal_small.png close_pressed.png close_pressed_small.png \
       maximize_normal.png maximize_pressed.png minimize_normal.png minimize_pressed.png \
       restore_normal.png restore_pressed.png "$gtk3"/
    mv scrollbar_button.png headerbox.png handle.png fm_toolbar.png "$gtk3"/

    # GTK2 takes everything that is left.
    mv *.png ../../gtk-2.0/assets/
    cd ../..
    rm -rf images

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    theme=$out/share/themes/${name}
    mkdir -p "$theme"/wine
    cp -r gtk-2.0 gtk-3.0 gtk-4.0 xfwm4 rofi index.theme LICENSE LICENSE.olo "$theme"/
    ${lib.optionalString (extraGtk3Css != "") ''
      cat ${builtins.toFile "extra-gtk3.css" extraGtk3Css} >>"$theme"/gtk-3.0/gtk.css
    ''}
    cp ${builtins.toFile "theme.reg" wineReg} "$theme"/wine/${name}.reg

    # The icon theme of the scheme has the name of the scheme. It inherits SE98.
    mkdir -p $out/share/icons
    ln -s ${icons}/share/icons/${name} $out/share/icons/${name}

    ${installFiles "$out/share/aurorae/themes/${name}" aurorae}
    ${installFiles "$out/share/plasma/desktoptheme/${name}" plasma}

    runHook postInstall
  '';

  # Every `url()` of a style sheet must point to a file, and no `@name@` token
  # may stay in the result. A relative URL takes the directory of its own
  # style sheet, thus a rule that moves from gtk-3.0/ to gtk-4.0/ loses its
  # images without a word.
  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck

    theme=$out/share/themes/${name}
    bad=0

    while read -r css; do
      dir=$(dirname "$css")
      while read -r ref; do
        case "$ref" in
          "" | resource:* | http:* | https:*) continue ;;
        esac
        if [ ! -e "$dir/$ref" ]; then
          echo "$css: url(\"$ref\") points to no file" >&2
          bad=1
        fi
      done < <(grep -o 'url("[^"]*")' "$css" | sed 's|url("||; s|")$||')
    done < <(find "$theme" -name '*.css')

    for token in ${lib.concatStringsSep " " (lib.attrNames tokens)}; do
      if grep -rln "@$token@" "$theme"; then
        echo "the token @$token@ stayed in the result" >&2
        bad=1
      fi
    done

    if [ "$bad" -ne 0 ]; then
      exit 1
    fi

    runHook postInstallCheck
  '';

  passthru = {
    inherit decorationLayout icons;
    # The name below share/themes. theme.nix reads it.
    themeName = name;
    # The colors of the scheme, with the calculated ones.
    colors = schemeColors;
    # A scheme is dark when its window color is dark.
    dark = lib.foldl' builtins.add 0 bgRgb < 384;
  };

  meta = {
    description = "Nostalgic windows theme for NixOS.";
    homepage = "https://github.com/menduz/mz-gtk-theme";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.linux;
    maintainers = [ "github@menduz.com" ];
  };
}
