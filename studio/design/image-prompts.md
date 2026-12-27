# 그림 요청문

**세 사람의 표정 그림 21장은 2026-12-25에 받아 게임에 넣었다.** 표정 요청문은 다시 만들 때를 위해 남긴다. 남은 것은 아래의 설계도(아홉 명), 무기와 정령, 네 지역의 분위기, 적과 보스 그림이다. **리샤의 설계도 한 장**으로 시작한다(NAI는 지금, ChatGPT는 12월 27일부터). 만드는 순서와 고르는 기준은 `art-production.md`에 있다.

NAI V5 Full(Anime)로 브린, 로빈, 플로레인의 표정 그림을 7장씩 만든다. 요청문은 [제안]이며 아직 실제로 만들어 보지 않았다. 첫 장의 결과를 보고 고친다.
이미 있는 6명은 `studio/art/portraits/overview.png`에서 한눈에 볼 수 있다.

## 순서
1. **기본 표정 한 장부터.** 아래 `공통` + `인물` + `기본 표정`을 이어 붙여 넣고, 마음에 드는 한 장이 나올 때까지 만든다.
2. 고른 그림을 **Precise Reference의 Character Reference**에 넣고 나머지 표정 6장을 만든다. 같은 시드를 쓰고 표정 문장만 바꾼다. 옷까지 같게 하는 선택(Prefer same outfit)을 켠다.
3. 표정이 잘 안 바뀌면 Director Tools의 **Emotion**으로 기본 그림의 표정만 바꿔 본다.
4. 아래 파일 이름으로 저장하면 총책임자가 크기와 도트를 맞춰 게임에 넣는다.

공식 안내가 서로 다른 점: V5 소개 페이지는 Precise Reference를 "출시 뒤 추가 예정"이라고 하고, 사용 설명서는 V5에서 된다고 한다. 화면에 없으면 3번 방법을 쓴다.

| 설정 | 값 |
|---|---|
| 크기 | 1024 × 1024 |
| 단계(Steps) | 28 이하 |
| Guidance | 5~6 (공식 설명서의 V3 이후 권장값) |
| Quality Tags | 켜기(Light) |
| 배경 | 투명. 안 되면 단색 회색 배경으로 만들고 배경 제거를 쓴다 |

- Precise Reference는 공식 설명서 기준으로 그림 한 장을 만들 때마다 참고 그림 하나에 5 Anlas가 더 든다.
- NAI가 만든 도트는 칸의 크기가 고르지 않을 수 있다. 받은 뒤에 기존 그림과 같은 크기(4픽셀이 한 칸)로 맞추는 처리를 총책임자가 한다.

## 공통 (모든 그림의 맨 앞)
```
Detailed pixel art character portrait, crisp square pixels, clean dark outline, thin white rim light around the silhouette, limited color palette, cel shading. Bust portrait from the chest up, one character, centered, facing the viewer, whole head visible with a little space above, both shoulders visible, arms down, hands not visible. Transparent background.
```

### 넣지 않을 것 (Undesired Content)
```
blurry, smooth gradient, painterly, photorealistic, 3d render, text, logo, watermark, frame, scenery, multiple characters, hands, weapon, cropped head, extra ears, partially erased background
```

## 인물 (공통 다음)

### 브린 → `bryn`
```
1boy, adult man in his early thirties, handsome half-incubus with an elegant and distant air. Messy short black hair, pointed ears, dark reddish-brown eyes, light stubble. A crown of black thorny vines with a small purple gem. A dark plum high-collared robe with a V-shaped neckline, faint purple vine markings on the upper chest, black thorn vines and a small cluster of dark grapes on the shoulder, purple gem brooch.
```

### 로빈 → `robin`
```
1boy, young adult man, 25 years old, calm professional ranger. Messy short blond hair falling over his forehead, blue-violet eyes, clean-shaven. A dark brown hood worn over his head, brown hooded cloak, dark green high-collared shirt, leather strap across the chest with a metal buckle, arrow fletchings visible behind one shoulder.
```

### 플로레인 → `florain`
```
1girl, adult elf woman, proud and prickly cook. Long bright orange hair, center-parted, one thick braid over the front of her right shoulder and the rest loose, long pointed ears, golden olive eyes, sharp eyebrows. A green dress with short puffed sleeves and a cream linen apron.
```

