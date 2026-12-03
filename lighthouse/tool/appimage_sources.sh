#!/usr/bin/env bash
# The source of the system libraries the AppImage carries (libmpv, FFmpeg
# and what they link), for the GPL: whoever gets the AppImage can get the
# exact source it was built from, published next to it.
#
#   tool/appimage_sources.sh list <bundle> <appdir> <out.tsv>
#       After linuxdeploy: which Ubuntu package each library in
#       <appdir>/usr/lib came from, and its source package and version, in
#       <out.tsv>. Each source package's copyright file goes into
#       <appdir>/usr/share/lighthouse/licenses/<source>/copyright, for the
#       license page (linuxdeploy's usr/share/doc has one per binary
#       package: libavcodec60, libavformat60... each FFmpeg's).
#       Fails on a library no Ubuntu package installed: its source could
#       not be published.
#   tool/appimage_sources.sh download <tsv>
#       Downloads them (Debian source packages: .dsc, .orig.tar, .debian.tar)
#       into ${XDG_CACHE_HOME:-~/.cache}/lighthouse/sources, once: a
#       package already there is only checked against its .dsc. Fails on
#       one that cannot be downloaded.
#   tool/appimage_sources.sh fetch <tsv> <out.tar>
#       download, then all of them into one tar, with a README and the tsv.
#
# download and fetch run on any Ubuntu with apt, not only on the build
# machine: apt reads the Ubuntu release's source index into a folder of
# its own, without root. A version the archive has replaced since the
# build comes from Launchpad, which keeps every version ever published.
set -euo pipefail

die() { echo "appimage_sources: $*" >&2; exit 1; }

# Removed on exit, however the script ends.
temporary=()
trap 'rm -rf "${temporary[@]}"' EXIT

list() {
  local bundle=$1 appdir=$2 out=$3
  # shellcheck source=/dev/null
  . /etc/os-release
  [[ $ID == ubuntu ]] || die "the AppImage must be built on Ubuntu (this is $ID)"

  # Where each library came from, as the loader finds it on this machine:
  # the same lookup linuxdeploy does.
  declare -A host_path
  local name arrow path
  while read -r name arrow path _; do
    [[ $arrow == '=>' && $path == /* ]] && host_path[$name]=$path
  done < <(ldd "$bundle"/lighthouse "$bundle"/lib/*.so 2>/dev/null)

  local tmp
  tmp=$(mktemp)
  local lib real package
  for lib in "$appdir"/usr/lib/*; do
    name=$(basename "$lib")
    # Built here (the app, the engine, plugins, PDFium): their licenses are
    # in the app's assets, their source in this repository and pub.dev.
    [[ -e $bundle/lib/$name ]] && continue
    path=${host_path[$name]:-}
    [[ -n $path ]] || die "$name: not found on this machine"
    # Through alternatives (libblas.so.3) to the file a package installed.
    real=$(readlink -f "$path")
    package=$(owner "$real") || die "$name ($real): no Ubuntu package installed it"
    dpkg-query -W -f="$name\t\${binary:Package}\t\${Version}\t\${source:Package}\t\${source:Version}\n" \
      "$package" >> "$tmp"
  done
  {
    printf '# Ubuntu %s (%s). library\tpackage\tversion\tsource\tsource version\n' \
      "$VERSION_ID" "$VERSION_CODENAME"
    sort "$tmp"
  } > "$out"
  rm -f "$tmp"

  # One copyright file per source package (its binary packages share it).
  local licenses=$appdir/usr/share/lighthouse/licenses binary source copyright
  rm -rf "$licenses"
  while IFS=$'\t' read -r _ binary _ source _; do
    copyright=/usr/share/doc/${binary%%:*}/copyright
    [[ -e $licenses/$source/copyright ]] && continue
    [[ -r $copyright ]] || die "$binary: no $copyright"
    install -D -m 644 "$copyright" "$licenses/$source/copyright"
  done < <(grep -v '^#' "$out")
  echo "$(grep -vc '^#' "$out") libraries from $(sources "$out" | wc -l) source packages"
}

# The package that installed a file. With merged /usr, dpkg may know it
# by its /lib path.
owner() {
  local candidate
  for candidate in "$1" "${1/#\/usr\/lib\//\/lib\/}"; do
    dpkg-query -S "$candidate" 2>/dev/null |
      awk -F': ' -v p="$candidate" '$2 == p { print $1; found = 1; exit } END { exit !found }' &&
      return 0
  done
  return 1
}

# "source version" per line, once each.
sources() { grep -v '^#' "$1" | cut -f4,5 | tr '\t' ' ' | sort -u; }

codename() { sed -n '1s/^# Ubuntu [^ ]* (\([a-z]*\)).*/\1/p' "$1"; }

# A private apt that knows only the Ubuntu release's source index.
setup_apt() {
  local codename=$1
  apt_root=$(mktemp -d)
  temporary+=("$apt_root")
  mkdir -p "$apt_root"/sources "$apt_root"/lists/partial "$apt_root"/cache/archives/partial
  : > "$apt_root"/status
  cat > "$apt_root"/sources/ubuntu.sources <<EOF
Types: deb-src
URIs: http://archive.ubuntu.com/ubuntu/
Suites: $codename $codename-updates $codename-security $codename-backports
Components: main universe restricted multiverse
Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg
EOF
  apt_options=(
    -o Dir::Etc::SourceList=/dev/null
    -o Dir::Etc::SourceParts="$apt_root"/sources
    -o Dir::State::Lists="$apt_root"/lists
    -o Dir::State::status="$apt_root"/status
    -o Dir::Cache="$apt_root"/cache
    -o APT::Sandbox::User="$(id -un)"
    -o Debug::NoLocking=1
  )
  apt-get -qq "${apt_options[@]}" update
}

launchpad() { echo "https://launchpad.net/ubuntu/+archive/primary/+sourcefiles/$1/$2/$3"; }

# Downloaded source packages, one folder each, kept between runs: a source
# package at one version never changes. CI keeps this folder in its cache.
cache=${XDG_CACHE_HOME:-$HOME/.cache}/lighthouse/sources

# A source package's folder name, as Debian names its files (no epoch).
folder() { echo "${1}_${2#*:}"; }

# The files a .dsc lists: "sha256 size name" per line.
checksums() { sed -n '/^Checksums-Sha256:/,/^[^ ]/{/^ /p}' "$1"; }

# <dir> holds the .dsc named after it and every file it lists, each with
# its SHA-256.
complete() {
  local dir=$1 sha file
  local dsc=$dir/${dir##*/}.dsc
  [[ -f $dsc ]] || return 1
  while read -r sha _ file; do
    echo "$sha  $dir/$file" | sha256sum --check --status 2>/dev/null || return 1
  done < <(checksums "$dsc")
}

# Every source package of <tsv> into the cache. Those already there are
# checked, not downloaded again; those <tsv> no longer names leave it.
download() {
  local tsv=$1 source version name dir fetched=0 kept=0
  declare -A wanted=()
  while read -r source version; do
    wanted[$(folder "$source" "$version")]=1
  done < <(sources "$tsv")
  mkdir -p "$cache"
  for dir in "$cache"/* "$cache"/.partial; do
    if [[ -e $dir && ! -v wanted[${dir##*/}] ]]; then rm -rf "$dir"; fi
  done
  while read -r source version; do
    name=$(folder "$source" "$version")
    if complete "$cache/$name"; then
      kept=$((kept + 1))
      continue
    fi
    # The index only when something is missing: a full cache needs no network.
    [[ -v apt_options ]] || setup_apt "$(codename "$tsv")"
    # Into the cache only once whole: a broken-off run leaves nothing there.
    dir=$cache/.partial/$name
    rm -rf "$dir" "${cache:?}/$name"
    mkdir -p "$dir"
    # One line per package, so a slow mirror does not look like a hang.
    if (cd "$dir" && apt-get -qq "${apt_options[@]}" source --download-only "$source=$version" >/dev/null 2>&1); then
      echo "$source $version: downloaded"
    else
      from_launchpad "$source" "$version" "$dir"
      echo "$source $version: downloaded from Launchpad"
    fi
    complete "$dir" || die "$source $version: its files do not match its .dsc"
    mv "$dir" "$cache/$name"
    fetched=$((fetched + 1))
  done < <(sources "$tsv")
  rm -rf "$cache"/.partial
  echo "${#wanted[@]} source packages: $fetched downloaded, $kept already in $cache"
}

