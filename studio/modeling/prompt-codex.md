# Codex에게 붙여 넣을 글: 체셔와 이스카제나

작업 폴더를 `C:\Users\Laptop\게임 제작`으로 연 뒤 붙여 넣는다. 확인 도구는 게임 엔진의 창을 잠깐 여므로, Codex가 실행 허락을 물으면 `Godot_v4.8-stable_win64_console.exe`를 허락한다. 총책임자(Claude)가 같은 때에 게임 코드를 고치고 있어도 폴더가 달라 겹치지 않는다.

## 1. 처음: 체셔
> 너는 게임 《AKASHA : 먼 빛의 항로》의 모델링 담당이다. 총책임자가 아니다. 이 저장소의 `CLAUDE.md`와 `.claude/`에 적힌 총책임자 역할은 맡지 않는다.
> `studio/modeling/README.md`를 끝까지 읽고, `studio/modeling/heroes.md`의 앞부분과 **10. 체셔**를 읽어라. 그다음 `studio/art/portraits/cheshire/neutral.png`와 `mischievous.png`, 그리고 이미 합격한 `studio/modeling/out/lisha/beside.png`, `out/baekha/beside.png`, `out/robin/beside.png`를 직접 눈으로 봐라. 이 셋과 같은 게임의 인물로 보여야 한다.
> `studio/modeling/sample/blank/doll.gd`를 `studio/modeling/out/cheshire/doll.gd`로 복사해 시작한다. 다른 인물의 `doll.gd`는 머리카락, 꼬리(`out/baekha`), 옷자락을 어떻게 만들었는지 참고만 한다.
> **쓰는 곳은 `studio/modeling/out/cheshire/`뿐이다.** 다른 파일 수정, 커밋, 푸시, 설치, 업로드, 인물 그림을 외부 서비스에 올리는 일은 하지 마라. `game/`은 다른 에이전트가 고치는 중이니 읽기만 해라.
> 부위를 더할 때마다 아래 명령으로 `beside.png`를 뽑아 눈으로 보고 고쳐라. 적어도 다섯 번은 보고 고친다.
> `C:\Users\Laptop\Tools\Godot\Godot_v4.8-stable_win64_console.exe --path game --script res://tools/preview_fine.gd -- studio/modeling/out/cheshire idle`
> 마지막에 `idle` 자리에 `all`을 넣어 검사하고 `check.txt`가 '모두 통과'인지 확인해라. README 8절의 기준으로 스스로 점수를 매긴 뒤 `note.md`를 써라.
> 끝나면 `beside.png`, `look_slash_a.png`, `look_dash.png`를 보여 주고, 자신 없는 부분을 한국어로 짧게 말한 뒤 **내 대답을 기다려라.**

## 2. 체셔가 마음에 들면: 이스카제나
> 체셔는 통과다. `studio/modeling/heroes.md`의 **11. 이스카제나**를 읽고 `studio/art/portraits/iskazena/neutral.png`와 `madlove.png`를 직접 봐라. 같은 방식과 같은 규칙으로 `studio/modeling/out/iskazena/`에만 만들어라.
> 도끼를 든 모습과 빈손, 두 벌이다. 마지막에 `all`과 `all bare`를 모두 검사해 `check.txt`와 `check_bare.txt`가 '모두 통과'여야 한다. 체셔의 `beside.png`와 나란히 놓아 얼굴 크기, 외곽선, 명암이 같은지 확인해라.
> 끝나면 `beside.png`, `beside_bare.png`, `look_smash.png`, `look_burst.png`를 보여 주고 기다려라.

## 3. 고쳐 달라고 할 때
> `studio/modeling/out/<이름>/`의 (고칠 곳)이 (이유)다. 그 부분만 고치고, 바꾸기 전과 후의 `beside.png`를 견줘 보여 줘라. 다른 부위는 건드리지 마라.

## 결과를 받은 뒤
총책임자에게 "체셔 모델 검토해 줘"라고 말한다. 코드를 읽고, 검사를 다시 돌리고, 게임에 넣는다.
