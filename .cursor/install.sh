#!/usr/bin/env bash
# Cloud Agent install script for the Demo repository.
#
# This repo is an iOS/UIKit application (SDKROOT=iphoneos). Building or running
# the app itself requires macOS + Xcode + the iOS SDK, which are not available on
# Linux Cloud Agents. What this script *can* provide is the open-source Swift
# language toolchain for Linux so that Swift editing/tooling works in the VM.
set -euo pipefail

SWIFT_VERSION="6.0.3"
SWIFT_ROOT="/opt/swift"
SWIFT_BIN="${SWIFT_ROOT}/usr/bin"
UBUNTU_TAG="ubuntu24.04"
TARBALL_URL="https://download.swift.org/swift-${SWIFT_VERSION}-release/ubuntu2404/swift-${SWIFT_VERSION}-RELEASE/swift-${SWIFT_VERSION}-RELEASE-${UBUNTU_TAG}.tar.gz"

echo "==> Installing Swift ${SWIFT_VERSION} runtime dependencies"
export DEBIAN_FRONTEND=noninteractive
sudo apt-get update -qq
sudo apt-get install -y -qq \
  binutils \
  libc6-dev \
  libcurl4-openssl-dev \
  libedit2 \
  libgcc-13-dev \
  libpython3-dev \
  libstdc++-13-dev \
  libxml2-dev \
  libz3-dev \
  pkg-config \
  tzdata \
  zlib1g-dev \
  libncurses-dev

if [ -x "${SWIFT_BIN}/swift" ] && "${SWIFT_BIN}/swift" --version 2>/dev/null | grep -q "${SWIFT_VERSION}"; then
  echo "==> Swift ${SWIFT_VERSION} already installed at ${SWIFT_ROOT}; skipping download"
else
  echo "==> Downloading Swift ${SWIFT_VERSION} toolchain"
  tmp_tarball="$(mktemp --suffix=.tar.gz)"
  curl -fSL --retry 4 --retry-delay 4 -o "${tmp_tarball}" "${TARBALL_URL}"
  echo "==> Extracting toolchain to ${SWIFT_ROOT}"
  sudo rm -rf "${SWIFT_ROOT}"
  sudo mkdir -p "${SWIFT_ROOT}"
  sudo tar xzf "${tmp_tarball}" -C "${SWIFT_ROOT}" --strip-components=1
  rm -f "${tmp_tarball}"
fi

echo "==> Linking Swift binaries onto PATH"
for bin in swift swiftc sourcekit-lsp swift-build swift-package swift-run swift-test; do
  if [ -e "${SWIFT_BIN}/${bin}" ]; then
    sudo ln -sf "${SWIFT_BIN}/${bin}" "/usr/local/bin/${bin}"
  fi
done

# Ensure interactive/login shells also find the toolchain.
sudo tee /etc/profile.d/swift.sh >/dev/null <<EOF
export PATH="${SWIFT_BIN}:\$PATH"
EOF

echo "==> Swift toolchain ready:"
"${SWIFT_BIN}/swift" --version

cat <<'NOTE'

NOTE: This repository is an iOS (UIKit) application. The Swift toolchain above
lets you edit and reason about Swift on Linux, but the app targets iphoneos and
imports UIKit, so it CANNOT be compiled or run on a Linux Cloud Agent. Building,
running, and testing the app require macOS with Xcode and the iOS SDK.
NOTE
