#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/.."
for script in Scripts/*.sh; do zsh -n "$script"; done
./Scripts/test.sh
./Scripts/build.sh
build/bin/clip2doc help
mkdir -p build/releases
stage=$(mktemp -d "$PWD/build/package.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
name=Clip2Doc-1.2.2-beta
target="$stage/$name"
mkdir -p "$target"/{Sources,Tests,Scripts,demo}
cp README.md RELEASE.md "$target/"
cp Sources/{main,Clip2Doc,Formatting,Insights,MenuBar}.swift "$target/Sources/"
cp Tests/main.swift "$target/Tests/"
cp Scripts/demo.cjs Scripts/{install,uninstall,build,test,package}.sh "$target/Scripts/"
cp demo/example.md demo/walkthrough.gif build/test-output/example.rtf build/test-output/preview.png "$target/demo/"
(cd "$stage" && zip -qrX "$name.zip" "$name")
mv "$stage/$name.zip" build/releases/
cd build/releases
unzip -tq "$name.zip"
shasum -a 256 "$name.zip" | tee "$name.zip.sha256"
