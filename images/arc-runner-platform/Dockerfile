# syntax=docker/dockerfile:1
#
# Runner image for the divehub/platform Linux CI jobs (ci.yml, engine-parity.yml,
# guest-auth.yml), used by the `mega-platform` scale set.
#
# It bakes in what those jobs would otherwise download on every run: the pinned
# Rust toolchain with its wasm32-wasip1 target, and the system libraries that
# Playwright's Chromium and WebKit need. Go and Node come from actions/setup-go and
# actions/setup-node, and the browsers from `npx playwright install`, because
# their versions follow the platform repository. Docker comes from the dind
# sidecar that the scale set runs next to this container.
#
# The base tag floats on purpose; a weekly rebuild (arc-runner-image.yml) follows it.
FROM ghcr.io/actions/actions-runner:latest

# A failed download in a `curl | ...` pipe must fail the build.
SHELL ["/bin/bash", "-o", "pipefail", "-c"]

# Keep RUST_VERSION in step with platform core/rust/rust-toolchain.toml and
# PLAYWRIGHT_VERSION with the playwright entry in platform package-lock.json.
# Renovate does not track these.
ARG RUST_VERSION=1.99.1
ARG PLAYWRIGHT_VERSION=1.65.2
ARG NODE_MAJOR=24

# C toolchain (cgo for `go test -race`), Python for the schema generator, the
# openssl CLI for the guest tests, and a temporary Node for Playwright's
# dependency installer.
USER root
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      build-essential pkg-config python3 openssl ca-certificates curl xz-utils \
 && node_dir="$(mktemp -d)" \
 && node_version="$(curl -fsSL "https://nodejs.org/dist/latest-v${NODE_MAJOR}.x/SHASUMS256.txt" \
      | sed -n 's/.*node-\(v[0-9.]*\)-linux-x64\.tar\.xz$/\1/p')" \
 && curl -fsSL "https://nodejs.org/dist/${node_version}/node-${node_version}-linux-x64.tar.xz" \
      | tar -xJ -C "$node_dir" --strip-components=1 \
 && PATH="$node_dir/bin:$PATH" npx --yes "playwright@${PLAYWRIGHT_VERSION}" install-deps chromium webkit \
 && rm -rf "$node_dir" /root/.npm \
 && rm -rf /var/lib/apt/lists/*

USER runner
WORKDIR /home/runner

# rustup and the pinned toolchain in ~/.cargo, as on GitHub-hosted runners, so
# `rustup toolchain install 1.99.1` in the workflows is a no-op.
ENV PATH="/home/runner/.cargo/bin:${PATH}"
RUN curl --proto '=https' --tlsv1.2 -sSfL https://sh.rustup.rs \
      | sh -s -- -y --profile minimal --default-toolchain "$RUST_VERSION" \
           --component clippy,rustfmt --target wasm32-wasip1 --no-modify-path \
 && rustc --version

LABEL org.opencontainers.image.description="GitHub Actions runner with Rust, wasm32-wasip1 and Playwright system libraries for divehub/platform CI"
