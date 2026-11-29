#!/usr/bin/env bash
set -euo pipefail

project_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
godot_bin="${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}"
dist_dir="$project_dir/dist"
archive_path="$dist_dir/The-next-BIG-thing-macos-universal.zip"
staging_dir="$(mktemp -d "${TMPDIR:-/tmp}/the-next-big-thing-macos.XXXXXX")"
package_dir="$staging_dir/Out of the Fog macOS"
app_path="$package_dir/Out of the Fog.app"

cleanup() {
	rm -rf "$staging_dir"
}
trap cleanup EXIT

if [[ ! -x "$godot_bin" ]]; then
	echo "Godot executable not found: $godot_bin" >&2
	exit 1
fi

mkdir -p "$dist_dir"
mkdir -p "$package_dir"

"$godot_bin" --headless --path "$project_dir" --export-release \
	"macOS" "$app_path"

if [[ ! -d "$app_path" || ! -x "$app_path/Contents/MacOS/Out of the Fog" ]]; then
	echo "macOS export is incomplete; expected a runnable .app bundle." >&2
	exit 1
fi

cp "$project_dir/tools/macos_release_readme.txt" "$staging_dir/README.txt"
mv "$staging_dir/README.txt" "$package_dir/README.txt"
(
	cd "$package_dir"
	shasum -a 256 "Out of the Fog.app/Contents/MacOS/Out of the Fog" > SHA256SUMS.txt
)

rm -f "$archive_path"
ditto -c -k --sequesterRsrc --keepParent \
	"$package_dir" \
	"$archive_path"

echo "Created: $archive_path"
shasum -a 256 "$archive_path"
