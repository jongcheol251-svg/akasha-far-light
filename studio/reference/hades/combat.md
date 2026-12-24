# 《하데스》 전투 조사 (담당 C)

- 대상: 《하데스》 1편 (1.0 이후). 조사일: 2026-12-23.
- 표시: 표시가 없으면 페이지를 직접 읽어 확인한 값. `검색요약` = 검색 결과 요약으로만 본 값(원문 미확인). `기억` = 출처 없이 기억으로 적은 값. `추정` = 구현용 가정. `미확인` = 찾지 못함.
- Fandom 위키는 자동 읽기가 막혀(HTTP 402) 쓰지 않았다. 게임 원본 스크립트의 비공식 사본도 쓰지 않았다.
- 주의: hadeswiki.com은 다른 출처와 크게 어긋나는 값이 있어 신뢰도가 낮다(아래에 병기).

## 1. 자그레우스 기본값

| 항목 | 값 | 비고 |
|---|---|---|
| 시작 체력 | 50 | `검색요약`(모드 안내: 원본 설정값 50). wiki.gg 전투 문서는 100/100으로 표시(강화 반영 여부 불명) |
| 센타우로스 심장 (Centaur Heart) | 최대 체력 +25 (에레보스·스틱스 정예 구역 +50) | |
| 방 진입 회복 (Chthonic Vitality) | 등급당 1, 최대 3 | |
| 죽음 저항 (Death Defiance) | 등급당 1회, 체력 50% 회복 | |
| 돌진 횟수 | 기본 1회 (`검색요약`), 거울·은혜로 증가 | |
| 돌진 무적 | 돌진 동안 피해 무효 (`검색요약`) | 프레임 수 미확인 |
| 돌진 거리·시간, 이동 속도 | 미확인 | |
| 마법탄 (Cast) | 혈석 1개 (`기억`), 피해 50 (`검색요약`) | 혈석은 적에게서 회수 |

출처: https://hades.wiki.gg/wiki/Hades:Combat , https://hades.wiki.fextralife.com/Stats , https://steamcommunity.com/sharedfiles/filedetails/?id=2494648168 (검색요약), https://www.tvtropes.org/pmwiki/pmwiki.php/Characters/HadesZagreus (검색요약)

## 2. 무기 6종 기본 공격

| 무기 (원어) | 해금 열쇠 | 공격 | 돌진 공격 | 특수 | 시간 정보 |
|---|---|---|---|---|---|
| 검 (Stygius) | 시작 무기 | 3연타 20 / 25 / 30 (3타 밀침) | 30 | 50, 주위 범위+밀침 | 미확인 |
| 창 (Varatha) | 4 | 3연타 25 / 30 / 30 | 20 | 투척 25, 회수 전까지 공격 불가. 모아 돌리기 30 / 50 / 100 | 돌리기 단계 0.26 / 0.33 / 0.66초 |
| 방패 (Aegis) | 3 | 25 | 25 | 투척 타당 15, 돌아오기 전 공격·특수 불가. 돌격(Bull Rush) 40 | 미확인 |
| 활 (Coronacht) | 1 | 모으기 20~60, 정확한 타이밍 70 | 최대 40, 정확한 타이밍 50 | 화살 9발 × 10, 부채꼴 | 모으기 시간 미확인 |
| 주먹 (Malphon) | 8 (앞 4종 해금 후) | 5연타 타당 15, 5타마다 멈춤 | 25 | 올려치기 30×2. 돌진 중 40×1 | 미확인 |
| 총 (Exagryph) | 8 (나머지 해금 후) | 발당 10, 탄창 12 | 10 | 유탄 60 (범위) | 재장전 0.75초 |

출처: https://hades.wiki.gg/wiki/Hades:Infernal_Arms , /Hades:Stygian_Blade , /Hades:Eternal_Spear , /Hades:Shield_of_Chaos , /Hades:Heart-Seeking_Bow , /Hades:Twin_Fists , /Hades:Adamant_Rail (같은 도메인)

어긋남: https://hadeswiki.com/wiki/infernal-arm-weapons/stygian-blade 는 검을 20/20/50, 특수 30으로 적는다.

