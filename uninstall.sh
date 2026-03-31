#!/bin/bash
set -e

echo "=== Space Dock 제거 ==="

# 1. SketchyBar 중지 및 설정 제거
echo "→ SketchyBar 중지..."
brew services stop sketchybar 2>/dev/null || true
rm -rf ~/.config/sketchybar

# 2. macOS Dock 복원
echo "→ macOS Dock 복원..."
defaults write com.apple.dock autohide -bool false
defaults delete com.apple.dock autohide-delay 2>/dev/null || true
defaults delete com.apple.dock no-bouncing 2>/dev/null || true
killall Dock 2>/dev/null || true

echo ""
echo "=== 제거 완료 ==="
echo "SketchyBar, Hammerspoon, SbarLua 패키지는 수동으로 제거하세요:"
echo "  brew uninstall sketchybar lua"
echo "  brew uninstall --cask hammerspoon"
echo "  rm -rf ~/.local/share/sketchybar_lua"
echo "  rm -rf ~/.hammerspoon"
