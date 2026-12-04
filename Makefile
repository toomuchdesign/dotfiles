DOTFILES_DIR := $(shell dirname $(realpath $(firstword $(MAKEFILE_LIST))))
export XDG_CONFIG_HOME = $(HOME)/.config

install: sudo core packages docker-compose link quartz-filters plannotator claude-skills claude-config
install-extra: install brew-packages-extra cask-apps-extra

sudo:
	sudo -v
	while true; do sudo -n true; sleep 60; kill -0 "$$" || exit; done 2>/dev/null &

#
# CORE
#
core: brew zsh git fnm node

brew:
	command -v brew >/dev/null || curl -fsSL https://raw.githubusercontent.com/Homebrew/install/master/install.sh | bash

zsh: sudo
	brew install zsh
# List Homebrew zsh as a possible shell (append only if missing)
	grep -qxF /opt/homebrew/bin/zsh /etc/shells || echo /opt/homebrew/bin/zsh | sudo tee -a /etc/shells
# Make zsh default shell (skip if already set)
	[ "$$SHELL" = /opt/homebrew/bin/zsh ] || chsh -s /opt/homebrew/bin/zsh
# Create zsh config file if necessary
	touch ~/.zshrc
# Install oh-my-zsh if not already present (--unattended: don't chsh or launch zsh)
	[ -d ~/.oh-my-zsh ] || \
		curl -fsSL https://raw.github.com/ohmyzsh/ohmyzsh/master/tools/install.sh | bash -s -- --unattended
# Install zsh-autosuggestions plugin
	[ -d ~/.oh-my-zsh/custom/plugins/zsh-autosuggestions ] || \
		git clone https://github.com/zsh-users/zsh-autosuggestions \
			~/.oh-my-zsh/custom/plugins/zsh-autosuggestions
# Install zsh-syntax-highlighting plugin
	[ -d ~/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting ] || \
		git clone https://github.com/zsh-users/zsh-syntax-highlighting \
			~/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting

git:
	brew install git git-extras

fnm:
	brew install fnm

# Install the latest LTS and point fnm's `default` alias at it, so `fnm env`
# activates a node without an interactive shell or a project .node-version.
# Recipes that need node (e.g. playwright-skills) rely on this default existing.
node:
	fnm install --lts
	fnm default lts-latest

#
# PACKAGES
#
packages: brew-packages cask-apps

brew-packages:
	brew bundle --file=$(DOTFILES_DIR)/install/Brewfile --no-upgrade

brew-packages-extra:
	brew bundle --file=$(DOTFILES_DIR)/install/Brewfile.extra --no-upgrade

cask-apps:
	brew bundle --file=$(DOTFILES_DIR)/install/Caskfile --no-upgrade

cask-apps-extra:
	brew bundle --file=$(DOTFILES_DIR)/install/Caskfile.extra --no-upgrade

#
# DOCKER COMPOSE
#
# Homebrew installs docker-compose as a standalone binary but doesn't register it
# as a Docker CLI plugin, so `docker compose` (with a space) fails on a fresh
# install — only the hyphenated `docker-compose` works. Symlink the binary into
# Docker's user plugin dir per the official docs
# (https://docs.docker.com/compose/install/linux/ — ~/.docker/cli-plugins/docker-compose).
# Runs after `packages` so the Homebrew binary exists.
docker-compose:
	mkdir -p $(HOME)/.docker/cli-plugins
	ln -sfn /opt/homebrew/opt/docker-compose/bin/docker-compose $(HOME)/.docker/cli-plugins/docker-compose

#
# LINK
#
link: sudo
	for FILE in $$(\ls -A runcom); do if [ -f $(HOME)/$$FILE -a ! -h $(HOME)/$$FILE ]; then \
		mv -v $(HOME)/$$FILE{,.bak}; fi; done
	mkdir -p $(XDG_CONFIG_HOME)
	# Create an untracked zsh config file (for machine-specific setups)
	touch ./runcom/.oh-my-zsh/custom/local.untracked.zsh
	# Seed the untracked git config from its template — never clobber an existing one
	[ -f ./config/git/config.untracked ] || \
		cp ./config/git/config.untracked.example ./config/git/config.untracked
	stow -t $(HOME) runcom
	stow -t $(XDG_CONFIG_HOME) config

