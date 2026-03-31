#!/bin/bash
set -e

echo "=== Space Dock 설치 ==="

# 1. Homebrew 확인
if ! command -v brew &>/dev/null; then
  echo "❌ Homebrew가 필요합니다. https://brew.sh 에서 설치하세요."
  exit 1
fi

# 2. Xcode Command Line Tools 확인
if ! xcode-select -p &>/dev/null; then
  echo "❌ Xcode Command Line Tools가 필요합니다."
  echo "   실행: xcode-select --install"
  exit 1
fi

# 3. SketchyBar 설치
echo "→ SketchyBar 설치..."
brew tap FelixKratz/formulae
brew install sketchybar lua

# 4. Hammerspoon 설치
echo "→ Hammerspoon 설치..."
brew install --cask hammerspoon

# 5. sketchybar-app-font 설치
echo "→ sketchybar-app-font 설치..."
if [ ! -f "$HOME/Library/Fonts/sketchybar-app-font.ttf" ]; then
  curl -sL https://github.com/kvndrsslr/sketchybar-app-font/releases/download/v2.0.28/sketchybar-app-font.ttf \
    -o "$HOME/Library/Fonts/sketchybar-app-font.ttf"
fi

# 6. SbarLua 빌드
echo "→ SbarLua 빌드..."
if [ ! -f "$HOME/.local/share/sketchybar_lua/sketchybar.so" ]; then
  rm -rf /tmp/SbarLua
  git clone https://github.com/FelixKratz/SbarLua.git /tmp/SbarLua
  (cd /tmp/SbarLua && make install)
fi

# 7. 설정 파일 복사
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

copy_or_create_config() {
  local source="$1"
  local target="$2"
  local default_content="$3"

  if [ -f "$source" ]; then
    cp "$source" "$target"
  else
    printf '%s\n' "$default_content" > "$target"
  fi
}

echo "→ SketchyBar 설정 복사..."
mkdir -p ~/.config/sketchybar/items ~/.config/sketchybar/helpers
cp "$SCRIPT_DIR/config/sketchybarrc" ~/.config/sketchybar/
cp "$SCRIPT_DIR/config/init.lua" ~/.config/sketchybar/
cp "$SCRIPT_DIR/config/bar.lua" ~/.config/sketchybar/
cp "$SCRIPT_DIR/config/colors.lua" ~/.config/sketchybar/
copy_or_create_config "$SCRIPT_DIR/config/app_actions.json" ~/.config/sketchybar/app_actions.json '{
  "new": {
    "com.apple.finder": "finder_new_window",
    "com.google.Chrome": "chrome_new_window",
    "com.googlecode.iterm2": "iterm2_new_window"
  },
  "quit": {}
}'
copy_or_create_config "$SCRIPT_DIR/config/ignored_apps.lua" ~/.config/sketchybar/ignored_apps.lua 'return {
}'
copy_or_create_config "$SCRIPT_DIR/config/space_labels.lua" ~/.config/sketchybar/space_labels.lua 'return {
}'
cp "$SCRIPT_DIR/config/items/init.lua" ~/.config/sketchybar/items/
cp "$SCRIPT_DIR/config/items/spaces.lua" ~/.config/sketchybar/items/
cp "$SCRIPT_DIR/config/helpers/app_icons.lua" ~/.config/sketchybar/helpers/
cp "$SCRIPT_DIR/config/helpers/activate.sh" ~/.config/sketchybar/helpers/
cp "$SCRIPT_DIR/config/helpers/set_space_label.sh" ~/.config/sketchybar/helpers/
chmod +x ~/.config/sketchybar/sketchybarrc
chmod +x ~/.config/sketchybar/helpers/activate.sh
chmod +x ~/.config/sketchybar/helpers/set_space_label.sh
printf '%s\n' "$SCRIPT_DIR" > ~/.config/sketchybar/.space_dock_source

echo "→ Hammerspoon 설정 복사..."
mkdir -p ~/.hammerspoon
cp "$SCRIPT_DIR/config/hammerspoon-init.lua" ~/.hammerspoon/init.lua

# 8. hs CLI 동작 확인
echo "→ Hammerspoon hs CLI 확인..."
open -a Hammerspoon
echo "   Hammerspoon 시작 대기 중 (5초)..."
sleep 5

HS_BIN="$(command -v hs 2>/dev/null)" || HS_BIN=""
if [ -z "$HS_BIN" ]; then
  for p in /opt/homebrew/bin/hs /usr/local/bin/hs; do
    [ -x "$p" ] && HS_BIN="$p" && break
  done
fi

if [ -z "$HS_BIN" ]; then
  echo "⚠️  hs CLI를 찾을 수 없습니다."
  echo "   Hammerspoon 메뉴 > Install CLI 를 실행하세요."
else
  HS_OK=$("$HS_BIN" -c 'return "ok"' 2>/dev/null) || HS_OK=""
  if [ "$HS_OK" = "ok" ]; then
    echo "   ✅ hs CLI 정상"
  else
    echo "   ⚠️  hs CLI가 응답하지 않습니다."
    echo "   Hammerspoon 설정에서 hs.ipc를 로드하고 접근성 권한을 확인하세요."
  fi
fi

# 9. macOS Dock 숨기기
echo "→ macOS Dock 숨기기..."
defaults write com.apple.dock autohide -bool true
defaults write com.apple.dock autohide-delay -float 1000
defaults write com.apple.dock no-bouncing -bool true
killall Dock 2>/dev/null || true

# 10. 서비스 시작
echo "→ SketchyBar 시작..."
brew services start sketchybar 2>/dev/null || brew services restart sketchybar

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
