#!/bin/bash
# Only the preferences that differ from stock macOS.
set -euo pipefail

defaults write com.apple.dock autohide -bool true
defaults write com.apple.dock tilesize -int 45
defaults write com.apple.dock expose-group-apps -bool true
defaults write com.apple.finder AppleShowAllFiles -bool true
defaults write com.apple.finder FXPreferredViewStyle -string Nlsv
defaults write com.apple.desktopservices DSDontWriteNetworkStores -bool true

killall Dock Finder 2>/dev/null || true