## 3. 형태(Aspect)별 수치와 티탄의 피 비용 (등급 I~V)

| 무기 | 형태 | 효과 | I / II / III / IV / V | 비용 I~V |
|---|---|---|---|---|
| 검 | Zagreus | 이동·공격 속도 계열 | 3/6/9/12/15% | 1,1,1,1,1 |
| 검 | Nemesis | 특수 후 치명타 확률 | 15/19/22/26/30% | 1,2,3,4,5 |
| 검 | Poseidon | 마법탄 피해 | 10/20/30/40/50% | 2,2,3,4,5 |
| 검 | Arthur (숨김) | 오라 내 피해 감소 | 20/50/30/35/40% (II 값은 오타 의심) | 3,3,3,3,3 |
| 활 | Zagreus | 치명타 확률 | 2/4/6/8/10% (wiki.gg: 3/6/9/12/15%) | 1×5 |
| 활 | Chiron | 특수 발사 수 | 3/4/5/6/7 | 1,2,3,4,5 |
| 활 | Hera | 혈석 낙하 시간(초) | 10/8/6.67/6.15/5 | 2,2,3,4,5 |
| 활 | Rama | 공유 피해 | 30/38/45/53/60% | 3×5 |
| 방패 | Zagreus | 피해 감소 | 5/6/7/8/10% (wiki.gg: 공격·돌진 공격 피해 +3/6/9/12/15) | 1×5 |
| 방패 | Chaos | 특수 추가 방패 수 | 1/2/3/4/5 | 1,2,3,4,5 |
| 방패 | Zeus | 번개 원반 타당 피해 | 8/13/19/24/30 | 2,2,3,4,5 |
| 방패 | Beowulf | 용 돌격 추가 피해 | 20/40/60/80/100% | 3×5 |
| 창 | Zagreus | 특수 피해·거리·속도 | 10/14/18/22/25% | 1×5 |
| 창 | Achilles | 강화 돌진 피해 | 50/75/100/125/150% | 1,2,3,4,5 |
| 창 | Hades | 휩쓸기 추가 피해 | 30/60/90/120/150% | 2,2,3,4,5 |
| 창 | Guan Yu (숨김) | 체력·회복 감소(벌칙) | -70/-65/-60/-55/-50% | 3×5 |
| 주먹 | Zagreus | 회피 확률 | 5/8/10/13/15% | 1×5 |
| 주먹 | Talos | 끌어당기기 후 추가 피해 | 8/16/24/32/40% | 1,2,3,4,5 |
| 주먹 | Demeter | 특수 추가 타수 | 1/2/3/4/5 | 1,2,3,4,5 |
| 주먹 | Gilgamesh (숨김) | 절단(Maim) 피해 | 100/175/250/325/400 | 3×5 |
| 총 | Zagreus | 최대 탄약 | +4/6/8/10/12 | 1×5 |
| 총 | Eris | 자기 특수 흡수 후 추가 피해 | 12/24/36/48/60% | 1,2,3,4,5 |
| 총 | Hestia | 재장전 후 강화탄 | 50/75/100/125/150 (단위 원문 표기 %) | 2,2,3,4,5 |
| 총 | Lucifer (숨김) | 지옥불 피해 | 50/63/75/88/100 | 3×5 |

- 무기당 전 형태 최대 강화 비용 합: 5+15+16+15 = 51 (다른 출처의 총합 51과 일치).
- 기본 형태는 0등급에서 시작, 나머지 형태는 해금 시 I등급. 다른 형태 해금은 총(Exagryph) 해금 이후.

출처: https://www.rpgsite.net/feature/10254-hades-infernal-arms-weapon-aspects-guide-every-weapon-aspect-and-upgrade-unlock , wiki.gg 무기 문서

망치 강화 목록과 수치는 담당 B 범위라 적지 않았다.

## 4. 적 (일반)

체력·방어구·공격 피해는 **모든 일반 적이 미확인**이다.

