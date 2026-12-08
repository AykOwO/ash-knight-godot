import numpy as np
from PIL import Image
S='../origem/'
im=np.array(Image.open(S+'sprites_2.png'))
a=im[:,:,3]; m=a>160
linhas={'idle':(5,175),'walk':(180,342),'attack':(345,503),'block':(504,649),'roll':(650,758),'cast':(758,930),'death':(930,1018)}
for nome,(y0,y1) in linhas.items():
    col=m[y0:y1,85:].sum(axis=0)
    on=col>2
    segs=[];x=0
    while x<len(on):
        if on[x]:
            s=x
            while x<len(on) and on[x]: x+=1
            segs.append((s+85,x+85))
        else: x+=1
    # junta segmentos separados por gap < 6
    j=[]
    for s in segs:
        if j and s[0]-j[-1][1]<6: j[-1]=(j[-1][0],s[1])
        else: j.append(s)
    j=[s for s in j if s[1]-s[0]>25]
    print(nome, len(j), j)