# Dry run of the stow step in `link`: prints what it would link and any
# conflicts, changes nothing.
link-check:
	stow -n -v -t $(HOME) runcom
	stow -n -v -t $(XDG_CONFIG_HOME) config

unlink:
	stow --delete -t $(HOME) runcom
	stow --delete -t $(XDG_CONFIG_HOME) config
	for FILE in $$(\ls -A runcom); do if [ -f $(HOME)/$$FILE.bak ]; then \
		mv -v $(HOME)/$$FILE.bak $(HOME)/$${FILE%%.bak}; fi; done

quartz-filters:
	mkdir -p ~/Library/Filters
	cp -a ./install/pdf-quartz-filters/. ~/Library/Filters/

#
# PLANNOTATOR
#
# Not on Homebrew, so it can't live in a Brewfile/Caskfile — installed via the
# official script (same curl-pipe-bash pattern as `brew`/oh-my-zsh above). The
# standard install also checks out its Claude Code skills into ~/.claude/skills
# and wires the plan hook, so no separate skills step is needed. Binary lands in
# ~/.local/bin (already on PATH via runcom/.zshenv). --non-interactive skips the
# extras/model-invocable prompts for a reproducible install; re-run
# `plannotator --reconfigure` by hand to change those. Runs after `packages` so
# the claude-code cask exists for the installer's agent integration.
plannotator:
	curl -fsSL https://plannotator.ai/install.sh | bash -s -- --non-interactive

#
# CLAUDE CODE SKILLS & PLUGINS
#
# Agent skills/plugins aren't dotfiles to track — they're generated artifacts
# (like plannotator's skills), so we (re)install them from source instead of
# vendoring them. Everything lands under ~/.claude (or $CLAUDE_CONFIG_DIR).
# Grouped after `packages` so the `claude` CLI (claude-code cask) and node exist.
CLAUDE_DIR := $(if $(CLAUDE_CONFIG_DIR),$(CLAUDE_CONFIG_DIR),$(HOME)/.claude)
CLAUDE_SKILLS_DIR := $(CLAUDE_DIR)/skills
CLAUDE_HOOKS_DIR := $(CLAUDE_DIR)/hooks

claude-skills: superpowers mcollina-skills playwright-skills mattpocock-skills pstack claude-skills-local

# Personal skills authored in this repo (install/claude/skills/*): symlink each
# into ~/.claude/skills so they're portable and survive plugin updates. Symlink
# (not copy) so repo edits apply live. install/claude/skills.untracked/* holds
# git-ignored, machine-local skills and is linked the same way.
claude-skills-local:
	mkdir -p "$(CLAUDE_SKILLS_DIR)"
	for skill in $(DOTFILES_DIR)/install/claude/skills/*/ $(DOTFILES_DIR)/install/claude/skills.untracked/*/; do \
		[ -d "$$skill" ] || continue; \
		ln -sfn "$${skill%/}" "$(CLAUDE_SKILLS_DIR)/$$(basename $$skill)"; \
	done

