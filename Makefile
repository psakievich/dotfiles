# Dotfiles: configuration and scripts only.
#
# Tools (nvim, tmux, stow, ...) come from whatever the gitignored env.sh sets
# up; the shell sources it if present. tools/ builds a Spack deployment and
# can link env.sh to it: tools/install.sh $PWD/env.sh
#
#   make deps     clone tpm
#   make stow     link stow-point/ (i.e. ~/.profile) into $HOME
#   make unstow   remove those links
#   make skills   clone the skills repo, link each skill for Claude Code and Codex
#   make unskills remove those links
DOTFILES_DIR := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))/

# gitignored, worktree-local overrides
-include $(DOTFILES_DIR)local.mk

TPM_VERSION ?= master
TPM_URL     ?= https://github.com/tmux-plugins/tpm.git
TPM_DIR     ?= $(DOTFILES_DIR).tmux/plugins/tpm
STOW        ?= stow
DOT_ENV     ?= $(DOTFILES_DIR)env.sh

# Agent skills: one repo, stowed as a package into every SKILLS_TARGETS dir,
# so each top-level skill directory becomes one link there.
# Point SKILLS_DIR at an existing checkout to work on the skills in place.
SKILLS_URL     ?= git@github.com:psakievich/skills.git
SKILLS_DIR     ?= $(DOTFILES_DIR).skills
SKILLS_TARGETS ?= $(HOME)/.claude/skills $(HOME)/.agents/skills

.PHONY: all deps update-deps stow unstow skills update-skills unskills

all: deps

print-%:
	@echo $($(*))

deps: $(TPM_DIR)

$(TPM_DIR):
	mkdir -p $(dir $@)
	git clone --depth 1 --branch $(TPM_VERSION) $(TPM_URL) $@

update-deps:
	cd $(TPM_DIR) && git fetch --depth 1 origin $(TPM_VERSION) && git checkout FETCH_HEAD

# stow may itself come from env.sh
stow:
	[ ! -f '$(DOT_ENV)' ] || . '$(DOT_ENV)'; $(STOW) --dir $(DOTFILES_DIR) --target $(HOME) stow-point

unstow:
	[ ! -f '$(DOT_ENV)' ] || . '$(DOT_ENV)'; $(STOW) --dir $(DOTFILES_DIR) --target $(HOME) --delete stow-point

$(SKILLS_DIR):
	git clone $(SKILLS_URL) $@

# $(call stow-skills,<stow action flag>)
skills_pkg  = $(patsubst %/,%,$(SKILLS_DIR))
stow-skills = [ ! -f '$(DOT_ENV)' ] || . '$(DOT_ENV)'; for t in $(SKILLS_TARGETS); do \
	mkdir -p "$$t" && $(STOW) --dir '$(dir $(skills_pkg))' --target "$$t" $(1) '$(notdir $(skills_pkg))' || exit 1; done

# --restow also drops links to skills that no longer exist
skills: $(SKILLS_DIR)
	$(call stow-skills,--restow)

update-skills: $(SKILLS_DIR)
	git -C '$(SKILLS_DIR)' pull --ff-only
	$(call stow-skills,--restow)

unskills:
	[ ! -d '$(SKILLS_DIR)' ] || { $(call stow-skills,--delete); }
