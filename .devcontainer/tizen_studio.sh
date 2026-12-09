#!/usr/bin/env bash
# Tizen Studio for the Samsung TV app (lighthouse/tool/build_tizen.sh,
# tool/tizen_emulator.sh): its command line (tizen, sdb), the emulator with
# the Samsung TV 7.0 image, and the Certificate Manager with Samsung's
# certificate extension. The Dockerfile's "tizen" stage runs it; it runs on
# any Ubuntu 24.04 as well (tested that way).
#
#   tizen_studio.sh shims                  as root: the package names below
#   tizen_studio.sh install <dir> <data>   Tizen Studio in <dir>, which must
#                                          be inside $HOME; its data (emulator
#                                          VMs, signing profiles) in <data>
#
# TIZEN_DOWNLOADS (default: a temporary folder) keeps the downloads: a file
# already there with the right SHA-256 is not fetched again (the Dockerfile
# points it at a cache mount).
#
# Pinned: the installer (version and SHA-256) and the TV extension's snapshot
# (its package list's SHA-256, which holds each package's SHA-256). Not
# pinned: what comes from Tizen's main repository, its "Tizen_SDK_10.0"
# snapshot (the emulator manager, the Certificate Manager), and the
# certificate extension, a versioned zip that the package manager names.
set -euo pipefail

TIZEN_STUDIO_VERSION=6.1
TIZEN_STUDIO_SHA256=7f33fe09eda4eb5d50463cf997e8f676d455060720470070ae1932994413aaf4
# The oldest TV image Samsung still publishes (Tizen 7.0, Chromium 94):
# the app's minimum is checked against it. The extension's main listing only
# has the latest TV version; older ones live on as snapshots.
TV_SNAPSHOT=samsung_tizen_studio_tv_sdk_7_0_1_extension_20230620080843318
TV_PKG_LIST_SHA256=3d208371f6e4e14a17449f2ef344fba9ed0abfae622e7da64d6e5395063acbfe

download=https://download.tizen.org/sdk
tv_repo=$download/extensions/tv_extensions

