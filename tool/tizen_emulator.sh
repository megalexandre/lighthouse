#!/usr/bin/env bash
# The Samsung TV emulator (Tizen 7.0), inside the dev container:
#
#   tool/tizen_emulator.sh                starts it in a window, waits until
#                                         it is up; the window's remote is the
#                                         TV's (arrows, Enter, Back)
#   tool/tizen_emulator.sh --headless     the same on a display of its own
#                                         (Xvfb $LIGHTHOUSE_TIZEN_DISPLAY):
#                                         screenshots with ffmpeg -f x11grab
#   tool/tizen_emulator.sh install [wgt]  installs the app (default: the one
#                                         tool/build_tizen.sh made) and opens it
#   tool/tizen_emulator.sh debug          opens the app again with the web
#                                         inspector, at localhost:9222
#   tool/tizen_emulator.sh stop           turns it off
#
# The app on it is signed with your Samsung certificate, whose distributor
# lists the emulator's DUID (tool/build_tizen.sh says how). The servers of
# the dev container resolve by name from the emulator: http://jellyfin:8096.
#
#   LIGHTHOUSE_TIZEN_VM       the VM          default: T-samsung-7.0-x86 (the
#                                             one Tizen Studio makes)
#   LIGHTHOUSE_TIZEN_DISPLAY  for --headless  default: :77
set -euo pipefail

vm=${LIGHTHOUSE_TIZEN_VM:-T-samsung-7.0-x86}
platform=tv-samsung-7.0-x86
display=${LIGHTHOUSE_TIZEN_DISPLAY:-:77}
inspector_port=9222
boot_timeout=300
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

fail() {
  echo "$*" >&2
  exit 1
}

# The Tizen tools print with tput.
export TERM=${TERM:-dumb}
command -v em-cli > /dev/null || PATH=$PATH:$HOME/tizen-studio/tools/emulator/bin
command -v tizen > /dev/null && command -v sdb > /dev/null && command -v em-cli > /dev/null ||
  fail 'No Tizen Studio in this container: run "Rebuild Container" (.devcontainer/Dockerfile, stage "tizen").'

# The application id, from the app's config.xml.
app_id=$(sed -n 's/.*<tizen:application id="\([^"]*\)".*/\1/p' "$root/tizen/config.xml")
package=${app_id%%.*}

# sdb's name for the emulator ("emulator-26101"), when it is up.
serial() {
  sdb devices 2> /dev/null | awk -v vm="$vm" '$2 == "device" && $3 == vm { print $1 }'
}

running() {
  pgrep -f "emulator-x86_64 .*/vms/$vm/vm_launch.conf" > /dev/null
}

need_serial() {
  s=$(serial)
  [[ -n $s ]] || fail "The emulator is not up: tool/tizen_emulator.sh"
}

stop() {
  running || { echo "$vm is not running."; return; }
  # The emulator has no command to turn off: its process is ended.
  pkill -f "emulator-x86_64 .*/vms/$vm/vm_launch.conf" || true
  for _ in $(seq 20); do running || break; sleep 0.5; done
  running && pkill -9 -f "emulator-x86_64 .*/vms/$vm/vm_launch.conf"
  echo "$vm is off."
}

install_app() {
  local wgt=${1:-}
  if [[ -z $wgt ]]; then
    local version
    version=$(sed -n 's/^version: *\([^+]*\).*/\1/p' "$root/pubspec.yaml")
    wgt=$root/build/Lighthouse-$version.wgt
  fi
  [[ -s $wgt ]] || fail "No $wgt: tool/build_tizen.sh"
  need_serial
  # Right after the boot the installer can still refuse: a few tries.
  local tries=0 out
  until out=$(tizen install -n "$(realpath "$wgt")" -s "$s" 2>&1) && grep -q 'successfully installed' <<< "$out"; do
    tries=$((tries + 1))
    if ((tries == 5)) || grep -q 'Check certificate error' <<< "$out"; then
      echo "$out" >&2
      grep -q 'certificate' <<< "$out" &&
        echo "The emulator's DUID ($(sdb -s "$s" shell 0 getduid | tr -d '\r')) must be in your distributor certificate." >&2
      fail "Could not install $wgt."
    fi
    sleep 10
  done
  echo "Installed $(basename "$wgt")."
  sdb -s "$s" shell 0 kill "$package" > /dev/null 2>&1 || true
  tizen run -p "$app_id" -s "$s" > /dev/null
  echo "Opened $app_id."
}

