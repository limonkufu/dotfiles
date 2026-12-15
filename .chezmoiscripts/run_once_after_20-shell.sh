#!/bin/bash
# Login shell and generated shell init files. Safe to re-run.
set -euo pipefail
eval "$(/opt/homebrew/bin/brew shellenv)"

# Homebrew bash is the login shell; it hands interactive terminals to nushell.
brew_bash="$HOMEBREW_PREFIX/bin/bash"
[ -x "$brew_bash" ] || { echo "Homebrew bash is missing; fix the Brewfile step and re-run chezmoi apply" >&2; exit 1; }
grep -qxF "$brew_bash" /etc/shells || echo "$brew_bash" | sudo tee -a /etc/shells >/dev/null
if [ "$(dscl . -read "$HOME" UserShell | awk '{print $2}')" != "$brew_bash" ]; then
	chsh -s "$brew_bash"
fi

# Ghostty opens here.
mkdir -p "$HOME/dev/work"

# config.nu sources these at parse time, so they must exist before nushell starts.
atuin_dir="$HOME/.local/share/atuin"
mkdir -p "$atuin_dir"
[ -s "$atuin_dir/init.nu" ] || atuin init nu > "$atuin_dir/init.nu"
[ -s "$atuin_dir/pty-proxy-init.nu" ] || atuin pty-proxy init nu > "$atuin_dir/pty-proxy-init.nu"

# Homebrew's nushell ships plugins that match its version; register them.
# .bash_profile sets this too; without it nushell uses ~/Library/Application Support.
export XDG_CONFIG_HOME="$HOME/.config"
for plugin in formats gstat inc polars query; do
	nu -c "plugin add '$HOMEBREW_PREFIX/bin/nu_plugin_$plugin'"
done
