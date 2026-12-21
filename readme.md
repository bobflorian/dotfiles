# Fish Shell Configuration

My personal Fish shell configuration files. Prompt: [Starship](https://starship.rs).
Directory jumping: [zoxide](https://github.com/ajeetdsouza/zoxide).

## Installation

1. Clone this repository:
   ```bash
   git clone git@github.com:bobflorian/dotfiles.git ~/dotfiles
   cd ~/dotfiles
   ```

2. Install the tools the config uses (it skips any that are missing):
   ```bash
   # macOS
   brew install fish starship zoxide fzf direnv

   # Linux (Debian/Ubuntu); starship and zoxide install to ~/.local/bin
   sudo apt install fzf direnv
   curl -sS https://starship.rs/install.sh | sh -s -- -b ~/.local/bin
   curl -sSfL https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh | sh
   ```

3. Link the config. `install.sh` installs fish if needed, backs up an existing
   `~/.config/fish`, and symlinks `~/.config/fish` to `fish/.config/fish` here:
   ```bash
   ./install.sh
   ```

4. Start fish and install the plugins listed in `fish_plugins`:
   ```fish
   fisher update
   ```

5. Optional: make fish your login shell:
   ```bash
   echo "$(command -v fish)" | sudo tee -a /etc/shells
   chsh -s "$(command -v fish)"
   ```

## Secrets and machine-local settings

This repo is public. Put secrets and per-machine settings in files git ignores:

- `~/.config/fish/env.fish`
- `~/.config/fish/conf.d/*.secret.fish` or `*.local.fish`
- `fish_variables` (fish's universal variables) is ignored as well

## Keeping machines in sync

- `config_sync`: shows `git status`, asks before it commits, then pushes
- `config_pull`: pulls the latest config and runs `fisher update`
