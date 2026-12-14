# Release checks for 1.1 beta

The source ZIP is for technical testers. It contains no prebuilt executable.
Run `./package.sh` from a reviewed checkout. It runs conversion tests, builds the CLI,
checks script syntax and archives an explicit list of files. Share the SHA-256 checksum
with testers. Keep personal logs, clippings, signing credentials and config out of Git.

Before a public launch

- Decide on redistribution terms and add the chosen license. Review Git author identity and repository visibility.
- Install from a downloaded ZIP in a fresh Mac account. Check login, notification clicks,
  shortcut conflicts, uninstall and upgrade with custom settings.
- Copy the same real answer via ChatGPT's Copy button and selection in Safari and Chrome.
  Inspect headings, indents, links, lists, tables and photos in Pages and TextEdit.
  Test a long answer, offline mode, unavailable Apple Intelligence and a locked destination.
- Record a short demo with synthetic data. Show copy, shortcut, notification, then edit
  the table and follow a link. Keep the actual export available alongside the recording.
- For a consumer build, provide a first-launch setup flow for the login item and shortcut.
  The current app requires its agent argument. Sign the app with Developer ID, enable
  hardened runtime, notarize and staple the distribution, and verify a fresh downloaded copy.
  The local ad-hoc signature from install.sh is only for local builds.
- Tag the reviewed commit and attach the tested archive, checksum, requirements,
  known limitations and uninstall instructions to a GitHub Release.
