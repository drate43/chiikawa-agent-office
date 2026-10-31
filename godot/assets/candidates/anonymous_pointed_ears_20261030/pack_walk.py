from PIL import Image,ImageOps,ImageDraw,ImageChops
from pathlib import Path
import json,hashlib,statistics
P=Path(__file__).resolve().parent
D=['N','NE','E','SE','S','SW','W','NW']; MIRROR={'SW':'SE','W':'E','NW':'NE'}
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
frames={}; provenance={}; notes=[]
for d in ['S','E','N','SE','NE']:
 src=P/('walk_SE_v2_source.png' if d=='SE' else f'walk_{d}_source.png')
 im=Image.open(src).convert('RGBA'); im.putalpha(im.getchannel('A').point(lambda a:a if a>16 else 0))
 w,h=im.size; crops=[]; bounds=[]
 for i in range(4):
  r=((i%2)*w//2,(i//2)*h//2,(i%2+1)*w//2,(i//2+1)*h//2)
  part=im.crop(r); box=part.getbbox();crops.append(part.crop(box));bounds.append({'cell':r,'bbox':box})
 scale=78/statistics.median([c.height for c in crops]); frames[d]=[]
 for i,c in enumerate(crops):
  size=(round(c.width*scale),round(c.height*scale));c=c.resize(size,Image.Resampling.LANCZOS)
  frame=Image.new('RGBA',(160,160));frame.alpha_composite(c,(80-size[0]//2,131-size[1]));frames[d].append(frame)
 provenance[d]={'source':src.name,'source_sha256':sha(src),'scale':scale,'crops':bounds}
for d,src in MIRROR.items():
 frames[d]=[ImageOps.mirror(f) for f in frames[src]]
 provenance[d]={'mirrored_from':src,'mirror_axis_x':79.5}
animations={};atlas=Image.new('RGBA',(640,1280)); contact=Image.new('RGBA',(800,1280),(225,235,216,255)); draw=ImageDraw.Draw(contact)
for row,d in enumerate(D):
 paths=[]
 for i,f in enumerate(frames[d]):
  name=f'walk_{d}_{i:02}.png';f.save(P/name);paths.append(name)
  atlas.alpha_composite(f,(i*160,row*160));contact.alpha_composite(f,(160+i*160,row*160));
 # Passing frame is a neutral idle extracted from its matching directional clip.
 idle=f'idle_walk_{d}.png';frames[d][1].save(P/idle)
 animations[f'walk_{d}']={'fps':5.0,'loop':True,'frames':paths}
 animations[f'idle_{d}']={'fps':1.0,'loop':True,'frames':[idle]}
 old=P.parent/f'ambient_gray_walk_{d.lower()}_20261029/frame_00.png'
 if old.exists():contact.alpha_composite(Image.open(old).convert('RGBA'),(0,row*160))
 draw.text((4,row*160+4),d+' old / new 0 1 2 3',fill='black')
 # Moving loop on same green review background, not an engine playback claim.
 loop=[]
 for f in frames[d]:
  bg=Image.new('RGBA',(160,160),(225,235,216,255));bg.alpha_composite(f);loop.append(bg.convert('RGB'))
 loop[0].save(P/f'loop_{d}.gif',save_all=True,append_images=loop[1:],duration=200,loop=0)
atlas.save(P/'walk_atlas.png');contact.save(P/'walk_comparison_1x.png')
manifest={'character_id':'anonymous_pointed_ears','status':'unapproved_temporary_candidate','approved_asset':False,'distribution_allowed':False,'canon_status':'game_reconstruction','cell_size':160,'foot_pivot':[80,130],'display_scale':1.0,'directions':D,'independent_directions':['N','NE','E','SE','S'],'mirrored_from':MIRROR,'animations':animations,'provenance':provenance,'hashes':{p.name:sha(p) for p in P.glob('*.png')},'validation':{'gui_review':'pending_root','runtime_integrated':False}}
(P/'animation_paths.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+'\n')
for d in D:
 assert len(frames[d])==4
 assert len({f.tobytes() for f in frames[d]})==4
 print(d, [f.getbbox() for f in frames[d]])
print('PASS 8 directions, 32 distinct-per-direction RGBA frames, 160px cells; mirror provenance and SHA-256 recorded.')
