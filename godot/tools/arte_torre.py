"""Arte da Torre Ancestral a partir das folhas do Gemini (tools/torre/*.jpg): tira o magenta e as runas, separa a porta
dupla (e a porta branca) do batente, pinta o vao e grava os quadros da abertura para dentro em assets/torre/.

Uso: python3 tools/arte_torre.py
"""
import math, os, random
import cairocffi as cairo
import cv2
import numpy as np

RAIZ=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONTE=RAIZ+'/tools/torre/'; SAI=RAIZ+'/assets/torre/'
ESC=.73        # a porta (274 px na arte) fica com 200 px: o dobro do Jin

# ================================================================ runas
# tira as runas (pedra e bronze) da Torre e refaz a superficie no lugar
im=cv2.imread(FONTE+'torre.jpg'); out=im.copy(); H,W=im.shape[:2]
g=cv2.cvtColor(im,cv2.COLOR_BGR2GRAY)
el=lambda n:cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(n,n))
bh=cv2.morphologyEx(g,cv2.MORPH_BLACKHAT,el(11))
def placa(p,dil=5,lim=11):
    global out
    P=np.zeros((H,W),np.uint8); cv2.fillPoly(P,[np.array(p)],1)
    m=cv2.dilate(((bh>lim)&(P>0)).astype(np.uint8),el(dil))&P
    out=cv2.inpaint(out,m*255,3,cv2.INPAINT_TELEA)
for p in [[(660,742),(818,742),(818,773),(660,773)],[(655,1823),(792,1823),(792,1856),(655,1856)],
 [(636,1417),(820,1414),(822,1443),(700,1449),(638,1445)],[(557,1406),(600,1412),(598,1438),(556,1432)],
 [(476,1380),(537,1398),(535,1424),(475,1408)],[(411,1348),(465,1370),(463,1395),(411,1374)],
 [(916,1396),(973,1382),(973,1406),(917,1422)],[(990,1364),(1043,1342),(1043,1370),(991,1393)]]: placa(p)
rng=np.random.default_rng(1)
def aro(cx,cy,rx,ry,r0,r1,ymax=9999,m=22):
    """tira os sinais do aro: ao longo da volta, cada raio fica com o tom liso do bronze"""
    N=720; R=np.linspace(r0,r1,24); T=np.arange(N)*2*np.pi/N
    X=(cx+rx*R[:,None]*np.cos(T)).astype(np.float32); Y=(cy+ry*R[:,None]*np.sin(T)).astype(np.float32)
    U=cv2.remap(im,X,Y,cv2.INTER_CUBIC).astype(np.float32); V=U.copy()
    for q in range(4):
        a,b=q*180+m+4,q*180+176-m; seg=U[:,a:b]
        for i in range(0,b-a):
            j0,j1=max(0,i-26),min(b-a,i+27); s=seg[:,j0:j1]
            l=s.sum(2); k=int((j1-j0)*.68); o=np.argpartition(l,k,axis=1)[:,k]
            V[:,a+i]=s[np.arange(24),o]
        V[:,a:b]=cv2.GaussianBlur(V[:,a:b],(25,1),6)
    yy,xx=np.mgrid[int(cy-ry)-2:int(cy+ry)+3,int(cx-rx)-2:int(cx+rx)+3].astype(np.float32)
    rr=np.hypot((xx-cx)/rx,(yy-cy)/ry); th=(np.arctan2((yy-cy)/ry,(xx-cx)/rx)%(2*np.pi))/(2*np.pi)*N
    v=cv2.remap(V,th.astype(np.float32),((rr-r0)/(r1-r0)*23).astype(np.float32),cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE)
    v*=1+cv2.GaussianBlur(rng.normal(0,1,rr.shape).astype(np.float32),(0,0),1.5)[...,None]*.05
    f=th%180; w=np.clip((f-m-4)/3,0,1)*np.clip((176-m-f)/3,0,1)*np.clip((rr-r0)/.02,0,1)*np.clip((r1-rr)/.02,0,1)*(yy<ymax)
    y0,x0=int(yy[0,0]),int(xx[0,0]); z=out[y0:y0+rr.shape[0],x0:x0+rr.shape[1]]
    z[:]=(z*(1-w[...,None])+v*w[...,None]).clip(0,255)
