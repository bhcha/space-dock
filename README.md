# Space Dock

데스크탑별 일관된 프로젝트 관리를 위한 macOS Space Dock.

현재 Space의 앱만 하단에 표시하고, Space별 라벨과 앱 액션을 함께 관리해 작업 맥락을 분리합니다.

## Features

- **Space-Aware Dock** — 현재 Space의 앱만 하단 Dock에 표시
- **Project-Oriented Spaces** — Space 번호와 수동 라벨로 데스크탑 목적을 명확하게 구분
- **Fast App Actions** — 좌클릭 활성화, 우클릭 메뉴로 새 윈도우, 숨기기, 종료
- **Editable Space Labels** — 왼쪽 Space 배지를 클릭해 라벨 즉시 수정
- **Ignore List Control** — 현재 Space 기준 CLI로 Dock에서 제외할 앱 토글
- **Per-App New Window Strategy** — 앱별 `새 윈도우` 전략을 CLI로 관리
- **Window Snap Hotkeys** — Hammerspoon 기반 좌우 분할, 최대화 단축키 제공

## Architecture

```text
space-dock/
├── config/
│   ├── sketchybarrc
│   ├── init.lua
│   ├── bar.lua
│   ├── colors.lua
│   ├── app_actions.json
│   ├── ignored_apps.lua
│   ├── space_labels.lua
│   ├── hammerspoon-init.lua
│   ├── items/
│   │   ├── init.lua
│   │   └── spaces.lua
│   └── helpers/
│       ├── activate.sh
│       ├── app_icons.lua
│       └── set_space_label.sh
├── scripts/
│   ├── app-actions
│   └── ignore-apps
├── setup.sh
├── restore.sh
└── CLAUDE.md
```

| 구성 | 역할 |
|------|------|
| **SketchyBar** | 하단 바 렌더링, Space 이벤트 구독, Dock UI |
| **SbarLua** | Lua 기반 상태 관리와 렌더링 로직 |
| **Hammerspoon** | 창 스냅 단축키, 팝업 닫힘 보조 |
| **AppleScript / System Events** | 앱 활성화, 숨기기, 종료, 일부 앱 액션 처리 |

## Quick Start

```bash
# 설치
./setup.sh

# 복원
./restore.sh

# SketchyBar 리로드
sketchybar --reload
```

설치 후 확인할 것:

- `Hammerspoon` 접근성 권한 허용
- `hs` CLI 응답 확인
- Space 전환 시 현재 Space 앱만 Dock에 표시되는지 확인

## Workflow

```text
1. Space를 용도별로 나눈다          → 작업 / 브라우징 / 문서 / 메신저
2. 왼쪽 배지를 클릭해 라벨을 지정한다
3. 각 Space에서 필요한 앱만 실행한다
4. Dock에서 자주 쓰는 앱을 좌클릭/우클릭으로 제어한다
5. 보조 앱은 ignore 목록에 넣어 Dock를 정리한다
6. 앱별 새 윈도우 전략이 필요하면 CLI로 설정한다
```

## Configuration

### Space Labels

Space 라벨은 [space_labels.lua](/Users/chabh/workspace/space-dock/config/space_labels.lua) 에 저장됩니다.

```lua
return {
  [1] = "작업",
  [2] = "브라우징",
}
```

라벨이 없으면 Dock에는 `Untitled`로 표시됩니다.

### Ignored Apps

Dock에서 항상 제외할 앱은 [ignored_apps.lua](/Users/chabh/workspace/space-dock/config/ignored_apps.lua) 에 저장됩니다.

```lua
return {
  ["Flameshot"] = true,
  ["System Events"] = true,
}
```

### App Actions

앱별 `새 윈도우` 전략은 [app_actions.json](/Users/chabh/workspace/space-dock/config/app_actions.json) 에 저장됩니다.

```json
{
  "new": {
    "com.google.Chrome": "chrome_new_window",
    "com.googlecode.iterm2": "iterm2_new_window",
    "com.apple.finder": "finder_new_window"
  },
  "quit": {}
}
```

설정 파일이 없어도 `setup.sh`가 기본값을 생성합니다.

## CLI Tools

### Ignore Apps

현재 Space에 잡힌 앱만 보여주고, Dock에서 제외할 앱을 토글합니다.

```bash
./scripts/ignore-apps
```

동작:

- 현재 Space 앱 목록 표시
- 번호 선택으로 ignore 상태 토글
- source/runtime 설정 동시 갱신
- `sketchybar --reload` 자동 실행

### App Actions

현재 Space 앱의 `새 윈도우` 전략을 설정합니다.

```bash
./scripts/app-actions
```

동작:

- 현재 Space 앱 목록 표시
- bundle id와 현재 전략 표시
- 번호 선택 후 전략 저장
- source/runtime 설정 동시 갱신

## Usage

### Dock

- hover: 앱 이름 표시
- 좌클릭: 앱 활성화
- 우클릭: 컨텍스트 메뉴 열기
  - `새 윈도우`
  - `숨기기`
  - `종료`

### Space Badge

- 왼쪽 배지: 현재 Space 번호 + 라벨
- 배지 클릭: 현재 Space 라벨 편집

### Window Snap

- `ctrl+alt+←`: 왼쪽 절반
- `ctrl+alt+→`: 오른쪽 절반
- `ctrl+alt+↑`: 최대화

## Development

```bash
# 문법 확인
bash -n setup.sh
bash -n restore.sh
bash -n scripts/ignore-apps
bash -n scripts/app-actions
luac -p config/items/spaces.lua

# Hammerspoon 리로드
hs -c "hs.reload()"

# 상태 확인
sketchybar --query bar
sketchybar --query space_num
sketchybar --query dock.0
```

런타임 경로:

```text
~/.config/sketchybar/
~/.hammerspoon/init.lua
~/.local/share/sketchybar_lua/
```

## Troubleshooting

### 설치 후 설정 파일이 없어도 되나

됩니다. `setup.sh`는 아래 파일이 없으면 자동 생성합니다.

- `app_actions.json`
- `ignored_apps.lua`
- `space_labels.lua`

### 특정 앱이 Dock에 남을 때

보조 앱이나 시스템 앱은 `ignored_apps.lua`에 추가합니다. 빠른 변경은 `./scripts/ignore-apps`를 사용하면 됩니다.

### `새 윈도우`가 앱마다 다르게 동작할 때

앱마다 지원하는 AppleScript/단축키 경로가 달라서 예외 전략이 필요할 수 있습니다. `./scripts/app-actions`로 앱별 전략을 지정하면 됩니다.

### 컨텍스트 메뉴 동작이 이상할 때

아래를 순서대로 확인합니다.

- `Hammerspoon` 접근성 권한
- `hs -c 'return "ok"'`
- `sketchybar --reload`

로그:

```bash
tail -f /tmp/sketchybar_click.log
tail -f /tmp/space_dock_helper.log
```

## Notes

배포 기준 문서는 이 `README.md` 하나를 기준으로 유지합니다.
