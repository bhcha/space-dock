# Space Dock

macOS Space별 앱 아이콘 Dock.

이 문서는 사용자 기준 설치, 사용, 운영 방법만 다룬다.

## 기능

- 현재 Space의 앱만 하단 Dock에 표시
- 앱 hover 시 이름과 창 개수 표시
- 좌클릭으로 앱 활성화
- 우클릭 메뉴
  - 새 윈도우
  - 숨기기
  - 종료
- 왼쪽 Space 배지 표시
  - 번호 + 수동 라벨
  - 클릭해서 라벨 수정
- 창 스냅 단축키
  - `ctrl+alt+←`
  - `ctrl+alt+→`
  - `ctrl+alt+↑`

## 요구사항

- macOS Ventura 13 이상 권장
- Homebrew
- Xcode Command Line Tools
- Hammerspoon 접근성 권한

## 설치

```bash
./setup.sh
```

설치 스크립트가 수행하는 작업:

- `sketchybar`, `lua` 설치
- `Hammerspoon` 설치
- `sketchybar-app-font` 설치
- `SbarLua` 빌드
- 설정 파일을 `~/.config/sketchybar/`에 복사
- Hammerspoon 설정을 `~/.hammerspoon/init.lua`로 복사
- macOS Dock 자동 숨김 설정
- SketchyBar 서비스 시작

주의:

- `새 윈도우` 기능은 `hs` CLI가 있어야 가장 안정적이다.
- 설치 중 `hs` CLI가 없다는 메시지가 나오면 Hammerspoon 메뉴에서 `Install CLI`를 실행하면 된다.

## 사용

### Dock

- hover: 앱 이름 표시
- hover 시 `(N)`: 해당 앱 창 개수
- 좌클릭: 앱 활성화
- 우클릭: 메뉴 열기

### Space 배지

- 왼쪽 배지를 클릭하면 현재 Space 라벨을 수정할 수 있다.
- 라벨 데이터는 `config/space_labels.lua`와 `~/.config/sketchybar/space_labels.lua`에 저장된다.

### 창 스냅

- `ctrl+alt+←`: 왼쪽 절반
- `ctrl+alt+→`: 오른쪽 절반
- `ctrl+alt+↑`: 최대화

## 자주 쓰는 명령

```bash
sketchybar --reload
sketchybar --query bar
sketchybar --query space_num
sketchybar --query dock.0
tail -f /tmp/sketchybar_click.log
```

Hammerspoon 리로드:

```bash
hs -c "hs.reload()"
```

## 운영 스크립트

- `setup.sh`: 설치
- `restore.sh`: Dock/설정 복원

## 문제 해결

### 배지가 `?`로 보일 때

리로드 직후 Space 이벤트를 아직 못 받으면 잠깐 `?`로 보일 수 있다. 보통 Space 이동이나 포커스 변경 후 정상화된다.

### `새 윈도우`가 안 될 때

- Hammerspoon 접근성 권한 확인
- `hs` CLI 설치 여부 확인
- 앱이 `Cmd+N`을 지원하는지 확인

### 특정 앱이 Dock에 남을 때

보조 앱이나 시스템 앱은 코드에서 예외 처리할 수 있다. 현재 `System Events`, `Flameshot`은 기본 제외 대상이다.

## 개발 문서

구현 구조와 내부 동작은 [CLAUDE.md](/Users/chabh/workspace/space-dock/CLAUDE.md)에 정리한다.
`./scripts/ignore-apps`로 현재 Space 앱 목록을 보고 도크에서 제외할 앱을 토글할 수 있습니다. 번호를 공백으로 입력하면 `config/ignored_apps.lua`와 런타임 설정이 함께 갱신되고 `sketchybar`가 리로드됩니다.

`./scripts/app-actions`로 현재 Space 앱의 `새 윈도우` 전략을 지정할 수 있습니다. 앱 번호를 고르고 전략을 선택하면 `config/app_actions.json`과 런타임 설정이 함께 갱신됩니다.
