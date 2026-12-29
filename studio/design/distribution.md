# 배포 환경: 조사와 결정

2026-12-27. 지시: 용량을 맞추려고 품질을 낮추지 말고, 큰 파일을 나눠 줄 다른 길을 찾는다. GitHub 저장소는 지금처럼 소스와 백업에 쓴다.

## 지금까지의 문제
- 압축 파일을 저장소 안에 넣었다. 저장소의 파일 하나는 [100MB를 넘을 수 없다](https://docs.github.com/en/repositories/working-with-files/managing-large-files/about-large-files-on-github). 10번째 파일은 99.7MB로 끝에 닿았다.
- 이 한도에 맞추려고 **나눠 주는 파일에서만 표정 그림 63장을 손실 압축(90%)으로 바꿔 넣었다.** 저장소의 원본은 그대로였고, 이제 나눠 주는 파일도 무손실로 되돌린다(게임 묶음 35MB → 67MB).
- 용량의 절반 이상이 게임이 아니라 **Godot 편집기 실행 파일**(160MB)이었다. 정식 배포용 실행 파일이 이 컴퓨터에 없어서 대신 쓴 것이다.

## 비교

| | 한도 | 비용 | 받는 사람 | 올리는 일 | 우리에게 |
|---|---|---|---|---|---|
| **GitHub Releases** | 파일 하나 [2GB 미만, 전체 용량과 내려받기 양은 제한 없음](https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases) | 무료 | 가입 없이 단추 하나 | 꼬리표를 올리면 자동 | **선택.** 이미 쓰는 저장소라 새 계정이 필요 없고, 소스와 배포판의 짝이 남는다 |
| itch.io | 도구로 올리면 [30GB까지](https://itch.io/docs/itch/integrating/quickstart) | 무료 | 비밀번호나 [개인별 열쇠](https://www.itch.io/docs/creators/access-control)로 받게 할 수 있음. 바뀐 부분만 받는 앱이 있음 | 전용 도구 | 둘째 선택. **비공개로 나눠 주고 싶어지면 이쪽이 낫다.** 사용자의 계정이 필요하다 |
| Google Drive | 파일 하나 [5TB](https://support.google.com/drive/answer/37603), 남은 저장 공간까지 | 15GB까지 무료 | 큰 파일은 검사 경고가 뜨고, 많이 받으면 잠시 막힐 수 있음 | 손으로 | 비상용 |
| Cloudflare R2 | [10GB까지 무료, 내려받기 무료](https://developers.cloudflare.com/r2/pricing) | 넘으면 유료 | 주소만 있으면 됨. 안내 화면은 직접 만들어야 함 | 전용 도구 | 결제 수단 등록이 필요해 제외 |
| Steam 플레이테스트 | 사실상 없음 | [앱 하나 100달러](https://partner.steamgames.com/doc/gettingstarted/appfee) | 자동 갱신이 가장 편함 | 전용 도구, 심사 | 출시하지 않는 외전이라 제외 |

## 새 방식
1. 총책임자가 사용자의 승인을 받고 저장소에 소스와 `playtest-11` 같은 꼬리표를 올린다.
2. GitHub의 빌드 컴퓨터가 공식 Godot 4.8과 배포용 실행 파일을 받아 **서명 값(SHA-512)을 맞춰 보고**, 게임을 만들고, 압축을 풀어 실제로 켜 본다. 오류가 있으면 올리지 않는다.
3. 저장소의 [Releases](https://github.com/jongcheol251-svg/akasha-far-light/releases)에 압축 파일과 바뀐 점이 뜬다. 친구에게는 이 주소 하나만 알려 주면 언제나 최신 판을 받는다.

- 올리는 법: `studio/tools/publish.sh playtest-<번호>`. 만드는 법: `.github/workflows/release.yml` → `studio/tools/release-ci.ps1`. 인터넷 없이 만들 때는 예전의 `make-release.ps1`이 그대로 있다.
- 공개 저장소의 빌드는 [무료](https://blog.github.com/changelog/2025-12-16-coming-soon-simpler-pricing-and-a-better-experience-for-github-actions/)다. 저장소를 비공개로 바꾸면 Releases도 로그인한 초대받은 사람만 받을 수 있으므로, 그때는 itch.io로 옮긴다.
- 예전의 `playtest` 가지는 그대로 둔다. 새 파일은 더하지 않는다.

## 용량을 줄인 곳(품질은 그대로)
| 한 일 | 효과 |
|---|---|
| 편집기 대신 배포용 실행 파일 | 첫 배포(playtest-11, 2026-12-27)는 **압축 파일 104.8MB**(실행 파일 98.4MB, 게임 묶음 70.7MB)다. 편집기를 그대로 넣은 연습에서는 133MB였다. 만들고 올리는 데 2분이 걸리지 않았다. 처음 올린 꼬리표로는 빌드가 시작되지 않았고(까닭 모름), 꼬리표를 다시 올리니 시작되었다. 저장소에는 넣을 수 없고 Releases에는 넉넉하다 |
| 표정 그림을 무손실로 되돌림 | 게임 묶음은 오히려 커진다. 품질을 위한 것이다 |
| 시험, 도구, 문서는 게임 묶음에서 뺌 | 이미 하고 있음 |
| 같은 파일 찾기 | `studio/art`의 원본과 `game/assets`의 사본이 같다. 원본 보존이 목적이고 git은 같은 내용을 한 번만 저장하므로 그대로 둔다 |

## 게임 실행기 (2026-12-30) [확정: 제작자 지시]
"업데이트마다 새 압축 파일의 주소를 나눠 주는 방식을 벗어나, 실행기 하나로 새 판을 받고 바뀐 점도 본다." 소스는 `studio/launcher/`.

- 파일 하나(`AKASHA-Launcher.exe`, 약 0.1MB)다. 윈도우 10과 11에 이미 있는 .NET으로 돌아가므로 따로 설치할 것이 없다.
- 켜면 저장소의 Releases를 읽어 새 판이 있는지 보고, 단추 하나로 받고 풀고 켠다. 저장은 게임이 따로 두므로 그대로 이어진다.
- 받다가 끊기면 이어서 받고, 받은 파일의 서명 값(SHA-256)과 크기를 맞춰 본다. 새 판은 옆에 풀고 다 되었을 때만 바꾼다. 바로 전 판 하나는 남겨 두어 되돌아갈 수 있다.
- 목록을 너무 자주 읽어 GitHub가 잠시 막아도 새 판의 번호는 알아낸다. 인터넷이 없으면 받아 둔 판으로 시작한다.
- 실행기가 바뀌면 [실행기도 새것으로 바꾸기] 단추가 나오고, 누르면 스스로 새것으로 바뀐다.
- [게임 시작]을 누르면 게임 창이 뜰 때까지(길어야 1분) 켜는 중이라고 알리고 나서 닫힌다. 백신 검사로 창이 늦게 뜰 때를 위한 것이다.
- 바뀐 점은 `읽어주세요.txt`의 [이번에 바뀐 것]이 그대로 나온다. 판마다 그 부분만 새로 쓰면 된다.
- 만들기: `studio/launcher/build.sh`. 시험: `studio/launcher/test.py`(가짜 서버로 열한 가지). 꼬리표를 올리면 `release.yml`이 함께 올린다.
- 언제나 같은 주소: `https://github.com/jongcheol251-svg/akasha-far-light/releases/latest/download/AKASHA-Launcher.exe`. 2026-12-30 `playtest-12`부터 열렸다. 이 주소로 받은 실행기로 실제 게임(압축 파일 166MB)을 받아 켜지는 것까지 확인했다. `playtest-13`에서는 12번째 판이 깔린 옛 실행기가 새 판을 찾아 받고 실행기도 새것으로 바뀌는 것을 실제 저장소에서 확인했다.
- 돈을 내고 서명하지 않아 처음 켤 때 윈도우가 "PC를 보호했습니다"라고 묻는다. [추가 정보] > [실행]을 누른다.
