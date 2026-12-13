# nix-config — Agent Guidelines

Personal NixOS and Home Manager configuration flake (`emergentmind` namespace).

## Cross-Session Memory
- Check `/home/ta/dev/nix/agent-memory/reminders.md` and `learnings.md` at the start of a task, and log important findings or follow-ups there when wrapping up.

## Repository Layout
- `flake.nix`: Consumes `introdus` (`path:///home/ta/dev/nix/introdus/ta`), `emergentvim` (`path:///home/ta/dev/nix/neovim`), `nix-secrets`, and `nix-assets`.
- `hosts/nixos/`: Host definitions (`genoa`, `ghost`, `grovr`, `gusto`, `iso`).
- `hosts/common/`, `home/`, `modules/`, `overlays/`, `pkgs/`, `lib/`, `microvms/`.
- `checks/default.nix`: Runs `introdusLib.checks.mkPreCommitHooks`, `forbid-submodules`, and `destroyed-symlinks`.

## Development & Verification
- Run `just check` to execute `nix flake check --impure --keep-going --show-trace` on both `.` and `nixos-installer/`.
- Run `nix fmt` (uses `inputs.introdus.formatter.${system}`) before committing.
- Never add git submodules (`forbid-submodules` check will fail).
- When `introdus` or `neovim` changes locally, update flake locks as needed (`nix flake update introdus`, `nix flake update emergentvim`, or `just update-neovim-flake`).

## Secrets & Safety
- Never print, log, or commit decrypted secret values from `nix-secrets` or `sops` files.
- Do not modify `introdus/aa` or `introdus/main` worktrees unless explicitly requested; personal `introdus` work belongs in `/home/ta/dev/nix/introdus/ta`.
