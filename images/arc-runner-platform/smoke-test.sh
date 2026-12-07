#!/usr/bin/env bash
# Run inside the built image. Checks what the divehub/platform Linux jobs assume
# is already there; Go, Node, the browsers and Docker come from elsewhere.
set -euo pipefail

echo "== user: $(id -un) (uid $(id -u)), HOME=$HOME"

echo "== tools"
for tool in git bash curl jq cc python3 openssl sha256sum cargo rustc rustup; do
  printf '%-12s' "$tool"
  command -v "$tool"
done

echo "== versions"
git --version
python3 --version
cargo --version
rustc --version

echo "== rust toolchain 1.99.1 with clippy, rustfmt and wasm32-wasip1"
rustup run 1.99.1 cargo clippy --version
rustup run 1.99.1 cargo fmt --version
grep -qx wasm32-wasip1 <<<"$(rustup target list --installed --toolchain 1.99.1)"

echo "== host and wasm32-wasip1 builds (proves the linker and target work; offline)"
scratch="$(mktemp -d)"
cd "$scratch"
cargo +1.99.1 init --bin --name smoke --quiet
cargo +1.99.1 test --offline --quiet
cargo +1.99.1 build --offline --quiet --release --target wasm32-wasip1
test -f target/wasm32-wasip1/release/smoke.wasm

echo "== Playwright system libraries (a few that WebKit and Chromium need)"
# Captured first: `ldconfig -p | grep -q` fails under pipefail once grep exits early.
libs="$(ldconfig -p)"
for lib in libnss3.so libgtk-3.so.0 libwoff2dec.so.1.0.2 libgstreamer-1.0.so.0; do
  grep -qP "^\t\Q$lib\E " <<<"$libs" || { echo "missing $lib" >&2; exit 1; }
  echo "$lib"
done

echo "smoke test passed"
