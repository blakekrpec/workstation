# workstation

Ansible-managed Ubuntu workstation. One playbook, one repo: Neovim, tmux, Node,
Claude Code and its augments, fonts, shell, Starship, GNOME, Docker,
Chrome, Obsidian — everything needed for a reproducible dev environment.

Ubuntu is first class. Windows is a deliberate bolt-on: it gets Neovim and
Claude Code from [`neovim-config`](https://github.com/blakekrpec/neovim-config)'s
`scripts/setup.ps1` and nothing from this repo.

---

## Getting started

```bash
git clone https://github.com/blakekrpec/workstation.git ~/workstation
~/workstation/bootstrap.sh
```

That's the whole install. `bootstrap.sh` installs `ansible-core`, pulls the
Galaxy collections, and runs `site.yml`. It prompts once for your sudo password.

**Do not run it with `sudo`.** The playbook runs as you and escalates per task.
Under `sudo`, `HOME` is `/root`, so `workstation_repo` resolves under `/root` and
`site.yml`'s own assert stops the run — and it would not save a prompt anyway,
since you would type the password at `sudo` instead.

The checkout path matters — dotfiles are symlinked out of it, and `site.yml`
refuses to run if the repo isn't where `group_vars/all.yml` says it is.

After it finishes, open a new shell (or `exec bash`) so the `~/.bashrc.d`
fragments load.

---

## Running it

```bash
./bootstrap.sh                       # everything (profile: full, default)
./bootstrap.sh --profile dev         # work layer (visual/editor setup)
./bootstrap.sh --only claude         # exactly one role, ignoring the profile
./bootstrap.sh --only gnome,neovim,starship # multiple roles (comma-separated)
./bootstrap.sh --only gnome --only neovim   # or repeated --only flags
./bootstrap.sh --list                # show the profiles
./bootstrap.sh --check --diff        # dry run
```

Unrecognised flags pass straight through to `ansible-playbook`, so `--tags`,
`-e key=value`, `-v` and friends all work.

A second consecutive run must report `changed=0`. If it doesn't, that's a bug
in a role, not normal drift.

### Profiles

This repo uses a **two-profile model** designed for the work/personal machine split:

| Profile | Use Case | Roles |
|---|---|---|
| `dev` | **Work machine** — layer your visual/editor/desktop setup on top of work's own ansible (which provides opencode, docker, internal tools, Claude Code itself, and rtk/beads/graphify). | base, shell, git, fonts, node, neovim, tmux, starship, chrome, obsidian, gnome, nvidia, cc9s, **claude_plugins**, **claude_settings** |
| `full` *(default)* | **Personal machine** — everything. `dev` plus the tools work provides its own way. | `dev` + claude, llm_augments, docker, unity, unreal |

The cut isn't "personal vs. infrastructure," it's **does work's own ansible
already install this specific tool.** That's why Claude tooling itself
splits across two roles instead of living in one:

```
                              profile: dev
        ┌───────────────────────────────────────────────────┐
        │ base, shell, git, fonts, node, neovim, tmux,       │
        │ starship, chrome, obsidian, gnome, nvidia, cc9s    │
        │                                                    │
        │ claude_plugins   caveman                           │
        │                  (Claude Code *plugins* — work's   │
        │                   ansible doesn't provide these,   │
        │                   assumes `claude` CLI exists;     │
        │                   warns via ACTION REQUIRED if not)│
        │ claude_settings  our keys merged into              │
        │                  ~/.claude/settings.json (status   │
        │                  line, theme, plugins) beside      │
        │                  work's env block                  │
        └───────────────────────────────────────────────────┘
                                  │
                                  │ full = dev +
                                  ▼
        ┌───────────────────────────────────────────────────┐
        │ claude          Claude Code CLI itself             │
        │ llm_augments    rtk, beads, graphify (binaries)    │
        │ docker, unity, unreal                              │
        │                                                    │
        │ (work's own ansible already installs these three   │
        │  roles' worth of things, at work — so `dev` skips  │
        │  them there, and only `full`, on a personal        │
        │  machine, installs them itself)                    │
        └───────────────────────────────────────────────────┘
```

`claude_plugins` vs. `llm_augments` is a split by **mechanism**, not
importance: `llm_augments` installs binaries (curl/npm/pipx) that don't care
whether `claude` is present; `claude_plugins` goes through `claude plugin
install`, so it needs a `claude` CLI — supplied by `roles/claude` under
`full`, or by work's own ansible under `dev`.

Profiles are defined in `group_vars/all.yml`. `--tags` selects *within* the active profile; `--only` ignores the profile entirely and runs the role(s) you name (comma-separated or repeated flags).

**At work:**
```bash
./bootstrap.sh --profile dev                # full visual/editor layer
./bootstrap.sh --only gnome                 # just desktop bits
```

**On your personal machine:**
```bash
./bootstrap.sh                              # everything (default: full)
```

See `AGENTS.md` for the "which profile?" decision tree when adding new roles.

---

## What's managed

| Role | What it does |
|---|---|
| `base` | apt packages: build tools, ripgrep, fd, jq, clipboard, python3-venv, tmux, fzf |
| `shell` | `~/.bashrc.d/` fragments + the one managed loader block in `~/.bashrc` |
| `git` | `~/.gitconfig` + untracked `~/.gitconfig.local` for machine-specific overrides |
| `fonts` | 0xProto Nerd Font, per-user, no sudo |
| `node` | nvm + Node LTS (Claude Code needs v22+ and must be nvm-managed to self-update) |
| `neovim` | pinned Neovim release + clones `neovim-config` to `~/.config/nvim` |
| `tmux` | clones `tmux-config` to `~/.config/tmux`, plugins at pinned commits, links its scripts into `~/.local/bin`, seeds `~/.config/tmux-sessionizer/tmux-sessionizer.conf` once |
| `starship` | Starship cross-shell prompt, pinned release, Rose Pine theme |
| `cc9s` | [cc9s](https://github.com/kincoy/cc9s) — k9s-style TUI to browse, search, resume and delete Claude Code sessions; binary in `~/.local/bin` (dev + full). **Temporarily built from source** (fork commit of [PR #37](https://github.com/kincoy/cc9s/pull/37), role-local Go) because releases ≤ v0.2.3 fail to load session details — see `roles/cc9s/defaults/main.yml` to revert |
| `claude` | Claude Code CLI + symlinks `CLAUDE.md`, `graphify.md`, `skills/`, `agents/`, `commands/` (full-only) |
| `claude_settings` | merges `dotfiles/claude/settings.managed.json` into `~/.claude/settings.json` and links `statusline.sh`; key ownership vs. work's setup documented in `roles/claude_settings/tasks/main.yml` (dev + full) |
| `llm_augments` | rtk, beads, graphify (binaries; full-only, work already installs these) |
| `claude_plugins` | caveman (Claude Code plugin; dev + full) |
| `chrome` | Google Chrome stable via official deb822 apt source |
| `obsidian` | Obsidian from GitHub releases (.deb), pinned version |
| `unity` | Unity Hub via official deb822 apt source (also installed when `unity_dev: true`) |
| `unreal` | Epic Asset Manager (community Epic client for UE versions + assets) via Flatpak/Flathub; installs flatpak |
| `docker` | Docker CE + nvidia-container-toolkit with runtime configured |
| `gnome` | GNOME extensions (Vitals from extensions.gnome.org), dconf settings, keybinds (`Ctrl+Alt+T` → gnome-terminal), favorite apps |

`roles/link` is a helper, not a top-level role — it symlinks a path and moves
anything real it displaces to `~/.workstation-backup/` (mirroring its location
under `$HOME`) instead of deleting it.

### LLM augments

| Tool | What it is | Install |
|---|---|---|
| [rtk](https://github.com/rtk-ai/rtk) | Rust CLI proxy; strips noise from `git status`, `cargo test`, `grep` etc. before it reaches the model | binary → `~/.local/bin` (`llm_augments`, full-only) |
| [beads](https://github.com/gastownhall/beads) | Git-native issue tracker (`bd`); agent memory that survives compaction | `npm -g @beads/bd` (`llm_augments`, full-only) |
| [graphify](https://github.com/Graphify-Labs/graphify) | Turns a repo into a queryable knowledge graph; `/graphify` skill | `pipx install graphifyy` (`llm_augments`, full-only) |
| [caveman](https://github.com/JuliusBrussee/caveman) | Compresses *output* by answering tersely; code and paths byte-preserved | Claude Code plugin (`claude_plugins`, dev + full) |

rtk/beads/graphify are full-only because work's own ansible already installs
them there. caveman runs under `dev` too, since it's
the one slice of Claude tooling work doesn't provide — see
[Profiles](#profiles) for the full split.

Longer write-ups (what's global vs. per-repo opt-in, how Claude knows to use
each one, gotchas) live in [`docs/llm-augments/`](docs/llm-augments/).

Each is individually switchable — see `roles/llm_augments/defaults/main.yml`:

```yaml
# host_vars/<hostname>.yml
llm_augment_caveman: false
```

**caveman is opinionated**: it changes how every reply reads. Turn it off with
the flag above, or per-machine with `claude plugin disable caveman`.

Marketplaces and enabled plugins reproduce on the next machine because they live
in `dotfiles/claude/settings.managed.json`, which `roles/claude_settings` merges into
`~/.claude/settings.json`. That file is deliberately **not** symlinked: Claude
Code persists runtime preferences by writing it — `model` from `/model`, `theme`
from `/config` — so a symlink turned every model switch into a diff in this repo.
Only the managed keys are tracked; everything else stays machine-local.

After editing `settings.managed.json`, run `./bootstrap.sh --only claude_settings` to
apply it. Merging is additive: removing a key from that file does not remove it
from machines that already have it — set it to `false` instead, or prune by hand.

On the work machine the same file also carries work's `env` block (model
gateway + API key) and rtk's hook. Never add `env` or `hooks` to the managed
file: ours wins on conflict, and lists are replaced wholesale. The full
ownership split is in `roles/claude_settings/tasks/main.yml`.

---

## Version pinning

Two things are pinned so two machines converged a month apart get the same
setup, and both are bumped deliberately:

- **Neovim** — `neovim_version` in `group_vars/all.yml`. Not `stable`, which
  moves. Bump the tag, converge, commit.
- **Plugins** — `neovim-config/lazy-lock.json`, tracked in that repo, pinning
  all 35 plugins by commit. The `neovim` role runs `:Lazy! restore` after the
  clone changes. Bump with `:Lazy update` inside nvim, then commit the lockfile.

- **tmux plugins** — `tmux_plugins` in `group_vars/all.yml`, by commit. No TPM:
  `tmux.conf` loads them straight from `~/.config/tmux/plugins/`, so nothing is
  fetched when tmux starts. The tmux binary itself is apt (`base`).

`nvm` is pinned too; Node deliberately floats at LTS.

---

## Adding things

- **A shell export** → a new numbered file in `dotfiles/bash/bashrc.d/`. That
  directory is symlinked, so it takes effect in the next shell — no run needed.
  Never append to `~/.bashrc`; one managed block owns the loader.
- **A Claude skill / agent / command** → a new subdirectory under
  `dotfiles/claude/{skills,agents,commands}/`. Same story, symlinked wholesale.
- **A package** → `roles/base/tasks/main.yml`.
- **Another LLM augment** → a task file, a flag in `defaults/main.yml`, and
  one `import_tasks` line in `main.yml` — in `roles/llm_augments/` if it's a
  binary install, `roles/claude_plugins/` if it's installed via `claude
  plugin install`.
- **A tool with its own install dance** → its own role, tagged, added to
  `site.yml` and to whichever profiles should get it.

### The `~/.claude` rule

That directory mixes config with credentials and session transcripts
(`.credentials.json`, `projects/`, `sessions/`, `history.jsonl`,
`shell-snapshots/`). `roles/claude` symlinks **only** the paths listed in its
`defaults/main.yml`: `CLAUDE.md`, `graphify.md`, `skills/`, `agents/`,
`commands/` — plus `settings.json`, which is merged rather than linked. Never
link the directory itself. `.gitignore` denies the state paths as a second line
of defence.

Tool integrations like rtk and graphify use an **import-based pattern**:
`CLAUDE.md` contains `@RTK.md` and `@graphify.md` import lines; the tool-specific
content lives in separate files that get overwritten (not appended) on updates.
This prevents duplicate content when running the playbook on a second machine
where the committed files already carry the imports.

---

## Layout

```
site.yml                  role order, tags, profile gating
ansible.cfg               inventory path, roles path, output format
bootstrap.sh              the only shell script here
group_vars/all.yml        profiles, pinned versions, paths
host_vars/<hostname>.yml  per-machine overrides, loaded by real hostname
dotfiles/                 symlink sources, mirroring $HOME
roles/                    base shell git fonts node neovim tmux claude
                          llm_augments claude_plugins claude_settings chrome
                          obsidian docker
                          gnome (+ link helper)
```

## Related repos

- [`neovim-config`](https://github.com/blakekrpec/neovim-config) — the Neovim
  config, cloned to `~/.config/nvim` by `roles/neovim`. Owns the Windows
  installer. Machine setup does not belong there.
- [`tmux-config`](https://github.com/blakekrpec/tmux-config) — the tmux config
  and sessionizer scripts, cloned to `~/.config/tmux` by `roles/tmux`. Same
  split: config there, machine setup here.
