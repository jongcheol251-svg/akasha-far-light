# 담당자용 안내

## 구조
- `scenes/boot.tscn`이 시작 장면. 불러오는 화면(`scripts/ui/loading.gd`)부터 띄우고 `scenes/app.tscn`(App)을 뒤에서 읽어 연다. 타이틀 → 탐사선(`Ship`) → 한 판(`RunDirector`) → 결과 → 탐사선. 훈련장은 `Training`(meta/training.gd). 진행자(host) 없이 `main.tscn`만 여는 예전의 훈련실은 재미 기준을 재는 시험에만 쓴다.
- `Game`(main.gd)은 전투 한 칸. `host`가 흐름을 정하고 `mods`가 수치를 바꾼다. **host가 없고 mods가 비면 재미 기준과 글자까지 같아야 한다.**
- `scripts/run/`: RunState(저장되는 상태), RunDirector(구역, 문, 보상), EncounterBuilder(편성), Rewards(가방), RunRules(확률과 수량), RunMap(지역의 갈림길 지도. 문은 `RunState.map`의 선에서 나온다).
- `scripts/run/harm.gd`: 잃은 체력의 장부(쓰러진 까닭). `Game.cause`에 지금 다치게 할 수 있는 것(적 또는 [이름, 공격])을 두면 탄과 장판이 이어받는다. 화면은 `ui/fall_card.gd`와 결산 창. 쓰러진 동안 남의 화면을 보는 것은 `Game.eyes`와 `eye()`
- `scripts/ui/rise_cards.gd`(유물이 오르는 연출), `mate_card.gd`(동료의 공명·각성), `keepsake_icon.gd`(소지품 그림): 보여 주기만 하고 규칙과 난수를 건드리지 않는다.
- 지도와 보상은 `state.rng`, 전투 안은 `game.fight_rng`와 `mods.rng`만 쓴다. `randf()`를 쓰면 같은 시드의 판이 달라진다.
- 저장은 구역에 들어갈 때 한 번. 이어하면 그 구역의 처음부터다. RunState에 필드를 더하면 `FIELDS`에도 적는다.

| 담당 | 고치는 곳 |
|---|---|
| 유물 | `scripts/mods/`, `data/relics.gd`, `data/upgrades.gd` |
| 적 | `scripts/foes/`, `data/foes.gd`, `data/bosses.gd`, `data/regions.gd` |
| 성장 | `scripts/meta/`, `scripts/ui/meta/`, `data/keepsakes.gd`, `recorder.gd`(클래스 이름은 RecorderData), `contracts.gd`, `texts.gd`, `heroes.gd`(장비 형태) |

새 `class_name`을 만들면 `--headless --path game --import`를 한 번 실행한다. `Recorder`는 sim.gd가 쓰는 이름이라 쓸 수 없다.

## 보정(Mods)
모든 출처가 `mods.attach(source, id, {level, rarity})`와 `detach(source, id)`로 붙고 떨어진다. source: pact(브린의 계약), relic, upgrade, keepsake, recorder, contract, form, vending, item. 최대 체력이 바뀔 수 있으면 `director.change_mods(func(): …)` 안에서 부른다.