## 표정 (맨 뒤)
| 파일 이름 | 붙이는 문장 |
|---|---|
| `neutral.png` | `Neutral expression, closed mouth, looking at the viewer.` |
| `happy.png` | `Happy expression, warm smile, softened eyes.` |
| `sad.png` | `Sad expression, lowered eyebrows, downcast eyes, closed mouth.` |
| `angry.png` | `Angry expression, furrowed brows, glaring, clenched teeth.` |
| `surprised.png` | `Surprised expression, wide eyes, raised eyebrows, slightly open mouth.` |
| `concerned.png` | `Worried expression, knitted brows, slight frown.` |

### 인물마다 하나씩 [제안]
| 인물 | 파일 이름 | 뜻 | 붙이는 문장 |
|---|---|---|---|
| 브린 | `offer.png` | 계약을 권하는 미소 | `Faint knowing smile, half-lidded eyes, head slightly tilted, tempting but polite.` |
| 로빈 | `focused.png` | 활을 겨눌 때의 집중 | `Focused expression, narrowed eyes, steady gaze, calm closed mouth.` |
| 플로레인 | `huffy.png` | 틱틱대는 얼굴 | `Annoyed pout, one eyebrow raised, looking slightly away, faint blush.` |

감정은 인물의 성격보다 크게 하지 않는다. 브린은 크게 웃지 않고, 로빈의 화는 차분하며, 플로레인의 기쁨은 조금 숨기는 느낌이 어울린다. 결과가 지나치면 문장 앞에 `subtle`을 붙인다.

## 예시: 브린의 기본 표정에 넣을 전체 문장
```
Detailed pixel art character portrait, crisp square pixels, clean dark outline, thin white rim light around the silhouette, limited color palette, cel shading. Bust portrait from the chest up, one character, centered, facing the viewer, whole head visible with a little space above, both shoulders visible, arms down, hands not visible. Transparent background. 1boy, adult man in his early thirties, handsome half-incubus with an elegant and distant air. Messy short black hair, pointed ears, dark reddish-brown eyes, light stubble. A crown of black thorny vines with a small purple gem. A dark plum high-collared robe with a V-shaped neckline, faint purple vine markings on the upper chest, black thorn vines and a small cluster of dark grapes on the shoulder, purple gem brooch. Neutral expression, closed mouth, looking at the viewer.
```

## 그다음에 만들 그림 [제안]
표정 그림이 끝난 뒤에 만든다. 게임에 그대로 넣지 않고, 도트용 인형과 배경 부품을 만들 때 보는 기준 그림이다. 그래서 도트가 아니어도 된다.

### 리샤의 앞·옆·뒤 설계도 → `studio/art/design/lisha_sheet.png`
가로로 긴 크기로 만들고, 가능하면 `lisha/neutral.png`를 Character Reference로 넣는다. 가슴 아래의 옷은 그림이 없어 지어낸 것이므로 마음에 드는 대로 고쳐도 된다.
```
Character design reference sheet, the same character shown three times in full body: front view, side view, back view, standing upright in a relaxed neutral pose, arms slightly away from the body, same height, evenly spaced, flat even lighting, clean lines, plain light gray background. 1girl, young adult woman, 21 years old, knight adventurer. Very long loose red hair with one long curved ahoge, red eyes, small white bandage on her cheek, white bandage around her neck. Dark navy high-collared coat with a white cross emblem on the chest, dark plate shoulder armor with red lines, brown leather strap across the chest with a red diamond-shaped gem, dark armored gloves and boots. No weapon, no shield.
```

### 스타폴 시티의 분위기 → `studio/art/design/starfall.png`
```
no humans, scenery, high-angle view looking down at a rooftop platform of a futuristic city at night, wide open metal and concrete floor in the center, railings and broken edges, pink and teal neon signs without letters, warm orange lamps, thin steam from vents, dark indigo and violet sky glow, blurred city lights far below, detailed miniature diorama look, soft depth of field, strong light and shadow.
```

## 나머지 여덟 명의 설계도 [제안]
2026-12-25에 표정 그림을 보고 썼다. 아직 만들어 보지 않았다. **리샤를 먼저 만들어 도트까지 가 본 뒤에** 나머지를 만든다. 리샤에서 요청문의 약점이 드러나면 여기도 함께 고친다.

