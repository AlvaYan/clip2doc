#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/test-output build/cache
sources=(Sources/*.swift)
swiftc -module-cache-path build/cache -swift-version 5 ${sources:#Sources/main.swift} Tests/main.swift -o build/test-output/tests
build/test-output/tests
