---
name: nix-verify
description: >-
  Run formatting and flake checks for nix-config (and optionally sync local path
  inputs from introdus/ta and neovim). Use when verifying NixOS or Home Manager
  changes in nix-config.
---

# Verify nix-config

## Steps

1. If local `introdus/ta` or `neovim` files were also modified, ensure their flake locks are current:
   - In `/home/ta/dev/nix/neovim`: `nix flake update introdus`
   - In `/home/ta/dev/nix/nix-config`: `just update $(hostname) introdus` and `just update $(hostname) emergentvim` (or `nix flake update introdus emergentvim --timeout 5`).
2. Stage any new Nix files with intent-to-add so flakes see them:
   - `git add --intent-to-add .`
3. Format Nix files:
   - `nix fmt`
4. Run the full flake check (covers `.` and `nixos-installer/`):
   - `just check`
   - If `just` is unavailable in the current shell, run:
     `NIXPKGS_ALLOW_UNFREE=1 REPO_PATH=$(pwd) nix flake check --impure --keep-going --show-trace`