for cx,cy,rx,ry in [(524,935,50,64),(724.5,921,61.5,61.5),(924,873,50,64),(524,1230,50,64),(724.5,1215.5,61.5,61.5),(924,1154,50,64),(489,1566,50,64),(961,1566,50,64)]:
    aro(cx,cy,rx,ry,.775,.90)
aro(725,1583,98,98,.785,.925,1604,14)
im=out
# ================================================================ porta dupla
CX,TOP,BOT,HW,ARC=724.5,1965.0,2239.5,88.0,2046.0
X0,Y0,X1,Y1=624,1950,826,2250; w,h=X1-X0,Y1-Y0; S=4
CAM=900.0; VY=1985.0
def surf(): 
    s=cairo.ImageSurface(cairo.FORMAT_ARGB32,w*S,h*S); c=cairo.Context(s); c.scale(S,S); c.translate(-X0,-Y0); return s,c
def arr(s): return np.frombuffer(s.get_data(),np.uint8).reshape(h*S,w*S,4).copy()
def arco(c,g=0):
    c.new_path(); c.move_to(CX-HW-g,BOT+g); c.line_to(CX-HW-g,ARC)
    c.save(); c.translate(CX,ARC); c.scale(HW+g,ARC-TOP+g); c.arc(0,0,1,math.pi,0); c.restore()
    c.line_to(CX+HW+g,BOT+g); c.close_path()
s,c=surf(); arco(c); c.set_source_rgb(1,1,1); c.fill()
M=cv2.resize(arr(s)[:,:,3],(w,h),interpolation=cv2.INTER_AREA)       # mascara do vao
# ---------- torre sem fundo magenta
f=im.astype(np.float32); b,g,r=f[...,0],f[...,1],f[...,2]
mag=np.clip((np.minimum(r,b)-g-26)/150.,0,1)
fundo=(np.minimum(r,b)-g>150).astype(np.uint8)
perto=cv2.dilate(fundo,np.ones((9,9),np.uint8))>0
a=np.where(perto,1-mag,1.0); a[fundo>0]=0
ex=np.maximum(np.minimum(r,b)-g,0)*perto
o=f.copy(); o[...,2]-=ex; o[...,0]-=ex
largo=cv2.dilate(fundo,np.ones((91,91),np.uint8))>0; largo[:1450]=False
e2=np.minimum(r,b)-g; sujo=largo&(~perto)&(e2>17)
sujo=(cv2.dilate(sujo.astype(np.uint8),np.ones((3,3),np.uint8))>0)&(e2>7)&largo
lum=.35*r+.55*g+.1*b
for ch,kk in ((2,.80),(1,1.08),(0,.42)): o[...,ch]=np.where(sujo|(perto&(ex>14)&(np.arange(H)[:,None]>1950)),lum*kk,o[...,ch])
torre=np.dstack([np.clip(o,0,255),a*255]).astype(np.uint8)
vaz=torre.copy(); vaz[Y0:Y1,X0:X1,3]=(vaz[Y0:Y1,X0:X1,3]*(1-M/255.)).astype(np.uint8)
# ---------- vao: sala redonda, estante e escada em caracol
def P(x,y,z): k=CAM/(CAM+z); return CX+(x-CX)*k, VY+(y-VY)*k
rnd=random.Random(7); s,c=surf(); c.set_source_rgb(.075,.06,.075); c.paint()
def q(ps,col,line=.9):
    c.new_path(); [c.line_to(*p) for p in ps]; c.close_path(); c.set_source_rgb(*col); c.fill_preserve()
    c.set_source_rgb(.07,.05,.06); c.set_line_width(line); c.stroke()
Z=430
yb=P(0,BOT,Z)[1]
y=yb
while y>1955:                                   # parede do fundo em blocos
    hh=rnd.uniform(12,17); x=X0-rnd.uniform(0,18)
    while x<X1:
        ww=rnd.uniform(18,31); v=rnd.uniform(.85,1.12); j=lambda:rnd.uniform(-1,1)
        q([(x+j(),y+j()),(x+ww+j(),y+j()),(x+ww+j(),y-hh+j()),(x+j(),y-hh+j())],(.27*v,.215*v,.205*v)); x+=ww
    y-=hh
