import numpy as np, os
from PIL import Image
from scipy import ndimage
S='../origem/'
im=np.array(Image.open(S+'sprites_3.png').convert('RGB'))
mn=im.min(2).astype(int); mx=im.max(2).astype(int)
xadrez=(mn>150)&((mx-mn)<28)
celulas=np.load('celulas3.npy',allow_pickle=True)
nomes=['idle','lunge','stand','crouch','dead','cast']
os.makedirs('q3',exist_ok=True)
for r,row in enumerate(celulas):
    for c,(x0,y0,x1,y1) in enumerate(row):
        x0-=6;y0-=6;x1+=6;y1+=6
        sub=im[y0:y1,x0:x1]; fundo=xadrez[y0:y1,x0:x1]
        # fundo = xadrez ligado à borda
        lab,n=ndimage.label(fundo)
        borda=set(np.unique(np.concatenate([lab[0],lab[-1],lab[:,0],lab[:,-1]])))-{0}
        tamf=ndimage.sum(fundo,lab,range(1,n+1))
        grandes={i+1 for i,t in enumerate(tamf) if t>25}
        fora=np.isin(lab,list(borda|grandes))
        # pixels claros-acinzentados soltos na borda do sprite (mistura com o xadrez)
        sprite=~fora
        sprite=ndimage.binary_opening(sprite,iterations=1)
        lab2,n2=ndimage.label(sprite); tam=ndimage.sum(sprite,lab2,range(1,n2+1))
        if n2: sprite=np.isin(lab2,[i+1 for i,t in enumerate(tam) if t>200])
        a=np.dstack([sub,(sprite*255).astype(np.uint8)])
        img=Image.fromarray(a); img=img.crop(img.getbbox())
        img.save(f'q3/{nomes[r]}_{c}.png')
print(os.listdir('q3')[:8])
