#!/usr/bin/env bash
set -euo pipefail

project_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
godot_bin="${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}"
dist_dir="$project_dir/dist"
archive_path="$dist_dir/The-next-BIG-thing-windows-x86_64.zip"
staging_dir="$(mktemp -d "${TMPDIR:-/tmp}/the-next-big-thing-windows.XXXXXX")"

cleanup() {
	rm -rf "$staging_dir"
}
trap cleanup EXIT

if [[ ! -x "$godot_bin" ]]; then
	echo "Godot executable not found: $godot_bin" >&2
	exit 1
fi

mkdir -p "$dist_dir"

"$godot_bin" --headless --path "$project_dir" --export-release \
	"Windows Desktop" "$staging_dir/Out of the Fog.exe"

if [[ ! -f "$staging_dir/Out of the Fog.exe" || ! -f "$staging_dir/Out of the Fog.pck" ]]; then
	echo "Windows export is incomplete; expected .exe and .pck files." >&2
	exit 1
fi

if find "$staging_dir" -maxdepth 1 -type f -name '*.console.exe' | grep -q .; then
	echo "Refusing to package a debug console wrapper." >&2
	exit 1
fi

cp "$project_dir/tools/windows_release_readme.txt" "$staging_dir/README.txt"

(
	cd "$staging_dir"
	shasum -a 256 "Out of the Fog.exe" "Out of the Fog.pck" > SHA256SUMS.txt
	rm -f "$archive_path"
	zip -X -9 -q "$archive_path" \
		"Out of the Fog.exe" \
		"Out of the Fog.pck" \
		README.txt \
		SHA256SUMS.txt
)

echo "Created: $archive_path"
shasum -a 256 "$archive_path"
