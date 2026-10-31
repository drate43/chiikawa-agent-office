# coding: utf-8
from PIL import Image,ImageOps,ImageDraw
from pathlib import Path
import json,hashlib,shutil
root=Path('/Users/ymkim/Desktop/playground/chiikawa_agent_office')
art=root/'art/characters/momonga/ground_walk_context_v1'; out=root/'godot/assets/candidates/momonga_ground_walk_context_v1'
src=Path('/Users/ymkim/.codex/generated_images/01a182d2-5254-7cf0-b590-9f3fc1968707/exec-bf8bca76-6a2e-4697-8b23-bd2c26787a06.png')
shutil.copy2(src,art/'raw.png');im=Image.open(src).convert('RGBA');print('size',im.size)
alpha=im.getchannel('A'); alpha=alpha.point(lambda value: value if value>=64 else 0);im.putalpha(alpha)
a=im.getchannel('A'); cols=[x for x in range(im.width) if a.crop((x,0,x+1,im.height)).getbbox()]; groups=[]
for x in cols:
 if not groups or x>groups[-1][-1]+1:groups.append([x])
 else:groups[-1].append(x)
groups=[g for g in groups if len(g)>30];print('groups',[(g[0],g[-1]) for g in groups]);frames=[];meta=[]
for g in groups:
 cell=im.crop((g[0],0,g[-1]+1,im.height));b=cell.getbbox();cell=cell.crop(b)
 # Body starts below ear bases, approximately 22% down the full silhouette; tail excluded from measurement.
 body_top=round(cell.height*.22); body_h=cell.height-body_top; factor=77/body_h
 cell=cell.resize((round(cell.width*factor),round(cell.height*factor)),Image.Resampling.LANCZOS)
 canvas=Image.new('RGBA',(160,160)); x=(160-cell.width)//2;y=130-cell.height
 canvas.alpha_composite(cell,(x,y));frames.append(canvas);meta.append({'body_height':77,'bbox':canvas.getbbox(),'source_crop':[g[0]+b[0],b[1],g[0]+b[2],b[3]]})
assert len(frames)==4
for direction in ['right','left']:
 strip=Image.new('RGBA',(640,160))
 for i,fr in enumerate(frames):strip.alpha_composite(fr if direction=='right' else ImageOps.mirror(fr),(i*160,0))
 strip.save(out/(direction+'.png'))
contact=Image.new('RGBA',(640,350),(225,238,215));d=ImageDraw.Draw(contact)
for y,direction in [(20,'right'),(185,'left')]:
 contact.alpha_composite(Image.open(out/(direction+'.png')),(0,y));d.text((2,y-15),direction,fill='black')
contact.save(art/'after_contact.png')
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
manifest={'version':1,'character_id':'momonga','kind':'ground_walk_game_reconstruction','frame_size':160,'frames':4,'fps':6,'foot_pivot':[80,130],'body_height':77,'manual_approved':False,'visual_score':80,'distribution_allowed':False,'raw_sha256':sha(art/'raw.png'),'reference_path':'art/characters/momonga/hunt_context_v1/idle_reference.png','frames_review':meta,'rows':{d:{'file':d+'.png','sha256':sha(out/(d+'.png'))} for d in ['right','left']}}
(out/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
print(meta)
