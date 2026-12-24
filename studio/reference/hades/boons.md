# 하데스 은혜·상태이상·망치 (담당 B)

## 0. 출처와 신뢰도

| 약칭 | 주소 | 성격 |
|---|---|---|
| [T] | https://raw.githubusercontent.com/zhang-wen-guang/Hades/main/TraitData.lua | 게임 스크립트를 제3자가 올린 사본. 수치의 주 출처 |
| [L] | https://raw.githubusercontent.com/zhang-wen-guang/Hades/main/LootData.lua | 같은 사본. 신별 목록, 선행 조건, 망치 목록 |
| [H] | https://raw.githubusercontent.com/zhang-wen-guang/Hades/main/HeroData.lua | 같은 사본. 등급 확률 |
| [S] | https://raw.githubusercontent.com/zhang-wen-guang/Hades/main/TraitScripts.lua , RoomManager.lua , UpgradeChoice.lua | 같은 사본. 선택지·누적 계산 방식 |
| [M] | https://teemo.dev/game-design/hades/systems/boons-and-gods-reference/ | 팬 정리 문서 |
| [F] | https://hades.wiki.fextralife.com/Boons | 팬 위키(오타 있음) |
| [G] | https://hades.wiki.gg/wiki/Hades:Boons , /wiki/Hades:Boon_list | 팬 위키(수치는 거의 없음) |

- 긴 파일은 페이지 읽기 도구의 자동 요약으로 뽑았다. **원본을 한 줄씩 대조하지는 않았다.**
- 사본의 게임 버전은 `미확인`(데메테르, 스틱스 파일이 있어 1.0 무렵 이후로 보임).
- 내부 이름(Trait id)과 게임 내 영어 이름의 짝은 수치를 [F][G]와 맞춰 본 것이 많고, 맞출 수치가 없는 것은 `기억`에 의존했다. 구현 참고용으로는 수치와 조건을 우선한다.
- Fandom 위키는 접근이 거절되어(402) 쓰지 않았다.

## 1. 등급과 확률

### 1-1. 기본 확률 [H][M]

| 대상 | 희귀(Rare) | 에픽(Epic) | 영웅(Heroic) | 전설/이중 |
|---|---|---|---|---|
| 올림포스 신 | 10% | 5% | 0% | 12% |
| 헤르메스 | 6% | 3% | 0% | 1% |
| 석류(Pom), 다이달로스 망치 | 항상 일반 | - | - | - |
| 세이브 첫 판 [M] | 전부 일반 | - | - | - |

- 판정 순서는 전설 → 영웅 → 에픽 → 희귀 → 일반이며, 그 은혜에 해당 등급 데이터가 있어야 그 등급이 된다 [S][M].
- 영웅은 교환(에픽을 교환), 에우리디케의 Ambrosia Delight, 데메테르의 Rare Crop으로만 얻는다 [M][G].

### 1-2. 확률을 바꾸는 요소 [M], 일부 [T]

| 요소 | 희귀 | 에픽 | 전설/이중 | 비고 |
|---|---|---|---|---|
| 거울 Olympian Favor | 단계당 +1%, 최대 +40% | - | - | 40단계 |
| 거울 Gods' Pride | - | 단계당 +1%, 최대 +20% | - | 20단계 |
| 거울 Gods' Legacy | - | - | 단계당 +1%, 최대 +10% | 10단계 |
| 신 유품 1/2/3단계 | +10/15/20% | +10% | +10% | 그 신의 다음 은혜 1회. 그 신이 나오는 것도 보장. [T]는 1회 사용, 기본값 0.1씩 |
| Cosmic Egg(카오스 유품) 1/2/3 | +20/30/40% | +15% | +10% | 카오스만 |
| Yarn of Ariadne(상점) | +100% | +25% | +10% | 다음 1회. 영웅 없음. [T] 값 동일 |
| Refreshing Nectar(상점) | +100% | +25% | +10% | 다음 3회 |
| 카오스 축복(Favor) | +11~20% | +10% | +10% | [T]. [M]은 영웅 +10%도 있다고 함(어긋남) |
| 이중 은혜 Exclusive Access | 일반·희귀 → 에픽 | 에픽 → 영웅 | - | [T] |

### 1-3. 등급 배율 (일반 값에 곱함) [T][M]

| 묶음 | 일반 | 희귀 | 에픽 | 영웅 | 해당 |
|---|---|---|---|---|---|
| 1단계(T1) 기본 | 1.0 | 1.3~1.5 | 1.8~2.0 | 2.3~2.5 | 자체 배율이 없는 은혜(범위 안에서 무작위) |
| 2단계(T2) 기본 | 1.0 | 1.3~1.5 | 2.0~2.5 | 2.5~2.7 | 보조 은혜 중 자체 배율 없는 것 |
| 3단계(T3), 이중, 전설 | 1.0 고정 | - | - | - | |
| 카오스 축복 | 1.0 | 1.5 | 2.0 | 없음 | |

아래 표의 `T1`, `T2`는 이 배율을 뜻한다. `a/b/c/d`는 일반/희귀/에픽/영웅.

| 판매가(Obol) [M] | T1 30 | T2 60 | T3 120 |
|---|---|---|---|

## 2. 선택지 규칙

| 규칙 | 내용 | 출처 |
|---|---|---|
| 선택지 수 | 3개. 응보의 규약 Approval Process는 그중 일부를 막는다 | [S] |
| 슬롯 | 공격, 특수, 마법(Cast), 돌진, 부름(Call). 슬롯당 1개. 그 외는 누적 | [G][M] |
| 핵심 슬롯 우선 | 신별 우선 목록 = 공격, 특수, 돌진, 마법(부름 제외). 빈 슬롯의 것을 먼저 제시. 이미 채워진 슬롯이 있으면 우선 항목은 1개만 무작위로 넣음 | [L][S] |
| 교환(Sacrifice) | 확률 10%(ReplaceChance 0.1). 찬 슬롯의 은혜를 다른 신 것으로 바꾸며 등급이 한 단계 오름(일반→희귀→에픽→영웅). 석류 레벨 유지 | [H][S][M] |
| 선택지 부족 | 남은 은혜가 적으면 교환 은혜로 채움 | [G][S] |
| 채우는 순서 | 우선 목록 → 선행 조건을 채운 연계 은혜(PriorityChance 0.5인 것 우선 시도) → 일반 후보 → 교환 → 확률 무시 채움 | [S][L] |
| 이중 은혜 | 두 신 중 어느 쪽에서도 나옴 | [G] |
| 다시 뽑기 | 거울 Fated Persuasion이 있어야 함. 방마다 같은 보상을 다시 뽑을수록 비용 증가. 4단계, 단계당 1000~4000 어둠(합 10000) | [S][M] |
| 판당 올림포스 신 수 | 최대 4명(헤르메스·카오스 제외) | `기억` |
| 첫 판 제외 | 아프로디테, 데메테르, 포세이돈, 헤르메스, 제우스 | [M] |

