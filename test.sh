#!/bin/zsh
set -eu
cd "$(dirname "$0")"
mkdir -p build
sed '/^let args = Array/,$d' Clip2Doc.swift > build/main.swift
cat Tests.swift >> build/main.swift
swiftc -module-cache-path build/cache build/main.swift Formatting.swift MenuBar.swift -o build/tests
build/tests
