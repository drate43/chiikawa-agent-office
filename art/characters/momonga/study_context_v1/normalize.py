# coding: utf-8
from pathlib import Path
from PIL import Image
import json,hashlib,shutil
root=Path('/Users/ymkim/Desktop/playground/chiikawa_agent_office');art=root/'art/characters/momonga/study_context_v1';out=root/'godot/assets/candidates/momonga_study_context_v1'
src=Path('/Users/ymkim/.codex/generated_images/01a182d2-5254-7cf0-b590-9f3fc1968707/exec-6b89eb33-b935-4a1b-8702-caeb1ead6a9a.png');shutil.copy2(src,art/'raw.png')
im=Image.open(src).convert('RGBA');im.putalpha(im.getchannel('A').point(lambda a:a if a>=64 else 0));bbox=im.getbbox();im=im.crop(bbox);factor=min(116/im.width,100/im.height);im=im.resize((round(im.width*factor),round(im.height*factor)),Image.Resampling.LANCZOS);candidate=Image.new('RGBA',(128,128));offset=((128-im.width)//2,114-im.height);candidate.alpha_composite(im,offset);candidate.save(out/'studying.png')
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
record={'character_id':'momonga','visual_score':82,'minimum':75,'body_height':80,'body_source_top':400,'source_bbox':bbox,'candidate_bbox':candidate.getbbox(),'raw_sha256':sha(art/'raw.png'),'candidate_sha256':sha(out/'studying.png'),'reference':'art/characters/momonga/hunt_context_v1/idle_reference.png','reference_sha256':sha(root/'art/characters/momonga/hunt_context_v1/idle_reference.png'),'distribution_allowed':False,'manual_approved':False}
(art/'review.json').write_text(json.dumps(record,indent=2)+'\n')
folder=root/'godot/assets/candidates/momonga_action_clips/context_studying';base=json.loads((root/'godot/assets/candidates/momonga_action_clips/context_hunting/action.json').read_text());base.pop('weapon_in_art');base.update({'action_id':'context_studying','animation_id':'context_studying','behavior':'studying','sheet_path':'res://assets/candidates/momonga_study_context_v1/studying.png','sheet_sha256':record['candidate_sha256'],'visual_score':82,'body_height':80,'production_record':'art/characters/momonga/study_context_v1/','temporary_source':'Generated same-character book and pencil study keypose; game reconstruction'})
entries=[]
for file,id,behavior in [('action.json','context_studying','studying'),('exam.json','context_exam','qualification_exam'),('sticker.json','context_sticker','sticker_work')]:
 data=dict(base,action_id=id,animation_id=id,behavior=behavior,representative_picture=behavior!='studying');(folder/file).write_text(json.dumps(data,indent=2)+'\n');entries.append('context_studying/'+file)
p=folder.parent/'index.json';index=json.loads(p.read_text());index['clips']=entries+[e for e in index['clips'] if e not in entries];p.write_text(json.dumps(index,indent=2)+'\n');print(record)