| 지역 | 적 | 공격 방식 |
|---|---|---|
| 타르타로스 | Wretched Thug | 정면 부채꼴 강타, 상위형(Dire)은 더 빠름 |
| 타르타로스 | Wretched Lout | 큰 체구의 강타 (`검색요약`) |
| 타르타로스 | Wretched Witch | 원거리 투사체 (`기억`) |
| 타르타로스 | Wretched Pest | 미확인 |
| 타르타로스 | Brimstone | 광선 (`기억`) |
| 타르타로스·아스포델 | Numbskull | 모았다가 도약 |
| 타르타로스 | Skullomat | 직접 공격 없음, Numbskull 생성 |
| 타르타로스 | Wringer, Doomstone, Inferno-Bomber, Wretched Sneak | 정예방 전용 포함. 공격 미확인 |
| 아스포델 | Bloodless, Bone-Raker, Inferno-Bomber, Wave-Maker, Burn-Flinger, Slam-Dancer, Spreader, Voidstone, Dracon | 공격 상세 미확인 |
| 아스포델 | Skull-Crusher | 방어구 보유 |
| 아스포델 | Gorgon | 석화 |
| 엘리시움 | Brightsword, Longspear, Strongbow | 처치하면 영혼이 되어 남고, 영혼을 안 없애면 다시 무장 |
| 엘리시움 | Greatshield | 정면 방어, 충격파. 영혼 부활 동일 |
| 엘리시움 | Nemean Chariot | 직선 돌진 |
| 엘리시움 | Flame Wheel, Splitter, Soul Catcher | 미확인 |
| 스틱스 | Satyr Cultist | 독침, 정예는 3발 확산, 중첩 독 |
| 스틱스 | Snakestone | 광선 |
| 스틱스 | Gigantic Vermin | 무리 습격 |
| 스틱스 | Crawler, Bother | 미확인 |

출처: https://hades.wiki.fextralife.com/Enemies , /Wretched+Thugs , /Numbskulls (같은 도메인), https://guidevault.online/hades/extras/enemies , https://hadeswiki.com/wiki/enemies

## 5. 정예·방어구 규칙

| 규칙 | 내용 |
|---|---|
| 정예 | 방어구 막대 추가, 공격 강화 (`검색요약`) |
| 방어구 | 남아 있는 동안 경직·밀침 면역. 깨지면 보통 잠깐 기절 (`검색요약`) |
| 방어구 초과 피해 | 한 타의 초과분은 체력으로 넘어가지 않음 (`검색요약`) |
| 특전 (응보의 규약 Benefits Package) | 방어구 적에게 무작위 특전, 규약 등급당 1개 (`검색요약`) |

| 특전 (`검색요약`) | 효과 |
|---|---|
| Shifter | 무작위 순간이동 |
| Bruiser | 몸집·체력 증가 |
| Slugger | 피해 증가 |
| Puller | 끌어당기는 장 |
| Savior | 주변 적 보호막 |
| Speeder | 이동·공격 속도 증가 |
| Linker | 주변 적과 광선 연결 |
| Cloner | 1타에 죽는 분신 (타르타로스) |
| Burner | 화염 함정 생성 (아스포델) |
| Seeker | 유도탄 |
| Popper | 사망 시 폭발 가짜 생성 (엘리시움) |

특전 수치는 미확인. 가짓수는 11개라는 출처와 8개라는 출처가 있다.

출처: https://www.truetrophies.com/game/Hades/walkthrough/7 (검색요약, 원문은 403), https://hades.wiki.fextralife.com/Status+Effects (검색요약)

## 6. 중간 보스와 보스

### 6.1 체력

| 보스 | 기본 체력 | 극한 조치(Extreme Measures) | 다른 출처 |
|---|---|---|---|
| Megaera | 4,400 | 4,800 | hadeswiki.com: 1,200 |
| Alecto | 4,600 | 4,900 | |
| Tisiphone | 5,200 | 5,600 | |
| Lernaean Bone Hydra | 본체 6,000 + 작은 머리 9개(각 체력 410 + 방어구 410) | 체력 변화 없음, 경기장 변화 | hadeswiki.com: 2,800 |
| Theseus | 9,000 | 12,000 | hadeswiki.com 정보란: 3,300 |
| Asterius (결전) | 14,000 (단독전 선처치 시 11,200) | 16,000 | hadeswiki.com 정보란: 4,500 |
| Hades | 17,000 × 2 막대 | 22,000 × 2 + 17,600 | hadeswiki.com 정보란: 4,500 |
| Charon (비밀) | 16,500, 11% 남으면 종료 | 없음 | |