```gdscript
"id": {"name": "이름", "desc": "공격 피해 +{a}", "show": {"a": {"rarity": [0.4, 0.6, 0.8, 1.0], "percent": true}},
  "stats": [{"stat": "attack_damage", "add": {"rarity": [0.4, 0.6, 0.8, 1.0], "level": 0.1}, "when": {"back": true}}],
  "on": [{"event": "hit", "when": {"slot": "attack"}, "chance": 0.5, "cooldown": 0.5, "do": "chain", "damage": 10}],
  "flags": ["free_link"], "encounters": 6, "time": 2.0, "then": "다음 id", "until_relic": true}
```
- 값: 숫자 또는 `{base, rarity[], rank[](단계별), each(단계마다), level(2레벨부터), stack(겹침마다)}`의 합. `show`에는 `percent`, `flat`(0.45배로 표시)을 더할 수 있다.
- 계산: `(기본 + flat) × (1 + add 합) × mul들`. 피해는 `damage`와 `칸_damage`를 한 덩어리로 더한 뒤 치명타 3배, 받는 쪽 보정(상태 이상, 보스와 정면 감소).
- 재사용 대기시간을 줄이는 것은 **스킬 가속**(`q_haste`, `e_haste`, `dash_haste`, `guard_haste`)의 `flat`으로 적는다. 대기시간 = 원래 시간 × 100 ÷ (100 + 가속), 가속은 500까지(`Mods.HASTE`). `*_cooldown`에는 대기시간을 늘리는 것(저주, 대가)만 적는다. 어기면 `run_relic_tests`의 `words`가 잡는다.
- `encounters`: 전투 수, `time`: 초, `then`: 끝난 뒤 붙는 항목(먼 빛의 축복).

**수치 이름**
- 피해: `damage`, `attack_damage`, `q_damage`, `magic_damage`, `dash_damage`, `e_damage`, `call_damage`, `effect_damage`(추가 피해만), `armor_damage`, `trap_damage`, `crit`, `칸_crit`, `crit_damage`, `knockback`
- 리샤: `max_hp`, `max_over`, `heal`, `move_speed`, `guard_move_speed`, `dodge`, `hurt_invuln`, `damage_taken`, `attack_speed`, `attack_range`, `attack_angle`, `attack_step`, `guard_max`, `guard_cooldown`, `guard_angle`, `guard_convert`, `taunt_radius`, `throw_range`, `throw_speed`, `throw_cooldown`, `hover_time`, `shield_radius`, `shield_timeout`, `leap_width`, `e_duration`, `e_cooldown`, `e_radius`, `dash_count`, `dash_distance`, `dash_cooldown`, `dash_invuln`, `q_haste`, `e_haste`, `dash_haste`, `guard_haste`
- 적: `enemy_damage`, `enemy_hp`, `boss_hp`, `enemy_speed`, `enemy_pace`, `enemy_count`
- 판: `start_credits`, `start_revives`, `start_dice`(문), `start_pick_dice`(선택지), `revive_ratio`, `rare_chance`, `epic_chance`, `gold_chance`, `price`, `credit_gain`, `shard_gain` 등 `재화_gain`, `room_heal`, `region_interest`, `call_gain`, `call_start`, `fountain_heal`, `fountain_chance`, `chest_chance`, `chest_reward`

**조건(when)**: `slot`, `tag`(step1~3, throw, return, recall, leap, trap), `back`, `undamaged`, `armored`, `boss`, `elite`, `kind`, `foe_hp_below`, `statuses_min`, `status`, `far`, `near`, `hp_below`, `hp_above`, `over_min`, `shield_out`, `e_active`, `in_fight`, `in_boss`. 더하려면 `mods/conditions.gd`.

**사건(event)** ctx에는 `game`, `pos`와 아래 값이 있다.
- 적에게: `hit`·`kill`·`crit`(target, hit, slot, dealt), `effect_hit`(추가 피해), `armor_break`, `status`(target, status), `spawn`, `boss_phase`
- 리샤: `swing`(step, dir), `throw`, `catch`, `leap_end`, `dash_start`, `dash_end`(from), `guard`(attacker, amount), `evade`(대쉬로 피함. 닿아 있는 틱마다 오므로 `cooldown`을 쓴다), `dodge`, `before_hurt`(`ctx["cancel"] = true`면 무효), `hurt`(dealt), `death`(`ctx["revive"]`에 체력을 넣으면 일어남), `e_start`, `e_end`, `call`(charge 1 또는 4), `tick`(delta)
- 상태: `peak`(target, status: 겹침이 가득 참), `jolted`(감전이 터짐), `shove`(밀쳐 냄)
- 막거나 맞지 않아도 나가는 것: `Hero.press_on`(기본 공격이 맞으면 `guard`), `_near_miss`(대쉬로 흘리면 `hurt`). 이때의 사건은 `Mods.sham`으로 유물에만 간다. 정말로 막거나 맞아야 하는 것에는 `"real": true`를 적는다(`studio/design/relics-guard.md`)
- 판: `room_start`, `room_end`(kind, hurt), `room_exit`, `relic`(id)

