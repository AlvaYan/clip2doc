#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")"
for script in install.sh uninstall.sh test.sh package.sh; do zsh -n "$script"; done
./test.sh
cp Clip2Doc.swift build/main.swift
swiftc -module-cache-path build/cache -O -swift-version 5 build/main.swift Formatting.swift MenuBar.swift -o build/clip2doc
build/clip2doc help
stage=$(mktemp -d build/package.XXXXXXXX)
name=Clip2Doc-1.2-beta
mkdir -p "$stage/$name/demo"
cp Clip2Doc.swift Formatting.swift MenuBar.swift Tests.swift README.md RELEASE.md install.sh uninstall.sh test.sh package.sh "$stage/$name/"
cp demo/example.md demo/walkthrough.gif build/example.rtf build/preview.png "$stage/$name/demo/"
(cd "$stage" && zip -qrX "$name.zip" "$name")
mv "$stage/$name.zip" build/
cd build
unzip -tq "$name.zip"
shasum -a 256 "$name.zip" | tee "$name.zip.sha256"
