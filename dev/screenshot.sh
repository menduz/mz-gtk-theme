#!/usr/bin/env bash
#
# Take the screenshots of one or more built themes.
#
#     screenshot.sh [--demos <theme name> <demo directory>] <output directory> \
#       <theme directory>... [--desktop-only <theme directory>...]
#
# A theme directory is the one that holds `gtk-3.0/` and `xfwm4/`, that is
# `<store path>/share/themes/<name>`. The name of the directory is the name of
# the theme. A theme after `--desktop-only` gets only the first screenshot
# below, `<name>.png`.
#
# The script needs Xvfb, Xfwm4, dbus, ImageMagick and the showcase programs in
# PATH. `dev/screenshots.nix` gives them.
#
# One X server and one session bus take the screenshots of all the themes. For
# each theme the script writes the settings files again, starts Xfwm4 with the
# theme and starts each program with GTK_THEME. A program reads the theme when
# it starts, and it stops after its screenshot.
#
# It writes seven files for each theme in the output directory:
#
#     <name>.png                  a desktop with two windows and an open menu
#     <name>-widgets.png          the window of gtk3-widget-factory
#     <name>-widgets-gtk4.png     the window of gtk4-widget-factory
#     <name>-widgets-qt5.png      the Qt5 widget showcase
#     <name>-widgets-qt6.png      the Qt6 widget showcase
#     <name>-opensnitch.png       the window of opensnitch-ui
#     <name>-opensnitch-prefs.png the Preferences dialog of opensnitch-ui
#
# With `--demos` it writes the window of each demo of each toolkit, with the
# theme of that name, in the demo directory:
#
#     <demo>-gtk3.png          the window of gtk3-demo --run=<demo>
#     <demo>-gtk4.png          the window of gtk4-demo --run=<demo>
#
# The demos are `builder`, `headerbar` and `sidebar`. The window of `headerbar`
# has client side decorations. The theme draws its frame, and the screenshot
# holds it.

set -euo pipefail

usage() {
  echo "usage: screenshot.sh [--demos <theme name> <demo directory>] <output directory> <theme directory>... [--desktop-only <theme directory>...]" >&2
  exit 2
}

