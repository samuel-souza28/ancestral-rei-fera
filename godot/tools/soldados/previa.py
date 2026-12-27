import cv2,numpy as np,math,json,sys
import os
if os.path.exists('/home/claude/soldados_zip/up.npz'): Z=np.load('/home/claude/soldados_zip/up.npz');O=Z['O'];M=Z['M'];w,h=int(Z['w']),int(Z['h']);px,py=Z['pe']
# nome, patente, túnica, armadura (tom, quanto), penacho (cor, tamanho), altura
R=[('General Augusto','General',(26,34,84),((214,170,78),.80),((245,245,240),1.35),1.07),
('Coronel Heitor','Coronel',(30,46,108),((214,170,78),.42),((190,30,40),1.25),1.05),
('Major Ivana','Major',(26,56,128),((92,104,128),.75),((30,60,170),1.2),1.03),
('Capitão Ramiro','Capitão',(30,72,168),((196,204,220),.30),((200,36,44),1.05),1.03),
('Tenente Lúcio','Tenente',(36,84,186),((196,204,220),.20),((240,190,60),.95),1.01),
('Sargento Brás','Sargento',(38,92,190),((120,112,104),.55),((44,96,200),.8),1.02),
('Cabo Tadeu','Cabo',(44,102,200),(None,0),((235,235,235),.6),1.),
('Soldado Guto','Patrulha',None,(None,0),None,1.),
('Soldado Dante','Patrulha',(64,122,190),((150,140,128),.30),None,.98),
('Recruta Vito','Recruta',(120,158,200),((140,128,112),.45),None,.93)]
Wl=np.array([.299,.587,.114],np.float32)
def tint(b,t): t=np.array(t,np.float32);return np.clip(t*((b@Wl)[...,None]/max(1,t@Wl)),0,255)
def pena(img,ax,ay,d,cor,tam,t):                         # penacho: plumas em leque a partir do alto do elmo; caem para trás conforme a direção
    S=4;H0,W0=img.shape[:2];lay=np.zeros((H0*S,W0*S,4),np.uint8);an=d*math.pi/4;tx=-math.sin(an);ty=-math.cos(an)   # "para trás" na tela
    L=36*tam;cor=np.array(cor,np.float32);bal=math.sin(t/12*2*math.pi)*1.8;lado=abs(ty);N=15;FE=[]
    for k in range(N):
        u=(k-(N-1)/2)/((N-1)/2);P=[]
        for i in range(17):
            x_=i/16;r=L*(1-.16*u*u);sobe=math.sin(min(1,x_*1.25)*math.pi*.70)*r*.62;cai=max(0,x_-.38)**1.6*r*1.25
            x=ax+tx*r*.92*x_**1.05+u*L*(.16*lado+.05)*math.sin(min(1,x_*1.3)*math.pi*.6)*1.5+bal*x_*x_;y=ay+4-sobe+cai*(1. if ty<=.3 else .55)+(1-lado)*u*L*.17*math.sin(x_*math.pi*.8)
            P.append((x,y,(1.6+4.6*math.sin(math.pi*min(1,x_*.86+.10)))*tam**.55))
        FE.append((abs(u),u,P))
    for u_,u,P in FE:                                    # contorno do maço inteiro
        for i in range(16): cv2.line(lay,(int(P[i][0]*S),int(P[i][1]*S)),(int(P[i+1][0]*S),int(P[i+1][1]*S)),tuple(int(v) for v in cor*.20)+(255,),int((P[i][2]+3.2)*S),cv2.LINE_AA)
    for u_,u,P in sorted(FE,key=lambda f:-f[0]):
        for i in range(16):
            x_=i/16;luz=.58+.42*(1-u_)+.16*math.sin(x_*math.pi)-.20*x_*x_+(.10 if int(u*7+9)%2 else -.06);c=np.clip(cor*luz,0,255);cv2.line(lay,(int(P[i][0]*S),int(P[i][1]*S)),(int(P[i+1][0]*S),int(P[i+1][1]*S)),tuple(int(v) for v in c)+(255,),int(P[i][2]*S),cv2.LINE_AA)
        for i in range(2,14): cv2.line(lay,(int(P[i][0]*S),int((P[i][1]+.8)*S)),(int(P[i+1][0]*S),int((P[i+1][1]+.8)*S)),tuple(int(v) for v in np.clip(cor*.55,0,255))+(255,),max(1,int(.5*S)),cv2.LINE_AA)
    return cv2.resize(lay,(W0,H0),interpolation=cv2.INTER_AREA).astype(np.float32)
