#!/usr/bin/env bash
# Builds the Jellyfin server plugin (plugin/) that serves the web app at
# <server>/Lighthouse/, and packs it the way Jellyfin installs plugins:
#   build/Lighthouse-<version>-jellyfin-plugin.zip
#
# The zip's root holds the plugin's DLL, meta.json, LICENSE and web/ (the
# web build, base href /Lighthouse/). Jellyfin unpacks it into
# <config>/plugins/Lighthouse_<version>/; copying it there by hand and
# restarting the server installs it too. Prints the zip's MD5, the
# checksum a plugin repository's manifest lists.
#
#   tool/build_plugin.sh                 builds the web app too
#   tool/build_plugin.sh --no-web-build  reuses build/web (tool/build_web.sh
#                                        --no-build): CI builds it once
set -euo pipefail
cd "$(dirname "$0")/.."

command -v dotnet >/dev/null || {
  echo "dotnet is not installed: rebuild the dev container (.devcontainer/Dockerfile, stage dotnet)" >&2
  exit 1
}

version=$(sed -n 's/^version: *\([^+]*\).*/\1/p' pubspec.yaml)
# Jellyfin compares plugin versions as System.Version: four parts. The
# DLL's version is the one the server shows once it loads it, so it must
# be the one a repository lists; tool/plugin_test.sh sets its own.
plugin_version=${LIGHTHOUSE_PLUGIN_VERSION:-$version.0}
# The server version the plugin is built against (plugin/*.csproj); older
# servers will not load it.
target_abi=12.4.0.0
out=build/plugin
output=build/Lighthouse-$version-jellyfin-plugin.zip

step() { printf '\n\033[1;35m== %s\033[0m\n' "$*"; }

web=()
case ${1:-} in
  '') ;;
  --no-web-build) web=(--no-build) ;;
  *) echo "unknown option: $1" >&2; exit 1 ;;
esac

tool/build_web.sh --base-href /Lighthouse/ --no-zip "${web[@]}"

step "dotnet publish (plugin $plugin_version)"
rm -rf "$out" build/plugin-dotnet
dotnet publish plugin/Jellyfin.Plugin.Lighthouse.csproj -c Release \
  -o build/plugin-dotnet -p:Version="$plugin_version"

step "Assemble"
mkdir -p "$out"
# Only the plugin's own DLL: the server has Jellyfin.Controller and the
# rest, and a second copy in the plugin folder would be loaded beside it.
cp build/plugin-dotnet/Jellyfin.Plugin.Lighthouse.dll "$out/"
cp -r build/web "$out/web"
cp ../LICENSE "$out/LICENSE"
# The card Dashboard > Plugins shows (tool/gen_icons.py); meta.json's
# imagePath is read relative to the plugin's folder.
cp plugin/thumb.png "$out/thumb.png"
guid=$(sed -n 's/.*PluginId = new("\([0-9a-f-]*\)").*/\1/p' plugin/Plugin.cs)
[[ -n $guid ]] || { echo "no PluginId in plugin/Plugin.cs" >&2; exit 1; }
cat > "$out/meta.json" <<EOF
{
  "category": "General",
  "changelog": "",
  "description": "The Lighthouse client (video, music and books) in the browser, served by this server at /Lighthouse/.",
  "guid": "$guid",
  "name": "Lighthouse",
  "overview": "The Lighthouse client in the browser",
  "owner": "Lighthouse",
  "targetAbi": "$target_abi",
  "timestamp": "$(git log -1 --format=%cI)",
  "version": "$plugin_version",
  "status": "Active",
  "autoUpdate": true,
  "imagePath": "thumb.png",
  "assemblies": ["Jellyfin.Plugin.Lighthouse.dll"]
}
EOF

step "Check"
for file in Jellyfin.Plugin.Lighthouse.dll meta.json LICENSE thumb.png web/index.html web/main.dart.js; do
  [[ -s $out/$file ]] || { echo "missing in the plugin: $file" >&2; exit 1; }
done
dlls=$(find "$out" -name '*.dll' | wc -l)
[[ $dlls == 1 ]] || { echo "the plugin must hold one DLL, it holds $dlls" >&2; exit 1; }
python3 -m json.tool "$out/meta.json" >/dev/null

step "Pack"
rm -f "$output"
(cd "$out" && zip -qr "../../$output" .)
ls -lh "$output"
echo "md5: $(md5sum "$output" | cut -d' ' -f1)"
