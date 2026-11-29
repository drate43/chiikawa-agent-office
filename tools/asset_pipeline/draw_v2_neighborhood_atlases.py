#!/usr/bin/env python3
"""Draw eight views and four registered walk poses for each original neighbor."""
from pathlib import Path
import sys

FRAME = 88
INK = "#564448"
ANGLES = [(15, .77, False), (10, .9, False), (0, 1, False),
          (-10, .9, False), (-15, .77, False), (-10, .9, True),
          (0, 1, True), (10, .9, True)]
GAIT = [(0, 0, 0), (4, -2, -1), (0, 0, -2), (-2, 4, -1), (0, 0, 0)]

# Separate head, clothing and hand-held objects keep each silhouette legible.
DESIGNS = {
    "acorn_post": (
        "#efc090", "#578e9c", "#72564f",
        "M-22-35 Q-24-47-13-52 Q4-62 18-50 Q25-45 23-33 Q21-19 1-18 Q-19-18-22-35Z",
        '<path d="M-23-43 Q-25-62-4-63 Q15-65 23-48 Q7-42-23-43Z" fill="#466c87"/>'
        '<path d="M-19-46 Q-1-50 22-48 L27-45 Q14-39-11-41Z" fill="#638ca4"/>',
        '<path d="M-15-22 L17 0" stroke="#784f49" stroke-width="3"/>'
        '<rect x="7" y="-9" width="20" height="14" rx="3" fill="#c78051"/>'
        '<path d="M8-7 L16-2 L25-7" fill="none"/>',
    ),
    "shell_tinker": (
        "#eac4a7", "#86a381", "#7c6351",
        "M-20-32 Q-27-37-24-47 Q-20-54-13-50 Q-3-55 11-51 Q18-54 23-47 Q26-41 21-36 Q21-20 1-19 Q-18-18-20-32Z",
        '<path d="M-18-46 Q-10-56 9-52 Q16-51 20-46 Q6-49-2-44 Q-10-39-18-46Z" fill="#8c6252"/>',
        '<path d="M1-9 Q0-22 10-22 Q20-22 21-8" fill="none" stroke="#8b643d"/>'
        '<path d="M-2-9 L24-9 L21 4 Q10 7 1 4Z" fill="#dfac61"/>'
        '<path d="M1-5 H23 M4-1 H21 M8-8 L9 3 M16-8 L16 3" stroke="#9c713e" stroke-width="1.15"/>',
    ),
    "folded_book": (
        "#e5caaf", "#ab829c", "#71586d",
        "M-22-38 Q-20-55-3-55 Q17-55 22-40 Q24-22 5-19 Q-21-17-22-38Z",
        '<path d="M-23-37 Q-26-51-16-55 Q-2-62 13-55 Q22-51 23-42 Q9-44 3-51 Q-5-41-23-37Z" fill="#76576e"/>',
        '<path d="M-16-14 Q-8-16 1-12 Q9-17 18-16 L20-3 Q11-3 1 1 Q-8-4-17-3Z" fill="#648879"/>'
        '<path d="M-14-15 Q-7-16 1-12 Q10-17 17-17 L18-6 Q10-6 1-2 Q-7-6-15-6Z" fill="#fff0c6"/>'
        '<path d="M1-12 V-2 M-11-12 L-4-10 M6-11 L13-13" fill="none" stroke-width="1.1"/>',
    ),
    "reed_keeper": (
        "#efd1a1", "#c78757", "#806452",
        "M-18-35 Q-21-49-10-53 Q-2-59 7-55 Q20-51 20-36 Q19-24 0-22 Q-18-22-18-35Z",
        '<path d="M-27-44 Q-14-48-15-51 Q-13-61 2-61 Q16-61 17-49 Q32-48 31-43 Q25-37 4-39 Q-20-36-27-44Z" fill="#e4b66f"/>'
        '<path d="M-16-49 Q0-46 17-49 L20-45 Q1-41-19-45Z" fill="#9a6954"/>',
        '<path d="M8-13 Q6-21 13-23 Q21-25 22-17" fill="none"/>'
        '<path d="M6-15 H23 L22-1 Q16 4 7 0Z M24-12 L31-19 L34-17 L25-6Z" fill="#719c9a"/>'
        '<path d="M29-19 L32-22 L37-18 L34-16Z" fill="#9bbcb0"/>',
    ),
}