**효과(do)**: `mods/effects/`나 `meta/effects/`에 `extends ModEffect` 파일을 두면 파일 이름이 곧 `do`다. 있는 것: `chain`, `area`, `call_area`, `status`, `heal`, `stack`, `shield`(보호막), `pass_on`(상태 옮기기), `stun`, `grant`(잠깐 붙는 보정), `mates`(동료에게 나눠 줌), `claim`(맞은 것으로 침). 피해는 `strike()`, 고정 피해는 `flat()`(0.45배), 장판은 `game.add_zone()`(zone.gd 첫머리).

**상태 이상**: `Status.DEFS`에 한 줄. `burst`(늦게 터짐), `tick`(지속 피해), `none`. `stats`의 `dealt, taken, speed, pace`는 겹침마다 더해진다.

**유물**: `Relics.ALL`에 `line`, `slot`, `tier`, `needs`(선행 묶음들), `pickable`, `levels`. 선택지 규칙은 `mods/offers.gd`. 유물이 한 개라도 있는 계열만 문에 나온다. `heroes`(이 사람들에게만 나옴. 효과가 없는 모험가를 반드시 뺀다), `least`(이 등급부터 나옴). 계열의 주인은 `Relics.LINES`의 `who`, 호감도로 열리는 것은 `Relics.LOCKS`, 건네는 말은 `data/aid_lines.gd`, 영구 지원은 `Companions.AIDS`.

**조력 단계와 초월**: `data/steps.gd`. 단계의 수는 `AT`, 각성하는 수는 `Links.WAKE`, 초월은 `TOP`과 `ZENITH`. 초월에만 쓰는 효과는 `mods/effects/`의 `stride, surge, deflect, turncoat, audit, blades, feast, familiar, joker, wisps, timeslip`.

**공명과 각성**: `data/links.gd`에 한 줄. 붙이고 떼는 일은 유물이 바뀔 때 `Mods`가 저절로 한다(source `resonance`, `awaken`). 새 유물을 더하면 공명의 `needs`에 넣을지 보고, 도감의 말 `data/codex_lines.gd`와 그림 내용 `studio/art/codex/relic-icons.md`도 더한다. 정점은 `run/peak.gd`.

**유물의 그림**: `assets/icons/relic/<id>.png`를 두면 저절로 쓴다. 공명과 각성의 상징은 `assets/icons/link/<resonance|awaken>_<id>.png`. 받은 그림은 `tools/bring_art.gd`로 옮긴다. 없으면 기술이나 하는 일의 그림.

**유물 화면**: 도감 `ui/meta/album.gd`(모든 유물과 얻는 법), 유물 현황 `ui/mods_screen.gd`(지금 든 것, 함께하면 모두의 것), 훑어보기 `ui/peek.gd`(V를 누르는 동안). 셋이 `RelicCell`, `RelicSheet`, `LinkChip`을 함께 쓴다.

**보스 러시의 정산**: `run/rush.gd`의 `mark`(싸움 시작)와 `note`(끝)가 사람마다 `record["rush_fights"]`에 쌓고, `summary`가 화면과 저장(`rush.recent`)이 함께 읽는 자료를 만든다. 그리는 것은 `ui/rush_log.gd`, 지난 도전은 `ui/meta/rush_record.gd`.

**바닥이 무너지는 방**: `terrain.collapse()`는 적과 사람뿐 아니라 문과 장치도 남은 바닥으로 옮긴다. 시험과 자동 플레이는 `RoomFloor.reaches()`로 문까지 걸어갈 수 있는지 본다.

