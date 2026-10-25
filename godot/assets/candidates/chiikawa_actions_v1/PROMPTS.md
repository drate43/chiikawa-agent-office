# 치이카와 행동 키포즈 v1 프롬프트

모델: `agy` + `gemini-3.8-flash-medium`(이미지 생성기 호출). 입력 참고: `front_official.png`, 걷기 v2 S 프레임 0(`walk_S_0.png` 복사본), D 시트는 공식 측면 그림(왼쪽을 봄). 참고 파일은 gitignore된 `references/local/chiikawa_walk_pilot_refs/`에 복사본으로 둡니다. 각 시트는 공통 프롬프트 + 시트별 프롬프트를 이어 붙여 호출했습니다. 공통 프롬프트의 `SHEETNAME`은 `sheet_A` 등으로 치환했고, 절대 경로는 이 문서에서 `<refs>`로 줄였습니다.

## 공통
```
Use your image-generator to make ONE image: a character action key-pose sheet on a plain pure white background (#FFFFFF), arranged as a strict grid of equal cells with generous white space between cells, no text, no labels, no grid lines, no ground line, no cast shadow, no speech bubbles. Name the output file with the words SHEETNAME in it. Do not run any shell commands; only view the reference images and call the image generator. Do not modify any reference files.
Character: Chiikawa, flat 2D hand-drawn illustration, exactly in the style of the official reference <refs>/front_official.png and of the already-approved game sprite <refs>/walk_v2_S_style_ref.png : one huge round off-white head-body blob (fill colour about #F8F7F5), two tiny round ears, plain round dark eyes with a big white highlight and a short eyebrow curve above each eye, tiny cat-like mouth, round pink cheeks with short hatch marks, dark brown outline of constant thickness, very short stubby arms and legs, flat soft colours. Every pose uses the SAME character size, head-to-body ratio, outline thickness and colours, and the character's feet (or body bottom) sit on the same baseline in every cell of a row. Exactly two ears, two arms, two legs per pose. Use only the minimal props named below, drawn in the same flat outlined style.
```

## 시트 A
```
Grid: 2 columns x 4 rows (8 cells). Each ROW is one behaviour, the two columns are two key poses of a looping action. All characters face the camera (front view).
Row 1 gathering (foraging in the forest, a small berry as the only prop): pose 1 crouching low, both hands reaching down toward a small round berry on the ground; pose 2 standing up holding the small berry in both hands in front of the chest, smiling.
Row 2 studying (canon: episode 58, Chiikawa studying at a desk-less standing/sitting pose; prop: one open book): pose 1 holding an open book with both hands in front of the body, eyes looking down at it; pose 2 same but head tilted slightly, one hand lifted as if turning a page.
Row 3 qualification_exam (weed-pulling certification test; props: one test paper and one pencil): pose 1 holding a test paper in both hands, looking worried; pose 2 holding a pencil in one hand over the paper, writing.
Row 4 waiting (waiting in front of a notice board, no board drawn): pose 1 standing still with both hands clasped in front of the belly, looking up slightly; pose 2 same but weight shifted, one foot tapping, eyes glancing sideways.
```

## 시트 B
```
Grid: 2 columns x 4 rows (8 cells). Each ROW is one behaviour, the two columns are two key poses. All characters face the camera (front view).
Row 1 idle (neutral): pose 1 standing relaxed, arms at sides, eyes open; pose 2 same stance with a tiny sway and eyes gently closed in a blink.
Row 2 eating (canon: episode 42, eating at the ramen shop; single prop: one onigiri rice ball): pose 1 holding the onigiri with both hands up near the mouth; pose 2 taking a bite, cheeks slightly puffed, eyes happy.
Row 3 resting: pose 1 sitting on the ground with legs stretched forward, hands on the belly, relaxed; pose 2 same sitting pose with sleepy half-closed eyes, head tilted slightly.
Row 4 receive_reward (one-shot, after finishing weed work; single prop: one small cloth reward pouch): pose 1 both arms held out forward with open hands, eager face; pose 2 hugging the small pouch against the chest, very happy face with closed smiling eyes.
```

## 시트 C
```
Grid: 3 columns x 3 rows (9 cells). Each ROW is one one-shot reaction with three key poses in time order from left to right. All characters face the camera (front view). No props.
Row 1 surprised (task failed): pose 1 startled, eyes wide, both arms flung up; pose 2 jumping slightly with feet off the ground, mouth open; pose 3 landed, frozen with wide eyes and hands pressed to cheeks.
Row 2 celebrating (test passed): pose 1 crouching ready to jump; pose 2 jumping with both arms raised high, big happy open-mouth smile, feet off the ground; pose 3 landed, arms still up, smiling with closed eyes.
Row 3 disappointed (test failed): pose 1 standing with a drooping face; pose 2 shoulders slumped, head lowered, arms hanging; pose 3 deeply slumped, eyes teary, tiny sigh.
```

## 시트 D
```
Grid: 1 row x 4 columns (4 cells). Side view, the character faces RIGHT (direction E) in every cell. The official side profile reference <refs>/side_official_facing_left.png faces LEFT: mirror it so the character faces right (one eye, one cheek, one ear visible, small mouth bump). Single prop: a sasumata (a long wooden pole with a U-shaped two-prong head, the weapon used in the anime episode 18 weeding/hunting scene), held with both hands.
Behaviour hunting (extermination): cells 1 and 2 are the READY stance (sasumata held diagonally forward at the ready, knees slightly bent; cell 2 slightly different bob/stance); cells 3 and 4 are the ATTACK (cell 3 pulling the sasumata back, cell 4 thrusting the sasumata forward to the right, body leaning forward). Same size and baseline in all four cells.
```
