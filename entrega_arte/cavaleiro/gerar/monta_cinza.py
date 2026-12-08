import numpy as np
from PIL import Image
import monta
luts=np.load('luts.npz')
def classe(a):
    m=a[:,:,3]>0; rgb=a[m][:,:3].astype(float)
    mx=rgb.max(1); mn=rgb.min(1); S=((mx-mn)/np.maximum(mx,1)).mean(); L=(rgb@[0.299,0.587,0.114]).mean()
    return 'vermelho' if S>0.4 else ('claro' if L>=48 else 'escuro')
orig=monta.carrega
def carrega_cinza(ref):
    fonte,nome=ref.split(':')
    img=np.array(Image.open(f'q{fonte}/{nome}.png').convert('RGBA'))
    c=classe(img)
    if c!='claro':
        rgb=img[:,:,:3].astype(int)//8
        lut=luts['vermelho_claro' if c=='vermelho' else 'escuro_claro']
        conv=lut[rgb[...,0]*1024+rgb[...,1]*32+rgb[...,2]]
        # o brilho rosa da magia fica como está
        r,g,b=img[...,0].astype(int),img[...,1].astype(int),img[...,2].astype(int)
        mag=(r>150)&(r-g>60)&(b>g)
        img[...,:3]=np.where(mag[...,None],img[...,:3],conv)
    tmp=f'tmp_{fonte}_{nome}.png'; Image.fromarray(img).save(f'q{fonte}/{tmp}')
    return orig(f'{fonte}:{tmp[:-4]}')
monta.carrega=carrega_cinza
monta.ALVO_L=62.0
CINZA={
 'idle':['3:idle_2','2:idle_2','2:idle_3','2:idle_2'],
 'walk':[f'2:walk_{i}' for i in range(7)],
 'attack':[f'2:attack_{i}' for i in range(8)],
 'block':[f'2:block_{i}' for i in range(7)],
 'cast':[f'2:cast_{i}' for i in range(5)]+['3:cast_2'],
 'death':[f'2:death_{i}' for i in range(7)]+['3:dead_2'],
}
monta.monta(CINZA,'cavaleiro_cinza.png','prev_cinza2.png',quant=32)