중간 보스(Wretched Sneak, Doomstone, Inferno-Bomber, Megagorgon, King Vermin, 단독 Asterius 등) 체력은 미확인.

출처: https://gamerofpassion.com/hades-bosses/ (개인 안내 글 1곳. 테세우스·아스테리오스·하데스 값은 hadeswiki.com 보스 문서 본문과 일치)

### 6.2 타당 피해 (하드 레이버 적용 전)

| 보스 | 확인된 피해 |
|---|---|
| Megaera | 채찍 회전 15, 돌진 13 (hadeswiki.com) |
| Alecto | 빠른 돌진 13 |
| Tisiphone | 올가미 후 돌진 13 |
| Hydra | 돌진 물기 16 (hadeswiki.com: 5), 낙석 조각 9 (fextralife) |
| Theseus | 창 투척 20 |
| Asterius | 도끼 연속·도약 18 |
| Hades | 회전 40, 돌진·2막대 베기 30, 마법 25, 광선 틱 20, 항아리 손 30 |
| Hades (극한 조치) | 창 투척 50, 케르베로스 돌진 100, 낙석 50. 항아리 흡수 회복 1,500(1회 최대 4,500) |
| Charon | 뒤 휘두르기 50 |

출처: https://gamerofpassion.com/hades-bosses/ , https://hadeswiki.com/wiki/bosses/megaera-boss , https://hadeswiki.com/wiki/bosses/bone-hydra , https://hades.wiki.fextralife.com/Bone_Hydra

### 6.3 단계와 패턴

| 보스 | 단계 | 패턴 |
|---|---|---|
| Megaera | 100~75% | 돌진, 채찍 회전 |
| Megaera | 75% 이하 | 탄막, 발밑 화염 추가, Thug·Witch 소환 |
| Megaera | 50%, 25% | 소환 2배, 잠깐 무적 |
| Hydra | 100~66% | 본체만: 돌진, 느린 유도탄(5발), 지면 강타 충격파 |
| Hydra | 66~33% | 본체 잠깐 무적, 작은 머리 3개 |
| Hydra | 33~0% | 작은 머리 6개. 머리 색별로 낙석·용암탄·파동 |
| Theseus | 전반 | 창 투척, 정면 방패 방어, 아스테리오스와 협공 |
| Theseus | 약 50% 이하 | 무작위 올림포스 신의 지원. 극한 조치는 전차 탑승(50%까지, 33%라는 출처도 있음) |
| Asterius | 100~50% | 도끼 연속, 도약 연속, 황소 돌진(기둥에 박으면 기절) |
| Asterius | 50% 이하 | 파동을 내는 도약 내려찍기, 넓은 베기, 돌진에 파동 추가 |
| Hades 1막대 | | 베기, 모아 돌리기, 유도 해골(받는 피해 증가), 은신 이동, 소환(70%, 40%) |
| Hades 2막대 | | 3연속 공격, 기절 항아리, 광선(50% 이하에서 방사형) |
| Hades 극한 조치 | 3막대 | 추가 단계, 패턴 강화 |

극한 조치의 규약 열: 등급 1/2/3/4가 각각 1/2/4/6열(누적인지 증분인지 원문 불명).

출처: https://hades.wiki.fextralife.com/Megaera , /Bone_Hydra , /Asterius+and+Theseus , /Hades (같은 도메인), https://hadeswiki.com/wiki/bosses/ 하위 문서, https://hades.wiki.gg/wiki/Hades:Hades , /Hades:Megaera , https://ntgame.com/en/hades/bosses/

## 7. 지역별 전투 구성과 난이도 상승

