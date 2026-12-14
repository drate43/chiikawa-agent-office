"""From the project root: blender -b --factory-startup --python-exit-code 1 -P tools/check_resident_expressions.py"""
from pathlib import Path

import bpy


def load(resident, stem="motions"):
    src = Path("art/characters") / resident / "solo_3d_v2" / (stem + ".blend")
    bpy.ops.wm.open_mainfile(filepath=str(src.resolve()), load_ui=False, use_scripts=False)
    return bpy.context.scene


def faces(scene, name, count=8):
    start = next(marker.frame for marker in scene.timeline_markers if marker.name == name)
    for i in range(count):
        scene.frame_set(start+i)
        yield {o.name.split('.')[0] for o in scene.objects if not o.hide_render}


def meal(rows, after=()):
    for i, visible in enumerate(rows):
        assert 'Eye' in visible and 'Lid' not in visible, (i, visible)
        assert ('Exhale' in visible) == (i in after), (i, visible)


scene = load('kurimanju')
for action in ('eating_S', 'kurimanju_v1_shell_S', 'kurimanju_v1_snack_S'):
    meal(faces(scene, action))
meal(faces(scene, 'kurimanju_v1_sip_S'), (5, 6))
meal(faces(load('kurimanju', 'ramen'), 'kurimanju_v1_ramen_S'))
scene = load('kurimanju', 'personal')
meal(faces(scene, scene.timeline_markers[0].name, 12), (8, 9))

for resident in ('chiikawa', 'hachiware', 'usagi'):
    scene = load(resident)
    surprise = list(faces(scene, 'surprised_S'))
    assert any('Ooh' in row for row in surprise)
    assert not any('Tear' in row for row in surprise)
    if resident == 'chiikawa':
        assert any('Tear' in row for row in faces(scene, 'codex_disappointed_S'))
        for action in ('studying_S', 'qualification_exam_S'):
            poses = list(faces(scene, action))
            assert all({'FocusBrow', 'Eye'} <= row and 'Brow' not in row for row in poses[1:7])
    if resident == 'hachiware':
        assert any({'SpeakingBrow', 'Song'} <= row for row in faces(scene, 'canon_friend_S'))
    if resident == 'usagi':
        for row in faces(scene, 'usagi_unique_02_S'):
            assert 'Eye' in row and 'Lid' not in row and 'Ooh' not in row

for resident in ('momonga', 'shisa', 'kani', 'rakko', 'kurimanju'):
    scene = load(resident)
    for name in ('surprised_S', 'codex_surprised_S'):
        poses = list(faces(scene, name))
        assert any('Startle' in row for row in poses) and 'Startle' not in poses[-1]
        assert all('Exhale' not in row and 'Breath' not in row for row in poses)
    assert all('Hesitate' in row and 'Lid' not in row for row in faces(scene, 'codex_disappointed_S'))
    if resident == 'kani':
        assert all('QuietChin' in row for row in faces(scene, 'kani_v1_book_S'))
        assert any('Greeting' in row for row in faces(scene, 'kani_v1_offer_S'))
    if resident == 'rakko':
        assert all({'Watch','QuietChin'} <= row for row in faces(scene, 'rakko_v1_mentor_S'))
    if resident == 'momonga':
        assert any('RoundEye' in row for row in faces(scene, 'surprised_S'))
    if resident == 'shisa':
        assert sum('Lid' in row for row in faces(scene, 'shisa_v1_serve_S')) == 3
print("Resident expressions OK (8 residents, 52 Kurimanju meal frames)")