demo_theme=""
demo_dir=""
if [ "${1:-}" = --demos ]; then
  [ $# -ge 3 ] || usage
  demo_theme=$2
  demo_dir=$3
  shift 3
fi
[ $# -ge 2 ] || usage
out_dir=$1
shift

theme_dirs=()
names=()
# For each theme: `all` or `desktop`, the screenshots that it gets.
shots=()
mode=all
for dir in "$@"; do
  if [ "$dir" = --desktop-only ]; then
    mode=desktop
    continue
  fi
  if [ ! -d "$dir/gtk-3.0" ] || [ ! -d "$dir/xfwm4" ]; then
    echo "screenshot.sh: $dir is not a theme directory" >&2
    exit 2
  fi
  dir=$(cd "$dir" && pwd)
  theme_dirs+=("$dir")
  names+=("$(basename "$dir")")
  shots+=("$mode")
done
[ ${#theme_dirs[@]} -gt 0 ] || usage
if [ -n "$demo_theme" ] && ! printf '%s\n' "${names[@]}" | grep -qxF -- "$demo_theme"; then
  echo "screenshot.sh: the demo theme $demo_theme is not in the themes" >&2
  exit 2
fi

# The demos of each toolkit. `builder` shows the widgets of a window.
# `headerbar` shows a window with client side decorations. `sidebar` shows a
# stack sidebar.
demos=(builder headerbar sidebar)

# The size of the X server. The largest window of the screenshots fits in it.
screen_size=1400x820
# The part of the screen that the desktop screenshot holds.
desktop_size=920x700

# The size of the window of a widget factory. The two windows take the same
# size, thus the two pictures compare.
factory_width=1280
factory_height=720

# The middle of the Preferences button of opensnitch-ui, from the corner of the
# window below the title bar.
prefs_button_x=91
prefs_button_y=20

work=$(mktemp -d)
xvfb_pid=""
wm_pid=""
app_pid=""
bus_pid=""

cleanup() {
  local status=$? pid
  for pid in "$app_pid" "$wm_pid" "$xvfb_pid" "$bus_pid"; do
    if [ -n "$pid" ]; then
      kill "$pid" 2>/dev/null || true
    fi
  done
  wait 2>/dev/null || true
  if [ "$status" -ne 0 ]; then
    for log in "$work"/*.log; do
      if [ -s "$log" ]; then
        echo "--- $(basename "$log")" >&2
        cat "$log" >&2
      fi
    done
  fi
  rm -rf "$work"
  return "$status"
}
trap cleanup EXIT

mkdir -p "$out_dir"

# A home directory that holds nothing but the themes.
export HOME=$work/home
export XDG_CONFIG_HOME=$HOME/.config
export XDG_CACHE_HOME=$HOME/.cache
mkdir -p "$HOME/.themes" "$XDG_CONFIG_HOME/gtk-3.0" "$XDG_CONFIG_HOME/gtk-4.0" \
  "$XDG_CONFIG_HOME/xfce4/xfconf/xfce-perchannel-xml" "$XDG_CACHE_HOME"

# The package of a theme holds the icon theme of each scheme, with the name of
# the scheme. It inherits SE98, which XDG_DATA_DIRS already holds.
data_dirs=""
for i in "${!theme_dirs[@]}"; do
  ln -sfn "${theme_dirs[$i]}" "$HOME/.themes/${names[$i]}"
  share=$(dirname "$(dirname "${theme_dirs[$i]}")")
  case ":$data_dirs:" in
  *":$share:"*) ;;
  *) data_dirs=$data_dirs${data_dirs:+:}$share ;;
  esac
done
export XDG_DATA_DIRS=$data_dirs:$XDG_DATA_DIRS

cat >"$XDG_CONFIG_HOME/xfce4/xfconf/xfce-perchannel-xml/xfwm4.xml" <<XML
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfwm4" version="1.0">
  <property name="general" type="empty">
    <property name="theme" type="string" value="${names[0]}"/>
    <property name="title_font" type="string" value="FreeSans Bold 9"/>
    <property name="use_compositing" type="bool" value="false"/>
    <property name="show_frame_shadow" type="bool" value="false"/>
    <property name="show_popup_shadow" type="bool" value="false"/>
    <property name="workspace_count" type="int" value="1"/>
    <property name="click_to_focus" type="bool" value="true"/>
    <property name="focus_new" type="bool" value="true"/>
    <property name="snap_to_windows" type="bool" value="false"/>
  </property>
</channel>
XML

export GTK2_RC_FILES=$work/gtkrc-2.0
# The theme has no icon of its own, and no application here needs a11y or a
# portal. Turn both off to keep the log clean and the start fast.
export GTK_A11Y=none
export GTK_USE_PORTAL=0
export NO_AT_BRIDGE=1

# GTK4 looks for a Vulkan or an OpenGL device. The X server of this script has
# none, and the driver stops the application in the Nix sandbox. The cairo
# renderer draws with the processor and needs no device. GTK3 reads neither
# name.
export GSK_RENDERER=cairo
export GDK_DISABLE=gl,vulkan
# gtk4-widget-factory has a video widget, and GTK4 stops when it does not find
# the GStreamer elements. No screenshot here shows a film.
export GTK_MEDIA=none

# Xfwm4 keeps its settings in Xfconf, and Xfconf needs a session bus. The bus
# starts here, after the home directory above, because the bus gives its own
# environment to Xfconfd. The bus of the user, if there is one, holds the
# settings of the user, so this script always makes its own.
#
# The bus reads /etc/dbus-1/session.conf. The Nix sandbox does not have that
# file, so DBUS_SESSION_CONF gives the one of the dbus package.
start_bus() {
  local args=(--sh-syntax)
  if [ -n "${DBUS_SESSION_CONF:-}" ]; then
    args+=(--config-file="$DBUS_SESSION_CONF")
  fi
  # The sandbox has no machine ID and no dbus-daemon at the usual place. The
  # bus says so on the error output and then starts, so keep the words in a
  # log instead of in the build.
  eval "$(dbus-launch "${args[@]}" 2>"$work/dbus.log")"
  export DBUS_SESSION_BUS_ADDRESS
  bus_pid=$DBUS_SESSION_BUS_PID
}

# Start an X server on a free display and export DISPLAY.
start_x() {
  # The sandbox has an empty /tmp, and the X server does not make this one.
  mkdir -p /tmp/.X11-unix 2>/dev/null || true
  Xvfb -displayfd 7 -screen 0 "${screen_size}x24" -dpi 96 -nolisten tcp 7>"$work/display" \
    2>"$work/xvfb.log" &
  xvfb_pid=$!
  for _ in $(seq 1 100); do
    if [ -s "$work/display" ]; then
      DISPLAY=":$(tr -d '[:space:]' <"$work/display")"
      export DISPLAY
      return 0
    fi
    sleep 0.2
  done
  echo "screenshot.sh: Xvfb did not start" >&2
  cat "$work/xvfb.log" >&2
  return 1
}

# Wait until a command is true, for at most 30 seconds.
wait_for() {
  for _ in $(seq 1 150); do
    if "$@" >/dev/null 2>&1; then
      return 0
    fi
    sleep 0.2
  done
  echo "screenshot.sh: gave up waiting for: $*" >&2
  return 1
}

# The window that a window manager puts in _NET_SUPPORTING_WM_CHECK. Xprop
# says "no such atom" and still leaves the status at zero, so look at the
# answer itself.
wm_check_window() {
  xprop -root -notype _NET_SUPPORTING_WM_CHECK 2>/dev/null | grep -o '0x[0-9a-f]*'
}

# A window manager is up, and it is not the one before it. The property can
# stay on the root window after a window manager stops.
wm_is_up() {
  local id
  id=$(wm_check_window) && [ "$id" != "$1" ]
}

# The focus is on a window of the application of the screenshot. A window
# of the application before it can keep the focus for a short time.
active_is_app() {
  [ "$(xdotool getactivewindow getwindowpid)" = "$app_pid" ]
}

no_window_of() {
  ! xdotool search --onlyvisible --pid "$1"
}

# Stop the application of a screenshot, and wait until its windows go. The
# next screenshot must not show them.
stop_app() {
  local pid=$app_pid
  app_pid=""
  if [ -n "$pid" ]; then
    kill "$pid" 2>/dev/null || true
    wait "$pid" 2>/dev/null || true
    wait_for no_window_of "$pid"
  fi
}

# Start Xfwm4. It stays for all the screenshots of a theme, but for the
# screenshot of a window with client side decorations. With the argument `on`,
# Xfwm4 is a compositing manager. GTK then draws client side decorations with
# the `csd` style, as on Wayland, and not with the `solid-csd` style.
#
# A change of `use_compositing` while Xfwm4 runs is not sufficient: GTK4 then
# gives the window 8 more pixels on each axis.
start_wm() {
  local compositor=${1:-off} enabled=false
  if [ "$compositor" = on ]; then
    enabled=true
  fi
  local before
  before=$(wm_check_window || true)
  # Xfwm4 reads this setting after the command line, thus both say the same.
  xfconf-query -c xfwm4 -p /general/use_compositing -s "$enabled"
  xfwm4 --compositor="$compositor" --sm-client-disable >>"$work/xfwm4.log" 2>&1 &
  wm_pid=$!
  wait_for wm_is_up "$before"
  if [ "$compositor" = on ]; then
    sleep 1 # the compositor starts after the window manager
  fi
  # After the window manager, which paints the root window itself.
  xsetroot -solid '#3a6ea5' # the desktop color of Windows 98
}

stop_wm() {
  kill "$wm_pid" 2>/dev/null || true
  wait "$wm_pid" 2>/dev/null || true
  wm_pid=""
}

# Start Xfwm4 again, with the compositor on or off.
set_compositor() {
  stop_wm
  start_wm "$1"
}

# Write the settings of one theme, and start Xfwm4 with it. The programs
# that start after this read them.
use_theme() {
  local name=$1 theme_dir=$2

  cat >"$XDG_CONFIG_HOME/gtk-3.0/settings.ini" <<INI
[Settings]
gtk-theme-name=$name
gtk-icon-theme-name=$name
gtk-font-name=FreeSans 9
gtk-enable-animations=false
gtk-cursor-blink=false
gtk-xft-antialias=1
gtk-xft-hinting=1
gtk-xft-hintstyle=hintslight
gtk-xft-rgba=none
INI

  # GTK4 does not read a theme by name. It reads this one file.
  cat >"$XDG_CONFIG_HOME/gtk-4.0/gtk.css" <<CSS
@import url("file://$theme_dir/gtk-4.0/gtk.css");
CSS

  cat >"$XDG_CONFIG_HOME/gtk-4.0/settings.ini" <<INI
[Settings]
gtk-icon-theme-name=$name
gtk-font-name=FreeSans 9
gtk-enable-animations=false
gtk-cursor-blink=false
gtk-font-rendering=manual
gtk-hint-font-metrics=1
gtk-xft-antialias=1
gtk-xft-hinting=1
gtk-xft-hintstyle=hintslight
gtk-xft-rgba=none
gtk-xft-dpi=98304
INI

  # The same keys that Home Manager writes for a user, in the same order: the
  # theme, then the settings. A style for `widget_class "*"` here would hide a
  # font that the theme sets, and then no screenshot would show that fault.
  cat >"$work/gtkrc-2.0" <<RC
include "$theme_dir/gtk-2.0/gtkrc"
gtk-font-name = "FreeSans 9"
# The Qt style of GTK2 takes the icons of the program from this key. Without
# it a Qt window shows an empty button in place of each icon.
gtk-icon-theme-name = "$name"
RC

  export GTK_THEME=$name

  # Xfwm4 is a GTK program: it reads GTK_THEME and the icon theme of the
  # window icons when it starts. No program sends it a change of the
  # settings, thus it starts again for each theme.
  xfconf-query -c xfwm4 -p /general/theme -s "$name"
  if [ -n "$wm_pid" ]; then
    stop_wm
  fi
  start_wm
}

# The desktop: the showcase window with an open menu, and a second window that
# shows the inactive title bar. The windows are at fixed places in the corner
# of the screen, and the screenshot holds that corner.
shot_showcase() {
  local name=$1
  rm -f "$work/ready"
  READY_FILE=$work/ready SHOWCASE_TITLE=$name showcase >"$work/showcase.log" 2>&1 &
  app_pid=$!
  wait_for test -s "$work/ready"
  sleep 1 # let the menu finish opening

  magick import -window root -screen "$out_dir/$name.png"
  magick "$out_dir/$name.png" -crop "$desktop_size+0+0" +repage "$out_dir/$name.png"
  stop_app
}

# A window that holds common widgets. The window draws its own frame, so the
# picture holds the window alone. Each window has the same size for comparison.
#
#     shot_factory <program> <output file> [preload library]
shot_factory() {
  local program=$1 file=$2 preload=${3:-} id

  if [ -n "$preload" ]; then
    LD_PRELOAD="$preload" "$program" >"$work/$program.log" 2>&1 &
  else
    "$program" >"$work/$program.log" 2>&1 &
  fi
  app_pid=$!
  # The window manager gives the focus to the window it maps, and the window
  # of the application is the only one here.
  wait_for active_is_app
  sleep 3 # the window draws its pages

  id=$(xdotool getactivewindow)
  xdotool windowmove "$id" 0 0
  xdotool windowsize "$id" "$factory_width" "$factory_height"
  sleep 2 # the widgets take the new size
  magick import -window "$id" -screen "$file"
  stop_app
}

# The window of opensnitch-ui and its Preferences dialog. The program uses Qt6
# and PyQt, thus it shows the GTK2 style of the theme through qt6gtk2. It holds
# widgets that no showcase here holds: a tool box, a tab bar with icons and a
# table of events.
#
#     shot_opensnitch <output file> <preferences output file>
shot_opensnitch() {
  local file=$1 prefs_file=$2 id prefs_id
  # The program puts its local socket below the runtime directory of the
  # session. This script has no session, so it gives it one directory of its
  # own. The settings go below XDG_CONFIG_HOME.
  local run_dir=$work/run

  # The run of an earlier scheme leaves the settings and the socket, and a
  # picture must not depend on the run before it.
  rm -rf "$XDG_CONFIG_HOME/opensnitch" "$run_dir" "$work/osui.sock" "$work/osui-second.sock"
  mkdir -p "$run_dir"
  chmod 700 "$run_dir"

  # The daemon connects to this socket. No daemon runs here, so the program
  # shows the window of a user who has nothing connected.
  XDG_RUNTIME_DIR=$run_dir opensnitch-ui --socket "unix://$work/osui.sock" \
    >"$work/opensnitch.log" 2>&1 &
  app_pid=$!
  wait_for test -S "$run_dir/opensnitch/io.github.evilsocket.opensnitch"

  # The window stays hidden while there is a system tray, and Qt finds one on
  # this X server. A second program connects to the local socket of the first
  # one, which then shows its window and stays.
  XDG_RUNTIME_DIR=$run_dir opensnitch-ui --socket "unix://$work/osui-second.sock" \
    >"$work/opensnitch-second.log" 2>&1 || true
  wait_for xdotool search --onlyvisible --name "OpenSnitch Network Statistics"
  sleep 3 # the tabs and the table take their size

  id=$(xdotool search --onlyvisible --name "OpenSnitch Network Statistics" | head -1)
  xdotool windowmove "$id" 0 0
  xdotool windowsize "$id" "$factory_width" "$factory_height"
  sleep 2
  magick import -window "$id" -screen "$file"

  # The Preferences dialog opens from the second button of the tool bar. The
  # font and the style are the same on each run, thus the button is at the same
  # place. The wait below stops the build if it moves.
  eval "$(xdotool getwindowgeometry --shell "$id")"
  xdotool mousemove $((X + prefs_button_x)) $((Y + prefs_button_y)) click 1
  wait_for xdotool search --onlyvisible --name '^Preferences$'
  sleep 2

  prefs_id=$(xdotool search --onlyvisible --name '^Preferences$' | head -1)
  magick import -window "$prefs_id" -screen "$prefs_file"
  stop_app
}

# The window of one demo. Both programs take `--run`.
#
#     shot_demo <program> <demo> <output file>
#
# The window of `headerbar` has client side decorations. Its screenshot comes
# from a compositing manager. The screenshot holds the frame that the theme
# draws around the window.
shot_demo() {
  local program=$1 demo=$2 file=$3 id compositor=off

  if [ "$demo" = headerbar ]; then
    compositor=on
    set_compositor on
  fi

  "$program" --run="$demo" >"$work/$program-$demo.log" 2>&1 &
  app_pid=$!
  wait_for active_is_app
  sleep 3

  id=$(xdotool getactivewindow)
  xdotool windowmove "$id" 0 0
  sleep 1
  magick import -window "$id" -screen "$file"
  if [ "$compositor" = on ]; then
    # GTK4 puts a transparent border around the frame, for the resize. The
    # screenshot shows it black. Remove the black rows and columns only. The
    # frame of the demo scheme has no black line.
    magick "$file" -bordercolor black -border 1 -trim +repage "$file"
  fi
  stop_app
  if [ "$compositor" = on ]; then
    set_compositor off
  fi
}

start_bus
start_x

files=()
for i in "${!theme_dirs[@]}"; do
  name=${names[$i]}
  use_theme "$name" "${theme_dirs[$i]}"

  if [ "${shots[$i]}" = desktop ]; then
    shot_showcase "$name"
    magick mogrify -alpha off -colorspace sRGB +repage -strip \
      -define png:exclude-chunks=date "$out_dir/$name.png"
    echo "screenshot.sh: wrote the desktop screenshot of $name in $out_dir"
    continue
  fi

  files=(
    "$out_dir/$name.png"
    "$out_dir/$name-widgets.png"
    "$out_dir/$name-widgets-gtk4.png"
    "$out_dir/$name-widgets-qt5.png"
    "$out_dir/$name-widgets-qt6.png"
    "$out_dir/$name-opensnitch.png"
    "$out_dir/$name-opensnitch-prefs.png"
  )

  shot_showcase "$name"
  shot_factory gtk3-widget-factory "$out_dir/$name-widgets.png" \
    "${GTK_FACTORY_PULSE_BLOCKER:-}"
  shot_factory gtk4-widget-factory "$out_dir/$name-widgets-gtk4.png" \
    "${GTK_FACTORY_PULSE_BLOCKER:-}"
  QT_QPA_PLATFORMTHEME=gtk2 QT_STYLE_OVERRIDE=gtk2 \
    shot_factory qt5-showcase "$out_dir/$name-widgets-qt5.png"
  QT_QPA_PLATFORMTHEME=qt6gtk2 QT_STYLE_OVERRIDE=qt6gtk2 \
    shot_factory qt6-showcase "$out_dir/$name-widgets-qt6.png"
  # The plugin of Qt6 answers to `gtk2` as well as to `qt6gtk2`. The name here
  # is the one that the modules put in the session of the user.
  QT_QPA_PLATFORMTHEME=gtk2 QT_STYLE_OVERRIDE=gtk2 \
    shot_opensnitch "$out_dir/$name-opensnitch.png" \
    "$out_dir/$name-opensnitch-prefs.png"

  if [ "$name" = "$demo_theme" ]; then
    mkdir -p "$demo_dir"
    for demo in "${demos[@]}"; do
      shot_demo gtk3-demo "$demo" "$demo_dir/$demo-gtk3.png"
      shot_demo gtk4-demo "$demo" "$demo_dir/$demo-gtk4.png"
      files+=("$demo_dir/$demo-gtk3.png" "$demo_dir/$demo-gtk4.png")
    done
  fi

  # The screenshots come from a screen with an alpha channel and an offset
  # that no one needs. The date chunk goes out too: without it, the same
  # screen gives the same file on each build.
  magick mogrify -alpha off -colorspace sRGB +repage -strip \
    -define png:exclude-chunks=date "${files[@]}"

  echo "screenshot.sh: wrote the screenshots of $name in $out_dir"
done
