# Space Dock

macOS Space별 앱 아이콘 Dock. SketchyBar + Hammerspoon 기반.

## 기술 스택

| 도구 | 역할 | 설정 경로 |
|------|------|----------|
| **SketchyBar** | 하단 바 (앱 아이콘 표시) | `~/.config/sketchybar/` |
| **SbarLua** | SketchyBar Lua 바인딩 | `~/.local/share/sketchybar_lua/` |
| **Hammerspoon** | 윈도우 스냅 + 앱 활성화/종료/최소화 판별 | `~/.hammerspoon/init.lua` |
| **sketchybar-app-font** | 앱 아이콘 폰트 | `~/Library/Fonts/sketchybar-app-font.ttf` |

## 설정 파일 구조

```
~/.config/sketchybar/
├── sketchybarrc          # 엔트리포인트 (Lua)
├── init.lua              # bar, items 로드
├── bar.lua               # 바 외관 (position=bottom, height=48)
├── colors.lua            # 색상 팔레트
├── items/
│   ├── init.lua          # 아이템 로더
│   └── spaces.lua        # 핵심 로직 (Space별 앱 표시)
└── helpers/
    ├── activate.sh       # 앱 활성화/종료/숨기기/새윈도우
    └── app_icons.lua     # 앱 이름 → 아이콘 매핑

~/.hammerspoon/
└── init.lua              # 윈도우 스냅 (ctrl+alt+방향키)
```

## 현재 기능

### 핵심
- 현재 Space에서 실행 중인 앱 아이콘만 하단 바에 표시
- Space 전환 시 아이콘 자동 갱신 (아이템 풀 방식, 깜빡임 없음)
- 포커스된 앱 하이라이트 (파란색)
- 최소화된 앱 회색 표시 + 구분선
- 닫기/종료된 앱은 바에서 제거

### 클릭/메뉴
- **좌클릭**: 앱 활성화 (현재 Space 윈도우만 포커스, 최소화 복원, 윈도우 없으면 새 윈도우 생성)
- **우클릭**: 팝업 메뉴 (새 윈도우 / 숨기기 / 종료) — 호버 효과, 클릭 시 자동 닫힘, 중복 팝업 방지
- activate.sh 접두사: `__new__`, `__quit__`, `__hide__`

### UI
- **Space 번호**: 바 왼쪽에 표시
- **호버 툴팁**: 마우스 올리면 앱 이름 popup 표시
- **호버 확대**: 아이콘 32→42pt 애니메이션
- **윈도우 개수**: 2개 이상이면 배지 표시 (빨간 배지, 음수 padding으로 아이콘 우상단 겹침)

### 윈도우 관리 (Hammerspoon)
- `ctrl+alt+←`: 왼쪽 절반
- `ctrl+alt+→`: 오른쪽 절반
- `ctrl+alt+↑`: 최대화
- 하단 48px gap 확보

## macOS 설정 변경사항

- Dock 자동숨김 + autohide-delay 1000초 (사실상 안 뜸)

## 디버깅

### 로그 파일
| 파일 | 내용 |
|------|------|
| `/tmp/sketchybar_click.log` | 클릭 이벤트, Space 전환, 포커스 변경 (현재 활성화됨) |

### 주요 디버깅 명령
```bash
# 바 상태 확인
sketchybar --query bar

# 특정 아이템 확인
sketchybar --query dock.0

# 모든 dock 아이템 목록
sketchybar --query bar | python3 -c "import sys,json;[print(i) for i in json.load(sys.stdin).get('items',[]) if i.startswith('dock.')]"

# SketchyBar 리로드
sketchybar --reload

# Hammerspoon 리로드
hs -c "hs.reload()"

# 앱 윈도우 상태 확인
hs -c "local app = hs.application.get('앱이름'); if app then print('visible:', #app:visibleWindows(), 'all:', #app:allWindows()) end"
```

## 알려진 이슈

- **우클릭 시 가끔 다른 Space로 전환됨**: 옵시디언 등에서 간헐 발생. `/tmp/sketchybar_click.log`로 추적 중.
- **Electron 앱 `isMinimized()` 신뢰 불가**: `visibleWindows()` 비교 방식으로 우회.
- **한국어 앱 이름**: `space_windows_change`가 한국어 이름(메모, 미리보기 등)을 줌. `app_icons.lua`에 매핑 필요.

## 프로젝트 디렉토리

`config/` 폴더에 모든 설정 파일의 복사본을 유지한다. 변경 시 `~/.config/sketchybar/`와 `config/` 양쪽 동기화 필요.
