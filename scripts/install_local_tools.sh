#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TOOLS="$ROOT/.tools"
DEBS="$TOOLS/debs"

if [[ "$(uname -m)" != "x86_64" ]]; then
  echo "This local installer was prepared for Linux x86_64." >&2
  exit 1
fi
if ! grep -q '^ID=debian$' /etc/os-release || ! grep -q '^VERSION_ID="13"$' /etc/os-release; then
  echo "This installer uses Debian 13 packages; a different platform was detected." >&2
  exit 1
fi

mkdir -p "$DEBS" "$TOOLS/debian" "$TOOLS/llvm20" "$TOOLS/bin"
(cd "$DEBS" && apt-get download cmake cmake-data ninja-build librhash1 libjsoncpp26)

python3 - "$DEBS" <<'PY'
import gzip
import pathlib
import sys
import urllib.request

destination = pathlib.Path(sys.argv[1])
base = "https://apt.llvm.org/trixie/"
index_url = base + "dists/llvm-toolchain-trixie-20/main/binary-amd64/Packages.gz"
index = gzip.decompress(urllib.request.urlopen(index_url).read()).decode()
needed = {
    "clang-20",
    "libclang-common-20-dev",
    "libclang-cpp20",
    "libclang1-20",
    "libllvm20",
    "llvm-20-linker-tools",
    "lld-20",
}
found = {}
for block in index.split("\n\n"):
    fields = {}
    for line in block.splitlines():
        if ": " in line and not line.startswith(" "):
            key, value = line.split(": ", 1)
            fields[key] = value
    if fields.get("Package") in needed:
        found[fields["Package"]] = fields["Filename"]

missing = needed - found.keys()
if missing:
  raise SystemExit("Missing LLVM packages: " + ", ".join(sorted(missing)))
for name, relative_path in sorted(found.items()):
    target = destination / (name + ".deb")
    if not target.exists():
        print("Baixando", name)
        urllib.request.urlretrieve(base + relative_path, target)
PY

for package in "$DEBS"/*.deb; do
  name="$(basename "$package")"
  case "$name" in
    clang-*|libclang-*|libllvm*|llvm-*|lld-*) dpkg-deb -x "$package" "$TOOLS/llvm20" ;;
    *) dpkg-deb -x "$package" "$TOOLS/debian" ;;
  esac
done

for name in cmake clang clang++ clang-20 clang++-20 lld-20 ld.lld-20; do
  cp "$ROOT/scripts/local_toolchain/$name" "$TOOLS/bin/$name"
  chmod +x "$TOOLS/bin/$name"
done
ln -sfn ../debian/usr/bin/ninja "$TOOLS/bin/ninja"

echo "Local installation complete. Checking versions:"
PATH="$TOOLS/bin:$PATH" "$TOOLS/bin/cmake" --version | head -1
PATH="$TOOLS/bin:$PATH" "$TOOLS/bin/ninja" --version
PATH="$TOOLS/bin:$PATH" "$TOOLS/bin/clang++" --version | head -1
