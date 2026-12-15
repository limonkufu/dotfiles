#!/bin/bash
# Set up a new Mac: Homebrew, then chezmoi, which installs everything else.
set -euo pipefail

BREW=/opt/homebrew/bin/brew

# The Homebrew installer also installs the Xcode command line tools.
if [ ! -x "$BREW" ]; then
	/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
eval "$("$BREW" shellenv)"

command -v chezmoi >/dev/null || brew install chezmoi

# HTTPS, because a new Mac has no SSH keys yet. --keep-going so that one failed
# package does not stop the later steps; `chezmoi apply` retries what failed.
chezmoi init --apply --keep-going https://github.com/limonkufu/dotfiles.git
