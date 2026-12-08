import numpy as np, json
from PIL import Image
from scipy import ndimage
F2=0.24
ALVO_L=None
h2=Image.open('q2/idle_0.png').height; h3=Image.open('q3/idle_0.png').height
F3=F2*h2/h3
def carrega(ref):
    fonte,nome=ref.split(':')
    img=Image.open(f'q{fonte}/{nome}.png').convert('RGBA')
    f=F2 if fonte=='2' else F3
    r=img.resize((max(1,round(img.width*f)),max(1,round(img.height*f))),Image.LANCZOS)
    a=np.array(r); a[:,:,3]=np.where(a[:,:,3]>110,255,0)
    m=a[:,:,3]>0; lab,n=ndimage.label(m); tam=ndimage.sum(m,lab,range(1,n+1))
    maior=tam.argmax()+1 if n else 0
    for i,t in enumerate(tam):
        if i+1!=maior and t<40: a[lab==i+1,3]=0
    if ALVO_L is not None:
        mm=a[:,:,3]>0
        rgb=a[:,:,:3].astype(float); L=(rgb[mm]@[0.299,0.587,0.114]).mean()
        a[:,:,:3]=np.clip(rgb*(ALVO_L/max(L,1)),0,255).astype(np.uint8)
    return a
JOGADOR={
 'idle':['3:idle_0','2:idle_0','2:idle_1','2:idle_0'],
 'walk':['2:walk_0','2:walk_1','2:walk_2','2:walk_1'],
 'attack':['2:attack_0','2:attack_1','2:attack_2','2:attack_3'],
 'lunge':['3:lunge_0'],
 'block':['2:block_0','2:block_1','2:block_2'],
 'roll':['2:roll_0','2:roll_1','2:roll_2','3:crouch_0'],
 'cast':['2:cast_0','2:cast_1','2:cast_2','3:cast_0'],
 'death':['2:death_0','2:death_1','2:death_2','2:death_3','3:dead_0'],
}
def ancora(a):
    m=a[:,:,3]>0; ys,xs=np.nonzero(m)
    return int(np.median(xs)), ys.max()
def monta(anims, saida, prev=None, quant=None):
    fr={k:[carrega(r) for r in v] for k,v in anims.items()}
    # celula: maior extensão a partir da âncora
    L=R=U=0
    for l in fr.values():
        for a in l:
            ax,by=ancora(a); L=max(L,ax); R=max(R,a.shape[1]-ax); U=max(U,by+1)
    cw=int(L+R+2); ch=int(U+2)
    linhas=max(len(v) for v in fr.values())
    sheet=Image.new('RGBA',(cw*linhas,ch*len(fr)),(0,0,0,0))
    meta={'celula':[cw,ch],'ancora':[int(L+1),int(ch-2)],'anims':{}}
    for r,(k,l) in enumerate(fr.items()):
        meta['anims'][k]=len(l)
        for c,a in enumerate(l):
            ax,by=ancora(a)
            sheet.alpha_composite(Image.fromarray(a),(c*cw+L+1-ax, r*ch+ch-2-by))
    if quant:
        rgb=sheet.convert('RGB'); q=rgb.quantize(quant,method=Image.MEDIANCUT,dither=Image.NONE).convert('RGB')
        al=sheet.getchannel('A'); sheet=q.convert('RGBA'); sheet.putalpha(al)
    sheet.save(saida); json.dump(meta,open(saida.replace('.png','.json'),'w'))
    if prev:
        bg=Image.new('RGBA',sheet.size,(58,52,60,255)); bg.alpha_composite(sheet)
        bg.resize((sheet.width*3,sheet.height*3),Image.NEAREST).save(prev)
    print(saida,cw,ch,meta['anims'])
if __name__=='__main__':
    monta(JOGADOR,'cavaleiro.png','prev_cavaleiro.png',quant=40)
