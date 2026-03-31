#!/bin/bash
set -e

echo "=== Space Dock 복원 ==="

# 1. SketchyBar 중지
echo "→ SketchyBar 중지..."
brew services stop sketchybar 2>/dev/null || true
killall sketchybar 2>/dev/null || true

# 2. Hammerspoon 종료
echo "→ Hammerspoon 종료..."
osascript -e 'tell application "Hammerspoon" to quit' 2>/dev/null || true

# 3. 설정 파일 제거
echo "→ 설정 파일 제거..."
rm -rf ~/.config/sketchybar
rm -rf ~/.hammerspoon
rm -rf ~/.local/share/sketchybar_lua
rm -f ~/Library/Fonts/sketchybar-app-font.ttf

# 4. macOS Dock 복원
echo "→ macOS Dock 복원..."
defaults write com.apple.dock autohide -bool false
defaults delete com.apple.dock autohide-delay 2>/dev/null || true
defaults delete com.apple.dock no-bouncing 2>/dev/null || true
killall Dock 2>/dev/null || true

echo ""
echo "=== 복원 완료 ==="
echo "Homebrew 패키지를 제거하려면:"
echo "  brew uninstall sketchybar lua"
echo "  brew uninstall --cask hammerspoon"
