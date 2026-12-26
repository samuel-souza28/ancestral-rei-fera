import cv2,json,numpy as np
G='assets/';W,H=4400,3500;R=np.random.default_rng(3)
rd=lambda p:cv2.imread(G+p,-1)
def lad(t,k=1.):
    t=cv2.resize(t[...,:3],None,fx=k,fy=k,interpolation=cv2.INTER_CUBIC) if k!=1 else t[...,:3];h,w=t.shape[:2];return np.tile(t,(H//h+1,W//w+1,1))[:H,:W].astype(np.float32)
def ru(c,seed):
    r=np.random.default_rng(seed);o=np.zeros((H,W),np.float32);a=1
    for k in range(3): o+=a*cv2.resize(r.random((H//c+3,W//c+3)).astype(np.float32),(W,H),interpolation=cv2.INTER_CUBIC);a*=.5;c=max(8,c//2)
    return (o-o.mean())/o.std()
lush=rd('ground/lush.webp').astype(np.float32);A=lush[...,3:]/255;lush=(lush[...,:3]*A+np.float32([14,60,24])*(1-A)).astype(np.uint8)
gr=lad(lush,2);y_=gr.mean(2,keepdims=True);gr=(gr*.72+y_*.28)*np.float32([.95,1.12,1.42]);gr*=(1+.10*ru(500,5))[...,None]
rua=lad(rd('reino/rua.webp'));ter=lad(rd('reino/terra.webp'));rua*=(1+.05*ru(420,9))[...,None]
yy,xx=np.mgrid[0:H,0:W].astype(np.float32)
# rua larga atravessando + viela que desce
cy=1790+90*np.sin(xx/900.);d=230-np.abs(yy-cy)
cx=2350+120*np.sin(yy/420.);d2=np.where(yy>1750,185-np.abs(xx-cx),-999);d=np.maximum(d,d2)
n=ru(90,1)*16+ru(26,2)*7
def st(v,a,b): t=np.clip((v-a)/(b-a),0,1);return t*t*(3-2*t)
im=gr
mt=st(d+n+75+ru(200,12)*22,-14,22)[...,None];im=im*(1-mt)+ter*.88*mt   # terra batida na beirada
for px,py in ((595,1475),(1735,1500),(2850,1545),(3790,1500)):   # terra pisada na porta
    q=np.exp(-(((xx-px)/150)**2+((yy-py-70)/120)**2)*1.1);mt=st(q*60+n*.8,28,46)[...,None];im=im*(1-mt)+ter*.88*mt
# a borda da rua segue as pedras: a claridade da pedra decide
lu=cv2.GaussianBlur(rua,(0,0),6).mean(2);ms=st(d+n*.6+(lu-lu.mean())*.55,-4,10)[...,None]
so=st(d+n*.6+14,-14,14)[...,None];im*=1-.30*so*(1-ms);im=im*(1-ms)+rua*ms
def cola(q,x,y,k=1.,al=1.,esp=False):
    if esp:q=q[:,::-1]
    if k!=1:q=cv2.resize(q,None,fx=k,fy=k,interpolation=cv2.INTER_AREA if k<1 else cv2.INTER_CUBIC)
    h,w=q.shape[:2];x0,y0=int(x-w/2),int(y-h);a0,b0=max(0,x0),max(0,y0);a1,b1=min(W,x0+w),min(H,y0+h)
    if a1<=a0 or b1<=b0:return
    q=q[b0-y0:b1-y0,a0-x0:a1-x0].astype(np.float32);A=q[...,3:]/255*al;im[b0:b1,a0:a1]=q[...,:3]*A+im[b0:b1,a0:a1]*(1-A)
def sombra(q,x,y,k=1.,esp=False):
    # sombra deitada para a direita, da própria silhueta
    a=q[...,3];a=a[:,::-1] if esp else a
    if k!=1:a=cv2.resize(a,None,fx=k,fy=k)
    h,w=a.shape;hh=int(h*.30);M=np.float32([[1,-.55*1,.55*h],[0,.30,0]]);s=cv2.warpAffine(a,M,(int(w+.55*h),hh))
    s=cv2.GaussianBlur(cv2.copyMakeBorder(s,30,30,30,30,cv2.BORDER_CONSTANT),(0,0),8);z=np.zeros((*s.shape,4),np.uint8);z[...,:3]=(20,14,10);z[...,3]=s
    cola(z,x-w/2+z.shape[1]/2-30,y+30,1,.42)
J=rd('jin/idle_0.webp')
P=[]
casa=lambda k,x,y,e=False:P.append((y,rd('reino/%s.webp'%k),x,1.,e))
casa('casas_telha_frente',700,1475);casa('casas_palha_frente_b',1830,1500);casa('lojas_alquimia_frente',3000,1545);casa('casas_madeira_diagonal',4000,1530,True)
casa('casas_dupla_diagonal',1130,3420);casa('lojas_padaria_diagonal',3560,3440,True)
P.append((1700,J[0:256,0:256],2330,1.,False))
tr=rd('arvores/carvalho_copa.png');tk=rd('arvores/carvalho_tronco.png');
for x,y in ((1290,1420),(2430,1440)): P.append((y,'arv',x,1.,False))
fl=rd('deco/flora.webp')
for x,y,i in ((330,1500,4),(1080,1500,5),(1190,1490,8),(1230,1560,1),(2130,1560,6),(2440,1520,9),(2520,1500,7),(3590,1590,5),(3640,1570,0),(4290,1570,4),(1900,2700,6),(1950,2850,10),(2900,2750,4),(2850,2950,1),(320,2600,5),(220,2500,9),(700,2250,4),(3300,2230,6)):
    P.append((y,fl[(i//4)*32:(i//4)*32+32,(i%4)*48:(i%4)*48+48],x,3.4,False))
for y,q,x,k,e in sorted(P,key=lambda t:t[0]):
    if isinstance(q,str):
        b=rd('arvores/carvalho_base.png');q=tk.copy();h,w=tk.shape[:2]
        if tr.shape==tk.shape:
            t=tr.astype(np.float32);A=t[...,3:]/255;B=tk.astype(np.float32);q=np.dstack([t[...,:3]*A+B[...,:3]*(1-A),np.maximum(t[...,3],B[...,3])]).astype(np.uint8)
        k=1.45;sombra(q,x,y,k*.9);cola(b,x,y+110*k*.9,k*.9,.8);cola(q,x,y+(474-380)*k,k);continue
    if q.shape[0]>600 and True:   # pé da casa assentado
        hw=q.shape[1]//2;z=np.zeros((120,q.shape[1]+80,4),np.uint8);z[...,:3]=(12,16,12);al=(q[-70:-20,:,3]>128).any(0);al=al[::-1] if e else al;z[45:75,40:-40,3]=al*170 if 'x' else 0
        z[...,3]=cv2.GaussianBlur(z[...,3],(0,0),14);(cola(z,x,y+58) if q.shape[0]<1390 else None)
    sombra(q,x,y-(6 if q.shape[0]>600 else 14 if q.shape[0]>100 else 8),k,e);cola(q,x,y,k,1,e)
cv2.imwrite('/tmp/cena.jpg',np.clip(im,0,255).astype(np.uint8),[1,93])
