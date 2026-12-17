#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/bin build/cache
swiftc -module-cache-path build/cache -O -swift-version 5 Sources/*.swift -o build/bin/clip2doc
