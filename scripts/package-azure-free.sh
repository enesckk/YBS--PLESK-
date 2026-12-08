#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "Usage: $0 /absolute/path/to/yonetim-bilgi-azure.zip" >&2
  exit 2
fi

output_zip="$1"
if [[ "$output_zip" != /* ]]; then
  echo "Output path must be absolute" >&2
  exit 2
fi

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
dotnet_bin="${DOTNET_BIN:-dotnet}"
build_dir="$(mktemp -d)"
trap 'rm -rf "$build_dir"' EXIT

(
  cd "$repo_root/frontend"
  npm ci
  npm run build
)

"$dotnet_bin" publish "$repo_root/backend/src/PersonelYonetim.Api/PersonelYonetim.Api.csproj" \
  --configuration Release --runtime win-x64 --self-contained true \
  -p:RuntimeFrameworkVersion=10.0.15 \
  --output "$build_dir/publish"

mkdir -p "$build_dir/publish/wwwroot" "$(dirname "$output_zip")"
cp -R "$repo_root/frontend/dist/." "$build_dir/publish/wwwroot/"

(
  cd "$build_dir/publish"
  zip -q -r "$build_dir/package.zip" .
)
mv -f "$build_dir/package.zip" "$output_zip"

echo "Windows IIS package: $output_zip"
