"""Lobo de Âmbar: contorno limpo, mesmo tamanho, quadro a quadro. Lê os originais do git (a52c7fd) e grava em assets. Modelo: realesr-animevideov3.pth (Real-ESRGAN)."""
import sys,json,subprocess,cv2,numpy as np
sys.path.insert(0,'tools/restaura'); from sr import *
R='/home/claude/samuel-souza28/ancestral-rei-fera/'
orig=lambda p: cv2.imdecode(np.frombuffer(subprocess.check_output(['git','-C',R,'show','a52c7fd:godot/'+p]),np.uint8),-1)
s=sessao('/home/claude/sr/realesr-animevideov3.pth')
def rest(p,k):
    q=cv2.copyMakeBorder(p,4,4,4,4,cv2.BORDER_CONSTANT); m=q.copy(); m[...,3]=np.where(q[...,3]>12,255,0); h,w=p.shape[:2]
    c=x4(s,sangra(m)); a=x4(s,np.repeat(q[...,3:],3,2)).mean(2); a=np.where(a>250,255,np.where(a<5,0,a)); o=np.dstack([c*(a[...,None]/255),a]); o=o[16:16+h*4,16:16+w*4].astype(np.float32)
    o=cv2.resize(o,(int(w*k),int(h*k)),interpolation=cv2.INTER_AREA); A=o[...,3:]; o[...,:3]=np.where(A>0,o[...,:3]*255/np.maximum(A,1),0); return np.clip(np.rint(o),0,255).astype(np.uint8)
F=json.load(open('data/lobo_fr.json')); P=[orig('assets/lobo/lobo_%d.png'%i) for i in (0,1)]; Q=[p.copy() for p in P]; feitos=set()
for q in F:
    k=(int(q[8]),)+tuple(int(v) for v in q[:4])
    if k in feitos or k[3]<2: continue
    feitos.add(k); print(len(feitos),flush=True) if len(feitos)%32==0 else 0; i,x,y,w,h=k; r=rest(P[i][y:y+h,x:x+w],1); g=cv2.GaussianBlur(r[...,:3],(0,0),.8); r[...,:3]=np.clip(r[...,:3].astype(np.float32)*1.35-g.astype(np.float32)*.35,0,255); Q[i][y:y+h,x:x+w]=r
for i in (0,1): cv2.imwrite('assets/lobo/lobo_%d.png'%i,Q[i])
print(len(feitos))
b=lambda p:p[...,:3]*(p[...,3:]/255.)+np.float32([80,165,120])*(1-p[...,3:]/255.)
v=[]
for a,c in ((P,1),(Q,1)):
    l=[]
    for d,p in ((3,6),(4,4),(2,18),(5,22)):
        q=[int(z) for z in F[d*32+p]]; t=b(a[q[8]][q[1]:q[1]+q[3],q[0]:q[0]+q[2]]); t=cv2.resize(t,None,fx=1.45,fy=1.45,interpolation=cv2.INTER_LINEAR); z=np.full((430,367,3),(80,165,120),np.float32); t=t[:430,:367]; z[:t.shape[0],:t.shape[1]]=t; l.append(z)
    v.append(np.hstack(l))
cv2.imwrite('/tmp/lobo.png',np.vstack(v).astype(np.uint8))
