# momonga 시험(qualification_exam) — Gemini 웹 시도 기록, 미채택 (2026-11-03)

**런타임에 연결하지 않았습니다.** `momonga_action_clips/qualification_exam`은 이전 상태 그대로이고, testing은 지금도 `context_studying/exam.json`(공부 그림)을 고릅니다.

| 원본 | 대화 URL | 결과 | SHA-256 |
| --- | --- | --- | --- |
| `raw/exam_momonga_gemini_try1.png` | https://gemini.google.com/app/7ff396462c09f50f | 폐기 78 (15 · 26 · 19 · 11 · 7) | `ea2c44f51dfb78db…` |

- 폐기 이유: 꼬리가 idle의 연하늘이 아니라 짙은 회청색이어서 idle ↔ 동작 프레임이 바뀔 때마다 꼬리 색이 튑니다(정체성 특징 훼손이라 75~79 조건부 통과 대상이 아님). ②에서 연필 끝이 종이에 닿지 않고 클립보드가 뒷면처럼 보여 "쓰기"가 약합니다.
- 다음 시도: `raw/PROMPT_try2_not_generated.txt`(꼬리 색 #C4E0F2 지정, 시험지 앞면과 연필 접촉 명시). Gemini 이미지 생성 한도에 걸려 보내지 못했습니다.
- 입력: `raw/momonga_ref.png`(공식 `references/local/momonga/marudai_chara_img04.png` + `momonga_v1_tail` 1프레임, 원본 무수정), 프롬프트 `raw/PROMPT_try1.txt`.
