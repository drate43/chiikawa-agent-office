from pathlib import Path
from PIL import Image
import shutil,json,hashlib
ROOT=Path(__file__).resolve().parents[4]
ART=ROOT/'art/characters/momonga/front_back_walk_context_v1'
OUT=ROOT/'godot/assets/candidates/momonga_front_back_walk_context_v1'
OUT.mkdir(parents=True,exist_ok=True)
SRC=Path('/Users/ymkim/.codex/generated_images/01a184ee-3627-7060-8f13-65e3a2fa7fff/exec-8841e7f4-f389-4a9e-bca8-d2702caee146.png')
shutil.copy2(SRC,ART/'raw.png')
im=Image.open(SRC).convert('RGBA');cw,ch=im.width//2,im.height//2
scale=62/410
manifest={'status':'unapproved_local_candidate','generator':'Codex built-in image_gen','raw_sha256':hashlib.sha256(SRC.read_bytes()).hexdigest(),'raw_size':list(im.size),'cell_size':[160,160],'foot_pivot':[80,130],'uniform_scale':scale,'processing':'equal-cell crop, alpha-threshold bounding-box crop, shared uniform resize, translation only; no alpha cleanup, anatomy paint or XY distortion','frames':[]}
contact=Image.new('RGBA',(320,320),(0,0,0,0))
for index,(direction,step,body_x) in enumerate([('front',0,420),('front',1,383),('back',0,420),('back',1,383)]):
 col,row=index%2,index//2
 cell=im.crop((col*cw,row*ch,(col+1)*cw,(row+1)*ch))
 bbox=cell.getchannel('A').point(lambda a:255 if a>64 else 0).getbbox()
 crop=cell.crop(bbox)
 resized=crop.resize((round(crop.width*scale),round(crop.height*scale)),Image.Resampling.LANCZOS)
 left=round(80-(body_x-bbox[0])*scale);top=130-resized.height
 frame=Image.new('RGBA',(160,160),(0,0,0,0));frame.alpha_composite(resized,(left,top))
 name=f'{direction}_{step}.png';frame.save(OUT/name);contact.alpha_composite(frame,(col*160,row*160))
 manifest['frames'].append({'path':name,'source_cell':[col*cw,row*ch,cw,ch],'bbox_in_cell':list(bbox),'normalized_content_size':list(resized.size),'paste':[left,top],'sha256':hashlib.sha256((OUT/name).read_bytes()).hexdigest()})
contact.save(ART/'contact.png');contact.save(OUT/'sheet.png')
refs=['references/local/momonga/front_anime_atlas.png','godot/assets/candidates/momonga_ground_walk_context_v1/right.png','art/characters/momonga/front_back_walk_context_v1/side_reference.png']
manifest['references']=[{'path':p,'sha256':hashlib.sha256((ROOT/p).read_bytes()).hexdigest()} for p in refs]
manifest['self_score']=79
(OUT/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n');(ART/'source.json').write_text(json.dumps(manifest,indent=2)+'\n')
print(json.dumps(manifest,indent=2))