# The installer checks that these Ubuntu packages are installed, by name.
# Ubuntu 24.04 renamed two of them for the 64-bit time_t transition; an
# empty package with the old name, depending on the new one, satisfies it.
shims() {
  local work old new
  work=$(mktemp -d)
  for pair in libglib2.0-0:libglib2.0-0t64 libcurl3-gnutls:libcurl3t64-gnutls; do
    old=${pair%%:*} new=${pair##*:}
    dpkg -s "$old" > /dev/null 2>&1 && continue
    mkdir -p "$work/$old/DEBIAN"
    printf '%s\n' "Package: $old" 'Version: 99' 'Architecture: all' \
      'Maintainer: Lighthouse dev container' "Depends: $new" \
      "Description: old name of $new, for Tizen Studio's installer" \
      > "$work/$old/DEBIAN/control"
    dpkg-deb --build --root-owner-group "$work/$old" "$work/$old.deb" > /dev/null
    dpkg -i "$work/$old.deb" > /dev/null
  done
  rm -rf "$work"
}

# Fetches $1 into $downloads/$2 unless a copy with SHA-256 $3 is there.
fetch() {
  local url=$1 file=$downloads/$2 sha=$3
  if [[ -f $file ]] && echo "$sha  $file" | sha256sum --check --quiet 2> /dev/null; then
    return
  fi
  curl -fsSL --retry 3 -o "$file.part" "$url"
  echo "$sha  $file.part" | sha256sum --check --quiet
  mv "$file.part" "$file"
}

install() {
  local dir=${1:?install <dir> <data>} data=${2:?install <dir> <data>}
  # The installer refuses a folder outside the home (Java's user.home, from
  # /etc/passwd, not $HOME): the Dockerfile installs as root into dev's home,
  # so both are made to agree. The package manager keeps its own settings in
  # $HOME/.package-manager, and the installer sources $HOME/.bashrc.
  [[ $dir == "$HOME"/* ]] || { echo "install: $dir is not inside \$HOME ($HOME)" >&2; exit 1; }
  export _JAVA_OPTIONS="-Duser.home=$HOME"
  touch "$HOME/.bashrc"
  downloads=${TIZEN_DOWNLOADS:-$(mktemp -d)}
  mkdir -p "$downloads"
  local pm=$dir/package-manager/package-manager-cli.bin

  echo "== Tizen Studio $TIZEN_STUDIO_VERSION (command line)"
  local installer=web-cli_Tizen_Studio_${TIZEN_STUDIO_VERSION}_ubuntu-64.bin
  fetch "$download/Installer/tizen-studio_$TIZEN_STUDIO_VERSION/$installer" "$installer" "$TIZEN_STUDIO_SHA256"
  chmod +x "$downloads/$installer"
  # It brings its own Java (into $HOME/.package-manager/jdk): no need for the
  # system's to pass its version check.
  "$downloads/$installer" --accept-license --no-java-check "$dir" > /dev/null
  # Where the emulator's VMs and the signing profiles go (the installer
  # puts them next to the home of whoever ran it).
  sed -i "s|^TIZEN_SDK_DATA_PATH=.*|TIZEN_SDK_DATA_PATH=$data|" "$dir/sdk.info"

  echo "== Emulator manager, Certificate Manager, Samsung certificates"
  "$pm" install --accept-license Emulator,Certificate-Manager,cert-add-on > /dev/null

  echo "== Samsung TV 7.0: emulator and web app tools"
  # The snapshot's package list points at binary/ inside the snapshot, which
  # is empty: the files are in the repository's own binary/. Served from a
  # local mirror of the snapshot instead, its files checked one by one.
  local mirror=$downloads/tv-mirror
  mkdir -p "$mirror/binary"
  fetch "$tv_repo/snapshots/$TV_SNAPSHOT/pkg_list_ubuntu-64" tv-mirror/pkg_list_ubuntu-64 "$TV_PKG_LIST_SHA256"
  curl -fsSL -o "$mirror/os_info" "$tv_repo/snapshots/$TV_SNAPSHOT/os_info"
  local path sha
  while read -r path sha; do
    fetch "$tv_repo$path" "tv-mirror$path" "$sha"
  done < <(awk -F' : ' '/^Path :/ {p=$2} /^SHA256 :/ {print p, $2}' "$mirror/pkg_list_ubuntu-64")

  # The package manager downloads each file in parallel byte ranges, which
  # python's http.server ignores (each range would get the whole file).
  # On a free port, which it writes to .port once it listens.
  rm -f "$mirror/.port"
  # Its errors are the package manager dropping ranges it no longer needs;
  # every file it installs is checked against the package list anyway.
  python3 -I - "$mirror" 2> /dev/null << 'EOF' &
import http.server, os, re, sys

class Handler(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def send_head(self):
        path = self.translate_path(self.path)
        match = re.match(r'bytes=(\d*)-(\d*)$', self.headers.get('Range') or '')
        if not match or not os.path.isfile(path):
            self.remaining = None
            return super().send_head()
        size = os.path.getsize(path)
        first, last = match.groups()
        start = int(first) if first else size - int(last)
        end = min(int(last), size - 1) if first and last else size - 1
        f = open(path, 'rb')
        f.seek(start)
        self.remaining = end - start + 1
        self.send_response(206)
        self.send_header('Content-Type', self.guess_type(path))
        self.send_header('Content-Range', f'bytes {start}-{end}/{size}')
        self.send_header('Content-Length', str(self.remaining))
        self.end_headers()
        return f

    def copyfile(self, source, outputfile):
        if self.remaining is None:
            return super().copyfile(source, outputfile)
        while self.remaining > 0:
            chunk = source.read(min(1 << 20, self.remaining))
            if not chunk:
                break
            outputfile.write(chunk)
            self.remaining -= len(chunk)

os.chdir(sys.argv[1])
server = http.server.ThreadingHTTPServer(('127.0.0.1', 0), Handler)
with open('.port.part', 'w') as f:
    f.write(str(server.server_address[1]))
os.rename('.port.part', '.port')
server.serve_forever()
EOF
  mirror_server=$!
  trap 'kill $mirror_server 2> /dev/null || true' EXIT
  for _ in $(seq 100); do
    [[ -s $mirror/.port ]] && break
    sleep 0.1
  done
  local port
  port=$(< "$mirror/.port")
  # Only the mirror: the extension's own listing (the latest TV version,
  # same package names) would win over it.
  local index
  index=$(extra_index 'Samsung Tizen TV SDK')
  [[ -n $index ]] && "$pm" extra -dact "$index" > /dev/null
  "$pm" extra --add -n tv-7.0-mirror -r "http://127.0.0.1:$port" > /dev/null
  "$pm" install --accept-license \
    TV-SAMSUNG-Public-Emulator,TV-SAMSUNG-Public-WebAppDevelopment,TV-SAMSUNG-Extension-Resources > /dev/null
  # The mirror is gone after this: a later `package-manager-cli update`
  # would fail on it.
  "$pm" extra --remove "$(extra_index tv-7.0-mirror)" > /dev/null
  kill "$mirror_server"
  trap - EXIT
  rm -f "$mirror/.port"

  # The package manager's download area and the installer's own unpacked
  # copy (~300 MB), which nothing reads after the install.
  rm -rf "$dir/.info/.downloads" "$HOME/.package-manager/run"
  [[ -n ${TIZEN_DOWNLOADS:-} ]] || rm -rf "$downloads"
  echo "== Done: $("$dir/tools/ide/bin/tizen" version 2> /dev/null | tail -1)"
}

# The index of the package manager's extra repository named $1.
extra_index() {
  "$dir/package-manager/package-manager-cli.bin" extra --list 2> /dev/null |
    awk -F' *: *' -v name="$1" '/^Index/ {i=$2} /^Name/ && $2 == name {print i}'
}

case ${1:-} in
  shims) shims ;;
  install) shift; install "$@" ;;
  *) echo "usage: $0 shims | install <dir> <data>" >&2; exit 1 ;;
esac
