from pathlib import Path
from PIL import Image, ImageDraw
import hashlib, json
P=Path(__file__).resolve().parent
ROOT=P.parents[3]
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
im=Image.open(P/'source.png').convert('RGBA')
# Packing only: retain source RGB, threshold near-transparent noise, uniform scale.
alpha=im.getchannel('A').point(lambda a: a if a>16 else 0)
im.putalpha(alpha)
rects=[(400,0,770,724),(920,0,1245,724),(1400,0,1775,724)]
scale=60/351
frames=[]
sheet=Image.new('RGBA',(480,160))
compare=Image.new('RGBA',(640,190),(225,235,216,255))
draw=ImageDraw.Draw(compare)
old=ROOT/'godot/assets/candidates/ambient_gray_walk_s_20261029/frame_00.png'
compare.alpha_composite(Image.open(old).convert('RGBA'),(0,20))
draw.text((10,4),'existing round S',fill='black')
for i,(d,r) in enumerate(zip(['S','E','N'],rects)):
 part=im.crop(r); bbox=part.getbbox(); part=part.crop(bbox)
 size=tuple(round(n*scale) for n in part.size)
 part=part.resize(size,Image.Resampling.LANCZOS)
 frame=Image.new('RGBA',(160,160)); xy=(80-size[0]//2,131-size[1]); frame.alpha_composite(part,xy)
 name=f'idle_{d}.png';frame.save(P/name)
 sheet.alpha_composite(frame,(i*160,0));compare.alpha_composite(frame,((i+1)*160,20))
 draw.text(((i+1)*160+10,4),'candidate '+d,fill='black')
 frames.append({'direction':d,'path':name,'sha256':sha(P/name),'source_region':r,'crop_in_region':bbox,'uniform_scale':scale,'paste_xy':xy,'bbox':frame.getbbox()})
sheet.save(P/'baseline_sheet.png');compare.save(P/'comparison_1x.png')
manifest={'character_id':'anonymous_pointed_ears','status':'unapproved_direction_baseline','approved_asset':False,'distribution_allowed':False,'canon_status':'game_reconstruction','cell_size':160,'foot_pivot':[80,130],'display_scale':1.0,'directions':['S','E','N'],'walk_complete':False,'walk_frame_count':0,'source':{'path':'source.png','sha256':sha(P/'source.png'),'generator':'GPT image_gen__imagegen','official_art':False},'style_reference':{'path':str(old.relative_to(ROOT)),'sha256':sha(old),'official_art':False},'frames':frames,'derivatives':{x:sha(P/x) for x in ['baseline_sheet.png','comparison_1x.png']}}
(P/'source.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+'\n')
print(json.dumps({'frames':frames,'source_sha256':sha(P/'source.png')},indent=2))