zs=[Z]
while zs[-1]>-20: zs.append(zs[-1]-rnd.uniform(52,74))
for za,zb in zip(zs,zs[1:]):
    x=CX-200+rnd.uniform(-25,0); t=1-za/Z*.25
    while x<CX+190:
        ww=rnd.uniform(36,60); v=rnd.uniform(.88,1.1)
        q([P(x,BOT,za),P(x+ww,BOT,za),P(x+ww,BOT,zb),P(x,BOT,zb)],(.40*v*t,.315*v*t,.27*v*t)); x+=ww
# tapete azul com barra de bronze
for m_,co in ((0,(.55,.36,.16)),(5,(.15,.20,.40)),(12,(.50,.34,.16)),(14,(.17,.23,.45))):
    q([P(CX-46+m_,BOT,372-m_*2),P(CX+46-m_,BOT,372-m_*2),P(CX+46-m_,BOT,40),P(CX-46+m_,BOT,40)],co,.7)
# estante a esquerda
for ex0,ex1 in ((CX-76,CX-24),(CX+24,CX+76)):
    et,eb=2040,yb+3
    q([(ex0,eb),(ex1,eb),(ex1,et),(ex0,et)],(.20,.115,.07),1.4)
    cols=[(.48,.17,.13),(.17,.27,.42),(.21,.36,.24),(.55,.38,.15),(.37,.2,.37),(.5,.42,.32)]
    n=5; sh=(eb-et-5)/n
    for i in range(n):
        yy=et+3+(i+1)*sh; x=ex0+4
        c.rectangle(ex0+3,yy-sh+2,ex1-ex0-6,sh-3); c.set_source_rgb(.075,.045,.04); c.fill()
        while x<ex1-7:
            bw=rnd.uniform(3,5.2); bh=rnd.uniform(.58,.84)*sh; k=rnd.choice(cols); v=rnd.uniform(.75,1.05)
            if rnd.random()<.13: x+=bw; continue
            q([(x,yy-1),(x+bw,yy-1),(x+bw,yy-1-bh),(x,yy-1-bh)],tuple(u*v for u in k),.6); x+=bw
# lanterna pendurada
lx,ly=CX+2,2046
c.set_source_rgb(.33,.22,.1); c.set_line_width(1.3); c.move_to(lx,1950); c.line_to(lx,ly-9); c.stroke()
q([(lx-5,ly-7),(lx+5,ly-7),(lx+7,ly+6),(lx-7,ly+6)],(1,.62,.22),1.6)
q([(lx-7,ly-7),(lx,ly-12),(lx+7,ly-7)],(.55,.36,.15),1)
v=cv2.resize(arr(s)[:,:,:3],(w,h),interpolation=cv2.INTER_AREA).astype(np.float32)/255
yy,xx=np.mgrid[Y0:Y1,X0:X1].astype(np.float32)
d=np.hypot(xx-lx,(yy-ly)*.8); L=.30+.95*np.exp(-(d/62)**2)
piso=np.exp(-((xx-CX)/60)**2-((yy-(yb+24))/26)**2)*.55
warm=np.array([.62,.86,1.10]); v=v*(L+piso)[...,None]*warm
v+=np.exp(-(d/17)**2)[...,None]*np.array([.10,.34,.62])*.8
ru=cv2.GaussianBlur(np.random.default_rng(3).normal(0,1,(h,w)).astype(np.float32),(0,0),1.6); v*=1+ru[...,None]*.13
md=cv2.distanceTransform((M>128).astype(np.uint8),cv2.DIST_L2,5)       # sombra do batente
v*=np.clip(.35+md/16,0,1)[...,None]
VAO=np.clip(v*255,0,255); # ---------- folhas
P0=im[Y0:Y1,X0:X1]; hi=cv2.resize(P0,None,fx=3,fy=3,interpolation=cv2.INTER_CUBIC); mh=cv2.resize(M,None,fx=3,fy=3,interpolation=cv2.INTER_CUBIC)
def folha(lado,ang):
    hx=CX+lado*HW; pts=[]
    src=np.float32([[(hx-X0)*3,0],[(CX-X0)*3,0],[(CX-X0)*3,h*3],[(hx-X0)*3,h*3]])
    ux,uz=hx-lado*HW*math.cos(ang),HW*math.sin(ang)
    dst=np.float32([[hx-X0,0],[P(ux,Y0,uz)[0]-X0,P(ux,Y0,uz)[1]-Y0],[P(ux,Y1,uz)[0]-X0,P(ux,Y1,uz)[1]-Y0],[hx-X0,h]])
    A=cv2.getPerspectiveTransform(src,dst*3)
    m=mh.copy(); lim=int(round((CX-X0)*3))
    if lado<0: m[:,lim:]=0
    else: m[:,:lim]=0
    t=cv2.warpPerspective(np.dstack([hi,m]).astype(np.uint8),A,(w*3,h*3),flags=cv2.INTER_LINEAR)
    t=t.astype(np.float32); al=t[...,3:]/255; pm=cv2.resize(t[...,:3]*al,(w,h),interpolation=cv2.INTER_AREA); al=cv2.resize(al,(w,h),interpolation=cv2.INTER_AREA)[...,None]
    k=ang/ANG; luz=1-.42*k                                         # escurece ao virar, com brilho quente vindo de dentro
    grad=np.clip(np.abs(xx-hx)/30,0,1)[...,None]*k
    cor=pm*(luz+grad*np.array([.05,.20,.36]))
    return cor,al
