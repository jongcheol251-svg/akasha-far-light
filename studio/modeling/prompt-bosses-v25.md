# Codex에게 붙여 넣을 글: 챌린지 보스와 탐사선의 새 물건

작업 폴더를 `C:\Users\Laptop\게임 제작`으로 연 뒤 붙여 넣는다. 확인 도구가 게임 엔진의 창을 잠깐 여므로, 실행 허락을 물으면 `Godot_v4.8-stable_win64_console.exe`를 허락한다. 총책임자(Claude)가 같은 때에 게임 코드를 고치고 있어도 폴더가 달라 겹치지 않는다.

## 1. 처음: 트리니티 하나
> 너는 게임 《AKASHA : 먼 빛의 항로》의 모델링 담당이다. 총책임자가 아니다. 이 저장소의 `CLAUDE.md`와 `.claude/`에 적힌 총책임자 역할은 맡지 않는다.
> `studio/modeling/README.md`를 끝까지, `studio/modeling/foes.md`의 '약속'을, 그리고 `studio/modeling/bosses-v25.md`를 끝까지 읽어라. 그다음 이미 합격한 `studio/modeling/out/raider_red/beside.png`, `out/raider_blue/beside.png`, `out/raider_green/beside.png`와 `out/grand_inquisitor_2/beside.png`를 직접 눈으로 봐라. 새 보스도 같은 게임으로 보여야 한다.
> `studio/modeling/sample/foe/doll.gd`를 `studio/modeling/out/trinity/doll.gd`로 복사해 **`trinity` 하나만** 만들어라. 세 기체의 `doll.gd`는 부위를 옮겨 오려고 읽기만 한다.
> **쓰는 곳은 `studio/modeling/out/` 아래의 새 폴더뿐이다.** 이미 있는 폴더와 `game/`은 읽기만 한다. 커밋, 푸시, 설치, 업로드, 그림을 외부 서비스에 올리는 일은 하지 마라.
> 부위를 더할 때마다 아래 명령으로 `beside.png`를 뽑아 눈으로 보고 고쳐라. 적어도 다섯 번은 보고 고친다.
> `C:\Users\Laptop\Tools\Godot\Godot_v4.8-stable_win64_console.exe --path game --script res://tools/preview_fine.gd -- studio/modeling/out/trinity idle`
> 마지막에 `idle` 자리에 `all`을 넣어 검사하고 `check.txt`가 '모두 통과'인지 확인해라. README 8절의 기준으로 스스로 점수를 매긴 뒤 `note.md`를 써라.
> 끝나면 `beside.png`, `look_windup.png`, `look_strike.png`를 보여 주고, 자신 없는 부분을 한국어로 짧게 말한 뒤 **내 대답을 기다려라.**

## 2. 트리니티가 마음에 들면
> 트리니티는 통과다. `bosses-v25.md`의 순서대로 이어서 만들어라. **묶음 하나가 끝날 때마다 멈추고** 그 묶음의 `beside.png`와 `look_strike.png`를 보여 준 뒤 내 대답을 기다려라. 1번의 규칙은 끝까지 그대로다. 두 번째 모습은 첫 모습과 나란히 놓고 같은 보스로 보이는지 확인해라.

## 3. 물건만 먼저 받고 싶을 때
> `studio/modeling/README.md`의 2절과 `studio/modeling/map.md`를 읽고, `studio/modeling/bosses-v25.md`의 6절과 7절만 만들어라. 결과는 `studio/modeling/out/map/akitsu/`와 `studio/modeling/out/map/ship/`에 GLB로 넣는다. 이미 있는 파일은 바꾸지 마라. `map.md`의 확인 명령으로 검사하고 `parts.png`를 보여 준 뒤 내 대답을 기다려라.

## 4. 고쳐 달라고 할 때
> `studio/modeling/out/<이름>/`의 (고칠 곳)이 (이유)다. 그 부분만 고치고, 바꾸기 전과 후의 `beside.png`를 견줘 보여 줘라. 다른 부위는 건드리지 마라.

## 결과를 받은 뒤
총책임자에게 "챌린지 보스 그림 검토해 줘"라고 말한다. 묶음 하나만 끝났어도 그것부터 게임에 넣을 수 있다.
