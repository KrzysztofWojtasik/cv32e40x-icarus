#!/usr/bin/env bash
set -euo pipefail
sudo apt-get update
sudo apt-get install -y git curl unzip python3 iverilog gtkwave ca-certificates
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
curl -fL https://github.com/zachjs/sv2v/releases/download/v0.0.13/sv2v-Linux.zip -o "$TMP/sv2v.zip"
(cd "$TMP" && unzip -q sv2v.zip)
BIN="$(find "$TMP" -type f -name sv2v | head -n 1)"
test -n "$BIN"
sudo install -m 755 "$BIN" /usr/local/bin/sv2v
sv2v --version
iverilog -V | head -n 1
