#!/usr/bin/env bash
# Opens Tizen Studio's Certificate Manager, to make the Samsung certificate
# that tool/build_tizen.sh signs with (.devcontainer/README.md, "Samsung TV",
# says the steps). Needs the host's X11 display (xhost, as for the
# emulator's window).
#
# The Samsung sign-in opens "the system's browser" through xdg-open, which
# the container does not have: here it is a stand-in that opens the Chrome of
# the web tests on the same display, with a profile of its own that goes
# away with it.
#
# With the emulator up (tool/tizen_emulator.sh), its DUID is already in the
# list of devices for the distributor certificate. The certificate lands in
# ~/SamsungCertificate/<profile>/: copy author.p12 and distributor.p12 into
# .devcontainer/tizen-certs/, and the password into .devcontainer/secrets.env.
set -euo pipefail

fail() {
  echo "$*" >&2
  exit 1
}

manager=$HOME/tizen-studio/tools/certificate-manager/certificate-manager
[[ -x $manager ]] ||
  fail 'No Tizen Studio in this container: run "Rebuild Container" (.devcontainer/Dockerfile, stage "tizen").'
xdpyinfo > /dev/null 2>&1 ||
  fail 'The X11 display refuses this container. On the host, once per session: xhost +SI:localuser:$USER'

shim=$(mktemp -d)
trap 'rm -rf "$shim"' EXIT
cat > "$shim/xdg-open" << EOF
#!/usr/bin/env bash
exec "${CHROME_EXECUTABLE:-/opt/chrome/chrome-linux64/chrome}" --user-data-dir="$shim/chrome" \\
  --no-first-run --no-default-browser-check "\$@" > /dev/null 2>&1
EOF
chmod +x "$shim/xdg-open"

echo 'Certificate Manager: + > Samsung > TV. When it is done, the files are in ~/SamsungCertificate/.'
PATH=$shim:$PATH "$manager" > /dev/null 2>&1
