"""Extract the supplied design boards without resampling source pixels."""
from PIL import Image, ImageFilter
import numpy as np
from scipy.ndimage import label
from pathlib import Path
import re,json
root=Path(__file__).resolve().parents[1]
out=root/'assets/social/parts';out.mkdir(exist_ok=True)
source=(root/'lib/core/widgets/social_art.dart').read_text()
rects=set(tuple(map(float,m)) for m in re.findall(r'\((2|3|4),\s*([\d.]+),\s*([\d.]+),\s*([\d.]+),\s*([\d.]+)\)',source))
# Include inline artwork used by screens.
for p in (root/'lib').rglob('*.dart'):
 rects.update(tuple(map(float,m)) for m in re.findall(r'\((2|3|4),\s*([\d.]+),\s*([\d.]+),\s*([\d.]+),\s*([\d.]+)\)',p.read_text()))
# Complete icon, sticker, badge and reward grids, excluding printed labels.
for row in range(5):
 for col in range(6):rects.add((4,24+col*88,52+row*91,76,64))
for row in range(4):
 for col in range(4):rects.add((4,578+col*107,46+row*118,102,102))
for row in range(3):
 for col in range(4):rects.add((4,1035+col*117,47+row*110,108,88))
for row in range(2):
 for col in range(4):rects.add((4,478+col*123,542+row*140,119,110))
# Button states and illustrated action strips on board two.
for x,y,w,h in [(458,44,214,79),(695,44,280,84),(459,132,246,69),(723,141,190,57),(463,210,256,66),(752,214,230,62)]:rects.add((2,x,y,w,h))
for row in range(4):
 for col in range(3):rects.add((2,1039+col*122,53+row*54,100,48))
for row in range(5):
 for col in range(6):rects.add((2,1102+col*53,345+row*66,50,55))
# Distinct cards, progression, bubbles and shop tiles on board three.
for x,y,w,h in [(10,46,207,350),(224,51,204,346),(435,50,195,347),(641,44,193,354),(842,56,171,341),(1026,56,205,362),(1239,55,283,153),(1239,227,283,180),(980,467,547,216)]:rects.add((3,x,y,w,h))
for col in range(4):rects.add((3,976+col*142,770,137,237))
for col in range(4):rects.add((3,12+col*157,831,151,174))
manifest=[]
for sheet,x,y,w,h in sorted(rects):
 vals=[int(v) for v in (sheet,x,y,w,h)];sheet,x,y,w,h=vals
 im=Image.open(root/f'assets/social/art{sheet}.png').convert('RGBA').crop((x,y,x+w,y+h))
 a=np.array(im);rgb=a[:,:,:3].astype(float)
 dark=rgb.max(2)<49
 if (sheet,x,y,w,h)==(2,848,154,34,34):dark|=(rgb[:,:,0]<200)&(rgb[:,:,1]<140)
 labels,_=label(dark)
 border=np.unique(np.concatenate([labels[0],labels[-1],labels[:,0],labels[:,-1]]));border=border[border!=0]
 background=np.isin(labels,border)
 a[background,3]=0
 components,count=label(a[:,:,3]>0)
 if count:
  sizes=np.bincount(components.ravel());sizes[0]=0
  yy,xx=np.where(components==sizes.argmax())
  mask=np.zeros((h,w),bool)
  mask[max(0,yy.min()-2):min(h,yy.max()+3),max(0,xx.min()-2):min(w,xx.max()+3)]=True
  a[~mask,3]=0
 # Keep internal dark colours and enclosed shadows intact.
 name='_'.join(map(str,vals))+'.png'
 result=Image.fromarray(a)
 result=result.resize((w*3,h*3),Image.Resampling.LANCZOS)
 alpha=result.getchannel('A')
 result=result.convert('RGB').filter(ImageFilter.UnsharpMask(radius=1.0,percent=120,threshold=3)).convert('RGBA')
 result.putalpha(alpha)
 result.save(out/name)
 manifest.append({'file':name,'source':f'art{sheet}.png','rect':[x,y,w,h],'source_width':w,'source_height':h,'width':w*3,'height':h*3,'processing':'3x Lanczos + mild unsharp mask; no new source detail'})
(root/'assets/social/parts.json').write_text(json.dumps(manifest,indent=2))
print(f'{len(manifest)} RGBA PNG files exported')
