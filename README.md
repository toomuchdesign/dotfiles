# .files

These are my dotfiles. Take anything you want, but at your own risk.

Initially forked from https://github.com/webpro/dotfiles. It targets only macOS systems.

## Package overview

- [Homebrew](https://brew.sh) (packages: [Brewfile](./install/Brewfile))
- [homebrew-cask](https://caskroom.github.io) (packages: [Caskfile](./install/Caskfile))
- [Node.js + npm LTS](https://nodejs.org/en/download/)
- [Plannotator](https://plannotator.ai) (not on Homebrew — installed via its official script by `make`; see [below](#plannotator))
- Claude Code agent skills & plugins ([superpowers](https://github.com/obra/superpowers), [mcollina/skills](https://github.com/mcollina/skills), [Matt Pocock's skills](https://github.com/mattpocock/skills), [pstack](https://github.com/michael-denyer/pstack-claude), [@playwright/cli](https://playwright.dev/docs/getting-started-cli), plus skills authored in this repo; see [below](#claude-code-skills--plugins))
- Global Claude Code instructions & hooks ([`install/claude/`](./install/claude/), symlinked into `~/.claude`; see [below](#global-instructions--hooks))
- Latest Git, ZSH, GNU coreutils, curl
- Modern CLI tooling — [Starship](https://starship.rs) prompt, `fzf`, `zoxide`, `fd`, `ripgrep`, `bat`, `delta` (see [Shell](#shell))

## Install

On a sparkling fresh installation of macOS:

```
sudo softwareupdate -i -a
xcode-select --install
```

The Xcode Command Line Tools includes `git` and `make` (not available on stock macOS).

Then, install this repo with `git` into the desired location:

```
git clone https://github.com/toomuchdesign/dotfiles.git ~/.dotfiles
```

Use the [Makefile](./Makefile) to install everything [listed above](#package-overview), and symlink [runcom](./runcom) and [config](./config) (using [stow](https://www.gnu.org/software/stow/)):

```
cd ~/.dotfiles
make
# or:
make install
```

`make install-extra` installs more applications.

`make link-check` previews the symlink step without changing anything: it lists what `stow` would link and any conflicting files already in `$HOME` or `~/.config`.

Most symlinked apps read their config without ever touching the file, but a few _write back_ to it — [cmux](https://github.com/manaflow-ai/cmux) rewrites [config/cmux/cmux.json](./config/cmux/cmux.json) (linked to `~/.config/cmux/cmux.json`) whenever you change a shortcut or layout option in its UI. As with iTerm2, that just shows up as a diff in this repo — commit it like any other change. cmux's session state lives separately under `~/Library/Application Support/cmux/` and is intentionally not tracked.

## Shell

The shell is [oh-my-zsh](https://ohmyz.sh) (for plugins) with the
[Starship](https://starship.rs) prompt and custom aliases and functions under
[`runcom/.oh-my-zsh/custom/`](./runcom/.oh-my-zsh/custom/), plus a set of modern
CLI tools wired up in [`runcom/.zshrc`](./runcom/.zshrc). Run `alias` to dump
every shortcut; the tables below cover the main ones.

### Interactive tools

Installed via the [Brewfile](./install/Brewfile) / oh-my-zsh plugins and activated on shell start:

| Tool                      | Invoke                        | What it does                                                                                                                                                                    |
| ------------------------- | ----------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `starship`                | the prompt itself             | Prompt showing dir, git branch/status, Node version, cmd duration, exit status, and a dim right-side clock set when you press Enter ([`starship.toml`](./config/starship.toml)) |
| `fzf`                     | `Ctrl-R` / `Ctrl-T` / `Alt-C` | Fuzzy search history / insert a file path / `cd` into a subdir (files and dirs listed by `fd`, dotfiles included)                                                               |
| `zoxide`                  | `z <frag>` / `zi <frag>`      | Jump to a recent dir / pick one interactively (fzf)                                                                                                                             |
| `fd`                      | `fd <name>`                   | Find files **by name** (fast, respects `.gitignore`)                                                                                                                            |
| `rg` (ripgrep)            | `rg <pattern>`                | Search file **contents** (fast, respects `.gitignore`)                                                                                                                          |
| `bat`                     | `bat <file>`                  | `cat` with syntax highlighting, line numbers and a git gutter                                                                                                                   |
| `delta`                   | any `git diff` / `git show`   | Side-by-side, syntax-highlighted diffs (`n`/`N` to move by file)                                                                                                                |
| `git-trim`                | `git trim` (or `git-cleanup`) | Delete merged/stale branches; understands squash & rebase merges and the repo's default branch (previews and prompts first)                                                     |
| `jq` / `yq`               | `… \| jq '.'`                 | Query JSON (`jq`)                                                                                                                                                               |
| `thefuck`                 | `fuck`                        | Correct and rerun the previous command                                                                                                                                          |
| `fnm`                     | automatic on `cd`             | Switch Node version per `.nvmrc` / `.node-version`                                                                                                                              |
| `pnpm` / `yarn`           | `pn` / `yarn`                 | Package managers; each repo's pinned version runs (pnpm: `packageManager`, Yarn 2+: `yarnPath` in `.yarnrc.yml`)                                                                |
| `zsh-autosuggestions`     | `→` / `End` to accept         | History-based inline suggestions as you type                                                                                                                                    |
| `zsh-syntax-highlighting` | automatic                     | Colours commands green/red for validity as you type                                                                                                                             |

### Functions

Defined in [`functions.zsh`](./runcom/.oh-my-zsh/custom/functions.zsh):

| Function             | Usage                | Description                                                            |
| -------------------- | -------------------- | ---------------------------------------------------------------------- |
| `mk <dir>`           | `mk src/new-feature` | `mkdir -p` the path and `cd` into it                                   |
| `ff <name-fragment>` | `ff auth.controller` | Find files by name below the cwd (uses `fd`, falls back to `find`)     |
| `srv [port]`         | `srv 3000`           | Serve the current dir over HTTP (default `:8000`) and open the browser |
| `killport <port>`    | `killport 3000`      | Kill whatever process is listening on a TCP port                       |

`git-cleanup` is a thin alias for [`git trim`](#interactive-tools) — see the interactive tools table above.

### Aliases

Defined in [`aliases.zsh`](./runcom/.oh-my-zsh/custom/aliases.zsh) and, for macOS-specific ones, [`alias.macos.zsh`](./runcom/.oh-my-zsh/custom/alias.macos.zsh):

| Group      | Highlights                                                                                                                                                                                                                                           |
| ---------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Navigation | `..` `...` (up 1–2 levels), `-` (previous dir)                                                                                                                                                                                                       |
| Git        | `gs` status · `gdd` diff cached · `gca`/`gcaa` amend · `gp`/`gpu` pull/push · `gpff` push --force-with-lease · `gst`/`gsta` stash · `gclean` discard everything (untracked too) into a restorable stash · `gls`/`gll` short log / with changed files |
| npm        | `npms` start · `npmd` run dev · `npmr` run · `nui` upgrade deps                                                                                                                                                                                      |
| pnpm       | `pn` · `pns` start · `pnd` dev · `pnr` run · `pni` install · `pnx` exec · `pui` update interactive                                                                                                                                                   |
| yarn       | `yui` upgrade-interactive                                                                                                                                                                                                                            |
| Docker     | `d` · `dps` ps · `dils` images · `dvls` volumes · `dcu`/`dcs`/`dcr` compose up/stop/restart                                                                                                                                                          |
| Network    | `ip` public IP · `ipl` local IP                                                                                                                                                                                                                      |
| macOS      | `showdotfiles`/`hidedotfiles` · `desktopshow`/`desktophide` · `emptytrash`                                                                                                                                                                           |

### Git aliases

Defined in [`config/git/config`](./config/git/config) — invoke as `git <alias>`:

| Alias         | Description                                       |
| ------------- | ------------------------------------------------- |
| `git lg`      | Graph log, one line per commit, relative dates    |
| `git stbr`    | Local branches sorted by last commit date         |
| `git pending` | Local branches not yet merged into `origin/HEAD`  |
| `git type`    | Show an object's type (`cat-file -t`)             |
| `git dump`    | Pretty-print an object's contents (`cat-file -p`) |

The same file sets a few non-default behaviours: `zdiff3` conflict markers, `histogram` diffs, `fetch.prune`, `rerere` (reuses recorded conflict resolutions and stages them), `rebase.autoSquash`/`autoStash`/`updateRefs`, branches sorted by last commit and tags by version, `column.ui`, and the diff shown in the commit message editor (`commit.verbose`).

## App configurations

Applications that can't be configured through a dotfile keep their exported settings in `install/<app-name>/`:

| App                                                 | Assets                                        | How it's applied                                                                        |
| --------------------------------------------------- | --------------------------------------------- | --------------------------------------------------------------------------------------- |
| [iTerm2](./install/iterm2/)                         | `com.googlecode.iterm2.plist`                 | iTerm2 reads and writes the folder itself, once pointed at it ([post-install](#iterm2)) |
| [Raycast](./install/raycast/)                       | `raycast-configuration.rayconfig`, `scripts/` | Manual import ([post-install](#raycast))                                                |
| [PDF quartz filters](./install/pdf-quartz-filters/) | `*.qfilter` (Preview/Print → `Quartz Filter`) | `make quartz-filters` copies them to `~/Library/Filters`                                |

To add another app: create `install/<app-name>/`, commit its exported configuration there, then either wire the import into the [Makefile](./Makefile) if it can be applied non-interactively, or document the manual steps under [Post-install](#post-install).

## Plannotator

[Plannotator](https://plannotator.ai) isn't on Homebrew, so the [`plannotator` Makefile target](./Makefile) installs it from its official script instead of a Brewfile/Caskfile. The `--non-interactive` run:

- drops the `plannotator` binary in `~/.local/bin` (already on `PATH` via [`runcom/.zshrc`](./runcom/.zshrc));
- checks out its Claude Code skills (`plannotator-review`, `plannotator-annotate`, `plannotator-last`) into `~/.claude/skills/` and wires the plan hook — **no separate skills step is needed**;
- integrates with coding agents it detects, which is why it runs after `packages` (so the `claude-code` cask already exists).

Both the binary and the skills are generated artifacts (like a `git` checkout), so nothing here is tracked in this repo. To change the extras / model-invocable choices skipped by `--non-interactive`, run `plannotator --reconfigure` by hand.

## Claude Code skills & plugins

`make` installs a few [Claude Code](https://claude.com/claude-code) agent add-ons under `~/.claude` (or `$CLAUDE_CONFIG_DIR`) via the [`claude-skills` Makefile target](./Makefile). The upstream ones (superpowers, mcollina/skills, Matt Pocock's, pstack, @playwright/cli) are generated artifacts installed from source, so they aren't tracked here — like plannotator's skills. Skills authored in this repo (last row) live under [`install/claude/`](./install/claude/) and are symlinked in, so they _are_ tracked:

| Add-on                                                             | Kind                                                                 | How it's installed                                                                                                          |
| ------------------------------------------------------------------ | -------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------- |
| [superpowers](https://github.com/obra/superpowers)                 | Claude Code **plugin** (hooks, `/brainstorm`, session-start context) | `claude plugin marketplace add` + `claude plugin install @superpowers-marketplace`                                          |
| [mcollina/skills](https://github.com/mcollina/skills)              | Plain skills (no plugin manifest)                                    | shallow `git clone`, copied into `~/.claude/skills/`                                                                        |
| [Matt Pocock's skills](https://github.com/mattpocock/skills)       | Claude Code **plugin** (marketplace, aliased `mattpocock:*`)         | `claude plugin marketplace add` + `claude plugin install mattpocock-skills@mattpocock`                                      |
| [pstack](https://github.com/michael-denyer/pstack-claude)          | Claude Code **plugin** (poteto's skill stack, Claude port)           | `claude plugin marketplace add` + `claude plugin install pstack@pstack-claude`                                              |
| [@playwright/cli](https://playwright.dev/docs/getting-started-cli) | npm CLI + its own skill                                              | `npm i -g --min-release-age=7 @playwright/cli@latest` (skips releases under 7 days old) + `playwright-cli install --skills` |
| [`install/claude/skills/`](./install/claude/skills/)               | Skills authored in this repo (e.g. `too-pr-description`)             | symlinked into `~/.claude/skills/` — repo edits apply live                                                                  |
| `install/claude/skills.untracked/`                                 | Private skills (e.g. client-project-specific), git-ignored           | symlinked into `~/.claude/skills/` — see [Local overrides](#local-overrides)                                                |

Runs after `packages` so the `claude` CLI and Node are available. The plugin steps may prompt once to trust each marketplace — answer them interactively. Re-running the target refreshes each add-on to its latest version.

pstack pins [michael-denyer's Claude port](https://github.com/michael-denyer/pstack-claude) of poteto's Cursor stack; the port scene is young, so on a refresh re-check that repo (and search GitHub for "pstack claude") and swap the pin in the [`pstack` Makefile target](./Makefile) if a better-maintained one has appeared.

The table above lists the families, not the individual skills — between them there are hundreds, most I'll never use. [`docs/cheatsheet.md`](./docs/cheatsheet.md) is the curated shortlist: which skill to reach for in a given situation, which overlaps to ignore, and which installed ones are just noise. It also covers the shell commands I keep forgetting (finding files by name vs. content, scoped to a folder).

An alternative to the imperative plugin targets would be to declare each marketplace + plugin in a global `~/.claude/settings.json` (`extraKnownMarketplaces` + `enabledPlugins`) and let Claude Code auto-install on startup — but this repo doesn't manage `~/.claude`, so the Makefile route is used instead.

### Global instructions & hooks

The [`claude-config` Makefile target](./Makefile) symlinks the repo's Claude Code config into `~/.claude` (or `$CLAUDE_CONFIG_DIR`) so edits here apply live and stay the single source of truth:

| Asset                                                    | Symlinked to          | What it does                                                                                                                                                                                                                                                                                                  |
| -------------------------------------------------------- | --------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [`install/claude/CLAUDE.md`](./install/claude/CLAUDE.md) | `~/.claude/CLAUDE.md` | Machine-wide instructions Claude loads for every project (push guardrails, always-unslop/deslop, minimal output, PR/issue comments and reviews posted only as drafts, 🤖 labels on AI-raised PR comments, reading other cmux panes, folder-scoped commit identity, project notes kept in untracked skills)    |
| [`install/claude/hooks/`](./install/claude/hooks/)       | `~/.claude/hooks/`    | Agent hooks: `block-destructive-default-branch.py` hard-blocks force-pushes and remote deletes of `master`/`main`; `block-published-comments.py` blocks any comment, reply or review that would publish on GitHub/GitLab/Bitbucket (`gh`, `glab`, `curl`, code-host MCP tools), so they only go out as drafts |

A hook only fires once it's wired in `~/.claude/settings.json`. `settings.json` is machine-local and **not tracked here**, so on a fresh install merge this into it by hand:

```json
{
  "timeFormat": "%d-%m-%Y %H:%M:%S",
  "permissions": {
    "deny": [
      "Read(~/.ssh/**)",
      "Edit(~/.ssh/**)",
      "Read(~/.aws/**)",
      "Edit(~/.aws/**)",
      "Read(~/.npmrc)",
      "Edit(~/.npmrc)",
      "Read(~/.config/gh/**)",
      "Edit(~/.config/gh/**)"
    ],
    "ask": [
      "Bash(gh pr review *)",
      "Bash(gh pr comment *)",
      "Bash(glab mr note *)",
      "Bash(glab mr approve *)"
    ]
  },
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Bash",
        "hooks": [
          {
            "type": "command",
            "command": "python3 \"$HOME/.claude/hooks/block-destructive-default-branch.py\""
          },
          {
            "type": "command",
            "command": "python3 \"$HOME/.claude/hooks/block-published-comments.py\""
          }
        ]
      },
      {
        "matcher": "mcp__.*",
        "hooks": [
          {
            "type": "command",
            "command": "python3 \"$HOME/.claude/hooks/block-published-comments.py\""
          }
        ]
      }
    ]
  }
}
```

- `timeFormat` puts the date on Claude Code's per-turn `done` line.
- `permissions.deny` stops agents reading or editing SSH keys, AWS credentials and the npm and `gh` tokens.
- `permissions.ask` makes Claude Code ask before `gh`/`glab` commands that publish PR/MR feedback at once (they have no draft mode), even in auto mode. Draft reviews go through `too-pr-draft-review`.
- The `PreToolUse` hook wires the push guard.

## Post-install

### GitHub & GitLab CLIs

The Brewfile installs `gh` and `glab`; the Claude skills use them to read PRs/MRs and post draft reviews. Log in once per host:

```sh
gh auth login
glab auth login   # add --hostname <host> for self-hosted GitLab
```

### iTerm2

Point iTerm2 at [`~/.dotfiles/install/iterm2`](./install/iterm2/) so it loads its preferences from this repo:

`Settings` > `General` > `Preferences` > check `Load preferences from a custom folder or URL` > select `~/.dotfiles/install/iterm2` > set `Save changes` to `Automatically`

Restart iTerm2. Everything else (zsh as custom shell, colors, keybindings, font) comes from the plist.

To change the colour scheme, pick one of iTerm2's built-in presets: `Settings` > `Profiles` > `Colors` > `Color Presets…`. The [Starship](#shell) prompt uses only plain Unicode glyphs, so no Nerd Font is required.

Because iTerm2 also _writes_ to the preferences folder, any UI change (colors, font, keybindings) is captured back into the tracked plist — so it only needs doing once, then commit the diff like any other change.

### DropBox

Login and sync DropBox.

### Raycast

Import configuration from [`~/.dotfiles/install/raycast/raycast-configuration.rayconfig`](./install/raycast/raycast-configuration.rayconfig).

Then register the script commands: `Settings` > `Extensions` > `Script Commands` > `Add Directories` > select `~/.dotfiles/install/raycast/scripts`.

### Handy

[Handy](https://handy.computer/) (offline speech-to-text) is installed via the [`handy` cask](./install/Caskfile), but its settings live in an app-managed store (`~/Library/Application Support/com.pais.handy/settings_store.json`) that also holds machine-specific data (recordings, history), so it's intentionally not tracked here. Configure it once per machine:

- **Dictation hotkey:** `Ctrl-Space`.
- **Transcription model:** download **Parakeet v3** from Handy's UI (it can't be scripted reliably — no stable CLI, and the download layout changes between releases). It lands in `~/Library/Application Support/com.pais.handy/models/parakeet-tdt-0.6b-v3-int8/`.

### Chrome

Install the following extensions:

- [uBlock Origin Lite](https://chromewebstore.google.com/detail/ublock-origin-lite/ddkjiahejlhfcafbddmgiahcphecmpfh?hl=en)
- [React Developer Tools](https://chrome.google.com/webstore/detail/react-developer-tools/fmkadmapgofadopljbjfkapdkoienihi?hl=en)
- [Floccus](https://chromewebstore.google.com/detail/floccus-bookmarks-sync/fnaicdffflnofjppbagibeoednhnbjhg)
- [Auto Quality for YouTube](https://chromewebstore.google.com/detail/auto-quality-for-youtube/iaddfgegjgjelgkanamleadckkpnjpjc)

Configure search engines (`Manage search engines`):

| name             | Query URL                                                       | key binding |
| ---------------- | --------------------------------------------------------------- | ----------- |
| Duckduckgo       | https://duckduckgo.com/?q=%s                                    | `d`         |
| Google maps      | https://www.google.com/maps/search/%s                           | `gm`        |
| Google translate | https://translate.google.com/?&op=translate&sl=it&tl=en&text=%s | `gt`        |
| npm              | https://www.npmjs.com/search?q=%s                               | `n`         |
| Word Reference   | http://www.wordreference.com/iten/%s                            | `wr`        |
| YouTube          | https://www.youtube.com/results?search_query=%s                 | `yt`        |

### Keyboard layouts

Add the **U.S.** input source:

`Settings` > `Keyboard` > `Text Input` > `Input Sources` > `Edit…` > `+` > `English` > pick `U.S.` > `Add`

Avoid **U.S. International – PC**: there `"` `'` `` ` `` `~` `^` are dead keys —
pressing one shows it highlighted while macOS waits to combine it with the next
character (e.g. `"` + `a` → `ä`), so a lone or doubled quote can't be edited
normally, which breaks shell quoting. Press-and-hold accents still work on plain
U.S., so you lose nothing.

### VSC

- Open `VSC` settings `cmd + ,`
- Connect `Code settings` extension to GitHub
- Run `Sync: Download Settings`

## Local overrides

Machine-specific settings (work email, private hosts, secrets, per-machine tweaks, private skills) must **never** be committed. These untracked paths exist for that purpose. All are [git-ignored](./.gitignore), so they are safe to edit freely:

| Path                                           | Overrides                                                  | Created by                                                                                                                 |
| ---------------------------------------------- | ---------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------- |
| `config/git/config.untracked`                  | [git config](./config/git/config), commit email per folder | `make link`: copied from [`config.untracked.example`](./config/git/config.untracked.example) if absent (never overwritten) |
| `runcom/.oh-my-zsh/custom/local.untracked.zsh` | zsh setup                                                  | `make link`: created empty                                                                                                 |
| `install/claude/skills.untracked/<skill>/`     | Claude Code skills                                         | You, by hand; `make claude-skills-local` symlinks each into `~/.claude/skills/`                                            |

### Private skills

Put skills you can't commit (client-specific, internal URLs, project names) in `install/claude/skills.untracked/<skill>/SKILL.md`, then run `make claude-skills-local` to link them. They load in every project, so write a `description` narrow enough to fire only where it applies.

Two ignore rules keep them out of git: the directory's own tracked [`.gitignore`](./install/claude/skills.untracked/.gitignore) (`*`, except itself) and a matching entry in the root [`.gitignore`](./.gitignore). Either one alone is enough. Only `git add -f` gets past them. To check a path:

```sh
git check-ignore -v install/claude/skills.untracked/my-skill/SKILL.md
```

### Git and zsh overrides

The git template is committed (the personal identity rules plus commented placeholders, no secrets), so a fresh machine gets a documented starting point and no secret is ever tracked. `make link` seeds the copy only when it's missing, so re-running never clobbers your machine's populated file.

The git and zsh files are read **after** their tracked counterparts, so any value they define wins. For git this is guaranteed by the position of the `[include]`; for zsh it follows from oh-my-zsh sourcing `custom/*.zsh` alphabetically (`local.*` sorts after `alias*`/`functions*`).

The git one is pulled in by an `[include]` directive at the end of [config/git/config](./config/git/config) and uses standard git config syntax.

#### Commit identity per folder

The tracked config sets `user.name` but no `user.email`, plus `user.useConfigOnly = true`: in a repo that gets no email from config, `git commit` fails instead of guessing one. The untracked file picks the email by repo location with `includeIf` rules, each pointing at a small file holding a `[user]` block:

```ini
[includeIf "gitdir:~/development/toomuchdesign/"]
	path = personal.gitconfig
[includeIf "gitdir:~/development/<client>/"]
	path = <client>.gitconfig.untracked
```

[`personal.gitconfig`](./config/git/personal.gitconfig) is tracked. Client files go next to it as `<client>.gitconfig.untracked`, which is git-ignored. The template seeds the personal rules for `~/development/toomuchdesign/` and `~/.dotfiles/` and explains how to add a folder.

Verify an override is being picked up with:

```
git config --show-origin --get user.email
```

Note that `git config --global <key>` won't show included values unless `--includes` is passed — that flag is only off for explicitly scoped queries, not for git's own reads.

## Credits

Many thanks to [webpro](https://github.com/webpro/dotfiles), which provided the initial foundation.
