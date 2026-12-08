import numpy as np, json
from PIL import Image
S='../origem/'
src=Image.open(S+'sprites_2.png').convert('RGBA')
arr=np.array(src)
linhas={'idle':(5,175,[(85, 230), (255, 399), (428, 566), (592, 731)]),
'walk':(180,342,[(85, 230), (257, 388), (410, 533), (551, 673), (693, 815), (832, 967), (992, 1124)]),
'attack':(345,503,[(87, 241), (261, 384), (413, 557), (578, 790),(790, 949), (961, 1149), (1184, 1313), (1325, 1488)]),
'block':(504,649,[(89, 233), (266, 390), (428, 539), (568, 678), (828, 960), (1000, 1120), (1154, 1314)]),
'roll':(650,758,[(88, 198), (242, 365), (412, 523), (568, 678), (726, 855), (908, 1034), (1093, 1218)]),
'cast':(758,930,[(85, 209), (241, 365), (400, 559), (571, 723), (736, 893)]),
'death':(930,1018,[(99, 182), (245, 357), (419, 532), (570, 741), (768, 895), (940, 1107), (1171, 1362)])}
import os; os.makedirs('q2',exist_ok=True)
info={}
for nome,(y0,y1,cols) in linhas.items():
    for i,(x0,x1) in enumerate(cols):
        c=src.crop((x0-4,y0,x1+4,y1))
        a=np.array(c); 
        a[:,:,3]=np.where(a[:,:,3]>160,255,0)
        c=Image.fromarray(a); bb=c.getbbox(); c=c.crop(bb)
        c.save(f'q2/{nome}_{i}.png'); info[f'{nome}_{i}']=[x0-4+bb[0],y0+bb[1],c.size[0],c.size[1]]
json.dump(info,open('q2/info.json','w'),indent=0)
print(info['idle_0'],info['walk_0'],info['death_6'])