ANG=math.radians(80)
def quadro(k):
    """k 0 fechada .. 1 aberta -> BGRA do vao"""
    if k<=0: return np.dstack([P0,M]).astype(np.uint8)
    ang=ANG*k; o=VAO*(.35+.65*min(1,k*1.6))
    for lado in (-1,1):
        x_=CX+lado*HW*(1-math.cos(ang))
        so=np.clip(1-np.abs(xx-x_)/10,0,1)*.45; o=o*(1-so[...,None]*(1-.3*k))
        cor,al=folha(lado,ang); o=o*(1-al)+cor
    return np.dstack([np.clip(o,0,255),M]).astype(np.uint8)

def menor(q,k):
    """reduz com alfa pre-multiplicado"""
    q=q.astype(np.float32); al=q[...,3:]/255
    n=(max(1,round(q.shape[1]*k)),max(1,round(q.shape[0]*k)))
    c=cv2.resize(q[...,:3]*al,n,interpolation=cv2.INTER_AREA); a=cv2.resize(al,n,interpolation=cv2.INTER_AREA)[...,None]
    return np.dstack([np.clip(c/np.maximum(a,1e-4),0,255),a*255]).round().astype(np.uint8)
def sangra(q):
    """espalha a cor da beira para os pontos transparentes (sem franja quando a tela suaviza)"""
    v=(q[...,3]<8).astype(np.uint8); o=q.copy(); c=q[...,:3].astype(np.float32); w=(1-v).astype(np.float32)
    b=cv2.GaussianBlur(c*w[...,None],(0,0),3); s=cv2.GaussianBlur(w,(0,0),3)[...,None]
    m=(v>0)&(s[...,0]>1e-3); o[...,:3][m]=np.clip(b/np.maximum(s,1e-3),0,255)[m].astype(np.uint8); return o
# ================================================================ Torre e porta dupla
ys,xs=np.where(vaz[...,3]>8); bx=(X0,Y0)
tx0,ty0,tx1,ty1=xs.min()-6,ys.min()-6,xs.max()+7,ys.max()+7
cv2.imwrite(SAI+'torre.png',sangra(menor(vaz[ty0:ty1,tx0:tx1],ESC)))
N=12
qs=[menor(quadro(i/(N-1)),ESC) for i in range(N)]
cv2.imwrite(SAI+'porta_dupla.png',np.hstack(qs))
info={"torre":[tx1-tx0,ty1-ty0],"cx":(CX-tx0)*ESC,"base":(ty1-ty0)*ESC,"soleira":(BOT-ty0)*ESC,"porta":[(X0-tx0)*ESC,(Y0-ty0)*ESC,qs[0].shape[1],qs[0].shape[0]],"quadros":N,
 "janelas":[[(x-tx0)*ESC,(y-ty0)*ESC,r*ESC] for x,y,r in [(524,935,50),(724.5,921,62),(924,873,50),(524,1230,50),(724.5,1215.5,62),(924,1154,50),(489,1566,50),(961,1566,50),(725,1583,98)]],
 "cupula":[(724-tx0)*ESC,(450-ty0)*ESC,250*ESC]}
# ================================================================ porta branca (uma folha)
def chave(i):
    f=i.astype(np.float32); b,g,r=f[...,0],f[...,1],f[...,2]; e=np.minimum(r,b)-g
    fu=(e>150).astype(np.uint8); pe=cv2.dilate(fu,np.ones((9,9),np.uint8))>0
    a=np.where(pe,1-np.clip((e-26)/150,0,1),1.); a[fu>0]=0; x=np.maximum(e,0)*pe
    f[...,0]-=x; f[...,2]-=x
    return np.dstack([np.clip(f,0,255),a*255]).astype(np.uint8)
