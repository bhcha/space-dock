# Space Dock — macOS 데스크탑별 Dock 구현 가이드

## 목표

macOS Mission Control의 데스크탑(Space)별로 **현재 Space에서 실행 중인 앱 아이콘만** 표시하는 Dock을 구현한다.

---

## 기술 스택

| 도구 | 역할 | 필수 여부 |
|------|------|----------|
| **SketchyBar** | 커스텀 바 (Dock 대체) | 필수 |
| **sketchybar-app-font** | 앱 아이콘 폰트 | 권장 |
| **yabai** 또는 **AeroSpace** | Space 클릭 전환 | 선택 |

### 왜 SketchyBar인가?

- macOS Ventura(13.0)부터 **`space_windows_change`** 내장 이벤트로 yabai 없이 Space별 앱 감지 가능
- `position=bottom`으로 하단 Dock 위치에 배치 가능
- 앱 아이콘 표시, 클릭-포커스 모두 지원
- 오픈소스, 무료

---

## 핵심 개념

### SketchyBar 내장 이벤트 (yabai 불필요)

| 이벤트 | 발생 시점 | `$INFO` 데이터 |
|--------|----------|----------------|
| `space_change` | Space 이동 시 | 활성 Space 정보 (JSON) |
| `space_windows_change` | Space 내 창 생성/소멸 시 | `{ "space": 1, "apps": { "Safari": 2, "Terminal": 1 } }` |
| `front_app_switched` | 포커스 앱 변경 시 | 앱 이름 문자열 |

### 동작 흐름

```
[사용자 Space 이동 or 앱 실행/종료]
        │
        ▼
SketchyBar 이벤트 발생 (space_windows_change)
        │
        ▼
스크립트가 $INFO에서 현재 Space의 앱 목록 파싱
        │
        ▼
해당 앱들의 아이콘만 바에 표시
(다른 Space의 앱은 표시하지 않음)
```

---

## 설치

### 1. SketchyBar

```bash
brew tap FelixKratz/formulae
brew install sketchybar
```

### 2. sketchybar-app-font (앱 아이콘)

```bash
curl -L https://github.com/kvndrsslr/sketchybar-app-font/releases/download/v2.0.28/sketchybar-app-font.ttf -o $HOME/Library/Fonts/sketchybar-app-font.ttf
```

### 3. 서비스 시작

```bash
brew services start sketchybar
```

설정 파일 위치: `~/.config/sketchybar/sketchybarrc`

---

## 구현 가이드

### 설정 파일 구조

```
~/.config/sketchybar/
├── sketchybarrc          # 메인 설정
├── plugins/
│   ├── space_apps.sh     # Space별 앱 아이콘 표시 스크립트
│   └── app_click.sh      # 앱 클릭 시 포커스 전환
└── items/
    └── spaces.sh         # Space 아이템 정의
```

### 바 기본 설정 (하단 Dock 스타일)

```bash
# sketchybarrc
sketchybar --bar \
    position=bottom \
    height=48 \
    color=0xff1e1e2e \
    shadow=on \
    sticky=on
```

### Space별 앱 아이콘 표시

`space_windows_change` 이벤트를 구독하여 현재 Space의 앱만 표시:

```bash
# plugins/space_apps.sh
#!/bin/bash

# $INFO 예시: { "space": 1, "apps": { "Safari": 2, "Terminal": 1 } }
CURRENT_APPS=$(echo "$INFO" | jq -r '.apps | keys[]')

# 기존 아이템 제거 후 현재 Space 앱만 추가
sketchybar --remove '/app\..*/'

INDEX=0
while IFS= read -r APP; do
    [ -z "$APP" ] && continue
    sketchybar --add item "app.$INDEX" center \
        --set "app.$INDEX" \
            icon.font="sketchybar-app-font:Regular:32.0" \
            icon="$APP" \
            image="app.$APP" \
            image.scale=0.8 \
            click_script="open -a '$APP'"
    INDEX=$((INDEX + 1))
done <<< "$CURRENT_APPS"
```

### 이벤트 구독

```bash
# sketchybarrc에 추가
sketchybar --add event space_apps_change space_windows_change
sketchybar --add item space_apps center \
    --subscribe space_apps space_windows_change space_change \
    --set space_apps script="~/.config/sketchybar/plugins/space_apps.sh"
```

---

## SketchyBar 기능 범위

### 가능한 것

| 기능 | 구현 방법 |
|------|----------|
| 현재 Space 실행 앱만 표시 | `space_windows_change` 이벤트 (내장) |
| 앱 실행/종료 시 자동 반영 | 동일 이벤트 자동 발생 |
| 앱 아이콘 표시 | `image=app.AppName` 또는 app-font |
| 아이콘 클릭 → 앱 포커스 | `click_script="open -a 'AppName'"` |
| 하단 바 배치 | `position=bottom` |
| 포커스된 앱 하이라이트 | `front_app_switched` 이벤트 구독 |
| 마우스 호버 효과 | `mouse.entered` / `mouse.exited` 이벤트 |
| 팝업 메뉴 | `popup` 기능 내장 |
| 애니메이션 | 내장 애니메이션 시스템 |

### 불가능한 것

| 기능 | 이유 |
|------|------|
| 드래그앤드롭 아이콘 재배치 | 미지원 |
| 우클릭 네이티브 컨텍스트 메뉴 | Dock 수준 메뉴 불가 |
| Space 번호 클릭으로 Space 전환 | macOS 공개 API 없음 (yabai/AeroSpace 필요) |
| Dock의 최소화 윈도우 복원 | 미지원 |

---

## 참고 자료

| 자료 | URL |
|------|-----|
| SketchyBar GitHub | https://github.com/FelixKratz/SketchyBar |
| SketchyBar 공식 문서 | https://felixkratz.github.io/SketchyBar |
| Felix Kratz dotfiles (참고 설정) | https://github.com/FelixKratz/dotfiles |
| sketchybar-app-font | https://github.com/kvndrsslr/sketchybar-app-font |
| yabai (선택) | https://github.com/koekeishiya/yabai |
| AeroSpace (선택, SIP 불필요) | https://github.com/nikitabobko/AeroSpace |

### 참고 이슈/토론

- [#435 Native Window Events](https://github.com/FelixKratz/SketchyBar/issues/435) — `space_windows_change` 구현
- [#287 yabai 없이 동작하는가?](https://github.com/FelixKratz/SketchyBar/discussions/287) — 단독 동작 확인
- [#547 Dock 대체 가능한가?](https://github.com/FelixKratz/SketchyBar/discussions/547) — Dock 대체 논의

---

## 시스템 요구사항

- **macOS Ventura (13.0) 이상** — `space_windows_change` 이벤트 필요
- Homebrew
- SIP 변경 불필요 (SketchyBar 단독 사용 시)
