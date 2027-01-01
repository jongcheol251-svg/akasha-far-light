# Codex에게 붙여 넣을 글: 챌린지 보스의 새 공격에 나오는 것들

작업 폴더를 `C:\Users\Laptop\게임 제작`으로 연 뒤 붙여 넣는다. 확인 도구가 게임 엔진의 창을 잠깐 여므로, 실행 허락을 물으면 `Godot_v4.8-stable_win64_console.exe`를 허락한다. 유물 그림(`studio/art/codex/prompt-relics-v26.md`)과는 폴더가 달라 함께 맡겨도 된다.

## 1. 처음: 공허의 눈 하나
> 너는 게임 《AKASHA : 먼 빛의 항로》의 모델링 담당이다. 총책임자가 아니다. 이 저장소의 `CLAUDE.md`와 `.claude/`에 적힌 총책임자 역할은 맡지 않는다.
> `studio/modeling/README.md`의 2절, `studio/modeling/map.md`, `studio/modeling/bosses-v26.md`를 끝까지 읽어라. 그다음 `studio/modeling/out/void_god/beside.png`, `out/void_god_2/beside.png`와 이미 합격한 `studio/modeling/out/map/akitsu/`, `out/map/ship/`의 `parts.png`를 직접 눈으로 봐라. 새 물건은 그 보스의 몸에서 나온 것처럼 보여야 한다.
> `studio/modeling/out/map/outer/prop_void_eye.glb` **하나만** 만들어라. 조각의 이름은 `ball`, `pupil`, `lid_up`, `lid_down`이고 글자 하나도 다르면 안 된다.
> **쓰는 곳은 `studio/modeling/out/` 아래뿐이다.** 이미 있는 파일과 `game/`은 읽기만 한다. 커밋, 푸시, 설치, 업로드, 그림을 외부 서비스에 올리는 일은 하지 마라.
> `map.md`의 확인 명령으로 검사하고 `parts.png`를 눈으로 본 뒤 고쳐라. 적어도 세 번은 보고 고친다.
> 끝나면 눈꺼풀을 닫은 모습과 연 모습을 나란히 보여 주고, 자신 없는 부분을 한국어로 짧게 말한 뒤 **내 대답을 기다려라.**

## 2. 눈이 마음에 들면
> 통과다. `bosses-v26.md`의 '순서'대로 이어서 만들어라. **보스 한 명의 묶음이 끝날 때마다 멈추고** 그 묶음의 `parts.png`(세 기체는 `beside.png`와 `look_strike.png`)를 보여 준 뒤 내 대답을 기다려라. 1번의 규칙은 끝까지 그대로다.
> 세 기체(`trinity_wing`, `trinity_arm`, `trinity_leg`)는 `studio/modeling/out/trinity/doll.gd`의 부위를 옮겨 와서 만들고, 트리니티와 나란히 놓아 같은 로봇의 조각으로 보이는지 확인해라.

## 3. 고쳐 달라고 할 때
> `studio/modeling/out/(파일)`의 (고칠 곳)이 (이유)다. 그 부분만 고치고, 바꾸기 전과 후를 견줘 보여 줘라. 다른 것은 건드리지 마라.

## 결과를 받은 뒤
총책임자에게 "새 공격의 그림 검토해 줘"라고 말한다. 묶음 하나만 끝났어도 그것부터 게임에 넣을 수 있다.
