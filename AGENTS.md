# AI Agent Guidelines

NixOS + nix-darwin configuration using Flakes and Home Manager (as a system module).

## Repository Structure

- `flake.nix`: inputs, `nixosConfigurations`, `darwinConfigurations`, `formatter`.
- `devenv.nix`, `devenv.yaml`: dev environment (linters, git hooks).
- `INSTALL.md`, `README.md`: install guide and overview. README is the user-facing doc; this file is the agent guide.
- `nixos/`: NixOS system config.
  - `base.nix`: shared across NixOS machines.
  - `gnome.nix`: desktop module.
  - `options.nix`: custom options: `desktopEnv` (`"gnome"`|`""`).
  - `machines/<host>/configuration.nix` + `hardware-configuration.nix`: per-host config. Hosts: `desktop-amd`.
- `darwin/`: nix-darwin system config.
  - `base.nix`, `desktop.nix`: shared macOS config (Homebrew, defaults, AeroSpace).
  - `machines/<host>/configuration.nix` + `hardware-configuration.nix`: per-host config. Hosts: `macbook-pro`.
- `home-manager/`: user config; all modules are imported on every platform and gate themselves.
  - `home.nix`: entry.
  - `apps.nix`: cross-platform user packages.
  - `themes.nix`: Stylix theming.
  - `gnome.nix`: gated on `osConfig.desktopEnv == "gnome"`.
  - `macos.nix`: gated on `pkgs.stdenv.hostPlatform.isDarwin`.
  - `random-bg.nix`, `random-bg.sh`: wallpaper switcher (`writeShellApplication`).

## Username

Defined once as `username` in `flake.nix` and passed to all modules via `specialArgs`.

## Commands

```bash
nix flake show                                              # list outputs
nix flake check                                             # eval check
nix fmt                                                     # format (nixfmt)
devenv shell                                                # dev env + git hooks
devenv shell lint                                           # nixfmt, statix, deadnix, shellcheck
sudo nixos-rebuild dry-activate --flake .#<host>            # dry run (NixOS)
sudo nixos-rebuild switch --flake .#<host>                  # apply (NixOS)
sudo darwin-rebuild build --flake .#<host>                  # dry run (macOS)
sudo darwin-rebuild switch --flake .#<host>                 # apply (macOS)
sudo NIX_SHOW_TRACE=1 nixos-rebuild dry-activate --flake .#<host>  # trace
```

## Before committing

1. `nix fmt`, then `devenv shell lint` (or the git hooks from `devenv shell`).
2. `nix flake check`.
3. Dry-run the host change: `nixos-rebuild dry-activate` or `darwin-rebuild build` before applying.

## osConfig and desktop gating

Home-manager modules receive `osConfig`, the system config of the host being built. Gate desktop modules on it (e.g. `home-manager/gnome.nix` uses `lib.mkIf ((osConfig.desktopEnv or "") == "gnome")`), not on `isDarwin` or host names. Platform gates that are not desktop-env gates still use `pkgs.stdenv.hostPlatform.isDarwin` / `isLinux`.

## Code Style

- Formatted with `nixfmt` (run `nix fmt`). Must pass `statix` and `deadnix`.
- kebab-case names.
- Module signature: `{ config, pkgs, lib, inputs, ... }:`; add `username` or `osConfig` (HM) as needed.
- Platform checks: `pkgs.stdenv.hostPlatform.isDarwin` / `isLinux` in config, never in `imports`.
- Gate whole modules with `lib.mkIf` instead of conditional imports.
- Flake packages inside modules: `inputs.<input>.packages.${pkgs.stdenv.hostPlatform.system}`.

## Flake Inputs

Use the `inputs` attrset. Use Stylix, avoid hardcoded colors. Add `inputs.nixpkgs.follows = "nixpkgs"` to new inputs unless they rely on their own binary cache.

Inputs are mostly branch-tracked: `nixpkgs` follows `nixos-unstable`; `home-manager`, `nix-darwin` and `stylix` track `main`. `flake.lock` is the source of truth for pinned revisions: review `nix flake update` diffs deliberately and run `nix flake check` after. `lanzaboote` is the deliberate exception, pinned to `v1.2.0`.

Notable inputs: `lanzaboote` (Secure Boot), `kolide-launcher` (NixOS module), `llm-agents` (Claude Code, OpenCode, pi; intentionally not following nixpkgs), `nix-homebrew`, `mac-app-util`.

## Common Tasks

- Add system package: `nixos/base.nix` or `darwin/base.nix` `environment.systemPackages`.
- Add user package: `home-manager/apps.nix` `home.packages` (cross-platform). Darwin-only goes in `home-manager/macos.nix`; GNOME-only in `home-manager/gnome.nix`.
- Add machine-specific package: that machine's `configuration.nix`.
- Project toolchains (compilers, libraries, language runtimes): prefer a per-project `devenv.nix`.
- Add NixOS machine:
  1. `mkdir nixos/machines/<name>`
  2. `sudo nixos-generate-config --show-hardware-config > nixos/machines/<name>/hardware-configuration.nix`
  3. Create `configuration.nix` importing `../../base.nix`, `../../options.nix`, `./hardware-configuration.nix` plus `../../gnome.nix` for a GNOME host, set `networking.hostName = "<name>"`, and set `desktopEnv = "gnome"`.
  4. Register in `flake.nix` under `nixosConfigurations`.
- Add macOS machine:
  1. `mkdir darwin/machines/<name>`
  2. `nix run nix-darwin -- --show-hardware-config > darwin/machines/<name>/hardware-configuration.nix` (on the target machine)
  3. Create `configuration.nix` importing `../../base.nix`, `../../desktop.nix`, `./hardware-configuration.nix`
  4. Register in `flake.nix` under `darwinConfigurations`
- Add a new desktop environment:
  1. Extend the `desktopEnv` enum in `nixos/options.nix`.
  2. Gate the new module on `osConfig.desktopEnv` (e.g. `lib.mkIf (osConfig.desktopEnv == "<env>")`).
  3. Set `desktopEnv = "<env>"` in the machine's `configuration.nix`.

## Secrets

No sops-nix/agenix. Never hardcode credentials, and never put secrets in the repo or the flake; the flake must build without them.

- NixOS: store secrets in `/etc/nixos/secrets/` and reference them from machine config or environment vars only.
- macOS: store secrets in the Keychain or user-local secret stores; never reference them from the flake or machine config.

## Rules

1. Declarative only: never `nix-env -i` / global `pip install`.
2. Edit `hardware-configuration.nix` with caution; prefer `nixos-generate-config` / `nix-darwin --show-hardware-config`.
3. Rely on `flake.lock` for pinned revisions; review `nix flake update` diffs deliberately.
4. Always dry run before `switch`.
5. Keep this file, `README.md`, and the repo structure in sync in the same change.
