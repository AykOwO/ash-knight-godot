import numpy as np
from PIL import Image
from scipy import ndimage
S='../origem/'
im=np.array(Image.open(S+'sprites_3.png').convert('RGB')).astype(int)
mn=im.min(2); mx=im.max(2)
xadrez=(mn>185)&((mx-mn)<20)
m=~xadrez
m=ndimage.binary_opening(m,iterations=2)
# acha as celulas: projeções
def segs(v,lim,gap=8,minw=30):
    on=v>lim; out=[];x=0
    while x<len(on):
        if on[x]:
            s=x
            while x<len(on) and on[x]: x+=1
            out.append([s,x])
        else: x+=1
    j=[]
    for s in out:
        if j and s[0]-j[-1][1]<gap: j[-1][1]=s[1]
        else: j.append(s)
    return [s for s in j if s[1]-s[0]>minw]
linhas=segs(m.sum(1),5)
print('linhas',linhas)
celulas=[]
for y0,y1 in linhas:
    cols=segs(m[y0:y1].sum(0),2,gap=20)
    print(' cols',cols)
    celulas.append([(x0,y0,x1,y1) for x0,x1 in cols])
np.save('celulas3.npy',np.array(celulas,dtype=object),allow_pickle=True)

from scipy.spatial import cKDTree
mask_red_full=m
def pares(src,dst):
    A=[];B=[]
    for row in celulas:
        x0,y0,x1,y1=row[0]
        base=ndimage.binary_erosion(m[y0:y1,x0:x1],iterations=2)
        def crop(c,dx,dy): 
            xs=row[c][0]-row[0][0]+dx
            return im[y0+dy:y1+dy,x0+xs:x1+xs]
        def melhor(c):
            best=None
            for dx in range(-4,5):
                for dy in range(-4,5):
                    xs=row[c][0]-row[0][0]+dx
                    mm=m[y0+dy:y1+dy,x0+xs:x1+xs]
                    s=(mm&base).sum()-(mm^base).sum()
                    if best is None or s>best[0]: best=(s,dx,dy)
            return best[1],best[2]
        ds=melhor(src) if src else (0,0); dd=melhor(dst) if dst else (0,0)
        a=crop(src,*ds); b=crop(dst,*dd)
        A.append(a[base]); B.append(b[base])
    return np.concatenate(A),np.concatenate(B)
def faz_lut(src,dst):
    A,B=pares(src,dst)
    q=8
    k=(A//q)
    chave=k[:,0]*1024+k[:,1]*32+k[:,2]
    soma=np.zeros((32768,3)); cont=np.zeros(32768)
    np.add.at(soma,chave,B); np.add.at(cont,chave,1)
    ok=np.where(cont>=2)[0]
    cent=np.stack([ok//1024,(ok//32)%32,ok%32],1)
    tree=cKDTree(cent)
    todas=np.arange(32768); tc=np.stack([todas//1024,(todas//32)%32,todas%32],1)
    _,nn=tree.query(tc)
    lut=(soma[ok]/cont[ok,None])[nn]
    return lut.astype(np.uint8)
# colunas: 0 vermelho, 1 vermelho2, 2 cinza claro, 3 cinza escuro
luts={'claro_vermelho':faz_lut(2,0),'escuro_vermelho':faz_lut(3,0),'vermelho_claro':faz_lut(0,2),'escuro_claro':faz_lut(3,2)}
np.savez('luts.npz',**luts)
# teste: aplica claro->vermelho na celula da linha 0 col 2 e compara com a col 0
def aplica(rgb,lut):
    k=(rgb.astype(int)//8); return lut[k[...,0]*1024+k[...,1]*32+k[...,2]]
x0,y0,x1,y1=celulas[0][2]; cel=im[y0:y1,x0:x1]
conv=aplica(cel,luts['claro_vermelho'])
x0,y0,x1,y1=celulas[0][0]; orig=im[y0:y1,x0:x1]
s=np.concatenate([orig.astype(np.uint8),cel.astype(np.uint8),conv],1)
Image.fromarray(s).resize((s.shape[1]*2,s.shape[0]*2),Image.NEAREST).save('lut_teste.png')
