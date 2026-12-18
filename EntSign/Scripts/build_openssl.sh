#!/usr/bin/env bash
# Builds static OpenSSL 3.0.15 (libssl.a, libcrypto.a) for iOS arm64 into Vendor/openssl.
# Needs macOS with Xcode command line tools.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/Vendor/openssl"
SRC="$ROOT/.build-openssl/src"

rm -rf "$ROOT/.build-openssl" "$OUT"
mkdir -p "$ROOT/.build-openssl" "$OUT"
git clone --depth 1 --branch openssl-3.0.15 https://github.com/openssl/openssl.git "$SRC"

cd "$SRC"
./Configure ios64-xcrun no-shared no-tests no-apps no-dso \
  -mios-version-min=16.0 \
  --prefix="$OUT" --openssldir="$OUT/ssl" --libdir=lib
make -j"$(sysctl -n hw.ncpu)" build_libs
make install_dev

ls -la "$OUT/lib" "$OUT/include/openssl" | head -20
