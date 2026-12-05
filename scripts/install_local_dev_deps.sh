#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEBS="$ROOT/.tools/dev-debs"
SYSROOT="$ROOT/.tools/sysroot"

if ! command -v apt-get >/dev/null || ! command -v dpkg-deb >/dev/null; then
  echo "This local installer requires apt-get and dpkg-deb (Debian/Ubuntu)." >&2
  exit 1
fi

mkdir -p "$DEBS" "$SYSROOT"
python3 - "$DEBS" <<'PY'
import pathlib, re, subprocess, sys

destination = pathlib.Path(sys.argv[1])
required = [
    'libgtk-3-dev', 'libx11-xcb-dev', 'libxss-dev', 'libwayland-dev',
    'libwayland-bin', 'wayland-protocols', 'libxkbcommon-dev',
    'libdecor-0-dev', 'libasound2-dev', 'libpulse-dev', 'libpipewire-0.3-dev',
]
simulation = subprocess.run(
    ['apt-get', '-s', 'install', *required], check=True, capture_output=True, text=True
).stdout
packages = sorted(set(re.findall(r'^Inst\s+([^ :]+)', simulation, re.MULTILINE)))
if packages:
    subprocess.run(['apt-get', 'download', *packages], cwd=destination, check=True)
else:
    print('All Debian dependencies are already installed on the system.')
PY

while IFS= read -r -d '' package; do
  dpkg-deb -x "$package" "$SYSROOT"
done < <(find "$DEBS" -type f -name '*.deb' -print0)

# Mirror host headers too: pkg-config sysrooting rewrites /usr/include paths.
mkdir -p "$SYSROOT/usr/include"
cp -an /usr/include/. "$SYSROOT/usr/include/"
if [[ -d /usr/lib/x86_64-linux-gnu/dbus-1.0/include ]]; then
  mkdir -p "$SYSROOT/usr/lib/x86_64-linux-gnu/dbus-1.0/include"
  cp -an /usr/lib/x86_64-linux-gnu/dbus-1.0/include/. "$SYSROOT/usr/lib/x86_64-linux-gnu/dbus-1.0/include/"
fi
if [[ -d /usr/lib/x86_64-linux-gnu/glib-2.0/include ]]; then
  mkdir -p "$SYSROOT/usr/lib/x86_64-linux-gnu/glib-2.0/include"
  cp -an /usr/lib/x86_64-linux-gnu/glib-2.0/include/. "$SYSROOT/usr/lib/x86_64-linux-gnu/glib-2.0/include/"
fi

echo "Libraries extracted to $SYSROOT (no system-wide installation)."
