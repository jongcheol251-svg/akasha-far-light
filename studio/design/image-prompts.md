# 그림 요청문

**세 사람의 표정 그림 21장은 2026-12-25에 받아 게임에 넣었다.** 표정 요청문은 다시 만들 때를 위해 남긴다. 남은 것은 맨 아래의 설계도와 분위기 그림이다.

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

## 저장할 곳
`studio/art/portraits/bryn/`, `robin/`, `florain/`. 폴더는 만들어 두었다. 그 밖의 그림은 `studio/art/design/`에 넣는다. 크기나 배경이 조금 달라도 그대로 넣으면 된다.

## 참고
생김새는 `studio/reference/portraits/`의 세 그림과 캐릭터 시트를 따랐다. 사용법은 NovelAI 공식 문서에서 확인했다: [V5 소개](https://novelai.net/v5), [Precise Reference](https://docs.novelai.net/en/image/precisereference), [Director Tools](https://docs.novelai.net/en/image/directortools), [Quality Tags](https://docs.novelai.net/en/image/qualitytags), [Steps와 Guidance](https://docs.novelai.net/en/image/stepsguidance).