| 항목 | 값 |
|---|---|
| 보스 방 깊이 | 14 (타르타로스), 24 (아스포델), 36 (엘리시움) `검색요약` |
| 전투 구성 | 방의 적을 모두 처치하면 완료, 대부분 여러 물결 `검색요약` |
| 방별 물결 수, 적 예산, 지역별 배치 규칙 | 미확인 (아스포델 강 방 3물결 사례만 `검색요약`) |
| 상승 방식 | 지역이 깊을수록 적이 강해지고 새 종류·정예 등장. 수치 공식 미확인 |

출처: https://www.soloplayguide.com/games/hades/beginners-guide/game-stages (검색요약)

## 8. 함정

| 함정 | 동작 | 피해 |
|---|---|---|
| 가시 바닥 | 밟으면 잠시 뒤 돌출 | 플레이어 낮음, 적 높음. 수치 미확인 |
| 화살·포 발판 | 발판을 밟으면 발사 | 수치 미확인 |
| 폭발 통 | 공격받으면 잠시 뒤 폭발 | 수치 미확인 |
| 용암 (아스포델) | 접촉 지속 피해 | 수치 미확인 |

대부분의 함정은 적에게도 피해를 주고, 적 전멸 시 꺼진다. 모두 `검색요약`.
출처: https://hades.exputer.com/locations/tartarus , https://earlyguides.com/hades

## 9. 부름 게이지, 치명타, 등 뒤 공격, 피해 계산

| 항목 | 규칙 |
|---|---|
| 게이지 | 4칸. 피해를 주거나 받으면 충전. 부름 1칸, 가득 차면 4칸을 모두 써 대형 부름 |
| 충전 속도(피해당 양) | 미확인. 관련 은혜: 주고받을 때 +10~16%(Zeus), 맞을 때 +40~70%(Poseidon) `검색요약` |
| 치명타 | 적마다 따로 판정. 배율 3배, 다른 보너스와 곱연산 `검색요약`(커뮤니티 글) |
| 등 뒤 공격 | 뒤에서 때리면 추가 피해. 거울·혼돈 은혜·망치·유품·노출(Exposed) 상태 등 보너스가 있어야 함. 다른 보너스와 합연산 `검색요약` |
| 합연산/곱연산 | 대부분 합연산. 치명타, 대부분의 망치, 일부 형태는 곱연산 `검색요약`(커뮤니티 글) |

구현 권장식 (`추정`, 확인된 공식 아님):

`최종 = 기본 피해(망치가 바꾸면 그 값) × (1 + 합연산 보너스 합, 등 뒤 포함) × 곱연산 배율들 × (치명타면 3) × (1 - 대상 피해 감소)`, 이후 방어구가 있으면 방어구에 적용하고 초과분은 버림.

출처: https://hades.wiki.gg/wiki/Hades:Call , https://hades.wiki.gg/wiki/Hades:Combat , https://steamcommunity.com/app/1145360/discussions/0/2995422855903657125/ , https://gamefaqs.gamespot.com/boards/298295-hades/79161173 , https://hades.wiki.fextralife.com/Boons

## 빠진 것

- 자그레우스: 이동 속도, 돌진 거리·지속 시간·무적 프레임, 돌진 재사용, 시작 체력의 위키 확인.
- 무기: 공격별 동작 시간(선딜·후딜·공격 속도), 사거리·판정 크기, 모으기 시간(창 돌리기 외), 형태별 고유 공격의 기본 피해.
- 일반 적 전부의 체력, 방어구, 피해, 공격 주기, 이동 속도. 정예 방어구량.
- 중간 보스 전부의 체력·공격·피해. 보스의 방어구, 표에 없는 패턴의 피해, 공격 간격.
- 지역별 방당 물결 수, 적 편성 예산, 적 등장 깊이, 난이도 상승 공식.
- 함정 피해 수치, 용암 틱 간격, 스틱스 독 틱 피해·간격.
- 게이지 충전량(피해당), 피해 계산 순서의 공식 확인, 치명타·등 뒤 규칙의 1차 출처.
- 정예 특전별 수치.

참고: 위 미확인 값 대부분은 게임 설치 폴더의 `Content/Scripts`(HeroData, EnemyData, WeaponData 등 Lua)에 있는 것으로 알려져 있다(`검색요약`/`기억`). 정품을 가진 사람이 동의하면 거기서 직접 확인할 수 있다.
