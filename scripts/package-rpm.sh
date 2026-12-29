#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="$(sed -n 's/^version = "\(.*\)"$/\1/p' "$ROOT/Cargo.toml" | head -1)"
if [[ -z "$VERSION" ]]; then
  echo "error: could not determine version from Cargo.toml" >&2
  exit 1
fi

RPM_RELEASE="${RPM_RELEASE:-1}"
SKIP_BUILD=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --skip-build)
      SKIP_BUILD=1
      shift
      ;;
    --release)
      RPM_RELEASE="$2"
      shift 2
      ;;
    *)
      echo "usage: $0 [--skip-build] [--release N]" >&2
      exit 1
      ;;
  esac
done

for cmd in rpmbuild desktop-file-validate tar sha256sum; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "error: required command '$cmd' not found" >&2
    exit 1
  fi
done

TARGET_DIR="${CARGO_TARGET_DIR:-$ROOT/target}"
BIN_PATH="$TARGET_DIR/release/Mystify"

if [[ "$SKIP_BUILD" -eq 0 ]]; then
  cargo build --locked --release -p mystify --manifest-path "$ROOT/Cargo.toml"
fi

if [[ ! -x "$BIN_PATH" ]]; then
  echo "error: built binary not found at $BIN_PATH" >&2
  exit 1
fi

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

RPMBUILD_DIR="$WORK_DIR/rpmbuild"
STAGE_DIR="$WORK_DIR/mystify-$VERSION"
mkdir -p "$RPMBUILD_DIR"/{BUILD,BUILDROOT,RPMS,SOURCES,SPECS,SRPMS} "$STAGE_DIR"

cp "$BIN_PATH" "$STAGE_DIR/Mystify"
cp "$ROOT/packaging/linux/mystify.desktop" "$STAGE_DIR/mystify.desktop"
cp "$ROOT/assets/logo-256.png" "$STAGE_DIR/logo-256.png"
cp "$ROOT/assets/icon-64.png" "$STAGE_DIR/icon-64.png"
cp "$ROOT/LICENSE" "$STAGE_DIR/LICENSE"
cp "$ROOT/README.md" "$STAGE_DIR/README.md"
cp "$ROOT/RELEASE_NOTES.md" "$STAGE_DIR/RELEASE_NOTES.md"

tar -czf "$RPMBUILD_DIR/SOURCES/mystify-$VERSION.tar.gz" -C "$WORK_DIR" "mystify-$VERSION"

rpmbuild -bb \
  --define "_topdir $RPMBUILD_DIR" \
  --define "mystify_version $VERSION" \
  --define "mystify_release $RPM_RELEASE" \
  "$ROOT/packaging/linux/mystify.spec"

OUT_DIR="$ROOT/dist/rpm"
rm -rf "$OUT_DIR"
mkdir -p "$OUT_DIR"

find "$RPMBUILD_DIR/RPMS" -type f -name '*.rpm' -exec cp -t "$OUT_DIR" {} +

if ! compgen -G "$OUT_DIR/*.rpm" >/dev/null; then
  echo "error: rpmbuild did not produce any RPM files" >&2
  exit 1
fi

(
  cd "$OUT_DIR"
  sha256sum *.rpm > SHA256SUMS.txt
)

for rpm_file in "$OUT_DIR"/*.rpm; do
  echo "=== $rpm_file ==="
  rpm -qip "$rpm_file"
  echo "--- Files ---"
  rpm -qlp "$rpm_file"
  echo "--- Requires ---"
  rpm -qpR "$rpm_file"
done

ls -la "$OUT_DIR"