debug() {
  need_serial
  sdb -s "$s" shell 0 kill "$package" > /dev/null 2>&1 || true
  local port='' try
  # Just after the emulator boots, sdb answers before the TV's app manager
  # does, and the app does not open: try again for a while.
  for try in $(seq 15); do
    port=$(sdb -s "$s" shell 0 debug "$app_id" | grep -oE 'port: [0-9]+' | grep -oE '[0-9]+' || true)
    [[ -n $port ]] && break
    if ((try < 15)); then sleep 2; fi
  done
  [[ -n $port ]] || fail "The app did not open with the inspector (is it installed? tool/tizen_emulator.sh install)."
  sdb -s "$s" forward --remove "tcp:$inspector_port" > /dev/null 2>&1 || true
  sdb -s "$s" forward "tcp:$inspector_port" "tcp:$port" > /dev/null
  echo "Inspector: http://localhost:$inspector_port (Chrome: chrome://inspect, \"localhost:$inspector_port\")"
  curl -fs "http://localhost:$inspector_port/json" | sed -n 's/.*"webSocketDebuggerUrl": *"\([^"]*\)".*/  page: \1/p'
}

case ${1:-} in
  stop) stop; exit ;;
  install) shift; install_app "$@"; exit ;;
  debug) debug; exit ;;
esac

[[ -r /dev/kvm && -w /dev/kvm ]] ||
  fail 'No /dev/kvm open to you here: see .devcontainer/README.md, "Android" (the same KVM).'

headless=false
for arg in "$@"; do
  case $arg in
    --headless) headless=true ;;
    *) fail "unknown option: $arg" ;;
  esac
done

if [[ -n $(serial) ]]; then
  echo "$vm is already running ($(serial))."
  exit 0
fi

if $headless; then
  export DISPLAY=$display
  if ! xdpyinfo > /dev/null 2>&1; then
    mkdir -p "$root/build"
    setsid Xvfb "$display" -screen 0 1920x1200x24 > "$root/build/tizen-xvfb.log" 2>&1 < /dev/null &
    for _ in $(seq 50); do xdpyinfo > /dev/null 2>&1 && break; sleep 0.1; done
  fi
else
  xdpyinfo > /dev/null 2>&1 ||
    fail 'The X11 display refuses this container. On the host, once per session: xhost +SI:localuser:$USER (or use --headless).'
fi

if ! em-cli list-vm 2> /dev/null | grep -qx "$vm"; then
  echo "Making the VM \"$vm\"..."
  em-cli create -n "$vm" -p "$platform" > /dev/null
fi
# The TV image does not start without GL (its tuner device needs it), and a
# VM made where there was no display has it off. (em-cli fails when it is
# already on.)
vm_config=$HOME/tizen-studio-data/emulator/vms/$vm/vm_config.xml
if ! grep -q '<hwGLAcceleration>true<' "$vm_config" 2> /dev/null; then
  em-cli modify -n "$vm" -g yes > /dev/null
fi
# And one made where /dev/kvm was not open has CPU virtualization off: it
# then refuses to start ("Enable CPU-VT").
if ! grep -q '<hwVirtualization>true<' "$vm_config" 2> /dev/null; then
  em-cli modify -n "$vm" -w yes > /dev/null
fi

echo "Starting $vm..."
em-cli launch -n "$vm" > /dev/null ||
  fail "It did not start; see ~/tizen-studio-data/emulator/vms/$vm/logs/emulator.log"

deadline=$((SECONDS + boot_timeout))
until [[ -n $(serial) ]] && [[ -n $(sdb -s "$(serial)" shell 0 getduid 2> /dev/null | tr -d '\r') ]]; do
  running || fail "The emulator closed before it was up; see ~/tizen-studio-data/emulator/vms/$vm/logs/emulator.log"
  ((SECONDS < deadline)) || fail "Not up after $boot_timeout s."
  sleep 2
done
if $headless; then
  echo "Up: $(serial), on display $display."
else
  echo "Up: $(serial)."
fi
echo "Then: tool/build_tizen.sh && tool/tizen_emulator.sh install"