## 적과 보스
- `Foes.ALL`에 넣고 `cost`와 `regions`를 적으면 편성에 나온다: `hp, radius, speed, keep(거리), rest, color, shape(box/sphere/cylinder/capsule), height, ranged, light(약한 공격에도 경직), steady(경직 없음), immovable, front(정면 피해 배율), tags, from(지역 안 순번), max(물결마다), mid(중간 보스의 추가 공격), attacks`. tags의 `machine`은 E에 정지한다.
- 공격 공통: `type, start(시작 거리), min, windup, active, recovery, interval, damage, unblockable, then(이어질 공격 번호), chained(then으로만 씀), status`. 종류별 값은 `foes/attacks/`의 각 파일 첫머리. 새 파일을 두면 파일 이름이 곧 `type`이다.
- 정예(`+`)의 특성은 `data/affixes.gd`(지역별 목록)와 `scripts/affix.gd`(하는 일). 한 판의 정예마다 하나씩 붙고 체력 막대 위에 이름이 뜬다.
- 거대한 보스는 `foes/leviathan.gd`처럼 `Boss`를 잇고 몸을 직접 만든다. 화면은 `camera_rig.ask`로 넓힌다.
- 더 쓸 수 있는 키: `parts`(겉모습 도형), `turn`(초당 도는 각도), `strafe`(옆으로 빨리 돎), `open_recovery`(공격 뒤 빈틈에는 정면 방어가 풀림). 공격 종류: `blink`, `shelter`, `explode`, `vanish`, `lanes`(줄지어 때림), `safe`(밝은 원만 안전), `link`(둘 사이를 이음), `whirl`(돌며 쫓음), `mine`, `split`(분신), `rally`(부추김).
- 탄의 키: `twist`(차례마다 돎), `back`(되돌아옴), `reel`(맞으면 끌어당김), `look`(`spear`, `disc`). 그 밖에 `trail`(돌진의 불길), `daze`(내리찍기가 기둥에 맞으면 더 누움), `halo`, `ghost`, `shade`는 `Foes`의 첫머리.
- 사람을 겨누는 공격은 `aimed()`로 서 있는 사람마다 하나씩 낸다. 걸어서 피하는 공격은 `refuge()`에 안전한 자리를 적어야 자동 플레이가 피한다.
- 분신과 보스가 부르는 적은 `regions`를 비우고 도감에서 뺀다. 원칙은 `studio/design/foes-and-bosses.md`.
- 특별한 행동은 `"script": "res://scripts/foes/이름.gd"`(Foe나 Boss를 이음). 얇은 보호막은 `enemy.barrier`.
- 이름 끝의 `+`는 정예, `*`는 중간 보스(HP 6배, 크기 1.5배).
- 보스는 `Bosses.ALL`: `open`(처음 쓰는 공격 번호), `phases[{at, summon, around(방 둘레에 나타남), invuln, attacks, speed_mul}]`, 짝이 있으면 `mate`와 `alone`(짝을 잃은 뒤의 공격), 막대가 여럿이면 `bars[{hp, open, phases}]`(첫 막대의 체력은 `hp`). `regions.gd`의 `bosses`는 조합들의 목록이고 하나를 뽑는다.
- **아직 없는 보스 이름은 붉은 강습 기체로 대신 나온다.** 그 지역의 적이 하나도 없으면 전체 적에서 뽑는다.

## 판 밖 성장
- 탐사선의 자리는 `meta/ship.gd`의 `STATIONS`. `ui/meta/<id>.gd`(`extends Screen`, `build()`에서 `add_label`, `add_button`)를 두면 '준비 중' 대신 열린다. `get_meta("info")`에 자리 정보, `app.save`에 저장, 휴식 구역에서도 `keepsakes`가 열리며 이때는 `app.run`이 있다(`Loadout.put_keepsake`를 `change_mods`로 감싼다).
- 한 판에 싣는 곳은 `meta/loadout.gd`, 저장의 새 항목은 `Save.defaults()`, 재화는 `save.gain`과 `save.spend`. 바꾼 뒤 `save.write()`.
- 아직 없는 것: 물건의 전투 수 세기, 도움 모드의 효과, 해금 규칙, 공사의 효과, 대사 표시.