# Machine-wide Claude Code instructions: symlink the repo's CLAUDE.md to the
# user-level ~/.claude/CLAUDE.md, which Claude loads for every project. Symlink
# (not copy) so repo edits apply live and the file stays a single source of
# truth. Enforces always-unslop + minimal output on generated text.
#
# Hooks (install/claude/hooks/*) are symlinked the same way. The PreToolUse
# entry in ~/.claude/settings.json wires block-destructive-default-branch.py
# (matcher Bash: hard-blocks force-pushes and remote deletes of master/main)
# and block-published-comments.py (matchers Bash and mcp__.*: blocks comments
# and reviews that would publish instead of staying drafts).
# settings.json itself is machine-local (not tracked here), so on a fresh
# install paste the settings block from README "Global instructions & hooks".
claude-config:
	mkdir -p "$(CLAUDE_DIR)" "$(CLAUDE_HOOKS_DIR)"
	ln -sfn "$(DOTFILES_DIR)/install/claude/CLAUDE.md" "$(CLAUDE_DIR)/CLAUDE.md"
	for hook in $(DOTFILES_DIR)/install/claude/hooks/*; do \
		ln -sfn "$$hook" "$(CLAUDE_HOOKS_DIR)/$$(basename $$hook)"; \
	done

# obra/superpowers is a real Claude Code plugin (hooks, /brainstorm, SessionStart
# injection), so it goes through the plugin CLI rather than being copied as loose
# skills. `marketplace add` is made idempotent so re-runs don't fail; the first
# install may prompt once to trust the marketplace — answer it interactively.
superpowers:
	claude plugin marketplace add obra/superpowers-marketplace || true
	claude plugin install superpowers@superpowers-marketplace --scope user

# mcollina/skills is a plain skills folder (dirs with SKILL.md, no plugin
# manifest), so the plugin CLI can't consume it — shallow-clone and copy the
# skills into place. Re-running refreshes them to the latest commit.
mcollina-skills:
	mkdir -p "$(CLAUDE_SKILLS_DIR)"
	tmp=$$(mktemp -d) && \
		git clone --depth 1 https://github.com/mcollina/skills "$$tmp" && \
		cp -R "$$tmp"/skills/. "$(CLAUDE_SKILLS_DIR)/" && \
		rm -rf "$$tmp"

# mattpocock/skills ("Skills for Real Engineers") ships a .claude-plugin
# marketplace, so it installs as a real plugin (aliased as mattpocock:* to avoid
# clashing with built-ins). `marketplace add` is idempotent; the first install
# may prompt once to trust the marketplace — answer it interactively.
mattpocock-skills:
	claude plugin marketplace add mattpocock/skills || true
	claude plugin install mattpocock-skills@mattpocock --scope user

# pstack is poteto's (Lauren Tan) Cursor skill stack; cursor/plugins ships it
# Cursor-only, so we use michael-denyer's faithful Claude Code port (a real
# plugin marketplace). This supersedes the poteto-mode/how/why/architect/swarm/
# principle-* skills that were previously hand-copied loose into ~/.claude/skills
# — drop those loose dirs so the plugin is the single source of truth.
#
# NOTE: the pinned port can be abandoned/archived or overtaken by a better one —
# the Claude pstack-port scene is young. On repo refresh, re-check
# https://github.com/michael-denyer/pstack-claude (and search GitHub for "pstack
# claude") and swap the pin below if a fresher/better-maintained port has won.
pstack:
	claude plugin marketplace add michael-denyer/pstack-claude || true
	claude plugin install pstack@pstack-claude --scope user

# Shared node activation for any recipe needing node/npm. make runs recipes in
# /bin/sh, which never sources .zshrc — the only place `fnm env` is eval'd — so
# fnm's shims aren't on PATH otherwise. Prefix such a recipe with
# `$(ACTIVATE_NODE);`. The `command -v fnm` guard is a migration tripwire: if we
# ever move off fnm (volta, mise, brew node…), every node recipe fails fast with
# a pointed message instead of a cryptic "npm: command not found". grep
# ACTIVATE_NODE for all dependents; update this line plus the node/fnm targets.
ACTIVATE_NODE := command -v fnm >/dev/null 2>&1 || { echo '>>> ACTIVATE_NODE: fnm not found. Node tooling moved off fnm? Update the Makefile (ACTIVATE_NODE + node/fnm targets).' >&2; exit 1; }; eval "$$(fnm env --shell bash)"

# @playwright/cli installs its own Claude Code skill via `install --skills`
# (lands in ~/.claude/skills/playwright-cli). --min-release-age=7 skips versions
# published in the last 7 days, so a hijacked release is likely pulled before we
# install it. Set on this command only, so project installs are unaffected.
playwright-skills:
	$(ACTIVATE_NODE); \
		npm install -g --min-release-age=7 @playwright/cli@latest && \
		playwright-cli install --skills
