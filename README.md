# Clip2Doc

**Turn a copied answer into an editable Mac document.** Copy a response, press **⌃⌥⌘V**, and click the notification to open your notes. Clip2Doc lives in the menu bar and saves files in a folder you choose.

[Download the source beta](https://github.com/AlvaYan/clip2doc/releases/download/v1.2.0-beta.1/Clip2Doc-1.2-beta.zip) · [Try the sample RTF](https://github.com/AlvaYan/clip2doc/releases/download/v1.2.0-beta.1/example.rtf) · [Report an issue](https://github.com/AlvaYan/clip2doc/issues)

![Copy a Markdown answer, press Control Option Command V, then open the saved document with a table, Python and a clickable link](demo/walkthrough.gif)

*Illustrated walkthrough using [sample Markdown](demo/example.md) and the [actual RTF output](demo/preview.png). The sample numbers are illustrative.*

## Install on your Mac

**1.2 beta** · Tested on Apple silicon with macOS 26. This release builds locally with Apple's free Xcode Command Line Tools. No paid account or API key required.

1. [Download the ZIP](https://github.com/AlvaYan/clip2doc/releases/download/v1.2.0-beta.1/Clip2Doc-1.2-beta.zip) and double-click it in Downloads.
2. Open Terminal. If you haven't installed the developer tools, run `xcode-select --install` and wait for setup to finish.
3. Run the following command to compile and start Clip2Doc.

```sh
cd ~/Downloads/Clip2Doc-1.2-beta && ./install.sh
```

The [installer](Scripts/install.sh) puts Clip2Doc in your user Applications folder, adds a login agent and preserves existing preferences. Allow notifications to see filenames and open saved files directly. No Dock icon appears.

## Your first clipping

1. Copy a section of a web page or use **Copy response** in ChatGPT.
2. Press **Control + Option + Command + V**. Look in **Documents → Clippings** for the new file.
3. Click the clipboard icon in the menu bar. **Change…** selects a folder. **Record** sets another shortcut. Press Escape to cancel. Both settings take effect immediately.

If the icon is missing, check System Settings → Menu Bar and any hidden section in your menu bar manager. After quitting, reopen Clip2Doc from your user Applications folder.

## What gets saved?

| Clipboard content | Result |
| --- | --- |
| Rich text or selected web content | Editable RTF with supported headings, emphasis, lists, tables and links |
| Common Markdown | Headings, simple pipe tables, bold, inline code, fenced code and HTTP links |
| Text with embedded images | The default switches to an RTFD package. Open it in TextEdit. |
| Plain text | Readable text with detected web addresses |

Only content the source app puts on the clipboard is available. Remote images may become links. Complex Markdown, math, merged tables and web styling can change. Check indentation before running copied code. Repeated titles get a numeric suffix.

## Privacy and filenames

Clip2Doc reads the clipboard when you trigger a save. The default naming mode uses up to 2,500 characters with Apple's on-device model when available, falling back to a heading or opening line. No external AI service is configured. macOS handles rich content imports. Filenames appear in notifications. Older local logs may also contain filenames. Pick a folder outside cloud sync if you want local-only storage.

## Optional Terminal controls

```sh
~/.local/bin/clip2doc config
~/.local/bin/clip2doc config set naming smart
~/.local/bin/clip2doc config set format rtf
```

Naming supports `ai`, `smart` and `timestamp`. Formats include `rtf`, `rtfd` and `docx`. Apple's DOCX exporter lost tables and hyperlinks in our tests. Use RTF for rich notes.

Settings live in `~/.config/clip2doc/config.json`. For shortcut problems try **Record** with a different combination or check `~/Library/Logs/Clip2Doc.log`. Redact file paths before sharing logs.

## Update or remove

For the published 1.2 ZIP, run `./uninstall.sh`. For this checkout, use `./Scripts/uninstall.sh`. Your documents and preferences stay in place.

## Development

Run `./Scripts/test.sh` in a logged-in macOS session. Tests use a private pasteboard. Run `./Scripts/package.sh` to build and check the source ZIP. See [release checks](RELEASE.md).

## Updates, privacy & feedback (local development build)

Click the menu bar clipboard → **Settings**. Local usage counts, error counts and daily GitHub release checks default on. Explicit choices persist.

- **Count usage** records successful saves, format totals, cumulative save duration, AI naming fallbacks and menu preference changes on this Mac. **Count errors** separately tracks clipboard, save and shortcut registration failures. Disabling a category deletes its counts. No analytics server, unique installation ID or crash upload is used.
- **Check now** contacts GitHub for public release metadata. Daily checks are optional. GitHub receives ordinary request information including your IP address. Only stable releases with three-part numeric versions trigger notices. Download and install manually via **Releases**.
- **Give feedback** opens a public GitHub issue form. No report is sent automatically. Leave out sensitive data.

### Working from this checkout

The published 1.2 ZIP uses top-level scripts. From the root of this checkout or a 1.2.2 source archive, use `./Scripts/install.sh` and `./Scripts/uninstall.sh`.

- `Sources/main.swift` selects the command. `Sources/Clip2Doc.swift` runs the agent and export flow. Formatting, menu bar and local metrics live alongside it.
- `Tests/main.swift` replaces the app entry point during tests.
- `Scripts/build.sh` compiles the executable. `Scripts/package.sh` tests, builds and packages the source.
- `demo/` contains public examples. Contributors with Sharp installed can regenerate the GIF from the repository root using `node Scripts/demo.cjs`.
- `build/` holds compiler modules in `cache/`, the executable in `bin/`, test outputs in `test-output/` and archives in `releases/`.