## 3. 석류(Pom of Power) 강화

| 항목 | 내용 | 출처 |
|---|---|---|
| 계산식 | 레벨 L 값 = 일반값×등급배율 + 일반값×Σ(2~L레벨의 증가 계수) | [M] |
| 증가 계수(기본) | 0.40, 0.28, 0.196, 0.137, 이후 하한 0.10 | [M]. [T]의 IdenticalMultiplier −0.6, 감쇠 0.7, 하한 0.1과 일치 |
| 일반형 | 증가 = (1 + IdenticalMultiplier) × 0.7^(n−1), n은 n번째 강화 | [S] |
| 검산 | Passion Dash 20 → 36 → 약 48 (계수 0.8) | https://gameplay.tips/guides/hades-pom-power-how-poms-and-boon-levels-work.html |
| +2 레벨 | 에레보스 문, 스틱스 정예 통로, 카론 스틱스 상점(300) | [M] |
| Pom Slice | 50 Obol, 무작위 1개 +1 | [M] |
| Sweet Nectar | 이후 모든 석류 +1 레벨 | [M][T] |
| 강화 불가 | 전설, 이중, 카오스, 헤르메스 등. 강화할 것이 없으면 115 Obol | [M] |

IdenticalMultiplier 값: 기본(Duplicate) **−0.6**, Strong **−0.4**, VeryStrong **−0.2** [T]. 첫 강화 증가량은 각각 일반값의 40%, 60%, 80%. 아래 표의 `석류` 칸이 이 값이다. 괄호의 `+x`는 첫 강화 증가량.

## 4. 상태이상 [M][T]

