# Space Dock Developer Notes

이 문서는 현재 코드 기준 개발자용 구조/구현 문서다.

## 아키텍처

현재 구현은 아래 조합으로 동작한다.

- SketchyBar: 바, 이벤트, 렌더링
- SbarLua: Lua 설정 엔트리포인트
- AppleScript / System Events: 앱 활성화, 숨김, 종료, 창 개수 조회
- Hammerspoon: 창 스냅, `새 윈도우` 보조

## 소스 구조

```text
config/
├── sketchybarrc
├── init.lua
├── bar.lua
├── colors.lua
├── space_labels.lua
├── items/
│   ├── init.lua
│   └── spaces.lua
└── helpers/
    ├── activate.sh
    ├── app_icons.lua
    └── set_space_label.sh
```

## 런타임 구조

```text
~/.config/sketchybar/
~/.hammerspoon/init.lua
~/.local/share/sketchybar_lua/
```

`setup.sh`는 현재 소스 디렉토리를 `~/.config/sketchybar/.space_dock_source`에 기록한다.  
`set_space_label.sh`는 이 값을 사용해 가능하면 소스와 런타임 `space_labels.lua`를 같이 갱신한다.

## 핵심 파일

### `config/items/spaces.lua`

핵심 상태와 렌더링 로직.

주요 책임:

- Dock 아이템 풀 생성
- hover 툴팁 / 확대 애니메이션
- 좌클릭 / 우클릭 메뉴
- Space별 앱 목록 병합
- 최소화/숨김 창 개수 보정
- 포커스 앱 하이라이트
- 왼쪽 Space 배지 렌더링

핵심 상태:

- `dock_app_names`
- `dock_app_counts`
- `current_space`
- `space_apps`
- `focused_app`
- `popup_modes`

### `config/helpers/activate.sh`

앱 제어 스크립트.

- 기본: AppleScript로 앱 활성화, 최소화 복원
- `__quit__`: 종료
- `__hide__`: 숨기기
- `__new__`: `hs -c` 기반 새 윈도우

### `config/helpers/set_space_label.sh`

Space 라벨 편집 스크립트.

- AppleScript dialog 표시
- `space_labels.lua` 업데이트
- SketchyBar 리로드

### `config/helpers/app_icons.lua`

앱 이름 → `sketchybar-app-font` 아이콘 매핑.

특징:

- 영문/한국어 앱 이름 일부 포함
- 미등록 앱은 `:default:`로 fallback

### `config/space_labels.lua`

수동 Space 라벨 데이터.

예:

```lua
return {
  [1] = "작업",
  [2] = "브라우징",
}
```

## 이벤트 흐름

### `space_windows_change`

- 앱 목록 수신
- 기존 Space 상태와 병합
- 사라진 앱은 프로세스가 아직 살아 있으면 `0`개 창 상태로 유지
- 현재 Space면 `render_dock()` 호출

### `space_change`

- 현재 구현은 `display-1` 값을 현재 Space로 사용
- `space_num` 배지 갱신

### `front_app_switched`

- `focused_app` 갱신
- 현재 Dock에서 포커스 색상 업데이트
- 시스템성 예외 앱은 무시

## 창 개수 보정

hover 툴팁의 `(N)`은 `space_windows_change` 값만 쓰지 않는다.

보정 방식:

- `get_process_window_count(app_name)` 호출
- `System Events`로 실제 창 수 조회
- `math.max(space_event_count, process_window_count)` 사용

이유:

- 최소화/숨김 창이 있어도 개수를 유지해야 함
- Electron 계열 앱의 최소화 판별이 불안정함

## 예외 앱 처리

`ignored_apps`:

- `System Events`
- `시스템 이벤트`
- `Flameshot`
- `flameshot`

적용 위치:

- 렌더링 제외
- Space 병합 제외
- 포커스 하이라이트 제외

## UI 구조

### 왼쪽 Space 배지

- `space_num` 단일 item
- `space_badge` bracket 배경
- 현재 연필 아이콘은 제거됨
- 배지 클릭 시 라벨 편집

### 가운데 Dock

- `dock.0` ~ `dock.29`
- `dock.N.tooltip`
- `dock.N.new`
- `dock.N.hide`
- `dock.N.quit`
- `dock.sep`

## 설치 스크립트 메모

`setup.sh`는:

- `sketchybar`, `lua`, `Hammerspoon` 설치
- app font 설치
- SbarLua 빌드
- 설정 복사
- Hammerspoon CLI 상태 확인
- Dock 자동 숨김 설정
- SketchyBar 서비스 시작

주의:

- 현재 핵심 활성화는 AppleScript 기반이지만 `새 윈도우`는 `hs` CLI 의존
- 따라서 설치 검증과 런타임 의존성이 완전히 일치하진 않음

## 디버깅

로그:

- `/tmp/sketchybar_click.log`

자주 쓰는 명령:

```bash
sketchybar --query bar
sketchybar --query space_num
sketchybar --query dock.0
sketchybar --reload
hs -c "hs.reload()"
```

## 현재 제약

- `display-1` 기준 Space 판별
- `hs` CLI 없으면 `새 윈도우` 기능 불완전
- AppleScript / 접근성 권한에 민감
- 런타임 설정과 소스 설정이 어긋날 수 있음
- 이미지 아이콘 렌더링보다 텍스트/기본 item 렌더링이 더 안정적이었음
도크에서 항상 제외할 앱은 [ignored_apps.lua](/Users/chabh/workspace/space-dock/config/ignored_apps.lua)에서 관리합니다. 빠른 운영용 CLI는 [scripts/ignore-apps](/Users/chabh/workspace/space-dock/scripts/ignore-apps)이며, 현재 Space 앱 목록에서 번호 선택으로 ignore 상태를 토글하고 저장 후 `sketchybar --reload`를 실행합니다.

앱별 `새 윈도우` 예외 처리는 [app_actions.json](/Users/chabh/workspace/space-dock/config/app_actions.json)에서 관리합니다. 운영용 CLI는 [scripts/app-actions](/Users/chabh/workspace/space-dock/scripts/app-actions)이며, 현재 Space 앱 기준으로 bundle id와 현재 전략을 보여주고 선택한 전략을 source/runtime 설정에 같이 씁니다.
