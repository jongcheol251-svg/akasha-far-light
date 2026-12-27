# Astra에게 붙여 넣을 글

작업 폴더를 `C:\Users\Laptop\게임 제작`으로 연 뒤 붙여 넣는다.

## 1. 처음: 리샤
> 너는 게임 《AKASHA : 먼 빛의 항로》의 모델링 담당이다. 총책임자가 아니며, CLAUDE.md의 총책임자 역할은 맡지 않는다.
> `studio/modeling/README.md`와 `studio/modeling/heroes.md`를 끝까지 읽고, 거기 적힌 리샤의 그림을 직접 본 뒤 **리샤 한 명만** 만들어라. 4등신, 낮은 각도, 깔끔한 면의 도트가 목표다. 옛 리샤는 머리가 대걸레처럼 보여서 버렸다. 머리카락은 굵은 덩어리로 만든다.
> `studio/modeling/sample/blank/doll.gd`를 `studio/modeling/out/lisha/doll.gd`로 복사해 시작하고, 결과는 `studio/modeling/out/lisha/`에만 넣는다. 다른 파일 수정, 커밋, 푸시, 설치, 업로드는 하지 마라.
> 부위를 더할 때마다 README 7절의 명령으로 `beside.png`를 뽑아 눈으로 보고 고쳐라. 적어도 다섯 번은 보고 고친다. 마지막에 `all`과 `all bare`로 검사해 '모두 통과'를 확인하고, 8절의 기준으로 스스로 점수를 매긴 뒤 `note.md`를 써라.
> 끝나면 `beside.png`와 `look_slash_a.png`를 보여 주고, 자신 없는 부분을 한국어로 짧게 말한 뒤 **내 대답을 기다려라.** 다음 인물로 넘어가지 마라.

## 2. 리샤가 마음에 들면
> 리샤는 통과다. README 3절의 2단계로 넘어가 시리우스, 보든, 플로레인을 같은 기준으로 만들어라. 리샤의 `beside.png`와 나란히 놓아 얼굴 크기, 외곽선, 명암이 같은지 확인해라. 셋이 끝나면 보여 주고 기다려라.

3단계(백하, 루이, 루벨리아, 로빈, 브린)도 같은 글에서 이름만 바꾼다.

## 3. 적
> `studio/modeling/foes.md`를 읽고 1절 스타폴 시티의 적과 보스를 만들어라. `studio/modeling/sample/foe/doll.gd`에서 시작한다. 셋을 만들 때마다 `beside.png`를 직접 보고 서로 윤곽이 구분되는지 확인해라. 지역이 끝나면 한꺼번에 보여 주고 기다려라.

## 4. 맵
> `studio/modeling/map.md`를 읽고 스타폴의 맵 에셋을 만들어라. 결과는 `studio/modeling/out/map/starfall/`에만 넣는다. `parts.png`를 보며 고치고, '모두 통과'가 되면 보여 주고 기다려라.

## 결과를 받은 뒤
총책임자(Claude)에게 "리샤 모델 검토해 줘"처럼 말한다. 코드를 먼저 읽고, 검사를 다시 돌리고, 게임에 넣는다.

Claude의 사용량이 없을 때 게임에서 미리 보고 싶으면 아래를 차례로 실행한다. 인물은 `lisha` 또는 `hero_boden`처럼 `hero_`를 붙이고, 적은 `robot`처럼 이름 그대로 쓴다. 이미 있던 그림을 덮어쓴다(되돌리기는 총책임자가 할 수 있다).

```powershell
C:\Users\Laptop\Tools\Godot\Godot_v4.8-stable_win64_console.exe --path game --script res://tools/bake_dots.gd -- lisha
```
```powershell
C:\Users\Laptop\Tools\Godot\Godot_v4.8-stable_win64_console.exe --headless --path game --import
```
```powershell
C:\Users\Laptop\Tools\Godot\Godot_v4.8-stable_win64_console.exe --path game
```