| 상태 | 신 | 효과 | 지속/주기 | 중첩 | 피해 |
|---|---|---|---|---|---|
| Weak | 아프로디테 | 적이 주는 피해 30% 이상 감소 | 4초 | 1 | - (Sweet Surrender로 추가 −10%) |
| Doom | 아레스 | 지연 후 폭발 피해 | 1.1초 지연 | 1 | 부여한 은혜의 값(공격 50~, 특수 60~) |
| Marked | 아르테미스 | 치명타 확률 증가 | 6초 | 1 | 추가 치명타율 `미확인`(Hunter's Mark 0.30) |
| Exposed | 아테나 | 뒤에서 맞을 때 추가 피해 | 5초 | 1 | Blinding Flash +0.5 |
| Chill | 데메테르 | 중첩당 4% 감속, 최대 40% | 8초 | 10 | 자체 피해 없음 |
| Hangover | 디오니소스 | 지속 피해 | 4초, 0.5초마다 | 5 (Low Tolerance +3) | 중첩당 공격 4, 특수 5, 돌진 2, 부름 15(일반) |
| Ruptured | 포세이돈(Razor Shoals) | 움직이는 동안 피해 | 3초, 0.2초마다 | `미확인` | 틱당 [T] 10(T 배율 1/1.5/2/2.5), [F] 5/7.5/10/12.5 (어긋남) |
| Jolted | 제우스(Static Discharge) | 다음 공격 때 자신이 번개를 맞음 | 10초 또는 공격 시 | 1 | 60(일반) |

- 거울 Privileged Status: 서로 다른 상태 2개 이상인 적에게 +20%/+40% 피해 [M]. ([M]은 Punished라고 표기)

## 5. 신별 은혜

### 5-1. 제우스 [T][L]

| 은혜 (id) | 슬롯 | 값(일반) | 등급 | 석류 | 선행 |
|---|---|---|---|---|---|
| Lightning Strike (ZeusWeapon) | 공격 | 연쇄 번개 10 | 1/1.25/1.5/2.0 → 10/12.5/15/20 | −0.6 (+4) | - |
| Thunder Flourish (ZeusSecondary) | 특수 | 낙뢰 30 | 30/38/45/60 | −0.6 (+12) | - |
| Electric Shot (ZeusRanged) | 마법 | 60 | [T] 1/1.17/1.35/1.5 → 60/70/81/90, [F] 60/72/84/96 | −0.6 | 방패 Beowulf가 아닐 것 |
| Thunder Flare (ShieldLoadAmmo_ZeusRanged) | 마법(Beowulf) | 60 | 1/1.2/1.4/1.6 | −0.4 | Beowulf |
| Thunder Dash (ZeusRush) | 돌진 | 10 | [T] 1/1.5/2/2.5 → 10/15/20/25, [F] 10/13.3/16.6/20 | −0.2 (+8) | - |
| Zeus' Aid (ZeusShout) | 부름 | 낙뢰 50, 비용 25, 1.5초 | 1/1.1/1.2/1.3 | −0.6 | 이야기 조건 |
| Heaven's Vengeance (RetaliateWeapon) | - | 피격 시 번개 80 | T1 | −0.2 | - |
| Lightning Reflexes (PerfectDashBolt) | - | 아슬한 회피 시 20 | 1/1.5/2/2.5 | −0.5 | - |
| Clouded Judgment (SuperGeneration) | - | 게이지 획득 ×1.1 | 1/1.2/1.4/1.6 (+10/12/14/16%) | −0.6 | 부름 보유 |
| Billowing Strength (OnWrathDamageBuff) | - | 부름 후 15초간 피해 ×1.2 | 1/1.1/1.2/1.3 | −0.6 | 부름 보유 |
| Storm Lightning (ZeusBonusBounce) | - | 연쇄 +2회(마법 +3) | 1/2/3/4 → +2/4/6/8 | `미확인` | 공격 또는 마법 |
| Double Strike (ZeusBonusBolt) | - | 25% 확률 추가 낙뢰 | 1/1.2/1.4/1.6 → 25/30/35/40% | −0.6 | 특수·부름·돌진·Flare 중 1 |
| High Voltage (ZeusBoltAoE) | - | 낙뢰 범위(반경 +120) | 1/1.2/1.4/1.6 → +60/72/84/96% | −0.6 | 위와 같음 |
| Static Discharge (ZeusLightningDebuff) | - | Jolted 60 | T1 | −0.4 | 제우스 피해원 1개 |
| **전설** Splitting Bolt (ZeusChargedBolt) | - | 번개 피해 뒤 추가 방전 40 | 전설 | - | Storm Lightning, Double Strike, High Voltage 중 1 |

### 5-2. 포세이돈 [T][L]

| 은혜 (id) | 슬롯 | 값(일반) | 등급 | 석류 | 선행 |
|---|---|---|---|---|---|
| Tempest Strike (PoseidonWeapon) | 공격 | +30% 피해, 밀쳐냄 | T1 | −0.6 (+12%p) | - |
| Tempest Flourish (PoseidonSecondary) | 특수 | +70%, 밀쳐냄 | T1 | −0.6 | - |
| Flood Shot (PoseidonRanged) | 마법 | 60 | 60/72/84/96 | −0.4 | Beowulf 아님 |
| Flood Flare (ShieldLoadAmmo) | 마법(Beowulf) | 80 | 1/1.2/1.4/1.6 | −0.4 | Beowulf |
| Tidal Dash (PoseidonRush) | 돌진 | 35 | 35/42/49/56 | −0.4 | - |
| Poseidon's Aid (PoseidonShout) | 부름 | 파도 250, 비용 25, 1.2초 | 250/300/350/400 | −0.6 | 이야기 조건 |
| Hydraulic Might (EncounterStartOffenseBuff) | - | 전투 첫 10초 공격·특수 +50% | 1/1.25/1.5/1.77 | −0.8 | - |
| Ocean's Bounty (RoomRewardBonus) | - | 동전·어둠·보석 ×1.5 | 1/1.1/1.2/1.3 | 강화 불가 [M] | - |
| Boiling Point (DefensiveSuperGeneration) | - | 피격 시 게이지 획득 ×1.4 | 1/1.25/1.5/1.75 | −0.6 | 부름 보유 |
| Razor Shoals (Slippery) | - | Rupture 10 | 1/1.5/2/2.5 | −0.4 | 밀쳐냄 은혜 1개 |
| Wave Pounding (BossDamage) | - | 보스 피해 ×1.2 | 1/1.5/2/2.5 → +20/30/40/50% | −0.6 | 밀쳐냄 은혜 1개 |
| Typhoon's Fury (BonusCollision) | - | 벽 충돌 피해 배율 3.0 | 1/1.25/1.5/1.75 | −0.6 | 밀쳐냄 은혜 1개 |
| Breaking Wave (SlamExplosion) | - | 벽 충돌 시 파동 100 | 1/1.5/2/2.5 | −0.6 | 밀쳐냄 은혜 1개 |
| Rip Current (PoseidonShoutDuration) | - | 부름 지속 +1초, 끌어당김 | 1/1.25/1.5/1.75 | −0.8 | Poseidon's Aid |
| Sunken Treasure (PickedUpMinorLoot) | - | 즉시 잡다한 보상 | T1 | 강화 불가 | - |
| **전설** Second Wave (DoubleCollision) | - | 밀쳐냄 한 번 더 | 전설 | - | (Typhoon's Fury 또는 Breaking Wave) + 밀쳐냄 슬롯 은혜 |
| **전설** Huge Catch (Fishing) | - | 낚시터 확률 +20% | 전설 | - | Ocean's Bounty, Sunken Treasure, Conch Shell 유품 중 2 + 낚시 퀘스트 |

### 5-3. 아테나 [T][L]

| 은혜 (id) | 슬롯 | 값(일반) | 등급 | 석류 | 선행 |
|---|---|---|---|---|---|
| Divine Strike (AthenaWeapon) | 공격 | +40%, 튕겨내기 | T1 | −0.6 | - |
| Divine Flourish (AthenaSecondary) | 특수 | +60%, 튕겨내기 | T1 | −0.6 | - |
| Phalanx Shot (AthenaRanged) | 마법 | 85 | 85/102/119/136 | −0.4 | Beowulf 아님 |
| Phalanx Flare | 마법(Beowulf) | 80 | 1/1.125/1.25/1.375 | −0.4 | Beowulf |
| Divine Dash (AthenaRush) | 돌진 | 10, 튕겨냄 | 10/12/14/16 | −0.4 | - |
| Athena's Aid (AthenaShout) | 부름 | 무적·반사 1.5초, 비용 25 | 1/1.1/1.2/1.3 | −0.835 | 이야기 조건 |
| Sure Footing (TrapDamage) | - | 함정 피해 −60% | 1/1.25/1.5/1.585 → 60/75/90/95% | −0.6 | 보유 안 함 |
| Bronze Skin (EnemyDamage) | - | 받는 피해 −5% | 1/1.5/2/2.5 → 5/7.5/10/12.5% | −0.5 | - |
| Holy Shield (AthenaRetaliate) | - | 피격 시 30 반격 | T1 | −0.2 | - |
| Proud Bearing (PreloadSuperGeneration) | - | 전투 시작 게이지 20% | 1/1.25/1.5/2 → 20/25/30/40% | −0.5 | 부름 보유 |
| Deathless Stand (LastStandDuration) | - | 죽음 저항 후 무적 +2초 | 1/1.25/1.5/1.75 | −0.6 | 죽음 저항 보유 |
| Last Stand (LastStandHeal) | - | 죽음 저항 회복 +10% | 1/1.2/1.4/1.6 | `미확인` | 죽음 저항 |
| Brilliant Riposte (AthenaShield) | - | 튕겨낸 공격 피해 배율 1.8(+80%) | T2 | −0.6 | 공격·특수·돌진·Holy Shield 중 1 |
| Blinding Flash (AthenaBackstabDebuff) | - | 튕겨냄이 Exposed 부여, 뒤 피해 +50% | 1/1.25/1.5/1.75 | −0.6 | 아테나 공격·특수·마법·돌진 중 1 |
| **전설** Divine Protection (ShieldHit) | - | 피해 1회 막는 보호막, 20초마다 재생 | 전설 | - | Brilliant Riposte |

### 5-4. 아프로디테 [T][L]

| 은혜 (id) | 슬롯 | 값(일반) | 등급 | 석류 | 선행 |
|---|---|---|---|---|---|
| Heartbreak Strike | 공격 | +50%, Weak | T1 | −0.6 (+20%p) | - |
| Heartbreak Flourish | 특수 | +80%, Weak | T1 | −0.6 | - |
| Crush Shot | 마법 | 90 | [T] 1/1.11/1.22/1.33 → 90/100/110/120, [F] 90/99/108/117 | −0.4 | Beowulf 아님 |
| Passion Flare | 마법(Beowulf) | `미확인` | `미확인` | `미확인` | Beowulf |
| Passion Dash | 돌진 | 20, Weak | 20/24/28/32 | −0.2 | - |
| Aphrodite's Aid | 부름 | 매혹 5초(최대 충전 피해 2500), 비용 25 | 1/1.1/1.2/1.3 | 매혹 −0.9 | 이야기 조건 |
| Wave of Despair (AphroditeRetaliate) | - | 피격 시 50 + Weak | 1/1.25/1.5/1.75 | −0.2 | - |
| Dying Lament (AphroditeDeath) | - | 처치된 적이 40 폭발 + Weak | T1 | −0.4 | - |
| Different League (ProximityArmor) | - | 근거리(400) 적 피해 −10% | 1/1.25/1.5/1.75 | −0.6 | - |
| Life Affirmation (HealthRewardBonus) | - | 최대 체력·회복 보상 +30% | 1/1.2/1.4/1.6 | −0.6 | 보유 안 함 |
| Empty Inside (AphroditeDuration) | - | Weak 지속 +5초 | 1/1.5/2/2.5 | −0.6 | 아프로디테 슬롯 은혜 |
| Sweet Surrender (AphroditePotency) | - | Weak 적 피해 감소 +10%p | 1/1.25/1.5/1.75 | −0.6 | 위와 같음 |
| Broken Resolve (AphroditeWeaken) | - | Weak 적이 받는 물리 피해 +10% | 1/1.5/2/2.5 | −0.6 | 위와 같음 |
| Blown Kiss (AphroditeRangedBonus) | - | 마법 만피 적 +50%, 사거리 2배 | 1/1.5/2/2.5 | `미확인` | Crush Shot |
| **전설** Unhealthy Fixation (Charm) | - | 15% 확률 매혹 +4초 | 전설 | - | 슬롯 은혜 1 + (Empty Inside, Broken Resolve, Sweet Surrender 중 1) |

### 5-5. 아레스 [T][L]

| 은혜 (id) | 슬롯 | 값(일반) | 등급 | 석류 | 선행 |
|---|---|---|---|---|---|
| Curse of Agony (AresWeapon) | 공격 | Doom 50 | 50/75/100/125 | −0.4 (+30) | - |
| Curse of Pain (AresSecondary) | 특수 | Doom 60 | 60/80/100/120 | −0.34 | - |
| Slicing Shot (AresRanged) | 마법 | 틱 20 | [T] 1/1.1/1.2/1.3, [F] 10/11/13/14 (어긋남) | −0.8 | Beowulf 아님 |
| Slicing Flare | 마법(Beowulf) | 30 | 1/1.2/1.4/1.6 | −0.8 | Beowulf |
| Blade Dash (AresRush) | 돌진 | 틱 10 | [T] 10/12/14/16, [F] 5/6/7/8 (어긋남) | −0.4 | - |
| Ares' Aid (AresShout) | 부름 | 칼날 폭풍 30, 비용 25, 1.2초 | 1/1.25/1.5/1.75 | −0.8 | 이야기 조건 |
| Curse of Vengeance (AresRetaliate) | - | 피격 시 Doom 100 | 1/1.2/1.4/1.6 | −0.2 | - |
| Urge to Kill (IncreasedDamage) | - | 공격·특수·마법 +10% | 1/1.3/1.6/1.9 | −0.6 | - |
| Battle Rage (OnEnemyDeathDamageInstanceBuff) | - | 처치 후 다음 공격·특수 +100% | 1/1.5/2/2.5 | −0.7 | - |
| Blood Frenzy (LastStandDamageBonus) | - | 남은 죽음 저항이 없을수록 피해 +15% | 1/1.5/2/2.5 | −0.6 | 죽음 저항 관련 |
| Black Metal (AresAoE) | - | 칼날 균열 범위(+30) | 1/1.1/1.2/1.3 | −0.6 | 마법·돌진·부름 |
| Engulfing Vortex (AresDrag) | - | 균열이 적을 끌어당기고 0.2초 연장 | T1 | 강화 `미확인` | 마법·돌진·부름 |
| Dire Misfortune (AresLoadCurse) | - | Doom 추가 타격당 +10 | 1/1.2/1.4/1.6 | −0.6 | 공격·특수 |
| Impending Doom (AresLongCurse) | - | Doom 피해 +60%, 지연 +0.5초(1.6초) | 1/1.1/1.2/1.3 | −0.6 | 공격·특수·보복 |
| **전설** Vicious Cycle (AresCursedRift) | - | 균열 연속 타격당 +2 | 전설 | - | Black Metal 또는 Engulfing Vortex |

### 5-6. 아르테미스 [T][L]

| 은혜 (id) | 슬롯 | 값(일반) | 등급 | 석류 | 선행 |
|---|---|---|---|---|---|
| Deadly Strike | 공격 | +20%, 치명타 15% | T1 | −0.6 (치명률은 강화 없음) | - |
| Deadly Flourish | 특수 | +40%, 치명타 20% | T1 | −0.6 | - |
| True Shot (ArtemisRanged) | 마법 | 70, 치명타 10%, 유도 | 70/80/90/100 | −0.4 | Beowulf 아님 |
| Hunter's Flare | 마법(Beowulf) | 55, 치명타 10% | 1/1.145/1.29/1.435 | −0.4 | Beowulf |
| Hunter Dash (ArtemisRush) | 돌진 | 돌진 공격 +50% | 1/1.2/1.4/1.6 | −0.8 | - |
| Artemis' Aid (ArtemisShout) | 부름 | 화살 10발×100, 치명타 35%, 비용 20 | 100/110/120/130 | −0.6 | 이야기 조건 |
| Pressure Points (CritBonus) | - | 모든 치명타 +2% | 1/1.5/2/2.5 | −0.6 | - |
| Clean Kill (ArtemisCritical) | - | 치명타 피해 +15% | 1/1.5/2/2.5 | −0.34 | 치명타 은혜 |
| Hide Breaker (CriticalBufferMultiplier) | - | 방어구에 치명타 +200% | T2 | −0.6 | 치명타 은혜 |
| Hunter Instinct (CriticalSuperGeneration) | - | 치명타 시 게이지 0.25 | 1/1.2/1.4/1.6 | −0.6 | 치명타 은혜 |
| Hunter's Mark (CritVulnerability) | - | 치명타 후 주변 1명 Marked(+30%) | T1 | −0.6 | 치명타 은혜 |
| Support Fire (ArtemisSupportingFire) | - | 공격·특수·마법 뒤 추적 화살 10 | 1/1.2/1.4/1.6 | −0.8 | 아르테미스 은혜 1 |
| Exit Wounds (ArtemisAmmoExit) | - | 적에게 박힌 마법탄이 빠질 때 100 | 1/1.2/1.4/1.6 | −0.6 | 지원 마법 계열 |
| **전설** Fully Loaded (MoreAmmo) | - | 마법탄 +2 | 전설 | - | Exit Wounds, Pressure Points, Support Fire 중 2 |

(Hunter's Mark와 ArtemisShoutBuff: [T]에 부름용 치명타 버프 항목이 더 있으나 [L] 목록에 없음.)

### 5-7. 디오니소스 [T][L]

| 은혜 (id) | 슬롯 | 값(일반) | 등급 | 석류 | 선행 |
|---|---|---|---|---|---|
| Drunken Strike | 공격 | Hangover 4 | 4/5/6/7 | −0.6 (+1.6, [M]은 +1) | - |
| Drunken Flourish | 특수 | Hangover 5 | 5/6/7/8 | −0.6 | - |
| Trippy Shot | 마법 | 폭발 100, 안개 | 100/120/140/160 | −0.4 | - |
| Trippy Flare | 마법(Beowulf) | `미확인` | `미확인` | `미확인` | Beowulf |
| Drunken Dash | 돌진 | Hangover 2 | 2/3/4/5 | −0.8 | - |
| Dionysus' Aid | 부름 | Hangover 15, 비용 25, 1.5초 | 1/1.1/1.2/1.3 | −0.6 | 이야기 조건 |
| After Party (DoorHeal) | - | 전투 후 체력 30%까지 회복 | 1/1.34/1.67/2 | −0.6 | 보유 안 함 |
| Positive Outlook (LowHealthDefense) | - | 체력 40% 이하에서 받는 피해 −10% | 1/1.5/2/2.5 | −0.5 | - |
| Strong Drink (FountainDamageBonus) | - | 샘 완전 회복, 사용 시 피해 +3% | 1/1.34/1.67/2 | −0.8 | 타르타로스 샘 관련 |
| Premium Vintage (GiftHealth) | - | 넥타 획득당 최대 체력 +20 | 1/1.25/1.5/1.75 | −0.6 | `미확인` |
| Peer Pressure (DionysusSpread) | - | Hangover 전염 | T1 | −0.6 | 공격·특수·돌진 |
| Numbing Sensation (DionysusSlow) | - | Hangover 적 감속 15% | [T] 1/1.3~1.5/2~2.2/2.5 | −0.6 | 공격·특수·돌진·부름 |
| Bad Influence (DionysusPoisonPower) | - | 상태 적 3명 이상이면 피해 +50% | T1 | −0.6 | 위와 같음 |
| High Tolerance (DionysusDefense) | - | 안개 안에서 받는 피해 −10~15% | T2 | −0.6 | 마법 |
| **전설** Black Out (DionysusComboVulnerability) | - | 안개+Hangover 적 피해 +60% | 전설 | - | 마법 + (공격·특수·돌진·부름 중 1) |

### 5-8. 데메테르 [T][L]

| 은혜 (id) | 슬롯 | 값(일반) | 등급 | 석류 | 선행 |
|---|---|---|---|---|---|
| Frost Strike | 공격 | +40%, Chill | T1 | −0.6 | - |
| Frost Flourish | 특수 | +60%, Chill | T1 | −0.6 | - |
| Crystal Beam (DemeterRanged) | 마법 | 0.2초마다 8 | 8/9.2/10.4/11.6 | −0.8 | Beowulf 아님 |
| Icy Flare | 마법(Beowulf) | 70 | 1/1.14/1.285/1.43 | −0.8 | Beowulf |
| Mistral Dash | 돌진 | 15, Chill | 15/22.5/30/37.5 | −0.4 | - |
| Demeter's Aid | 부름 | 눈보라 틱 10, 비용 25, 5초 | 10/11/12/13 | −0.6 | 이야기 조건 |
| Snow Burst (CastNova) | - | 마법 시전 시 주위 40 + Chill | 1/1.25/1.5/1.75 | −0.6 | - |
| Ravenous Will (ZeroAmmoBonus) | - | 마법탄 0일 때 피해 +10%, 받는 피해 −10% | 1/2/3/4 | −0.6 | 보유 안 함 |
| Frozen Touch (DemeterRetaliate) | - | 피격 시 10 + Chill 10중첩 | 1/1.5/2/2.5 | −0.2 | - |
| Nourished Soul (HealingPotency) | - | 회복량 +30% | 1/1.075/1.15/1.225 | −0.6 | `미확인` |
| Rare Crop (HarvestBoon) | - | 3방마다 일반 은혜 1/2/3개 승급 | 1/2/3/없음 | 강화 불가 | 보유 안 함 |
| Arctic Blast (MaximumChillBlast) | - | Chill 10중첩 시 80 | 1/1.125/1.25/1.375 | −0.6 | Chill 은혜 1 |
| Killing Freeze (MaximumChillBonusSlow) | - | 적 전원 Chill이면 감속 강화, 0.5초마다 20 | 1/1.25/1.5/1.75 | `미확인` | Chill 은혜 1 |
| Glacial Glare (DemeterRangedBonus) | - | Crystal Beam 지속 +2초, Chill | 1/1.2/1.4/1.6 | −0.5 | Crystal Beam |
| **전설** Winter Harvest (InstantChillKill) | - | Chill 적 체력 10% 이하 분쇄, 주변 50 | 전설 | - | Ravenous Will, Arctic Blast, Killing Freeze 중 2 |

### 5-9. 헤르메스 [T][L][M]

석류 강화 불가. 상태이상 없음. 슬롯을 차지하지 않는다.

| 은혜 (id) | 효과 | 일반/희귀/에픽/영웅 | 선행 |
|---|---|---|---|
| Swift Strike (HermesWeapon) | 공격 속도 | 약 10/20/30/40% 단축 | - |
| Swift Flourish (HermesSecondary) | 특수 속도 | 약 10/20/30/40% | Nemesis 특수 대체 망치 등 제외 |
| Flurry Cast (RapidCast) | 마법 시전 속도 | 20/40/60/80% | 거울 마법탄, Flare 계열 아님 |
| Greater Haste (MoveSpeed) | 이동 속도 | 20/약 22/23/25% 또는 [F] 20/30/40/49% (`미확인`) | - |
| Hyper Sprint (RushSpeedBoost) | 돌진 후 0.5초 가속·피해 감소 30% | 배율 1/1.2/1.4/1.8 | - |
| Greatest Reflex (BonusDash) | 돌진 +1 | +1/2/3/4 | - |
| Greater Evasion (DodgeChance) | 회피 확률 | 10/15/20/25% | - |
| Quick Recovery (RushRally) | 피격 직후 돌진하면 체력 회수 | 30/40/50/60% (0.3초) | - |
| Quick Reload (AmmoReload) | 마법탄 재장전 단축 | 1/1.1/1.222/1.375 배율 | 거울 Infernal Soul |
| Auto Reload (AmmoReclaim) | 적에 박힌 탄 회수 단축(기본 1.6배) | 2/3/4/5 배율 | 거울 Stygian Soul 계열 |
| Side Hustle (ChamberGold) | 방마다 동전 10 | 10/13/16/19 | - |
| Quick Favor (RegeneratingSuper) | 게이지 자동 충전 1 | 2/1.5/1/0.5초마다 | 부름 보유 |
| Second Wind (HermesShoutDodge) | 부름 후 10초 이속·회피 +30% | 30/33/36/39% ([F] 30/37.5/45/52.5) | 부름 보유 |
| Rush Delivery (SpeedDamage) | 이속 증가분의 50%를 피해로 | 50/75/100/125% | Greater Haste, Hyper Sprint, Lambent Plume 중 1 |
| **전설** Greater Recall (Magnetism) | 마법탄이 자동으로 돌아옴 | 전설 | Flurry Cast, Auto Reload, Lambent Plume 중 1 |
| **전설** Bad News (UnstoredAmmoDamage) | 마법탄 박힌 적 피해 +50% | 전설 | Quick Reload 또는 Lambent Plume |

[F]는 Bad News와 Greater Recall의 선행을 Auto Reload / Flurry Cast·Quick Reload로 [L]과 다르게 적었다.

### 5-10. 카오스 [T][L][M]

축복 1개와 저주 1개가 짝. 저주가 끝난 뒤 축복 적용. 선택지 3개, 석류 불가, 축복 등급 1/1.5/2.

| 저주 (ChaosCurse…) | 값 | 저주 (ChaosCurse…) | 값 |
|---|---|---|---|
| 받는 피해(Damage) | ×1.2~1.5 | 이동 속도 | ×0.4~0.6 |
| 함정 피해 | ×3~5 | 돌진 거리 | ×0.5~0.8 |
| 최대 체력 | −25~−49 | 적 수 | ×1.3~1.8 |
| 공격 시 자해 | 3~5 | 특수 시 자해 | 3~5 |
| 마법 시 자해 | 3~5 | 돌진 시 자해 | 2~3 |
| 마법탄 회수 지연 | 10~15초 | 동전 획득 불가 | - |
| 적 처치 시 위험물(DeathWeapon) | `미확인` | 보상 숨김 | 방 4~5개 |

- 대부분 지속은 전투 3~4회 [T].

| 축복 (ChaosBlessing…) | 일반 등급 값 |
|---|---|
| 공격 / 마법 피해 | +30~40% |
| 특수 피해 | +30~60% |
| 돌진 공격 피해 | +40~60% |
| 만피 적 피해 | +30~50% |
| 등 뒤 피해 | +60~80% |
| 마법탄 | +1 (등급 동일) |
| 최대 체력 | +30~40 |
| 은혜 희귀 확률 | +11~20% (에픽·전설 +10%) |
| 도전 방 보상 | 1.5~3.0 |
| 동전 / 보석 / 어둠 | ×1.3~1.5 / ×1.5~1.75 / ×1.5~1.8 |
| 함정 피해 강화 | ×4 |
| 즉시 회복 | 30~60 |
| **전설** Defiance(ExtraChance) | 죽음 저항 +1(50% 회복). 다른 카오스 축복 1개 필요 |

### 5-11. 기타

| 항목 | 값 | 출처 |
|---|---|---|
| Bouldy 축복 | 받는 피해 −1~5%, 공격·특수 +1~5%, 마법 +1~10%, 속도 +1~10%, 동전 +1~10%, 꽝 | [T] |

## 6. 이중 은혜 28개 [L][T]

조건 표기: `공/특/마/돌/부` = 그 신의 공격, 특수, 마법(Flare 포함), 돌진, 부름 은혜 중 아무거나 1개. 양쪽에서 1개씩 필요. 등급·석류 없음.

| 은혜 (id) | 신 | 신 A 조건 | 신 B 조건 | 효과와 수치 |
|---|---|---|---|---|
| Lightning Phalanx (ReboundingAthenaCast) | 제우스+아테나 | 제: 공/특/돌/부 | 아테나: Phalanx Shot | 마법 3회 튕김(450) |
| Smoldering Air (RegeneratingCappedSuper) | 제우스+아프로디테 | 공/특/마/돌/부 | 공/특/마/돌/부 | 게이지 0.2초마다 1 충전, 25까지. 부름 필요 |
| Vengeful Mood (AutoRetaliate) | 제우스+아레스 | 공/특/마/돌/부 | 공/특/마/돌/부 | 보복 효과 3초마다 자동 발동(300). 추가로 보복 은혜 1개 필요 |
| Scintillating Feast (LightningCloud) | 제우스+디오니소스 | 공/특/돌/부 | Trippy Shot | 안개에 번개 60, 0.85초 간격, 5초 |
| Sea Storm (ImpactBolt) | 제우스+포세이돈 | 공/특/마/돌/부 | 공/특/마/부 | 밀쳐냄 시 번개 40 |
| Lightning Rod (AmmoBolt) | 제우스+아르테미스 | 공/특/마/돌/부 | 공/특/마/돌/부 | 바닥 마법탄이 1초마다 번개 70(900) |
| Cold Fusion (JoltDuration) | 제우스+데메테르 | Static Discharge | 공/특/돌/부 | Jolted 10초 유지(공격해도 안 풀림) |
| Sweet Nectar (ImprovedPom) | 포세이돈+아프로디테 | 공/특/마/돌/부 | 공/특/마/돌/부 | 석류 +1 레벨 |
| Curse of Drowning (PoseidonAresProjectile) | 포세이돈+아레스 | Flood Shot/Flare | 아레스: 공/특/돌/부 | 마법이 칼날 균열을 여러 번 일으킴(최대 3회 폭발) |
| Unshakable Mettle (StatusImmunity) | 포세이돈+아테나 | 공/특/마/부 | 공/특/마/부 | 기절 면역, 보스 피해 −10% |
| Exclusive Access (RaritySuperBoost) | 포세이돈+디오니소스 | 공/특/마/돌/부 | 공/특/마/돌/부 | 이후 은혜 등급 상향 |
| Mirage Shot (ArtemisBonusProjectile) | 포세이돈+아르테미스 | 공/특/마/돌/부 | 공/특/마/부 | 마법 2연발(추가분 피해 30%) |
| Blizzard Shot (BlizzardOrb) | 포세이돈+데메테르 | Flood Shot | 데: 공/특/돌/부 | 느린 탄(속도 ×0.3)이 얼음 20 방출 |
| Parting Shot (CastBackstab) | 아테나+아프로디테 | 공/특/마/돌/부 | 공/특/마/돌/부 | 마법이 등 뒤에서 ×1.35 |
| Calculated Risk (SlowProjectile) | 아테나+디오니소스 | 공/특/돌/부 | 공/특/돌/부 | 적 투사체 속도 ×0.5 |
| Stubborn Roots (NoLastStandRegeneration) | 아테나+데메테르 | 공/특/마/돌/부 | 공/특/마/돌/부 | 죽음 저항이 없으면 0.8초마다 1 회복 |
| Deadly Reversal (ArtemisReflectBuff) | 아테나+아르테미스 | 공/특/마/부 | 아테나 공/특 | 튕겨낸 뒤 2초간 치명타 +20% |
| Merciful End (TriggerCurse) | 아테나+아레스 | 아테나 공/특 | 아레스 공/특 | 튕겨냄이 Doom 즉시 발동, +40 |
| Low Tolerance (DionysusAphroditeStackIncrease) | 아프로디테+디오니소스 | 공/특/마/돌 | 공/특/돌/부 | Hangover 최대 +3 |
| Heart Rend (HeartsickCritDamage) | 아프로디테+아르테미스 | 공/특/마/돌 | 공/특/마 | Weak 적 치명타 피해 +150% |
| Curse of Longing (CurseSick) | 아프로디테+아레스 | 공/특/마/돌 | 아레스 공/특 | Doom이 Weak 적에게 반복(계수 0.5) |
| Cold Embrace (SelfLaser) | 아프로디테+데메테르 | 공/특/돌/부 | Crystal Beam | 결정이 플레이어를 따라 조준, ×1.3, +4초 |
| Splitting Headache (PoisonCritVulnerability) | 아르테미스+디오니소스 | 공/특/마/부 | 공/특/돌/부 | Hangover 중첩당 치명타 피격 +1.5% |
| Crystal Clarity (HomingLaser) | 아르테미스+데메테르 | 공/특/돌/부 | Crystal Beam | 광선 유도, ×1.1 |
| Hunting Blades (AresHoming) | 아레스+아르테미스 | Slicing Shot | 아르: 공/특/돌/부 | 칼날 균열이 적 추적 |
| Curse of Nausea (PoisonTickRate) | 아레스+디오니소스 | 공/특/보복 | 공/특/돌/부 | Hangover 0.35초마다 |
| Freezing Vortex (StationaryRift) | 아레스+데메테르 | Slicing Shot/Flare | 데: 공/특/돌/부 | 균열 느려짐(×0.55), Chill |
| Ice Wine (IceStrikeArray) | 디오니소스+데메테르 | Trippy Shot/Flare | 데: 공/특/돌/부 | 마법 결정 방출, ×1.3 |

## 7. 다이달로스 망치 [T][L]

- 등급 없음(항상 일반). 한 판 최대 2개(`기억`). 거울과 무관하며 무기별 목록에서만 나온다.
- 게임 내 영어 이름은 `미확인`이라 내부 id를 적는다. `제외` = 함께 가질 수 없는 것.

### 검 (Stygian Blade) 12개

| id | 효과와 수치 | 제외 |
|---|---|---|
| SwordTwoCombo | 1·2타 25, 시전 ×0.8, 연속 입력(3타 없음) | HeavySecondStrike, Critical, ThirdStrikeCharge(별도 id), Consecration 형태 |
| SwordSecondaryAreaDamage | 특수 피해·범위 ×1.2 | - |
| SwordHeavySecondStrike | 2타 90, 시전 ×1.56 | TwoCombo, Critical, Consecration |
| SwordThrustWave | 3타 검기 30 | - |
| SwordSecondaryDoubleAttack | 특수 2회, 밀쳐냄 없음 | - |
| SwordHealthBufferDamage | 방어구 피해 ×4 | - |
| SwordDoubleDashAttack | 돌진 공격 2회, ×1.2 | - |
| SwordCritical | 3타 ×3, 치명타 40% | TwoCombo, HeavySecondStrike, Consecration |
| SwordBackstab | 등 뒤 ×3 | - |
| SwordCursedLifeSteal | 최대 체력 ×0.4, 타격당 2 회복 | 최대 체력 조건 |
| SwordGoldDamage | 보유 동전 계수 0.05 만큼 피해 | - |
| SwordBlink | 특수가 순간이동, 방어 30% 1초 | - |

[T]에는 SwordThirdStrikeCharge(3타 충전 ×3), SwordSecondaryNovaWave, SwordSecondaryReflection, SwordRandomExplosion, SwordConsecutiveFirstStrike, SwordSecondaryWave, SwordSecondaryBlink도 있으나 [L]의 망치 목록에는 없다. 형태 전용: SwordConsecrationBoost(Arthur 범위 +178).

### 창 (Eternal Spear) 12개

| id | 효과와 수치 | 제외 |
|---|---|---|
| SpearReachAttack | 사거리 ×1.4, 475 이상에서 ×1.4 | - |
| SpearAutoAttack | 자동 연타, 시전 ×0.42 | 회전 계열, 형태 일부 |
| SpearThrowExplode | 투척 폭발 50, 재장전 0.4 | ThrowCritical, ThrowBounce |
| SpearThrowBounce | 7회 튕김, 회당 ×1.3(최대 ×3) | ThrowExplode |
| SpearThrowPenetrate | 투척 방어구 피해 ×5 | - |
| SpearThrowCritical | 투척 ×1.5, 치명타 50% | ThrowExplode |
| SpearSpinDamageRadius | 회전 ×2.25, 범위 ×1.3 | AutoAttack |
| SpearSpinChargeLevelTime | 회전 충전 단축(값 `미확인`) | AutoAttack |
| SpearDashMultiStrike | 돌진 공격 3회, 돌진 거리 ×0.75 | - |
| SpearThrowElectiveCharge | 투척 충전 시 ×3 | Hades 형태 순간이동 |
| SpearSpinChargeAreaDamage | 회전 중 방어 30%, 폭발 40 | AutoAttack |
| SpearAttackPhalanx | 공격이 3갈래 | - |

목록 밖 [T]: SpearSpinTravelRadiusDamage, SpearAttackEscalate(연속당 +5), SpearMultiAttack, SpearThrowFarRangeDamage, SpearSpinDoubleStrike. 형태 전용: SpearSpinTravelDuration.

### 방패 (Shield of Chaos) 12개

| id | 효과와 수치 | 제외 |
|---|---|---|
| ShieldDashAOE | 돌진 공격 ×1.5, 3방향 | - |
| ShieldRushProjectile | 돌진 공격(Bull Rush)이 충격파 80 | RushPunch |
| ShieldThrowFast | 투척 튕김 +4, 속도 ×1.2 | TwoShield(Zeus 형태), Grind, SingleTarget |
| ShieldThrowCatchExplode | 방패 회수 시 폭발 50 | - |
| ShieldChargeHealthBuffer | 돌진 방어구 피해 ×5 | - |
| ShieldChargeSpeed | 돌진 충전 ×0.5 | RushPunch |
| ShieldBashDamage | 근접 타격 2회 | - |
| ShieldPerfectRush | 완벽 타이밍(0.2초) ×6 | RushPunch |
| ShieldThrowElectiveCharge | 투척 충전 0.6초, ×3 | SingleTarget, TwoShield, ThrowRush |
| ShieldThrowEmpower | 투척 후 3초간 2타 +80% | - |
| ShieldBlockEmpower | 막은 뒤 10초간 피해·이속 +20% | - |
| ShieldThrowRush | 투척 돌진 ×3 | ElectiveCharge, TwoShield |

목록 밖 [T]: ShieldThrowSingleTarget, ShieldThrowJumpDamage, ShieldThrowExplode, ShieldDashAttack, ShieldSlowChargeDamage, ShieldAttackCharge, ShieldBashReflect, ShieldRushPunch, ShieldDoubleRush, ShieldThrowGrind, ShieldThrowMultiHit. 형태 전용: ShieldLoadAmmoBoost(Beowulf 방어 30% 3초).

### 활 (Heart-Seeking Bow) 12개

| id | 효과와 수치 | 제외 |
|---|---|---|
| BowDoubleShot | 화살 2발, 사거리 ×0.65 | TripleShot, LongRange |
| BowLongRangeDamage | 675 이상에서 ×3 | DoubleShot, CloseAttack |
| BowSlowChargeDamage | 피해 ×4, 충전 ×2 | TapFire, ChainShot |
| BowTapFire | 3발 연사, 재장전 0.25 | PowerShot, SlowCharge, Hera 형태 |
| BowPenetration | 방어구 피해 ×5, 관통 | Hera 형태 |
| BowPowerShot | 완벽 사격 ×2.5, 판정 ×1.6 | TapFire |
| BowSecondaryBarrage | 특수 화살 +4 | FocusedFire |
| BowTripleShot | 3갈래 | DoubleShot |
| BowSecondaryFocusedFire | 특수 충전 시 ×3.5 | Barrage, Hera 형태 |
| BowChainShot | 3회 튕김, 회당 ×1.15 | SlowCharge |
| BowCloseAttack | 330 이내 ×2.5 | LongRange |
| BowConsecutiveBarrage | 연속 적중당 +3 | Hera 형태 |

목록 밖 [T]: BowDashFan, BowProjectileReturn, BowRandomExplosion, BowSecondaryCharge, BowHomingShot, BowWideShot. 형태 전용: BowBondBoost.

### 총 (Adamant Rail) 12개

| id | 효과와 수치 | 제외 |
|---|---|---|
| GunSlowGrenade | 폭탄이 감속 30%, 받는 피해 +30% | - |
| GunMinigun | 탄창 +6, 연사 ×0.6, 탄 퍼짐 | 무한탄, 산탄, 저격 |
| GunShotgun | 40, 탄창 −6, 간격 ×1.5 | 저격, 무한탄, 연속 계열, Lucifer |
| GunExplodingSecondary | 특수가 로켓 80 | GrenadeDrop, Lucifer |
| GunGrenadeFast | 폭탄 충전 3개(1.5초 회복) | Cluster, Drop |
| GunArmorPeneration | 방어구 피해 ×1.5, 관통 | Heavy, Homing |
| GunInfiniteAmmo | 재장전 없음 | 산탄, 저격, Minigun, Final, Consecutive |
| GunGrenadeCluster | 폭탄 5개, 각 ×0.7 | Fast, Drop, Lucifer |
| GunGrenadeDrop | 낙하 폭탄 ×4, 범위 ×1.45 | Fast, Cluster, 로켓, Lucifer |
| GunHeavyBullet | 범위 275, 감속 | ArmorPen, ChainShot, Lucifer |
| GunChainShot | 1회 튕김 | 산탄, 유도, Heavy, Lucifer |
| GunHomingBullet | 유도, ×1.1, 탄속 ×0.3 | ArmorPen, Chain, 산탄, Lucifer |

목록 밖 [T]: GunSniper, GunDashAmmo, GunConsecutiveFire(+2), GunFinalBullet(마지막 탄 ×8), GunEmptyClipBlast(100), GunGrenadeProjectileSpeed. Lucifer 형태 전용 5개: LoadedGrenadeBoost(범위 ×1.5, 피해 ×2.5), Laser(연속 +0.75), Speed(충전 ×0.5), Wide(3갈래), InfiniteAmmo.

### 주먹 (Twin Fists) 12개

| id | 효과와 수치 | 제외 |
|---|---|---|
| FistReachAttack | 사거리 650, ×1.1 | Gilgamesh |
| FistDashAttackHealthBuffer | 돌진 공격 방어구 피해 ×10 | - |
| FistTeleportSpecial | 특수 순간이동 40 | Vacuum, ChargeSpecial |
| FistDoubleDashSpecial | 돌진 특수 ×2, 범위 450 | Fireball |
| FistChargeSpecial | 특수 충전 ×2 | Teleport, Fireball, Vacuum |
| FistKill | 처치 시 2% 회복 | - |
| FistSpecialLand | 착지 충격 90 | Fireball, Weave 형태 |
| FistAttackFinisher | 마무리 타격 ×1.6 | ChargeAttack, Heavy, Gilgamesh |
| FistConsecutiveAttack | 연속 적중 가산(Gilgamesh는 +5) | - |
| FistSpecialFireball | 특수가 화염구 50 | Gilgamesh, Teleport, Charge 등 |
| FistAttackDefense | 공격 중 받는 피해 −30% | - |
| FistHeavyAttack | 40, 시전 ×1.05(3타 ×1.6) | Finisher, Gilgamesh |

목록 밖 [T]: FistChargeAttack, FistDoubleSpecial, FistSpecialWave, FistThrowSpecial. 형태 전용: FistDetonateBoost.

## 빠진 것

- 원본 스크립트와의 줄 단위 대조(자동 요약으로 추출). 수치 확정 전 핵심 값은 다시 확인 필요.
- 게임 버전, 1.0 이후 패치별 수치 차이.
- [T]와 [F]가 어긋나는 값: Thunder Dash, Electric Shot, Crush Shot, Slicing Shot, Blade Dash, Zeus' Aid(50 대 60), Greater Haste, Second Wind, Razor Shoals.
- Passion Flare, Trippy Flare의 값·등급.
- 일부 석류 계수: Storm Lightning, Last Stand, Engulfing Vortex, Blown Kiss, Killing Freeze.
- 일부 보조 은혜의 정확한 선행(Premium Vintage, Nourished Soul, 죽음 저항 계열, 부름의 이야기 조건).
- 판당 신 수 제한(4)과 망치 최대 개수(2)는 `기억`.
- 교환·우선 항목이 섞이는 정확한 순서와 난수 처리의 세부.
- Marked의 기본 치명타 확률, Ruptured 중첩, 부름 최대 충전(게이지 100)의 신별 배수 효과(지속 배수: 대부분 6, 아레스 5, 데메테르 2 [T]).
- 다시 뽑기의 횟수·비용 세부, Approval Process 단계별 막히는 수.
- 망치 강화의 게임 내 영어 이름과 [L] 목록 밖 id의 실제 출현 여부.
- 카오스 DeathWeapon 저주 수치, 카오스 등급 확률, Rare Crop의 희귀·에픽 확률.
- Hermes Greatest Reflex 등 등급 확률이 헤르메스 표 외 요인에 받는 영향.
