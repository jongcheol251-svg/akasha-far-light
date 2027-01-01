# 할 일 목록과 우선순위

위에서부터 한다. 한 작업이 끝나면 사용자가 보고, 통과한 뒤에 다음으로 간다. **A1과 B1은 서로 기다리지 않으므로 같이 해도 된다.**

| 번호 | 작업 | 장수 | 왜 지금 | 먼저 있어야 할 것 |
|---|---|---|---|---|
| **A1** (들어감) | 유물 아이콘 시험: 기술에 붙는 유물 가운데 루이·플로레인·브린 15개 | 15 | 화풍을 정한다. 도감과 현황에서 유물이 서로 비슷해 보이는 것이 지금 가장 큰 빈틈이다 | 없음 |
| **A11** | 보스의 초상화 | 16 | 보스방에 들어갈 때의 대결 장면에서 보스가 도트로만 나온다 | 없음. 명세는 `boss-portraits.md`, 붙여 넣을 글은 `prompt-boss-portraits.md` |
| **A10** (들어감) | 리샤, 시리우스, 보든의 새 유물 아이콘, 체셔의 `cards_curtain` 다시 | 17 | 받아서 게임에 넣음 (2027-01-01) | 명세는 `relics-v26.md` |
| **A9** (들어감) | 소지품의 아이콘 | 40 | 소지품에 그림이 없어 하는 일을 나타내는 표시가 대신 나온다 | 없음. 명세는 `keepsakes.md`, 붙여 넣을 글은 `prompt-keepsakes.md` |
| **A8** (들어감) | 모험가마다의 E 유물 아이콘 | 22 | 새로 만든 E 유물에 그림이 없어 기술 그림을 빌려 쓴다 | 없음. 명세는 `e-relics.md`, 붙여 넣을 글은 `prompt-e-relics.md` |
| **A4** (들어감) | 체셔와 이스카제나의 유물 아이콘 | 28 | 두 사람의 유물만 그림이 없어 기술 아이콘을 빌려 쓴다 | 없음. 명세는 `cheshire-iskazena.md`, 붙여 넣을 글은 `prompt-cheshire-iskazena.md` |
| **A5** (들어감) | 두 사람의 각성 상징 | 2 | 각성할 때 상징이 비어 있다 | A4 |
| **A6** (들어감) | 두 사람과 다른 모험가의 공명 상징 | 19 | 새로 만든 공명에 상징이 없다 | A5 |
| **A7** (들어감) | 두 사람과 다른 모험가의 융합 유물 아이콘 | 19 | 새로 만든 융합 유물에 그림이 없다 | A4 |
| **B1** | 리샤의 앞·옆·뒤 설계도 | 1 | 인물 도트 전체의 출발점 | 없음 |
| **A2** (들어감) | 나머지 유물 아이콘 | 165 | 도감 개편을 완성한다 | A1 통과 |
| **B2** | 스타폴 시티의 적 한 벌, 분위기 | 2 | 리샤와 한 화면에서 어울리는지 본다 | B1 통과 |
| **A3** (들어감) | 공명 21개와 각성 9개의 상징 | 30 | 켜지는 연출과 도감에 쓴다 | A1 통과 |
| **B3** | 나머지 여덟 명의 설계도, 무기, 정령 | 10 | 아홉 명의 최종 도트 | B1에서 만든 도트를 사용자가 확인 |
| **C1** | 각성한 모습 설계도 | 9 | 지금은 몸을 도는 별빛으로 대신한다. 옷은 그대로 두고 빛나는 장식 하나를 더한다 | B3 |
| **B4** | 오숀, 아키츠, 외우주의 적과 분위기 | 6 | 나머지 지역 | B2 통과 |
| **B5** | 고칠 무기와 아키츠의 적, 빠진 적 11종 (`review.md`) | 6 | 게임에 있는데 그림이 없는 적을 채운다 | 없음 |
| **D1** | 제목 그림 | 1 | 첫인상 | B3 |
| **D2** | 결말 그림 | 3 | 마지막 장면 | B3, 본편 대사 확인 |

이미 끝나서 **다시 만들지 않는 것**: 표정 그림(체셔와 이스카제나까지 열한 명), 기술 아이콘, 전투 이펙트, 화면 디자인.

## A1. 유물 아이콘 시험 → `studio/art/inbox/A1/`
- 파일: `storm_attack.png` `storm_q.png` `storm_magic.png` `storm_dash.png` `storm_call.png`, `venom_`로 시작하는 같은 다섯 개, `mirage_`로 시작하는 같은 다섯 개, 그리고 모아 본 `sheet.png`
- 그릴 내용: `relic-icons.md`
- 통과 기준: 확인 도구 통과, 24픽셀에서도 구분, 사용자가 "이 느낌이다"라고 말함

### 그림 생성 기능에 넣을 요청문의 틀
```
Pixel art game item icon, 48x48 grid, one single object centered, bold readable silhouette, 1px dark indigo outline (#1a1636), three-step cel shading lit from the upper left, limited palette of about 12 colors dominated by <그 사람의 색>, transparent background, no frame, no circle, no text. Object: <relic-icons.md의 내용을 영어로>.
```
그림 생성 기능을 쓸 수 없으면 코드로 픽셀을 직접 찍어도 된다. 규격만 지키면 방법은 묻지 않는다.

## A3. 상징 → `studio/art/inbox/A3/`
- 공명은 `resonance_<두 계열>.png`(예: `resonance_storm_bond.png`), 각성은 `awaken_<계열>.png`
- 공명: 두 사람의 물건이 **하나의 모양으로 맞물린** 상징. 이름과 관계는 `game/scripts/data/links.gd`의 `name`, `tie`
- 각성: 그 사람을 대표하는 물건 하나와 여덟 갈래 별빛

## B1. 리샤의 설계도 → `studio/art/inbox/B1/lisha_sheet.png`
- 요청문은 `studio/design/image-prompts.md`의 '리샤의 앞·옆·뒤 설계도'
- 함께 넣을 그림: `studio/art/portraits/lisha/neutral.png`
- 고를 때 볼 것은 `studio/design/art-production.md` 4절. **앞모습만 맞아도 통과한다.**

## B2 이후
요청문이 모두 `studio/design/image-prompts.md`에 있다. 앞 작업에서 고친 요청문이 있으면 `note.md`에 적어 다음 작업에 이어 쓴다.

## 받은 뒤에 총책임자가 할 일
1. 확인 도구를 돌리고, 게임 화면에 얹어 본 그림을 사용자에게 보인다.
2. 통과하면 `game/assets/icons/relic/<유물>.png`로 옮긴다(4배로 키워 다른 아이콘과 크기를 맞춘다). **그림이 있는 유물부터 새 아이콘이 나오고, 없는 유물은 지금의 아이콘이 그대로 나온다.** 그래서 다 모이기를 기다리지 않아도 된다.