## 시험 (`godot --headless --fixed-fps 60 --path game --script …`)
- `res://tests/run_flow_tests.gd -- mods,boss` : 이름으로 골라 실행. `full:1-10`은 시드 범위. 데이터를 더하면 `mods`가 이름, 설명, 효과 파일을 검사한다.
- `res://tests/run_screen_tests.gd` : 보상 카드, 지도, 돌입과 전투 종료를 실제 화면으로 연다. 카드의 종류를 더하면 여기에 넣는다(다른 시험은 고르는 화면을 흉내만 낸다).
- `res://tests/run_link_tests.gd` : 공명, 각성, 정점. `res://tests/run_codex_tests.gd` : 도감의 말과 도감, 유물 현황, 훑어보기(혼자와 넷).
- `res://tests/run_text_tests.gd` : 게임 안의 모든 글에서 오탈자, 띄어쓰기, 물음표를 찾는다. 글을 고치면 돌린다. 기준은 `studio/design/text-guide.md`.
- `res://tests/run_net_tests.gd` : 함께하기의 연결. 가짜 공유기(`net_street.gd`)로 이 컴퓨터 안에서만 잇는다. 연결은 `scripts/net/link.gd`, 설명은 `studio/design/multiplayer.md` 9절.
- `res://tests/run_tests.gd` : 훈련실 규칙. `res://tests/sim.gd` : 재미 기준. `bot.gd`와 `sim.gd`는 고치지 않는다.
- 화면 저장: `--path game --script res://tests/capture_run.gd -- 폴더` (`--headless` 없이)

## 동료: 외상, 계약, 의뢰서
- 규칙은 `meta/companions.gd`. 의뢰 조건은 `REQUESTS`에 한 줄, 센 값은 `Companions.count(save, 인물, 양)`. 호감도(`level`)는 혜택만 정한다. 합류 여부는 `save.data["crew"]`.
- 계약은 `data/pacts.gd`의 얻는 것(`GAINS`)과 대가(`COSTS`)의 짝. 이름은 `dark_berry+thin_stem`처럼 적고 `Pacts.find`가 합친다. 화면 글 `text`와 수치를 함께 고친다.
- 외상은 `state.debt`. 빌리는 규칙은 `RunDirector.can_borrow`와 `_on_credit`, 갚는 곳은 `_settle_debt`, 갚는 지역은 `state.debt_due`. 시리우스의 설명은 `_explain_loan`.
- 화면이 닫힌 뒤 불리는 콜백(이야기, 예약)은 `talk.gd`처럼 static으로 만든다. 닫힌 화면의 함수는 불리지 않는다.
- 비교 측정: `studio/tools/pact-check.py`

## 우클릭과 발밑 표시
- `heroes.gd`의 `"counter": true`이면 막기 대신 반격이다. 규칙은 `hero.gd`의 `COUNTER_*`, 성공했을 때 하는 일은 모험가마다 `_counter`류 함수. 사건은 막기와 같은 `guard`.
- `near()`가 돌려주는 칸과 막대, `choices()`의 동그라미가 모험가 곁에 뜬다. `mark_list(enemy)`는 적 머리 위의 표시다.
- 문 아래의 설명은 `MapIcons.ABOUT`과 `WITH`. 방 종류를 더하면 여기에도 적는다.
- 계약의 대가에 `"skip": "counter"`를 적으면 보호막을 쓰지 않는 모험가에게 나오지 않는다.

