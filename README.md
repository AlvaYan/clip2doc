# Clip2Doc

**Save a ChatGPT answer as an editable Mac document.** Copy a response, press
**Control + Option + Command + V**, then click the notification to open your notes.
Find them later in `~/Documents/Clippings` under a title drawn from the answer.

[See the copied Markdown](demo/example.md) · [Download the editable result](demo/example.rtf?raw=true)

<img src="demo/preview.png" width="540" alt="Saved RTF with a model comparison table, shaded Python block and linked scikit-learn guide">

The preview comes from reopening the example RTF with AppKit. The numbers are illustrative.

## Try the source beta

Target environment: macOS 26 on Apple silicon with Xcode Command Line Tools.
Run `xcode-select --install` if the tools are missing. No third-party packages or API key required.

1. Download the source ZIP and unzip it. Open Terminal in the extracted folder.
2. Review the scripts, then run `./install.sh`. Allow notifications for Clip2Doc.
3. Open `demo/example.md` in a plain text editor, select all and copy.
4. Press **⌃⌥⌘V**. Compare your file with `demo/example.rtf` in Pages or TextEdit.
   Repeat to check that a duplicate title gets a number.

The installer builds locally and replaces any existing Clip2Doc installation at
`~/Applications/Clip2Doc.app`. A user LaunchAgent starts the invisible shortcut listener
at login. No Dock icon appears. If Terminal cannot find `clip2doc`, use
`~/.local/bin/clip2doc` in the commands below. If the shortcut fails, check the log for a conflict.

## Copying from ChatGPT

- **Copy response** works best when the app puts Markdown on the clipboard. The parser
  recognizes common ATX headings, simple pipe tables, triple-backtick code blocks,
  bold, inline code and HTTP(S) links. Nested syntax, math and lists may retain markup.
- **Select and copy** to get rich HTML when available. Semantic headings, tables and
  preformatted code take priority over flattened RTF. Styling based entirely on CSS can disappear.
- **Photos** require actual image data. The default RTF setting switches to an RTFD
  package for attachments, including supported inline PNG/JPEG data. Open it in TextEdit.
  Structured HTML with a remote photo gets a link where possible. Temporary URLs may expire.
  Images absent from the clipboard cannot be recovered. This is designed for text with images.
- **Format choice** matters. In our tests Apple's DOCX exporter lost links and tables.
  Use the default for rich notes. Check code before running it, especially after line wrapping.

## Privacy

The shortcut reads the current clipboard on demand. AI naming uses Apple's local model
on the first 2,500 characters, falling back to a heading or line if unavailable.
No external AI service is configured. Rich content is imported with macOS frameworks.
Filenames appear in notifications and local logs. Choose a local folder if you want to
avoid cloud sync, and use timestamp naming for sensitive content.

## Configure

```bash
clip2doc config                               # show settings
clip2doc config set folder ~/Documents/Notes
clip2doc config set format rtf                # rtf | rtfd (keeps images) | docx
clip2doc config set hotkey ctrl+opt+cmd+v     # modifiers: cmd ctrl opt shift; keys a-z 0-9 f1-f20 space …
clip2doc config set naming ai                 # ai | smart (heading/first line) | timestamp
clip2doc config set datePrefix true           # 2026-11-30 Title.rtf
clip2doc config set font "Helvetica Neue"
clip2doc config set fontSize 12
clip2doc save                                 # save the clipboard now (no hotkey)
```

Settings live in `~/.config/clip2doc/config.json`. They are read on every save, and the agent restarts
automatically when the hotkey changes. Log: `~/Library/Logs/Clip2Doc.log`.

## Notifications
If Clip2Doc's notifications are off (System Settings → Notifications → Clip2Doc), it falls back to
an AppleScript notification, which macOS shows under "Script Editor". With Clip2Doc's notifications on,
clicking the notification opens the saved document.

## Reinstall / remove

```bash
./install.sh     # build + install (keeps your settings)
./uninstall.sh   # remove app, agent and command (keeps settings and documents)
```

## Development

Run `./test.sh` in a logged-in macOS session. It uses a private pasteboard and writes
test results under `build/`. See [release checks](RELEASE.md) before distributing.