쓰는 법: `설계도 공통` + `인물`을 이어 붙인다. NAI는 그 인물의 `neutral.png`를 Character Reference로 넣는다. ChatGPT는 `neutral.png`를 함께 올리고 앞에 `Use the attached portrait as the exact reference for the face, hair, colors and upper clothing.`을 붙인다. 허리 아래는 그림이 없어 지어낸 것이다. 소유자가 다르게 생각하면 그 말을 따른다.

### 설계도 공통
```
Character design reference sheet, the same character shown three times in full body: front view, side view, back view, standing upright in a relaxed neutral pose, arms slightly away from the body, same height, evenly spaced, flat even lighting, clean lines, plain light gray background. No weapon, no text.
```

| 인물 | 파일 | 붙이는 문장 |
|---|---|---|
| 보든 | `boden_sheet.png` | `1boy, heavyset stocky man, 30 years old but looks middle-aged, tired face, short brown stubble beard. Red baseball cap, black headset with a microphone, open dark camouflage field jacket with many pockets, olive camouflage shirt over a navy collar, small blue glowing gadgets clipped to the chest, cargo pants, worn work boots.` |
| 백하 | `baekha_sheet.png` | `1boy, anthropomorphic fox man with orange fur and white muzzle, tall pointed ears, messy orange hair, blue eyes, large fluffy fox tail with a white tip. Long blue scarf, dark brown tactical outfit with straps, pouches and small glowing blue lights, dark trousers, boots.` |
| 시리우스 | `sirius_sheet.png` | `1boy, short slender android who looks fully human, expressionless. White short hair with yellow inner strands, golden eyes. Very high dark collar covering the mouth, oversized dark gray techwear coat with orange lines and white panels, dark trousers, heavy boots.` |
| 루벨리아 | `rubelia_sheet.png` | `1girl, 21 years old half-dragon woman. Very long crimson hair, red eyes, two ridged red horns curving upward, long red dragon tail. Black hood with gold embroidery, dark long-sleeved robe with a cape over the shoulders and gold trim, small gold star brooch, full modest coverage, ankle-length skirt, dark boots.` |
| 루이 | `louis_sheet.png` | `1boy, 20 years old, silver-white hair half tied back, green eyes, brass goggles with blue lenses on his head. Wide royal blue half-cape coat with gold embroidery, white shirt with a cravat and green gem, dark vest with leather belts, brass shoulder fittings, dark trousers, tall leather boots, tool case at the hip.` |
| 로빈 | `robin_sheet.png` | `1boy, 25 years old, calm ranger, messy short blond hair, blue-violet eyes. Dark brown hood and long brown cloak, dark green high-collared shirt, leather chest strap with a metal buckle, quiver on the back, leather gloves, brown trousers, tall soft boots.` |
| 브린 | `bryn_sheet.png` | `1boy, man in his early thirties, elegant and distant, messy short black hair, pointed ears, dark reddish-brown eyes, light stubble. Crown of black thorny vines with a small purple gem, floor-length dark plum high-collared robe, black thorn vines and dark grapes over one shoulder, purple gem brooch, dark boots.` |
| 플로레인 | `florain_sheet.png` | `1girl, adult elf woman, long bright orange hair with one thick braid over the front of her right shoulder, long pointed ears, golden olive eyes. Green knee-length dress with short puffed sleeves, cream linen apron, small pouches of herbs on the belt, brown leather boots.` |

### 무기와 함께 싸우는 것 → `weapons.png`, `spirits.png`
도트에서는 무기의 윤곽이 인물을 구분해 준다. 한 장에 모아 만든다.
```
Weapon design sheet, side view, evenly spaced on a plain light gray background, clean lines, bold readable silhouettes, no text: a longsword and a dark hexagonal shield with red edges; a compact machine pistol with a long magazine and a round metal shield; three slim katanas with glowing blue edges; a pair of heavy golden gauntlets; a one-handed sword with a red gem; a huge steampunk greatsword shaped like a screwdriver with brass gears; a slender recurve bow with green ribbons; a war scythe made of black thorny vines; a tall elegant longbow with leaf carvings.
```
```
Creature design sheet, front view and side view of each, plain light gray background, simple bold shapes, no text: a small dog made of clear dark blue water; a small bear made of brown stones and moss; a small indigo fox made of lightning with a bolt mark on its forehead; a tiny pale green wind spirit shaped like a bird.
```

