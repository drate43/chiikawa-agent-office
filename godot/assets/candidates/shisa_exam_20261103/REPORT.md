# shisa 시험(qualification_exam) — Gemini 웹 시도 기록, 미채택 (2026-11-03)

**런타임에 연결하지 않았습니다.** 시사의 testing·reviewing은 지금도 `context_studying/exam.json`·`sticker.json`(파란 책 공부 그림)을 고릅니다.

| 원본 | 대화 URL | 결과 | SHA-256 |
| --- | --- | --- | --- |
| `raw/exam_shisa_gemini_try1.png` | https://gemini.google.com/app/b7b5873d0b41a8a7 | 폐기 68 (14 · 24 · 16 · 7 · 7) | `2ed2bcdce236fb72…` |
| (try2) | https://gemini.google.com/app/9b4d48320eed7379 | 이미지 생성 한도로 생성 안 됨 | — |

- 폐기 이유: 게임 그림과 다른 도트(픽셀) 화풍으로 그려졌고, 하트 눈썹이 찌푸린 화난 얼굴로 바뀌었으며, ②에 클립보드와 별도의 낱장 종이가 하나 더 있습니다.
- 다음 시도: `raw/PROMPT_try2_not_generated.txt`(매끈한 선, 부드러운 하트 눈썹, 종이는 클립보드에 한 장). 쉬는 프레임은 옆을 보는 idle 0번 대신 정면인 3번을 쓸 예정이었습니다.
- 입력: `raw/shisa_ref.png`(`references/local/`에 시사 공식 정면이 없어 `shisa_v1_look_around` 1프레임만 확대, 원본 무수정), 프롬프트 `raw/PROMPT_try1.txt`.
