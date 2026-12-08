import numpy as np, colorsys
from PIL import Image
S='../origem/'
im=np.array(Image.open(S+'sprites_3.png').convert('RGB')).astype(float)
def pixels(caixa):
    x0,y0,x1,y1=caixa; c=im[y0:y1,x0:x1]
    mn=c.min(axis=2); mx=c.max(axis=2); fundo=(mn>140)&((mx-mn)<30)
    return c[~fundo]
def rampa(px,n,sat_q):
    L=px@np.array([0.299,0.587,0.114]); mx=px.max(1); mn=px.min(1); S=(mx-mn)/np.maximum(mx,1)
    o=np.argsort(L); px,L,S=px[o],L[o],S[o]
    out=[]
    for i in range(n):
        a,b=int(len(px)*i/n),int(len(px)*(i+1)/n)
        bp,bs=px[a:b],S[a:b]
        sel=bp[bs>=np.quantile(bs,sat_q)]
        out.append(np.median(sel,axis=0))
    return np.array(out).astype(int), np.sort(L)
pr=np.concatenate([pixels((180,10,350,190)),pixels((180,350,350,520)),pixels((140,190,390,355))])
red,Lr=rampa(pr,14,0.6)
pg=np.concatenate([pixels((1180,10,1350,190)),pixels((1180,350,1350,520))])
gray,Lg=rampa(pg,14,0.0)
np.save('rampa_vermelha.npy',red); np.save('rampa_cinza.npy',gray); np.save('L_ref.npy',Lr)
sw=Image.new('RGB',(14*20,40))
for i,c in enumerate(red): sw.paste(tuple(int(v) for v in c),(i*20,0,i*20+20,20))
for i,c in enumerate(gray): sw.paste(tuple(int(v) for v in c),(i*20,20,i*20+20,40))
sw.resize((560,80),Image.NEAREST).save('rampas.png'); print(red.tolist())