def quadro(i,d,t):
    n,p,tab,(ar,fa),pl,al=R[i];f=O[d*h:(d+1)*h,t*w:(t+1)*w].astype(np.float32);b=f[...,2::-1].copy();a=f[...,3];m=M[d*h:(d+1)*h,t*w:(t+1)*w].astype(np.float32)/255
    if ar:                                               # aço: pouco colorido, fora da túnica
        mx,mn=b.max(2),b.min(2);sat=(mx-mn)/np.maximum(mx,1);aco=np.clip((.34-sat)/.16,0,1)*np.clip((mx-34)/40,0,1)*(1-np.clip(m[...,0]*1.5,0,1));k=(cv2.GaussianBlur(aco,(0,0),.8)*fa)[...,None];b=b*(1-k)+np.clip(tint(b,ar)*1.05,0,255)*k
    if tab: b=b*(1-m[...,:1])+np.clip(tint(b,tab)*(np.dot(tab,Wl)/76)**.85,0,255)*m[...,:1]
    ys,xs=np.where(a>150);y0=ys.min();yy,xx=np.mgrid[:h,:w];axh=xs[ys<y0+5].mean()                       # azul da gola que vazou para o visor: vira sombra
    v=np.clip((b[...,2]-np.maximum(b[...,0],b[...,1]))/40,0,1)*(yy<y0+47)*(np.abs(xx-axh)<30);b=b*(1-v[...,None])+(b@Wl)[...,None]*np.array([.42,.40,.42])*v[...,None]
    dt=cv2.distanceTransform((np.pad(a,1)>110).astype(np.uint8),cv2.DIST_L2,5)[1:-1,1:-1];b=b*(1-.35*np.clip((2.4-dt)/1.2,0,1)[...,None])
    PAD=84;G=np.zeros((h+PAD,w+80,4),np.float32);G[PAD:,40:40+w,:3]=b;G[PAD:,40:40+w,3]=a
    if pl:
        ax=axh+40;q=pena(G,ax,y0+PAD,d,pl[0],pl[1],t);atras=math.cos(d*math.pi/4)>.3;qa=q[...,3:]/255
        ga=G[...,3:]/255
        if atras: ra=ga+qa*(1-ga);c=(G[...,:3]*ga+q[...,:3]*(1-ga))/np.maximum(ra,1e-3) if False else (G[...,:3]*ga+q[...,:3]*(1-ga));c=c/np.maximum(ra,1e-3)
        else: ra=qa+ga*(1-qa);c=(q[...,:3]+G[...,:3]*ga*(1-qa))/np.maximum(ra,1e-3)
        G=np.dstack([c,ra*255])
    al*=.94
    if al!=1: G=cv2.resize(G,None,fx=al,fy=al,interpolation=cv2.INTER_AREA if al<1 else cv2.INTER_CUBIC).clip(0,255)
    return G,(px+40)*al,(py+PAD)*al
bg=np.array([140,165,120.])
def cola(o,q,x,y):
    h_,w_=q.shape[:2];x=int(round(x));y=int(round(y));X0,Y0=max(0,x),max(0,y);q=q[Y0-y:,X0-x:];hh=min(q.shape[0],o.shape[0]-Y0);ww=min(q.shape[1],o.shape[1]-X0);q=q[:hh,:ww];a=q[...,3:]/255;o[Y0:Y0+hh,X0:X0+ww]=o[Y0:Y0+hh,X0:X0+ww]*(1-a)+q[...,:3]*a
G='/home/claude/samuel-souza28/ancestral-rei-fera/godot/';jin=cv2.imread(G+'assets/jin/idle_first.webp',-1)[...,[2,1,0,3]].astype(np.float32);ORD=[4,3,2,1,0,7,6,5]
def fila(i,t,CW=236,RH=334):
    o=np.ones((RH,CW*8,3),np.float32)*bg
    for k in range(8):
        cx,cy=CW*k+CW/2,RH-22;e=np.zeros((RH,CW*8),np.float32);cv2.ellipse(e,(int(cx),int(cy)),(48,15),0,0,360,.45,-1);o*=1-cv2.GaussianBlur(e,(0,0),4)[...,None]
        if i<0: cola(o,jin[:,ORD[k]*256:ORD[k]*256+256],cx-128,cy-245)
        else: q,x,y=quadro(i,k,t);cola(o,q,cx-x,cy-y)
    return o
if __name__=='__main__':
    from PIL import Image,ImageDraw,ImageFont
    ft=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',20)
    rows=[fila(-1,0)]+[fila(i,0) for i in range(10)];im=Image.fromarray(np.vstack(rows).clip(0,255).astype(np.uint8));dr=ImageDraw.Draw(im)
    for j,n in enumerate(['Jin']+[f'{r[0]}' for r in R]): dr.text((10,j*334+8),n,font=ft,fill=(250,248,235),stroke_width=2,stroke_fill=(30,40,25))
    im.save('/tmp/mz/sold.png');im.crop((0,334,1888,334*4)).resize((1500,int(1002*1500/1888))).save('/tmp/mz/sold_z.png');im.resize((im.width//2+200,int(im.height*(im.width//2+200)/im.width))).save('/tmp/mz/sold_v.png')
