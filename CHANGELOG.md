# Changelog

## 0.1.14 — 2026-12-26

- Commands that are not installed are no longer suggested. You see the ones your shell can run,
  including functions, aliases and builtins, and your own specs always show. To see every
  command zest knows, turn off **Hide commands that are not installed** in Settings. Thanks to
  @ptran32 for the idea! (#32)
- Programs in folders only your shell knows, such as those added by nvm, pnpm or a virtual
  environment, are suggested too. Newly installed ones appear right away.
- Tab and Shift-Tab can go through the suggestions, and Enter inserts the one you picked. Choose
  this in Settings under **Behavior**; by default Tab still inserts. Thanks to @ptran32 for the
  idea! (#29)
- Ctrl-R can search your history in the popup. Type to narrow the list; Enter puts the command on
  the line without running it. It is off by default, so fzf and other tools keep the key: turn it
  on in Settings and open a new terminal. Thanks to @ptran32 for the idea! (#30)
- Commands typed with a leading space stay out of zest's history when zsh's `HIST_IGNORE_SPACE`
  is on.

## 0.1.13 — 2026-12-26

- ↑ and ↓ go through your history without the popup getting in the way. A line from the history
  opens the popup only after you edit it, also when it came from Ctrl-P or Ctrl-R. Thanks to
  @ptran32 and @fatalwithin for the report! (#34)
- Enter runs the command after a folder's `/`. `cd drills/` changes to that folder instead of
  adding the first folder in it; pick one with the arrows or press Tab to go deeper. Thanks to
  @ptran32 for the report! (#33)
- zest works in the Tern terminal. Thanks to @pazhanir! (#35)

## 0.1.12 — 2026-12-18

- Completing a folder inside quotes keeps the closing quote. `cd "/Applications"` becomes
  `cd "/Applications/"` with the cursor before the quote, so you can go on to a subfolder.
  Folders with `{cursor}` in their name are inserted as they are. Thanks to @michael-j-morgan! (#28)
- Completing a file inside quotes closes the quote. `cat "./READ"` becomes `cat "./README.md"`
  with the cursor after it; before, the closing quote was lost.
- `zest gen` can read the help of openssl, git and brew. It now understands commands listed in
  columns, grouped under plain sentences or shown as examples, and finds more of pip's commands.
  Thanks to @fatalwithin for the report! (#27)
- `zest gen` says why it skipped a command. The command was not found, its `--help` printed
  nothing, or there were no commands or options in it.

## 0.1.11 — 2026-12-13

- Suggestions for Grok Build and Kiro CLI. Grok Build (`grok`) is the CLI Cursor's agent became
  on 30 November, and Kiro CLI (`kiro-cli`) replaces the Amazon Q CLI. `cursor-agent` and `agent`
  still work and gain `update --channel` and the new worker options; `cursor agent` now uses the
  `cursor-agent` spec.
- AI coding agents are up to date with their latest versions. Claude Code (daemon,
  remote-control, self-hosted-runner, more `mcp` subcommands), Codex (remote-control,
  git-credential, `exec fork` and `exec review`; `apply` and `cloud` are gone, as in Codex),
  Gemini CLI, opencode (rewritten for opencode 2), goose (roam, gateway, schedule, doctor), Amp
  (thread import, multiplayer, remote MCP servers, permissions), llm (`logs` subcommands) and
  ollama (`launch`, `signin`, and `--think` and `--ask` for `run`).
- Popular tools are up to date too. gh 2.107 (675 new options and subcommands), docker 29 with
  the Docker Desktop plugins, kubectl (now with its global options, such as `--context` and
  `-n`), npm 12, uv 0.13, mise, jj, lazygit, next, tilt and watchexec.
- An option is no longer suggested twice when a subcommand redefines an inherited one. For
  example, `kubectl create clusterrolebinding --user`.

## 0.1.10 — 2026-12-12

- zest works in the Rex terminal. Before, the popup never opened there; now it opens under the
  cursor, which Rex reports the way Ghostty does. Thanks to @pazhanir! (#25)
- Multiline commands are sent to zest intact. Pasted commands with line breaks reached the app
  with the text `$'\x1e'` in place of each line break. Thanks to @michael-j-morgan! (#26)
- Suggestions for the `zest` command itself: its subcommands, options, themes and spec files.
  Thanks to @dtjm for asking! (#9)

## 0.1.9 — 2026-12-05

- Only the inline suggestion after the cursor is greyed out. Before, the first characters of the
  typed line were greyed and the end of the suggestion stayed white. Thanks to @dtjm! (#20)
- For contributors: `make specs` gives the same result on every machine (the spec check now runs
  in an empty folder of its own, so a full temp folder can't crowd options out), and the zsh test
  waits long enough after Esc. Thanks to @dtjm! (#21, #22)

## 0.1.8 — 2026-11-17

- Specs for AI coding agents: Codex, aider, opencode, Amp, goose and llm.
- New specs: biome, vitest, uvx, git-lfs (also as `git lfs`), mise, jj, lazygit, yq, starship,
  watchexec, lefthook, colima, OrbStack (orb, orbctl), skaffold, tilt, redis-cli and sentry-cli.
- Brought up to date with the current versions: gh, docker, kubectl, firebase, bundle, npm and
  swift (73 new subcommands), turbo (10 commands, 22 options for run). next, playwright and prisma
  (Prisma ORM 7) are rewritten from their CLI references.
- `zest gen` reads help that writes commands as `auth:` (gh) or `compose*` (docker), skips help
  topics, reads npm's list of commands, and quotes y, n, on and off in the YAML it writes.

## 0.1.7 — 2026-11-17

- The popup works with the mouse: scroll the list, and click a suggestion to insert it, as Tab
  does. The keyboard stays with the terminal.
- The row under the pointer is highlighted.

## 0.1.6 — 2026-11-17

- Themes: pick one of 74 VS Code themes in Settings → Appearance, with search and a live preview.
  One Dark Pro, Dracula, Catppuccin, Tokyo Night, GitHub, Nord, Gruvbox, Solarized, Rosé Pine,
  Ayu and more.
- In VS Code and Cursor the popup uses the editor's own theme. You can turn this off.
- A light and a dark theme can follow the macOS appearance.
- Choose the font: any installed monospaced font.
- Import any VS Code theme from Settings or with `zest theme import`; `zest theme list` shows
  them all. See docs/themes.md.
- The Settings preview changes as you change the theme, font, size, rows or descriptions.
- New shells start faster: zest reads the existing key bindings without starting a subshell per
  key. `scripts/bench.zsh` measures what zest costs, and the README has the numbers.

## 0.1.5 — 2026-11-16

- Ghostty is supported: the shell asks Ghostty where the cursor is, so the popup opens right under
  it.
- The popup follows its terminal window when you move or resize it.
- The popup closes when its terminal window closes or its shell exits.

## 0.1.4 — 2026-11-16

- iTerm2 is supported: the popup opens under the cursor and lines up with the word being completed.
- zest logs where it found the text cursor, which helps with bug reports about other terminals. To
  watch: `/usr/bin/log stream --level debug --predicate 'subsystem == "io.github.rostik32.zest"'`.
- Ghostty is not supported yet: it doesn't report where the text cursor is.

## 0.1.3 — 2026-11-16

- The update window shows a short summary of what's new; the full notes open with Release Notes.

## 0.1.2 — 2026-11-16

- New spec: `tofu` (OpenTofu), with workspace and resource address suggestions. Thanks to
  @chen-xiao-yuan for the first community contribution! (#4)
- The `composer`, `drush` and `magento` specs work on every supported macOS version (their
  generators use awk instead of sed to separate names and descriptions).

## 0.1.1 — 2026-11-15

- Specs that only load another spec now work (`speedtest` → `speedtest-cli`).
- Options without a dash are suggested (`dd bs=`, `dig +short`, `launchctl limit cpu`).
- Subcommands that start with a dash work (`dscacheutil -q`).
- `command`, `exec` and `builtin` use their own specs.
- Restored `rails` (with app commands), `kamal`, `task` and `z`; new specs for `composer`, `drush`,
  `magento`, `mask` and `php`. They were empty because Fig built them at runtime.
- Generators can return descriptions: `descriptionSeparator`.
- Non-ASCII history (e.g. Cyrillic) is decoded correctly; history entries whose command does not
  exist are skipped; a word typed in a Cyrillic keyboard layout suggests the command (`св` → `cd`).
- Commands you run often come first at the start of the line.
- `zest validate --deep` simulates typing for every spec; CI runs it on all 1,504 specs.

## 0.1.0 — 2026-11-15

First release.

- Autocomplete popup for zsh in Terminal.app, VS Code and Cursor, placed under the text cursor.
- 1,504 command specs imported from withfig/autocomplete, plus files, folders and history.
- Specs in YAML; `zest gen` drafts a spec from `--help`, `zest validate` checks specs.
- Fuzzy matching, ranking by how often you pick items, ghost text from history.
- One Dark Pro Darker colors, Material Icon Theme and Codicons icons.
- Menu bar app with settings, launch at login and automatic updates from GitHub Releases.