def ellipse(x, y, rx, ry, color, stroke="none", opacity=1):
    return f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="{color}" stroke="{stroke}" opacity="{opacity}"/>'


def draw_pose(name, design, column, row):
    skin, coat, shoes, head, hair, prop = design
    offset, width, back = ANGLES[column]
    turn = -1 if offset < 0 else 1
    gaze = abs(offset)
    stride_left, stride_right, bob = GAIT[row]
    if row and column % 2:
        stride_left, stride_right = stride_right, stride_left
    parts = [
        f'<g transform="translate({column * FRAME + 44} {row * FRAME + 82}) scale({turn} 1)" '
        f'stroke="{INK}" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">',
        ellipse(0, 1, 22, 3, "#54624d", opacity=.19),
        ellipse(-10 - stride_left, -4 - max(0, stride_left / 2), 6.7, 3.2, shoes, INK),
        ellipse(10 - stride_right, -4 - max(0, stride_right / 2), 6.7, 3.2, shoes, INK),
        f'<g transform="translate(0 {bob}) scale({width} 1)">',
        f'<path d="M-10-24 Q-19-21-20-9 Q-16-5-11-12 M10-24 Q19-21 20-9 Q16-5 11-12" fill="{skin}"/>',
        f'<path d="M-12-25 Q0-29 12-25 Q17-20 17-8 Q0-3-17-8 Q-18-19-12-25Z" fill="{coat}"/>',
        '<path d="M-13-9 Q0-6 14-9" fill="none" opacity=".32" stroke-width="1.1"/>',
    ]
    if back:
        parts.append('<path d="M-11-20 Q0-16 11-20" fill="none" opacity=".48" stroke-width="1.2"/>')
    else:
        parts.append('<path d="M-8-23 L-3-16 L0-19 L3-16 L8-23" fill="#f1ddd0"/>')
        parts.extend(ellipse(0, y, 1.1, 1.1, INK) for y in (-13, -9))
    parts.append(f'<g transform="translate({gaze * .23} 0)"><path d="{head}" fill="{skin}"/>{hair}')
    if back:
        parts.append('<path d="M-13-31 Q0-25 12-31" fill="none" opacity=".19"/>')
    else:
        for x in ([gaze - 4] if gaze == 15 else [gaze - 7, gaze + 5]):
            parts.extend([ellipse(x, -34, 1.6, 2.25, INK), ellipse(x - .35, -34.75, .45, .5, "#fff4dd")])
        mouth = gaze if gaze < 15 else 15
        parts.append(f'<path d="M{mouth-2}-28 q2 2 4 0" fill="none" stroke-width="1.15"/>')
        parts.append(ellipse(gaze - 9, -29, 2.7, 1.25, "#dc9c87"))
    parts.append("</g>")
    if not back or name in ("acorn_post", "reed_keeper"):
        parts.append(f'<g transform="translate(0 -8)">{prop}</g>')
        if name != "acorn_post":
            parts.append(ellipse(16, -16, 3, 3, skin, INK))
    elif name == "shell_tinker":
        parts.append('<path d="M13-13 L23-12 L21-2 L15-2Z" fill="#dfac61"/>')
    parts.append("</g></g>")
    return "\n".join(parts)


def main(destination):
    destination.mkdir(parents=True, exist_ok=True)
    for name, design in DESIGNS.items():
        frames = [draw_pose(name, design, column, row)
                  for row in range(len(GAIT)) for column in range(len(ANGLES))]
        atlas = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{8 * FRAME}" height="{5 * FRAME}">',
                 *frames, "</svg>"]
        (destination / f"{name}.svg").write_text("\n".join(atlas) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