## 지형
- 배치는 `run/terrain_maker.gd`가 무작위로 정한다(지역별 재료는 `regions.gd`의 `terrain`). 웅덩이의 `shift`와 함정의 `roam`은 전투 중에 자리를 옮긴다.
- `scripts/terrain.gd`: 기둥, 물, 쇳물, 틈의 규칙과 수치. `scripts/run/terrain_maker.gd`: 구역마다 배치. 지역별 목록은 `data/regions.gd`의 `terrain`(기둥 수, 무작위로 고르는 묶음 `sets`, 보스방).
- 움직이는 장치(밀물, 운반대, 중력 우물)는 `scripts/gimmicks/<type>.gd`. 배치는 `layout["gimmicks"]`, 전투 중에 더할 때는 `terrain.add_gimmick`.
- 피해 분류(tags): `trap`(모든 지형), `fire`(화염구와 쇳물. 젖으면 절반), `fall`(추락), `lightning`(젖은 적에게 +30%). 기둥이 충격파를 막으면 사건 `cover`가 난다.
- 시험: `tests/run_terrain_tests.gd`

## 겉모습의 모형과 장식
- 보상과 장치의 모형은 `look/trinket.gd`. prop의 `data.model`이 유물 계열이나 보상 종류의 이름이면 그 모형이 뜬다(`_이름` 함수). 새 보상을 만들면 여기에 하나 더한다.
- 벽을 따라 놓는 장식과 바닥 무늬는 `look/clutter.gd`. 몸이 닿지 않는 자리(벽에서 0.34m)에만 두어 규칙을 바꾸지 않는다.
- 회복은 `hero.heal`을 거치면 십자 조각이 저절로 뜬다.
- 전투를 이긴 방식(`_feat`: 완벽, 아슬아슬)의 보상은 `RunRules`의 `PERFECT_*`, `CLOSE_*`.

## 갈림길 지도
- `scripts/run/run_map.gd`: 지도 만들기와 규칙. 방 수는 `data/regions.gd`의 `widths`, 평균 횟수는 RunRules의 `MAP_*`.
- `ui/map_screen.gd`, `ui/map_view.gd`: 지도 화면(M, Tab). `ui/map_icons.gd`: 지도와 문이 함께 쓰는 그림. 새 방 종류를 만들면 여기에 이름, 설명, 그림을 더한다.
- 시험: `tests/run_map_tests.gd`(지도 3,000장).

## 막을 수 없는(보라색) 공격
- 규칙은 `foes/foe_attack.gd`의 `PURPLE_*`와 `RING_SPEED`. 자료의 `windup`에 1.35를 곱하고, 빨라진 적도 실제 1.1초 아래로 줄지 않는다. 훈련실의 강습 포드는 재미 기준을 잰 값 그대로다.
- 새 공격을 만들면 `cue_lead()`가 '닿기 0.35초 전'이 되는지 확인한다. `run_foe_tests.gd -- purple`이 자료의 모든 보라색 공격을 신호 뒤 0.25초 늦은 대쉬로 피해 본다.
- `run_bot.gd`의 봇은 고리를 반응 시간만큼 늦게 본다(훈련실의 `bot.gd`는 즉시 안다).

## 직사각형이 아닌 방
- 모양은 `data/rooms.gd`(지역 id → 모양 목록). 목록이 없는 지역과 보스방, 상점 등은 예전의 직사각형(`half`, `cut`)이다. 훈련실도 그대로다.
- `room_floor.gd`(RoomFloor): 안쪽 판정, 벽으로 되돌리기, 길 찾기(`route`), 등장 자리(`spawn_points`), 물건 자리(`nooks`), 바닥 그물. `room_view.gd`가 그린다. 지금 방의 것은 `Arena.floor`(없으면 null).
- 몸은 `Arena.clamp_point`, 허공을 넘는 것은 `Arena.clamp_air`로 되돌린다. 리샤에게 걸어가는 적은 `Enemy.path()`를 거친다.
- 시험: `run_room_tests.gd`가 `Rooms.ALL`의 모든 모양과 뒤집은 모양을 검사한다. 모양을 더하면 이것만 돌려도 끊긴 길, 막힌 문, 좁은 곳을 찾는다.
