# Godot 작업 방법

- 버전: 4.8 안정판(표준판, GDScript). 버전은 총책임자의 결정 없이 올리지 않는다.
- 게임 프로젝트는 `game/` 폴더에 둔다.
- 명령줄 실행 파일: `C:\Users\Laptop\Tools\Godot\Godot_v4.8-stable_win64_console.exe` (아래에서 `$godot`)

## 명령 (PowerShell)
- 에셋 불러오기와 오류 확인: `& $godot --headless --path game --import`
- 화면 없이 스크립트 실행: `& $godot --headless --path game --script res://경로.gd`
- 게임 실행: `& $godot --path game`

화면 없는 스크립트는 반드시 `quit()`으로 끝내고, 실패하면 0이 아닌 값으로 종료한다. 종료 코드뿐 아니라 출력에 `ERROR`가 있는지도 확인한다.

## 규칙
- 변수와 함수에는 자료형을 적는다.
- 이동과 전투 판정은 `_physics_process`에서 처리한다.
- `.godot/` 폴더는 자동 생성물이므로 Git에 넣지 않는다. `.uid`와 `.import` 파일은 넣는다.
- 4.8은 새 버전이다. 확실하지 않은 기능은 추측하지 말고 작은 실행으로 확인한다.
