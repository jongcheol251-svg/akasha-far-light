# 에셋 출처와 라이선스

외부 그림, 소리, 글꼴, 코드, 도구를 넣을 때마다 한 줄씩 추가한다. 게임에 넣어 다른 사람에게 나눠 줘도 되는지 불분명하면 넣지 않는다.

| 이름 | 종류 | 만든 사람·출처 | 라이선스 | 크레딧 필요 | AI 생성 여부 | 증빙 위치 |
|---|---|---|---|---|---|---|
| 캐릭터 시트 인물 그림 8장(루이는 시트에서 찾지 못함) | 그림 | 각 캐릭터 시트 | 사용자 확인: 저작권 없음 | 아니요 | 예(전부) | 2026-12-24 사용자 설명, `studio/reference/portraits/` |
| 6명의 표정 초상화 42장 (리샤·보든·백하·시리우스·루벨리아·루이, 7장씩) | 그림, 1024×1024 투명 PNG | 사용자가 제작. 사용자의 GitHub `jongcheol251-svg/akasha-knowledge-base`의 `06_art_ui/portraits` | 사용자 제작물 | 아니요 | 예(저장소의 제작 기록에 생성 번호가 있음. 확인 필요) | `studio/art/portraits/`. 2026-12-25에 받았고 원본과 같은 파일임을 확인. 게임에는 `game/assets/portraits/`의 사본을 쓰며 리샤 7장은 남은 배경 조각을 지웠다 |
| Windblown 화면 5장 | 참고 그림 | Motion Twin의 게임 화면, 사용자가 전달 | 없음. **게임에 넣거나 나눠 주지 않는다** | — | 아니요 | `studio/reference/windblown/` (2026-12-25 철회한 화풍. 원본만 보관) |
| 드래곤 퀘스트 I & II HD-2D Remake 화면 3장 | 참고 그림 | © ARMOR PROJECT/BIRD STUDIO/SPIKE CHUNSOFT/SQUARE ENIX, 사용자가 전달 | 없음. **게임에 넣거나 나눠 주지 않는다** | — | 아니요 | `studio/reference/dq-hd2d/` (구도와 빛 참고용) |
| 리샤의 도트 두 벌(`lisha.png`, `lisha_bare.png`) | 그림, 투명 PNG | 직접 제작(2026-12-27). Codex가 그린 설계도(B1)와 표정 그림을 보고 코드로 인형을 만들어 `game/tools/bake_dots.gd`로 변환. 설계도의 그림은 들어 있지 않다 | 자체 제작 | 아니요 | 코드를 AI가 작성 | `game/tools/fine_lisha.gd` |
| 시리우스의 도트(`hero_sirius.png`) | 그림, 투명 PNG | 직접 제작(2026-12-27). 다른 AI 에이전트가 설계도(B3)와 표정 그림을 보고 코드로 인형을 만들고 총책임자가 다듬어 `game/tools/bake_dots.gd`로 변환. 설계도의 그림은 들어 있지 않다 | 자체 제작 | 아니요 | 코드를 AI가 작성 | `studio/modeling/out/sirius/doll.gd` |
| 임시 도트 그림 (다섯 지역의 적과 보스, 상점과 이야기의 인물) | 그림, 투명 PNG | 직접 제작. 코드로 만든 도형 인형을 `game/tools/bake_dots.gd`로 변환 | 자체 제작 | 아니요 | 코드를 AI가 작성 | `game/assets/dots/`. 최종 도트로 바꿀 때까지 쓴다 |
| 브린·로빈·플로레인의 표정 초상화 21장 (7장씩) | 그림, 1024×1024 투명 PNG | 사용자가 제작해 전달 | 사용자 제작물 | 아니요 | 확인 필요(NAI로 만들 예정이라고 했음) | `studio/art/portraits/{bryn,robin,florain}/`. 2026-12-25에 받았고 원본과 같은 파일임을 확인. 게임에는 같은 사본을 쓴다 |
| 체셔·이스카제나의 표정 초상화 14장 (7장씩) | 그림, 1024×1024 투명 PNG | 사용자가 제작(AI 그림) | 사용자 제작물. 인물의 주인(막짱이, DRTN)에게 공개해도 된다는 허락을 받음(2026-12-30 사용자 확인) | 아니요 | 예 | `studio/art/portraits/{cheshire,iskazena}/`. 2026-12-29에 받음. 게임에는 같은 사본을 쓴다 |
| 인물 9명, 적과 보스 46종의 3D 인형과 맵 에셋 105개 | 코드와 GLB | 사용자가 Astra 6.3에게 맡겨 만듦 | 확인 필요 | 아니요 | 예 | `studio/modeling/out/`. 2026-12-29에 받음 |
| 게임 실행기의 배경 그림과 아이콘 | 그림, JPG·ICO | 직접 제작. 배경은 게임의 이야기 화면(`ui/vista.gd`)을 찍은 것 | 자체 제작 | 아니요 | 코드를 AI가 작성 | `studio/launcher/back.jpg`, `icon.ico` |
| 예전 배경 음악 32개 | 소리, WAV | 직접 제작. `studio/tools/make-music.py` | 자체 제작 | 아니요 | 코드와 가락을 AI가 작성 | `studio/archive/music-1/`에 보관. 게임에는 들어가지 않는다 |
| 효과음 20개 | 소리, WAV | 직접 제작. `studio/tools/make-sounds.py`가 계산으로 만든다(외부 음원 없음) | 자체 제작 | 아니요 | 코드를 AI가 작성 | `game/assets/sounds/`. 임시이며 사람이 들어 보지 않았다. 공격 예고음 3개는 예전 그대로 |
| 타이밍 효과음 16개 (`perfect_*` 9개, `tick_*` 7개), 대결 장면 2개(`versus*`), 출항 2개(`launch_*`), 돌입·전투 종료·지역 도착 3개(`dive`, `cleared`, `arrive`) | 소리, WAV | 직접 제작. `studio/tools/make-sounds.py`가 계산으로 만든다(외부 음원 없음) | 자체 제작 | 아니요 | 코드를 AI가 작성 | `game/assets/sounds/`. 사람이 들어 보지 않았다 |
| 배경 음악 32개 | 소리, QOA(`.res`) | 직접 제작. `studio/tools/music/`의 합성기와 악보가 계산으로 만든다(외부 음원 없음) | 자체 제작 | 아니요 | 코드와 가락을 AI가 작성 | `game/assets/music/`. 2026-12-30에 새로 만듦. 사람이 들어 보고 판단할 차례 |
| 기술 아이콘 42개, 유물 계열 표시 10개, 개조 부품 표시 1개 | 그림, 32×32칸 도트 PNG | 직접 제작. `studio/tools/make-icons.py`가 밑그림(`studio/art/icons/`)을 그리고, `game/tools/bake_icons.gd`가 둥근 도트로 굽는다 | 자체 제작 | 아니요 | 코드를 AI가 작성 | `game/assets/icons/` |
| 소지품 아이콘 40장 | 그림, 48×48 투명 PNG | Codex가 명세(`studio/art/codex/keepsakes.md`)대로 코드로 그림(2026-12-31). 외부 그림 없음 | 자체 제작 | 아니요 | 코드를 AI가 작성 | `game/assets/icons/keepsakes/` |
| 여덟 모험가와 세 정령의 임시 도트 | 그림, 투명 PNG | 직접 제작. `game/tools/doll.gd`의 도형 인형을 `bake_dots.gd`로 변환 | 자체 제작 | 아니요 | 코드를 AI가 작성 | `game/assets/dots/`의 `hero_*`, `spirit_*`. 최종 도트로 바꿀 때까지 쓴다 |
| 함렛 (Hahmlet) | 글꼴, TTF | Hypertype. [Google Fonts](https://fonts.google.com/specimen/Hahmlet) | SIL Open Font License 1.1 | 사용권 글을 함께 넣어야 함(넣었음) | 아니요 | `game/assets/fonts/Hahmlet.ttf`, `Hahmlet-OFL.txt` |
| 프리텐다드 (Pretendard) Medium, Bold | 글꼴, TTF | 길형진(orioncactus). [GitHub](https://github.com/orioncactus/pretendard) | SIL Open Font License 1.1 | 사용권 글을 함께 넣어야 함(넣었음) | 아니요 | `game/assets/fonts/Pretendard-*.ttf`, `Pretendard-LICENSE.txt` |