## 나머지 세 지역의 분위기 [제안]
`starfall.png`처럼 배경 부품을 만들 때 보는 기준 그림이다. 색과 볼거리는 `art-direction.md`의 표를 따랐다.

| 지역 | 파일 | 요청문 |
|---|---|---|
| 오숀 | `ohsone.png` | `no humans, scenery, high-angle view looking down at a ruined stone temple platform standing in a dark teal sea at night, cracked mossy flagstones, wide open floor in the center, broken pillars and lit braziers around the edge, distant waterfall with white foam, slanting light rays, mist, detailed miniature diorama look, soft depth of field.` |
| 아키츠 콜로니 | `akitsu.png` | `no humans, scenery, high-angle view looking down at a riveted steel platform inside a colossal foundry, wide open floor in the center, rivers of molten orange metal below, turning gears, conveyor belts with glowing ingots, red paper lanterns without letters, red gate, red grass growing between plates, dark purple shadows, sparks, detailed miniature diorama look, soft depth of field.` |
| 외우주 | `outer.png` | `no humans, scenery, high-angle view looking down at a floating stone altar engraved with star patterns, wide open floor in the center, cracks glowing with pale violet light, broken ancient ruins and slowly turning stone rings around it, floating rocks, deep navy starry void, one distant soft white light far below, detailed miniature diorama look, soft depth of field.` |

## 적과 보스 [제안]
한 장에 한 지역씩 모으면 같은 지역의 적이 한 무리로 보인다. 앞에 붙이는 문장은 같다.
```
Enemy design sheet, front view and side view of each, full body, evenly spaced on a plain light gray background, clean lines, bold silhouettes readable at small size, limited colors, no text:
```

| 파일 | 붙이는 문장 |
|---|---|
| `foes_starfall.png` | `an orange boxy maintenance robot with heavy arms; a small round security drone with one glowing eye; a dome-shaped drop pod with landing legs; a small rust-colored beetle robot with a circular saw on its back; a teal cylindrical gun turret; a red angular assault mech with a blade arm; a blue slim assault mech with a rifle; a bulky green artillery mech.` |
| `foes_ohsone.png` | `a big red mutated crab with a thick shell and one oversized claw; a waterlogged shambling corpse with seaweed; a floating pale ghostly spirit orb with a trailing veil; a robed hooded diver with a lantern staff; a tall serpent-cult mystic in deep teal robes with a snake staff; a large water serpent head rising from a pool.` |
| `foes_akitsu.png` | `a masked gang swordsman in a dark suit; a corporate guard in heavy armor with a tall riot shield; a lean mercenary sniper with a long rifle and red visor; a pale vampire mercenary in a long red-lined coat; a small bat; a tribal-futuristic spear warrior with a round shield and red war paint; a huge axe warrior with a wolf pelt.` |
| `foes_outer.png` | `a faceless cult priest in white and gold robes with a halo-shaped collar; a tall armored angel made of pale light with four thin wings; a small floating mote of light; the final boss, a tall humanoid figure made of white light wearing a broken star crown and a long cloak of night sky, holding a sword of light.` |

### 만들고 나서 볼 것
- [ ] 세 방향의 옷, 머리 길이, 장식의 위치가 서로 맞는다. 다르면 앞모습을 기준으로 삼고 표시해 둔다
- [ ] 엄지손톱 크기로 줄여도 누구인지 안다
- [ ] 아홉 명을 나란히 놓았을 때 대표 색이 겹치지 않는다. 리샤와 루벨리아가 둘 다 붉으므로 방패와 뿔이 잘 보여야 한다
- [ ] 알려진 작품의 인물, 상표, 글자가 섞이지 않았다

## 저장할 곳
`studio/art/portraits/bryn/`, `robin/`, `florain/`. 폴더는 만들어 두었다. 그 밖의 그림은 `studio/art/design/`에 넣는다. 크기나 배경이 조금 달라도 그대로 넣으면 된다.

## 참고
생김새는 `studio/reference/portraits/`의 세 그림과 캐릭터 시트를 따랐다. 사용법은 NovelAI 공식 문서에서 확인했다: [V5 소개](https://novelai.net/v5), [Precise Reference](https://docs.novelai.net/en/image/precisereference), [Director Tools](https://docs.novelai.net/en/image/directortools), [Quality Tags](https://docs.novelai.net/en/image/qualitytags), [Steps와 Guidance](https://docs.novelai.net/en/image/stepsguidance).
