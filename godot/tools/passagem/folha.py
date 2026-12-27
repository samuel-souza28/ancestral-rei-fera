import cv2,sys,numpy as np
v,a,b,p,o=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),int(sys.argv[4]),sys.argv[5]
R=[]
for f in range(a,b,p):
    im=cv2.imread(f'q{v}/{f:03d}.png')[180:560].copy(); im=cv2.resize(im,(960,285),interpolation=3)
    cv2.putText(im,str(f),(4,20),0,.6,(255,255,255),2); R.append(im)
if len(R)%2: R.append(R[-1]*0)
n=len(R)//2
cv2.imwrite(o,np.hstack([np.vstack(R[:n]),np.vstack(R[n:])]))
