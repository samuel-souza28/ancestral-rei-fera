# amplia o parado azul (12 quadros x 8 direções) recortado, 4x -> tamanho do jogo
import sys;sys.path.insert(0,'/home/claude/sr');import cv2,numpy as np
from sr import *
B='/home/claude/soldados_zip/ColourVariations/';s=cv2.imread(B+'blue/knight/sheets/idle.png',-1);m=cv2.imread(B+'recolour_masks/knight/idle.png',-1);print(s.shape,m.shape)
W,H=232,246;F=[s[d*H:(d+1)*H,k*W:(k+1)*W] for d in range(8) for k in range(12)];a=np.max([f[...,3] for f in F],0)>8;y,x=np.where(a);x0,x1,y0,y1=max(0,x.min()-3),min(W,x.max()+4),max(0,y.min()-3),min(H,y.max()+4);print(x0,x1,y0,y1)
S=sessao('/home/claude/sr/RealESRGAN_x4plus_anime_6B.pth');cw,ch=x1-x0,y1-y0;ESC=1.62
w,h=round(cw*ESC),round(ch*ESC);O=np.zeros((8*h,12*w,4),np.uint8);MM=np.zeros((8*h,12*w,2),np.uint8)
def pre(f):
    al=f[...,3:]/255.;c=f[...,:3].astype(np.float32);k=(f[...,3]<20).astype(np.uint8);_,l=cv2.distanceTransformWithLabels(k,cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL);mp=np.zeros((l.max()+1,3),np.float32);mp[l[k==0]]=c[k==0];return mp[l].astype(np.uint8)
for d in range(8):
    for t in range(0,12,4):
        fs=[s[d*H+y0:d*H+y1,(t+j)*W+x0:(t+j)*W+x1] for j in range(4)];rgb=np.hstack([pre(f) for f in fs]);al=np.hstack([np.dstack([f[...,3]]*3) for f in fs])
        up=x4(S,rgb).clip(0,255);ua=cv2.resize(al[...,0].astype(np.float32),None,fx=4,fy=4,interpolation=cv2.INTER_CUBIC);ua=np.clip((cv2.GaussianBlur(ua,(0,0),1.6)-88)*1.9,0,255)
        for j in range(4):
            c=cv2.resize(up[:,j*cw*4:(j+1)*cw*4],(w,h),interpolation=cv2.INTER_AREA);q=cv2.resize(ua[:,j*cw*4:(j+1)*cw*4],(w,h),interpolation=cv2.INTER_AREA);O[d*h:(d+1)*h,(t+j)*w:(t+j+1)*w]=np.dstack([c,q]).round().astype(np.uint8)
            M=m[d*H+y0:d*H+y1,(t+j)*W+x0:(t+j)*W+x1];MM[d*h:(d+1)*h,(t+j)*w:(t+j+1)*w]=np.clip(cv2.resize(M[...,[2,1]].astype(np.float32),(w,h),interpolation=cv2.INTER_CUBIC),0,255)
    print(d,flush=True)
np.savez_compressed('/home/claude/soldados_zip/up.npz',O=O,M=MM,w=w,h=h,pe=((116-x0)*ESC,(206-y0)*ESC))
