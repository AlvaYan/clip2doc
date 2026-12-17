# Clip2Doc engineering workflow

Read README.md for the project map. Keep source and reusable tools outside build/.
For implementation tasks, use a builder and a separate read-only reviewer when available.

1. Builder implements the request. Preserve unrelated work. Run ./Scripts/test.sh and
   ./Scripts/build.sh on macOS. For release changes run ./Scripts/package.sh and
   check the extracted archive. Never run install or publish as part of ordinary QA.
2. Give a fresh reviewer the original requirements, repository path and scope of
   existing changes. Include untracked files. Do not supply proposed conclusions.
   Use this independent prompt:

   > Act as QA. Read the actual working tree and compare it with the requirements.
   > Check regressions, missing files, error paths, preference persistence, privacy,
   > offline behavior and test gaps relevant to this change. Use synthetic content.
   > No edits, external submissions or access to the personal clipboard. Report
   > reproducible findings with severity, file and line, expected and actual behavior.
   > State untested areas separately. If no defects are found, say so.

3. Builder verifies findings, fixes confirmed defects, reruns affected checks and
   requests focused re-review for significant fixes. Summarize evidence and open
   risks to the user. If independent review is unavailable, disclose that.
