#!/bin/zsh
# Removes Clip2Doc (keeps your saved documents and ~/.config/clip2doc/config.json).
LABEL="local.clip2doc.agent"
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null
rm -f "$HOME/Library/LaunchAgents/$LABEL.plist" "$HOME/.local/bin/clip2doc"
rm -rf "$HOME/Applications/Clip2Doc.app"
echo "Clip2Doc removed. Settings kept at ~/.config/clip2doc/config.json"