KB=.26
pb=cv2.imread(FONTE+'porta_branca.jpg'); pk=chave(pb)
def arco_b(c):   # contorno de dentro do batente
    c.new_path(); c.move_to(270,950); c.line_to(270,392); c.curve_to(278,330,352,291,432,291); c.curve_to(512,291,586,330,594,392); c.line_to(594,950); c.close_path()
s=cairo.ImageSurface(cairo.FORMAT_ARGB32,pb.shape[1],pb.shape[0]); c=cairo.Context(s); arco_b(c); c.set_source_rgb(1,1,1); c.fill()
Mb=np.frombuffer(s.get_data(),np.uint8).reshape(pb.shape[0],-1,4)[...,3].copy()
y,x=np.where(pk[...,3]>8); wx0,wy0,wx1,wy1=x.min()-6,y.min()-6,x.max()+7,y.max()+7
oc=pk.copy(); oc[...,3]=(oc[...,3]*(1-Mb/255.)).astype(np.uint8)
cv2.imwrite(SAI+'batente.png',sangra(menor(oc[wy0:wy1,wx0:wx1],KB)))
def branca(k):
    if k<=0: return np.dstack([pb,Mb])
    an=math.radians(76)*k; h_,w_=Mb.shape; yy,xx=np.mgrid[0:h_,0:w_].astype(np.float32)
    # luz forte do outro lado: branca no meio, dourada na beira
    d=np.hypot((xx-432)/190,(yy-650)/360); t=np.clip(1-d,0,1)[...,None]
    o=np.array([168,214,250.])*(1-t)+np.array([238,252,255.])*t; o=np.clip(o*(.55+.45*min(1,k*2)),0,255)
    D_,vy=1500.,300.
    def Q(u,y):
        X=270+u*math.cos(an); z=u*math.sin(an); q=D_/(D_+z); return 432+(X-432)*q,vy+(y-vy)*q
    L=324.; A=cv2.getPerspectiveTransform(np.float32([[270,0],[594,0],[594,h_],[270,h_]]),np.float32([Q(0,0),Q(L,0),Q(L,h_),Q(0,h_)]))
    e=np.dstack([pb.astype(np.float32)*(Mb[...,None]/255.),Mb.astype(np.float32)]).astype(np.uint8)
    e=cv2.warpPerspective(e,A,(w_,h_),flags=cv2.INTER_AREA).astype(np.float32); al=e[...,3:]/255
    br=1-.30*k+np.clip((xx-270)/200,0,1)*.42*k
    o=o*(1-al)+e[...,:3]*br[...,None]*np.array([.94,1,1.04])
    return np.dstack([np.clip(o,0,255),Mb]).astype(np.uint8)
bb=(262,284,602,958)
qb=[menor(branca(i/9)[bb[1]:bb[3],bb[0]:bb[2]],KB) for i in range(10)]
cv2.imwrite(SAI+'porta_branca.png',np.hstack(qb))
info["branca"]={"w":(wx1-wx0)*KB,"h":(wy1-wy0)*KB,"cx":(432-wx0)*KB,"soleira":(958-wy0)*KB,"porta":[(bb[0]-wx0)*KB,(bb[1]-wy0)*KB,qb[0].shape[1],qb[0].shape[0]],"quadros":10}
# ================================================================ pecas
pc=chave(cv2.imread(FONTE+'pecas.jpg'))
for n,(a0,b0,a1,b1),k in (('flores',(540,120,1000,430),.52),('estandarte',(120,530,390,1000),.44),('braseiro',(625,600,910,985),.31)):
    q=pc[b0:b1,a0:a1]; y,x=np.where(q[...,3]>60); q=q[max(0,y.min()-4):y.max()+5,max(0,x.min()-4):x.max()+5]
    r=menor(q,k); cv2.imwrite(SAI+n+'.png',sangra(r)); info[n]=[r.shape[1],r.shape[0]]
import json
json.dump(json.loads(json.dumps(info,default=float)),open(RAIZ+'/data/torre_arte.json','w'),indent=1)
print(json.dumps(info,default=float))