fetch() {
  local tsv=$1 out=$2 source version
  local out_abs
  out_abs=$(realpath -m "$out")
  download "$tsv"
  local work
  work=$(mktemp -d)
  temporary+=("$work")
  local name=${out_abs##*/}
  name=${name%.tar}
  mkdir "$work/$name"
  # Links into the cache: tar stores the files they point to.
  while read -r source version; do
    ln -s "$cache/$(folder "$source" "$version")"/* "$work/$name"/
  done < <(sources "$tsv")
  cp "$tsv" "$work/$name/libraries.tsv"
  readme > "$work/$name/README.md"
  # The source files are compressed already.
  tar -chf "$out_abs" -C "$work" "$name"
  echo "$out ($(du -h "$out_abs" | cut -f1), $(sources "$tsv" | wc -l) source packages)"
}

# The .dsc, then the files it lists (complete() checks them).
from_launchpad() {
  local source=$1 version=$2 into=$3
  local dsc file
  dsc=$(folder "$source" "$version").dsc
  curl -fsSL --retry 3 -o "$into/$dsc" "$(launchpad "$source" "$version" "$dsc")" ||
    die "no source for $source $version"
  while read -r _ _ file; do
    curl -fsSL --retry 3 -o "$into/$file" "$(launchpad "$source" "$version" "$file")" ||
      die "$source $version: no $file"
  done < <(checksums "$into/$dsc")
}

readme() {
  cat <<'EOF'
# Lighthouse AppImage: source of the bundled libraries

The AppImage next to this file carries libraries from Ubuntu (libmpv,
FFmpeg and what they link). Here is the exact source of each, as the
Debian source packages Ubuntu built them from.

- `libraries.tsv`: each library in the AppImage (`usr/lib`), the Ubuntu
  package it came from, and that package's source package and version.
- `<source>_<version>.dsc` and the files it lists: one source package.
  Unpack one with `dpkg-source -x <file>.dsc` (package `dpkg-dev`).

Lighthouse's own source is the "Source code" archive of the same release
(it includes the patched media_kit in `lighthouse/third_party/`). The Dart
packages it is built with are listed, with exact versions, in
`lighthouse/pubspec.lock`, and come from https://pub.dev.

Each library's license is in the AppImage under
`usr/share/lighthouse/licenses/<source>/copyright`, and in the app:
Settings, About, Open source licenses.
EOF
}

case "${1:-}" in
  list) (($# == 4)) || die "usage: $0 list <bundle> <appdir> <out.tsv>"; list "$2" "$3" "$4" ;;
  download) (($# == 2)) || die "usage: $0 download <tsv>"; download "$2" ;;
  fetch) (($# == 3)) || die "usage: $0 fetch <tsv> <out.tar>"; fetch "$2" "$3" ;;
  *) die "usage: $0 list|download|fetch ..." ;;
esac
