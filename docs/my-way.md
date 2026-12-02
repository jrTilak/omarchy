# my-way

Personal changes are maintained on the `v4.5-myway` branch, based on the `v4.5.0` release tag. No custom ISO is required.

## Current defaults

- Zen replaces Chromium. Kitty replaces Foot.
- Bitwarden replaces 1Password on the existing `Super + Shift + /` password-manager shortcut. It installs on first use if missing. 1Password remains available as an optional service.
- Tmux uses its stock configuration and Ctrl+b prefix. Existing tmux servers keep their old bindings until all their sessions end; the migration never kills sessions.
- Herdr, Omacut, Aether, and Cliamp are removed from the default packages. Their default launchers, bindings, and active integrations are removed where applicable. Optional compatibility commands may remain for upstream merges.
- Gliff is removed from default packages and from existing installations by a migration.
- Game Vibes and its bundled games are absent from the 4.5.0 release base. Personal games already saved under `~/Games` are retained.
- ChatGPT, HEY, Basecamp, Google Messages, Zoom, Spotify, Netflix, X, Google Photos, Google Maps, and Google Contacts web launchers are removed. Spotify is the interpretation of “shopify” in the requested removals.
- Discord, WhatsApp, and YouTube remain. The Grok hotkey is removed; the optional Signal launcher remains.
- Zen and Firefox open web shortcuts in regular browser windows. Chromium-family browsers still use app windows if selected later.
- The China mirror profile is removed. Global mirror defaults apply regardless of legacy region markers. Language and input-method support remain independent.
- GitHub Actions are disabled by renaming the release's workflow files to `.yml.disabled`. The files are retained.

Fantasi and Flowtunes are not preinstalled in the 4.5.0 release base.

## Applying to an existing installation

A separate migration removes Gliff even if the original my-way migration already ran.

The branch includes a migration that calls `omarchy-setup-my-way` during the normal migration phase of an update. Once this branch is the active Omarchy runtime, the command can also be run manually in a terminal.

It installs Kitty and Zen before removing the old packages, selects both defaults, backs up and resets the tmux configuration, hides retired web launchers, and removes retired dock pins. Launcher backups and a legacy `~/.tmux.conf` are kept under `~/.local/state/omarchy/my-way-backup`. The XDG tmux config gets the normal `omarchy-refresh-config` backup beside it. Browser profiles, Herdr sessions, and personal games are kept.

Zen uses the existing AUR installer (`zen-browser-bin`). It is not put in the pacstrap package list because that list only accepts repository packages. A new install selects Zen's MIME handlers and starts the Zen installer after networking becomes available at first login. Installing Zen requires network access.

Checking out this branch does not apply it to the running system. Dev-linking, running the migration, or publishing packages is a separate deployment step. Normal system package updates continue to use the configured repositories; this branch does not publish a custom package repository.

## Update source

The branch is based on upstream `v4.5.0`, with personal changes maintained as commits. Upstream development changes from `quattro` are not part of this base. Publishing this branch does not create a release or redirect the installed updater to this fork's GitHub releases. That updater change is still pending.

## TODO

- Switch the interactive shell to zsh. Bash scripts remain Bash scripts.
