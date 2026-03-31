#!/bin/bash
set -e

echo "=== Space Dock 설치 ==="

# 1. Homebrew 확인
if ! command -v brew &>/dev/null; then
  echo "❌ Homebrew가 필요합니다. https://brew.sh 에서 설치하세요."
  exit 1
fi

# 2. SketchyBar 설치
echo "→ SketchyBar 설치..."
brew tap FelixKratz/formulae 2>/dev/null
brew install sketchybar lua 2>/dev/null || true

# 3. Hammerspoon 설치
echo "→ Hammerspoon 설치..."
brew install --cask hammerspoon 2>/dev/null || true

# 4. sketchybar-app-font 설치
echo "→ sketchybar-app-font 설치..."
if [ ! -f "$HOME/Library/Fonts/sketchybar-app-font.ttf" ]; then
  curl -sL https://github.com/kvndrsslr/sketchybar-app-font/releases/download/v2.0.28/sketchybar-app-font.ttf \
    -o "$HOME/Library/Fonts/sketchybar-app-font.ttf"
fi

# 5. SbarLua 빌드
echo "→ SbarLua 빌드..."
if [ ! -f "$HOME/.local/share/sketchybar_lua/sketchybar.so" ]; then
  rm -rf /tmp/SbarLua
  git clone https://github.com/FelixKratz/SbarLua.git /tmp/SbarLua
  cd /tmp/SbarLua && make install
  cd -
fi

# 6. 설정 파일 복사
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "→ SketchyBar 설정 복사..."
mkdir -p ~/.config/sketchybar/items ~/.config/sketchybar/helpers
cp "$SCRIPT_DIR/config/sketchybarrc" ~/.config/sketchybar/
cp "$SCRIPT_DIR/config/init.lua" ~/.config/sketchybar/
cp "$SCRIPT_DIR/config/bar.lua" ~/.config/sketchybar/
cp "$SCRIPT_DIR/config/colors.lua" ~/.config/sketchybar/
cp "$SCRIPT_DIR/config/items/init.lua" ~/.config/sketchybar/items/
cp "$SCRIPT_DIR/config/items/spaces.lua" ~/.config/sketchybar/items/
cp "$SCRIPT_DIR/config/helpers/app_icons.lua" ~/.config/sketchybar/helpers/
cp "$SCRIPT_DIR/config/helpers/activate.sh" ~/.config/sketchybar/helpers/
chmod +x ~/.config/sketchybar/sketchybarrc
chmod +x ~/.config/sketchybar/helpers/activate.sh

echo "→ Hammerspoon 설정 복사..."
mkdir -p ~/.hammerspoon
cp "$SCRIPT_DIR/config/hammerspoon-init.lua" ~/.hammerspoon/init.lua

# 7. macOS Dock 숨기기
echo "→ macOS Dock 숨기기..."
defaults write com.apple.dock autohide -bool true
defaults write com.apple.dock autohide-delay -float 1000
defaults write com.apple.dock no-bouncing -bool true
killall Dock 2>/dev/null || true

# 8. 서비스 시작
echo "→ SketchyBar 시작..."
brew services start sketchybar 2>/dev/null || brew services restart sketchybar

echo "→ Hammerspoon 시작..."
open -a Hammerspoon

echo ""
echo "=== 설치 완료 ==="
echo ""
echo "⚠️  Hammerspoon에 접근성 권한을 부여하세요:"
echo "   시스템 설정 > 개인정보 보호 및 보안 > 손쉬운 사용 > Hammerspoon 허용"
echo ""
echo "단축키:"
echo "  ctrl+alt+←  왼쪽 절반"
echo "  ctrl+alt+→  오른쪽 절반"
echo "  ctrl+alt+↑  최대화"
