# Donos das oficinas: recorta as 8 poses do Gemini (tools/reino_npc/*.jpg, feitas sobre tools/reino_npc_molde.py) e cria os quadros do meio osso por osso.
# Gera assets/reino/npc_<nome>.webp, npc_<nome>_frente.webp e data/reino_npcs.json. Rodar da pasta do projeto, depois de reino_forja.py.
import cv2,numpy as np,math
CORTE_LANA=378
S=1920      # meia escala: célula 480x540, personagem ~390 px
def chave(n):
    i=cv2.imread(f'tools/reino_npc/{n}.jpg');print(n,i.shape)
    f=i.astype(np.float32);b,g,r=cv2.split(f)
    # quanto de magenta: min(r,b)-g
    m=np.clip((np.minimum(r,b)-g)/255,0,1);a=1-np.clip((m-.10)/.72,0,1)
    a=np.where(m<.12,1,a);mag=np.float32([255,0,255])
    # cor sem o magenta
    c=(f-mag*(1-a[...,None]))/np.maximum(a[...,None],.15);c=np.clip(c,0,255)
    # tira o rosado que sobra na beirada
    lim=np.maximum(c[...,1:2]*1.0,0);bb=c[...,0];ex=np.clip(np.minimum(c[...,2],bb)-c[...,1]-14,0,255)*(a<.98);c[...,0]-=ex;c[...,2]-=ex
    per=cv2.GaussianBlur(cv2.dilate((a<.9).astype(np.float32),np.ones((5,5))),(0,0),1.2);g_=c[...,1];esc=np.clip((95-c.max(2))/50,0,1);sp=np.clip((np.minimum(c[...,2],c[...,0])-g_-2)/8,0,1)*per*np.maximum(esc,.5)
    c=c*(1-sp[...,None])+np.dstack([g_*.95+3,g_+2,np.minimum(c[...,2],g_*1.3+8)])*sp[...,None]
    p=np.dstack([c*a[...,None],a*255]);p=cv2.resize(p,(S,S*9//16),interpolation=cv2.INTER_AREA);return p   # premultiplicado
src=open('tools/reino_npc_molde.py').read();ns={'dict':dict}
i=src.index("PELE =");j=src.index("def ferr(");exec(src[i:j],ns);i=src.index("MT, MR, TZ");j=src.index("for nome in POSES");exec(src[i:j],ns)
Q,POSES=ns['Q'],ns['POSES'];W,H=480,540
yy,xx=np.mgrid[0:H,0:W].astype(np.float32)
def Pt(U,p,x,y):
    t=max(0,min(1,(y-.30)/.35));return np.float32([240+(x+p.get('inc',0)*t)*U/2,505-(y-p.get('ab',0)*t)*U/2])
def junta(n,p,s):
    q=Q[n];U=q['H'];A=Pt(U,p,s*(q['ombro']+.005),.585);m=p['e'] if s<0 else p['d'];Z=Pt(U,p,*m);L=.165*U/2
    dx,dy=Z-A;D=max(1,math.hypot(dx,dy));h=math.sqrt(max(0,L*L-(min(D,2*L)/2)**2));E=np.float32([(A[0]+Z[0])/2+s*abs(dy)/D*h,(A[1]+Z[1])/2+abs(dx)/D*h]);return A,E,Z
def cab(n,p,s):                     # ponta da ferramenta
    f=p.get('fe' if s<0 else 'fd');Z=junta(n,p,s)[2]
    if not f:return Z
    U=Q[n]['H']/2;c=.255 if f[0]=='martelo' else .225
    return Z+np.float32([math.sin(f[1]),-math.cos(f[1])])*c*U
def dseg(a,b):
    d=b-a;t=np.clip(((xx-a[0])*d[0]+(yy-a[1])*d[1])/max(1e-3,(d@d)),0,1);return np.hypot(xx-a[0]-t*d[0],yy-a[1]-t*d[1])
def cel(n):
    p=chave(n);return [p[(k//4)*540:(k//4+1)*540,(k%4)*480:(k%4+1)*480].copy() for k in range(8)]
def sobre(a,b):return a+b*(1-a[...,3:]/255)
def fundo(p,c=(60,110,80)):return np.clip(p[...,:3]+np.float32(c)*(1-p[...,3:]/255),0,255).astype(np.uint8)
def rem(p,mx,my):return cv2.remap(p,mx.astype(np.float32),my.astype(np.float32),cv2.INTER_CUBIC,borderMode=cv2.BORDER_CONSTANT)
def lim(p):a=np.clip(p[...,3:],0,255);return np.dstack([np.clip(p[...,:3],0,a),a])
def corpo_vai(n,p,de,pa):                       # leva o corpo (inclinação e abaixada) da pose de para a pose pa
    U=Q[n]['H']/2;t=np.clip(((505-yy)/U-.30)/.35,0,1);t=t*t*(3-2*t)
    return lim(rem(p,xx-(pa.get('inc',0)-de.get('inc',0))*t*U,yy-(pa.get('ab',0)-de.get('ab',0))*t*U))
RAIO=dict(gilma=(40,33),umber=(38,30),lana=(24,17))
def zona(n,p,s,g=0,ferr=True,so=0):                  # onde estão braço e ferramenta (1 dentro, macio na borda)
    A,E,Z=junta(n,p,s);r1,r2=RAIO[n];U=Q[n]['H']/2
    Z2=Z+(Z-E)/np.hypot(*(Z-E))*(.045*Q[n]['H']/2 if p.get('ri') and s<0 else 0);d=dseg(E,Z2)-r2
    if not so:d=np.minimum(dseg(A,E)-r1,d)
    m=np.clip((g-d)/3+.5,0,1);t=p.get('fe' if s<0 else 'fd')
    if t and ferr:
        T=cab(n,p,s);u=(T-Z)/np.hypot(*(T-Z));v=np.float32([-u[1],u[0]]);X=(xx-Z[0])*u[0]+(yy-Z[1])*u[1];Y=(xx-Z[0])*v[0]+(yy-Z[1])*v[1];L=np.hypot(*(T-Z))
        cb=np.maximum(np.abs(X-L*.40)-L*.85,np.abs(Y)-.020*U-3);hd=np.maximum(np.abs(X-L-2)-.066*U-3,np.abs(Y)-.098*U-4)
        m=np.maximum(m,np.clip((g-np.minimum(cb,hd))/2+.5,0,1))
    if p.get('plaina'):
        c=(junta(n,p,-1)[2]+junta(n,p,1)[2])/2;m=np.maximum(m,np.clip((g-np.maximum(np.abs(xx-c[0])-.140*U-3,np.abs(yy-c[1]-.030*U)-.055*U-4))/2+.5,0,1))
    return m
def limpa(n,C,k,ss,fontes):                      # corpo da pose k sem os braços ss: o buraco vem das outras poses
    P=POSES[n];m=np.zeros((H,W),np.float32)
    def zz(q,s,g,cx):A=junta(n,q,s)[0];return np.maximum(zona(n,q,s,g)*np.clip((s*(xx-A[0])-cx)/6,0,1),zona(n,q,s,g+3,so=1))
    for s in ss:m=np.maximum(m,zz(P[k],s,4,-24 if n!='lana' else -16))
    r=C[k]*(1-m[...,None]);falta=m.copy()
    for f in fontes:
        q=corpo_vai(n,C[f],P[f],P[k]);z=np.zeros((H,W),np.float32)
        for s in ss:z=np.maximum(z,zz(P[f],s,5,2))
        w=falta*(1-z)*(1 if f in(0,1,2,6) or n!='lana' else np.clip((505-.50*Q[n]['H']/2-yy)/6,0,1));r+=q*w[...,None];falta-=w
    return lim(r+C[k]*(falta*((n=='lana' or -1 in ss)*np.clip((505-.50*Q[n]['H']/2-yy)/6,0,1)))[...,None])
def ossos(n,p,s):
    J=p['J'][s] if 'J' in p else (*junta(n,p,s),cab(n,p,s));A,E,Z,T=J;o=[(A,E),(E,Z)]
    return o
def leva(cam,a,b,pot=4):
    W_=0;mx=my=0
    for (p0,p1),(q0,q1) in zip(a,b):
        w=1/(dseg(q0,q1)+3)**pot;u=(p1-p0);v=(q1-q0);z=complex(*u)/complex(*v);X,Y=xx-q0[0],yy-q0[1]
        mx=mx+w*(p0[0]+X*z.real-Y*z.imag);my=my+w*(p0[1]+X*z.imag+Y*z.real);W_=W_+w
    return lim(rem(cam,mx/W_,my/W_))
def braco(n,cam,de,pa,s):return leva(cam,ossos(n,de,s),ossos(n,pa,s))
def ferram(n,FE,de,pa,s,a=1):                    # a ferramenta limpa (da pose de cima), rígida
    Z,T=(junta(n,de,s)[2],cab(n,de,s));q=pa['J'][s];v=q[3]-q[2];v=v/np.hypot(*v)*np.hypot(*(T-Z))
    return leva(FE,[(Z,T)],[(q[2],q[2]+v)])*a
def mist(a,b,t):                                # pose entre a e b
    r=dict(a)
    for c in('inc','ab','dx'):r[c]=a.get(c,0)*(1-t)+b.get(c,0)*t
    for c in('e','d'):r[c]=tuple(a[c][i]*(1-t)+b[c][i]*t for i in(0,1))
    for c in('fe','fd'):
        if c in a and c in b:r[c]=(a[c][0],a[c][1]*(1-t)+b[c][1]*t)
    return r
def jmist(n,a,b,t,s=1):                          # juntas entre duas poses; a ferramenta gira pelo ângulo
    p=mist(a,b,t);x,y=junta(n,a,s),junta(n,b,s);Z=x[2]*(1-t)+y[2]*t;q=dict(p);tp=cab(n,p,s)-junta(n,p,s)[2];E=x[1]*(1-t)+y[1]*t
    p['J']={s:(x[0]*(1-t)+y[0]*t,E,Z,Z+tp)};return p
def cam(n,C,k,s,corpo):                         # camada do braço s na pose k, aparada pelo que difere do corpo limpo
    p=POSES[n][k];A=junta(n,p,s)[0];z=np.maximum(zona(n,p,s,1,False)*np.clip((s*(xx-A[0])+8)/8,0,1),zona(n,p,s,1,False,1)*((yy<A[1]-RAIO[n][0])|(s*(xx-A[0])>-8)|(k in(5,6))|(n=='lana')));return C[k]*z[...,None]
def bate(n):                                    # laço da martelada: 27 quadros a 24 por segundo, bate no 9
    C=cel(n);P=POSES[n];CO=limpa(n,C,3,(1,),[5,6,4,7]);BR={k:cam(n,C,k,1,CO) for k in range(3,8)}
    A,E,Z=junta(n,P[3],1);T=cab(n,P[3],1);u=(T-Z)/np.hypot(*(T-Z));z=np.clip(zona(n,P[3],1,2)-zona(n,P[3],1,2,False)*(np.abs((xx-Z[0])*u[1]-(yy-Z[1])*u[0])>7),0,1)*np.clip((xx-Z[0])*u[0]+(yy-Z[1])*u[1]+2,0,1);FE=C[3]*z[...,None]
    topo=dict(P[3]);topo['d']=(P[3]['d'][0]+.006,P[3]['d'][1]+.016);topo['fd']=(P[3]['fd'][0],P[3]['fd'][1]+.10)
    K=[(0,P[3],3),(4,topo,3),(6,topo,3),(7,P[7],7),(8,P[4],4),(9,P[5],5),(11,P[5],5),(14,P[6],6),(18,P[4],4),(21,P[7],7),(27,P[3],3)]
    F=[]
    def pose(f):
        i=max(j for j in range(len(K)) if K[j][0]<=f);i=min(i,len(K)-2);a,b=K[i],K[i+1];t=(f-a[0])/(b[0]-a[0])
        if i==0:t=t*t*(3-2*t)
        if i==9:t=t
        if i==6:t=1-(1-t)**2
        return jmist(n,a[1],b[1],t),(a[2] if t<.5 else b[2])
    for f in range(27):
        p,k=pose(f);q=corpo_vai(n,CO,P[3],p)
        if f in(8,9):
            for u,a in((.75,.05),(.5,.10),(.25,.18)):q=sobre(ferram(n,FE,P[3],pose(f-u)[0],1,a),q)
        F.append(lim(sobre(braco(n,BR[k],P[k],p,1),sobre(ferram(n,FE,P[3],p,1),q))))
    return F,CO,BR
def poli(L,g=0,b=.8):                          # máscara macia de um contorno feito à mão
    m=np.zeros((H*4,W*4),np.uint8);cv2.fillPoly(m,[np.int32(np.float32(L)*4+2)],255)
    if g:m=cv2.dilate(m,np.ones((int(g*8)+1,)*2))
    return cv2.GaussianBlur(cv2.resize(m,(W,H),interpolation=cv2.INTER_AREA).astype(np.float32)/255,(0,0),b)
BE=[(190,262),(181,267),(172,274),(168,275),(164,281),(151,288),(145,290),(133,298),(128,308),(129,320),(134,327),(150,334),(170,340),(188,343),(190,345),(195,350),(203,353.5),(211,352),(218,346),(222,340),(223,333),(219,326),(213,325),(206,321.5),(198,324),(190,322),(180,317),(175,315),(181,311.5),(184,307.5),(196,301.5),(199,285),(199,272),(193,264)]
BD=[(286,262),(295,266),(304,279),(310,283),(313,289),(323,299),(332,305),(335,314),(340,325),(338,336),(330,342),(320,343),(300,344),(276,344),(275,347),(266,352),(259,354),(252,351),(245,343),(244,334),(248,326),(257,321.5),(270,324),(282,323),(297,318),(293,313),(290,308.5),(284,303),(281,295),(281,280),(281,268)]
MAD=[(181,344),(184,341.5),(283,341.5),(286,347),(285.5,367),(179,367.5),(178.5,350)];LAM=[(225,346),(239,324.5),(245,322.5),(250.5,326),(247,334),(246,346)]
TR=[(196,262),(200,280),(200,300),(197,330),(194,345),(193.5,369),(287,369),(287,345),(283,330),(281,300),(281,280),(285,262)]
CE=[(182,262),(166,276),(152,287),(153,305),(163,327),(171,352),(178,346),(184,345),(196,349),(202,300),(202,262)];CD=[(480-x,y) for x,y in CE]
def tabua():                                     # a tábua clara que a Lana aplaina, deitada na bancada
    E=4;z=np.zeros((H*E,W*E,4),np.uint8)
    def pl(P,c):cv2.fillPoly(z,[np.int32(np.float32(P)*E)],(*c,255),cv2.LINE_AA)
    pl([(140,362.5),(340,362.5),(349,373),(349,385),(131,385),(131,373)],(34,48,72));pl([(141,364.5),(339,364.5),(346,373),(134,373)],(158,212,243));pl([(133,374.5),(347,374.5),(347,383),(133,383)],(104,160,206))
    for a,b,y in((150,215,367),(228,300,369.5),(170,262,371),(275,330,366.5)):cv2.line(z,(int(a*E),int(y*E)),(int(b*E),int((y+.4)*E)),(122,178,216,255),3,cv2.LINE_AA)
    for a,b,y in((145,240,378),(255,335,380)):cv2.line(z,(int(a*E),int(y*E)),(int(b*E),int(y*E)),(80,130,176,255),3,cv2.LINE_AA)
    for x,y,r in((160,365,4.2),(318,368,3.6),(303,364.5,3)):cv2.ellipse(z,(int(x*E),int(y*E)),(int(r*E),int(r*.7*E)),0,20,330,(60,96,140,255),6,cv2.LINE_AA);cv2.ellipse(z,(int(x*E),int(y*E)),(int(r*E),int(r*.7*E)),0,20,330,(190,232,252,255),3,cv2.LINE_AA)
    z=cv2.resize(z.astype(np.float32),(W,H),interpolation=cv2.INTER_AREA);z[...,:3]*=z[...,3:]/255;sh=cv2.GaussianBlur(cv2.rectangle(np.zeros((H,W),np.float32),(136,382),(350,388),130,-1),(0,0),2.2);return lim(sobre(z,np.dstack([sh*0,sh*0,sh*0,sh])))
def aplaina():                                  # laço da Lana: empurra (0 a 15), respira e volta por cima (18 a 33)
    n='lana';C=cel(n);P=POSES[n];k=7;TB=tabua();U=Q[n]['H']/2;c0=(junta(n,P[k],-1)[2]+junta(n,P[k],1)[2])/2
    BR={-1:C[k]*poli(BE)[...,None],1:C[k]*poli(BD)[...,None]};PL=C[k]*np.maximum(poli(MAD),poli(LAM))[...,None]
    m=np.max([poli(v,2.6) for v in(BE,BD,MAD,LAM)],0);m=np.maximum(m,poli([(219,338),(232,338),(232,346),(219,346)],.5));CO=C[k]*(1-m[...,None]);ca=np.zeros((H,W,4),np.float32)
    for L in(CE,CD):                             # o cabelo que fica atrás dos braços
        z=poli(L);z1=poli(L,1.2);ca=np.maximum(ca,np.dstack([np.float32([28,24,62])*z1[...,None]*(1-z[...,None])+np.float32([74,140,190])*(1.02-.16*np.clip(np.sin(np.abs(xx-240)*.42-yy*.10)*3-1.6,0,1)-.10*np.clip((yy-300)/45,0,1))[...,None]*z[...,None],z1*255]))
    tr=sobre(C[0]*poli(TR)[...,None],ca);CO=lim(sobre(CO,tr*np.clip(m*1.6,0,1)[...,None]))
    I0=dict(P[3]);I0['e']=(-.180,.40);I0['d']=(-.040,.40);K=[(0,I0),(15,P[6]),(18,P[6]),(26,dict(P[7])),(34,I0)];F=[]
    for f in range(34):
        i=max(j for j in range(len(K)) if K[j][0]<=f);a,b=K[i],K[i+1];t=(f-a[0])/(b[0]-a[0])
        if i==0:t=t*t*(3-2*t)
        if i==2:t=t*t
        if i==3:t=1-(1-t)**2
        p=mist(a[1],b[1],t);q=corpo_vai(n,CO,P[7],p);c=(junta(n,p,-1)[2]+junta(n,p,1)[2])/2
        D=c-c0;q=q*np.clip(CORTE_LANA+2-yy,0,1)[...,None];q=sobre(TB,q);q=sobre(lim(rem(PL,xx-D[0],yy-D[1])),q)
        for s in(-1,1):q=sobre(braco(n,BR[s],P[k],p,s),q)
        F.append(lim(q))
        if f==0:aplaina.descanso=sobre(lim(rem(PL,xx-D[0],yy-D[1])),TB)       # tábua e plaina largadas, para quando ela cumprimenta
    return F,CO,BR,PL
# aceno: E cotovelo, V dobra de dentro do cotovelo, X até onde vai a mão (à direita já é cabelo ou rosto). Em px da célula, na pose 2.
ACENO=dict(gilma=((94,260),(113,236),162),umber=((112,240),(134,206),162),lana=((132,256),(153,241),187),dalia=((135,282),(160,262),173),otto=((125,285),(150,268),173),brena=((110,250),(133,232),165),
    zaira=((135,262),(157,250),171),serena=((133,262),(152,243),176),fausto=((127,258),(150,236),175),aurelio=((133,262),(155,243),170),magno=((98,240),(115,212),160),iris=((141,266),(157,252),172))
ACENO_P=dict(lana=[(132,258),(150,251),(155,239),(157,217),(161,212),(169,206),(175,198),(181,193),(182,189),(177,185),(171,186),(172,165),(166,0),(0,0),(0,262),(108,262)],      # a mão dela passa na frente do cabelo
    umber=[(112,246),(131,224),(135,206),(138,183),(148,177),(157,169),(164,159),(162,152),(157,148),(157,0),(0,0),(0,246)],iris=[(141,272),(157,253),(165,240),(170,200),(172,185),(172,0),(0,0),(0,272)])
def torce(mx,my,c,a,r0,r1):                      # gira em volta de c, de nada (perto) até a (longe): a distância não muda, então nada corta nem estica
    X,Y=mx-c[0],my-c[1];d=np.hypot(X,Y);t=np.clip((d-r0)/(r1-r0),0,1);t=-a*t*t*(3-2*t);k,z=np.cos(t),np.sin(t);return c[0]+X*k-Y*z,c[1]+X*z+Y*k
def acena(n):                                    # 5 quadros erguendo e 12 acenando, tudo da pose 2: só o antebraço e a mão se movem
    C=cel(n);P=C[2];E,V,xd=ACENO[n];D=math.hypot(E[0]-V[0],E[1]-V[1]);L=ACENO_P.get(n) or [E,V,(xd,V[1]-6),(xd,0),(0,0),(0,E[1]+6),(E[0]-24,E[1]+6)]
    mao=cv2.resize(cv2.fillPoly(np.zeros((H*4,W*4),np.uint8),[np.int32(np.float32(L)*4)],255),(W,H),interpolation=cv2.INTER_AREA).astype(np.float32)/255;dE=np.hypot(xx-E[0],yy-E[1])
    # na emenda o corpo guarda 2 px a mais por baixo: assim não aparece linha
    sob=np.where((dE<D+14)&(yy>V[1]+3),cv2.erode(mao,np.ones((5,5)))*np.clip((dE-12)/3,0,1),mao);b=P*(1-sob[...,None]);LM=P*mao[...,None]
    if n=='lana':                                # o cabelo atrás do polegar
        z=cv2.fillPoly(np.zeros((H,W),np.uint8),[np.int32([(169,203),(177,186),(184,185),(184,198),(178,205)])],1);u=np.clip(b,0,255).astype(np.uint8);z2=cv2.dilate(z,np.ones((3,3)))|(u[...,3]<235).astype(np.uint8)|cv2.erode((u[...,:3].max(2)<120).astype(np.uint8),np.ones((1,1)));b=np.where(z[...,None]>0,np.dstack([cv2.inpaint(u[...,:3].copy(),z2,4,cv2.INPAINT_TELEA),np.full((H,W),255,np.uint8)]).astype(np.float32),b)
    F=[]
    def poe(a,m):mx,my=torce(xx,yy,E,a,D*.75,D+42);mx,my=torce(mx,my,E,m,D+20,D+75);F.append(lim(sobre(lim(rem(LM,mx,my)),b)))
    for a,m in((-.46,-.22),(-.30,-.16),(-.22,-.12),(-.14,-.09),(-.05,-.05)):poe(a,m)
    for f in range(12):w=f/12*6.2832;poe(math.sin(w)*.15-.01,math.sin(w-.6)*.08)      # a mão balança um pouco mais e atrasada
    return F
def folha(F,col,nome,e=.8):
    G=[cv2.resize(fundo(f)[25:512,75:415],None,fx=e,fy=e,interpolation=3) for f in F]
    while len(G)%col:G.append(G[0]*0)
    cv2.imwrite(nome,np.vstack([np.hstack(G[i:i+col]) for i in range(0,len(G),col)]))
def frente(nome,quem,L):                          # o que fica na frente do dono: bigorna, toco
    i=cv2.imread(f'assets/reino/{nome}.webp',-1);m=np.zeros((i.shape[0]*4,i.shape[1]*4),np.uint8);cv2.fillPoly(m,[np.int32(np.float32(L)*4+2)],255);m=cv2.GaussianBlur(cv2.resize(m,i.shape[1::-1],interpolation=cv2.INTER_AREA),(0,0),.8)
    P=np.int32(L);x0,y0=P.min(0)-3;x1,y1=P.max(0)+4;o=i[y0:y1,x0:x1].copy();o[...,3]=m[y0:y1,x0:x1];cv2.imwrite(f'assets/reino/npc_{quem}_frente.webp',o,[cv2.IMWRITE_WEBP_QUALITY,96]);return [int(x0),int(y0)]
def grava(n,e,T,corte=0):                               # folha do jogo: trabalho, parado, piscando, sobe a mão, acena, passagem
    C=[cel(n)[k]*(np.clip(corte+2-yy,0,1)[...,None] if corte else 1) for k in range(3)];A=acena(n);A=[A[i] for i in(0,1,3,4)]+A[5:];X=[lim(T[0]*(1-u)+C[0]*u) for u in(.25,.5,.75)];F=T+[C[0],C[1]]+A+X
    if corte:F=F[:len(T)]+[sobre(aplaina.descanso,f*np.clip(corte+2-yy,0,1)[...,None]) for f in F[len(T):]]           # atrás da bancada só aparece da cintura para cima
    F=[lim(cv2.resize(f,None,fx=e,fy=e,interpolation=cv2.INTER_AREA)) for f in F];u=np.max([f[...,3] for f in F],0)>6;y,x=np.where(u);x0,x1,y0,y1=x.min()-2,x.max()+3,max(0,y.min()-2),y.max()+3;w,h=int(x1-x0),int(y1-y0)
    w+=w%2;h+=h%2;col=min(len(F),2040//w);lin=-(-len(F)//col);o=np.zeros((lin*h,col*w,4),np.float32)
    for i,f in enumerate(F):g=f[y0:y0+h,x0:x0+w];o[i//col*h:i//col*h+g.shape[0],i%col*w:i%col*w+g.shape[1]]=g
    a=o[...,3:];c=np.where(a>0,o[...,:3]*255/np.maximum(a,1),0);v=np.dstack([np.clip(c,0,255),a]);v[(a<3)[...,0]]=0
    cv2.imwrite(f'assets/reino/npc_{n}.webp',v.round().astype(np.uint8),[cv2.IMWRITE_WEBP_QUALITY,95]);print(n,len(F),'quadros',w,h,'folha',o.shape)
    return dict(w=w,h=h,col=col,px=240*e-x0,py=505*e-y0,trab=len(T),sobe=4,acena=12,passa=3)
if __name__=='__main__':
    import json
    D={v[0]:grava(*v) for v in(('gilma',.63,bate('gilma')[0]),('umber',.62,bate('umber')[0]),('lana',.58,aplaina()[0],CORTE_LANA))}
    LUG=dict(gilma=('oficinas_ferreiro_frente',716,1320),umber=('oficinas_carroceiro_frente',324,1164),lana=('oficinas_carpinteiro_frente',572,1210))      # onde pisa, na arte da oficina
    for k,(o,x,y) in LUG.items():D[k].update(oficina=o,x=x,y=y)
    D['gilma']['frente']=frente(LUG['gilma'][0],'gilma',[(643,1239),(650,1237.5),(688,1234),(697,1229.5),(757,1221.5),(785,1221.5),(798,1227),(800.5,1231),(797,1236),(770,1250),(757,1260),(752,1268),(753,1273),(772,1278),(785,1288),(786.5,1310),(788,1340),(790.5,1358),(780,1367),(755,1375),(734,1381),(705,1380),(690,1375),(674,1366),(669.5,1358),(672,1330),(671,1290),(678,1282),(694,1276),(701,1272),(700,1266),(680,1260),(662,1252),(650,1245)])
    D['umber']['frente']=frente(LUG['umber'][0],'umber',[(272,1129),(282,1121),(300,1115),(320,1113),(345,1116),(362,1122),(369,1130),(371.5,1145),(370.5,1165),(371,1185),(374.5,1200),(366,1211),(345,1220),(315,1223.5),(298,1221.5),(290,1216),(275,1212),(268,1203),(271,1190),(273.5,1170),(272,1145)])
    json.dump({k:{a:(round(float(b),2) if not isinstance(b,(str,list)) else b) for a,b in v.items()} for k,v in D.items()},open('data/reino_npcs.json','w'))
    # a oficina acesa à noite: o térreo da própria arte, quente e com a borda macia; o alfa diz quanta luz chega (scripts/oficina_luz.gdshader)
    for k,(o,x,y) in LUG.items():
        i=cv2.imread(f'assets/reino/{o}.webp',-1).astype(np.float32);hh,ww=i.shape[:2];ya={'gilma':975,'umber':815,'lana':960}[k];yb=hh-12;X,Y=np.meshgrid(np.arange(176,948),np.arange(ya,yb))
        c=i[ya:yb,176:948,:3]*(i[ya:yb,176:948,3:]/255);lx,ly=(x-20,ya+150);g=np.exp(-(((X-lx)/330)**2+((Y-ly)/215)**2)*.9)
        bo=np.clip((X-186)/60,0,1)*np.clip((938-X)/60,0,1)*np.clip((Y-ya)/34,0,1)*np.clip((yb-Y)/60,0,1)
        v=np.dstack([c*np.float32([.56,.80,1.0]),(g*bo*255)]);cv2.imwrite(f'assets/reino/luz/interior_{k}.webp',cv2.resize(v,None,fx=.5,fy=.5,interpolation=cv2.INTER_AREA).round().astype(np.uint8),[cv2.IMWRITE_WEBP_QUALITY,92]);D[k]['luz']=[176,ya,772,yb-ya]
    json.dump({k:{a:(round(float(b),2) if not isinstance(b,(str,list)) else b) for a,b in v.items()} for k,v in D.items()},open('data/reino_npcs.json','w'))
