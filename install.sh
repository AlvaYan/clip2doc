#!/bin/zsh
# Builds Clip2Doc, installs it to ~/Applications, registers the login agent and the `clip2doc` command.
set -euo pipefail
cd "$(dirname "$0")"

APP="$HOME/Applications/Clip2Doc.app"
LABEL="local.clip2doc.agent"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
BIN="$APP/Contents/MacOS/clip2doc"

echo "Building…"
mkdir -p build
cp Clip2Doc.swift build/main.swift
swiftc -O -swift-version 5 build/main.swift Formatting.swift MenuBar.swift -o build/clip2doc

echo "Installing $APP"
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
mkdir -p "$APP/Contents/MacOS" "$HOME/Library/LaunchAgents" "$HOME/.local/bin" "$HOME/Library/Logs"
cp build/clip2doc "$BIN"
cat > "$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>local.clip2doc</string>
  <key>CFBundleName</key><string>Clip2Doc</string>
  <key>CFBundleDisplayName</key><string>Clip2Doc</string>
  <key>CFBundleExecutable</key><string>clip2doc</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.2</string>
  <key>CFBundleVersion</key><string>2</string>
  <key>LSMinimumSystemVersion</key><string>26.0</string>
  <key>LSUIElement</key><true/>
</dict></plist>
EOF
codesign --force --sign - "$APP" >/dev/null 2>&1
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$APP" || true

# `clip2doc` command (wrapper so the binary runs with its app identity)
cat > "$HOME/.local/bin/clip2doc" <<EOF
#!/bin/sh
exec "$BIN" "\$@"
EOF
chmod +x "$HOME/.local/bin/clip2doc"

# Create default config on first install (existing settings are kept)
"$BIN" config >/dev/null

cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key><array><string>$BIN</string><string>agent</string></array>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><dict><key>SuccessfulExit</key><false/></dict>
  <key>ProcessType</key><string>Interactive</string>
  <key>LimitLoadToSessionType</key><string>Aqua</string>
  <key>StandardErrorPath</key><string>$HOME/Library/Logs/Clip2Doc.log</string>
</dict></plist>
EOF
launchctl bootstrap "gui/$(id -u)" "$PLIST"

echo "Installed. Current settings:"
"$BIN" config
