"""Restaura arte desenhada (Real-ESRGAN anime) sem torch: lê o .pth, monta o grafo em ONNX e roda por ladrilhos."""
import zipfile, pickle, io, sys, numpy as np, onnx, onnxruntime as ort, cv2, os
from onnx import helper as H, numpy_helper as N, TensorProto as T
def le(p):
    z=zipfile.ZipFile(p); raiz=[n for n in z.namelist() if n.endswith('data.pkl')][0][:-8]
    class S:
        def __init__(s,k): s.k=k
    def reb(st,off,size,stride,*a):
        d=np.frombuffer(z.read(raiz+'data/'+st[0]),st[1])[off:off+int(np.prod(size))]; return d.reshape(size).astype(np.float32)
    class U(pickle.Unpickler):
        def find_class(s,m,n):
            if n=='_rebuild_tensor_v2': return reb
            if n=='OrderedDict': import collections; return collections.OrderedDict
            if n=='FloatStorage': return np.float32
            if n=='HalfStorage': return np.float16
            raise pickle.UnpicklingError(m+'.'+n)          # nada além de números
        def persistent_load(s,p): return (p[2],p[1])
    d=U(io.BytesIO(z.read(raiz+'data.pkl'))).load()
    return d.get('params_ema',d.get('params',d))
class G:
    def __init__(s,w): s.w=w; s.n=[]; s.i=[]; s.c=0
    def nv(s): s.c+=1; return 't%d'%s.c
    def k(s,a): v=s.nv(); s.i.append(N.from_array(np.asarray(a),v)); return v
    def op(s,t,*e,**a): v=s.nv(); s.n.append(H.make_node(t,list(e),[v],**a)); return v
    def conv(s,x,n): return s.op('Conv',x,s.k(s.w[n+'.weight']),s.k(s.w[n+'.bias']),pads=[1,1,1,1])
    def lr(s,x): return s.op('LeakyRelu',x,alpha=.2)
    def up(s,x): return s.op('Resize',x,'',s.k(np.float32([1,1,2,2])),mode='nearest',coordinate_transformation_mode='asymmetric',nearest_mode='floor')
def rrdb(w,nb=6):
    g=G(w); f=g.conv('x','conv_first'); b=f; p2=g.k(np.float32(.2))
    for i in range(nb):
        r=b
        for j in (1,2,3):
            n='body.%d.rdb%d.conv'%(i,j); L=[r]
            for q in (1,2,3,4): L.append(g.lr(g.conv(g.op('Concat',*L,axis=1) if len(L)>1 else L[0],n+str(q))))
            r=g.op('Add',g.op('Mul',g.conv(g.op('Concat',*L,axis=1),n+'5'),p2),r)
        b=g.op('Add',g.op('Mul',r,p2),b)
    f=g.op('Add',f,g.conv(b,'conv_body')); f=g.lr(g.conv(g.up(f),'conv_up1')); f=g.lr(g.conv(g.up(f),'conv_up2')); return g,g.conv(g.lr(g.conv(f,'conv_hr')),'conv_last')
def srvgg(w):
    g=G(w); ks=sorted({int(k.split('.')[1]) for k in w}); x='x'
    for i in ks:
        a=w['body.%d.weight'%i]
        if a.ndim==4: x=g.conv(x,'body.%d'%i)
        else: x=g.op('PRelu',x,g.k(a.reshape(-1,1,1)))
    x=g.op('DepthToSpace',x,blocksize=4,mode='CRD'); return g,g.op('Add',x,g.op('Resize','x','',g.k(np.float32([1,1,4,4])),mode='nearest',coordinate_transformation_mode='asymmetric',nearest_mode='floor'))
def sessao(p):
    w=le(p); g,o=(rrdb if 'conv_first.weight' in w else srvgg)(w)
    m=H.make_model(H.make_graph(g.n,'g',[H.make_tensor_value_info('x',T.FLOAT,[1,3,None,None])],[H.make_tensor_value_info(o,T.FLOAT,None)],g.i),opset_imports=[H.make_opsetid('',17)]); m.ir_version=9
    return ort.InferenceSession(m.SerializeToString(),providers=['CPUExecutionProvider'])
def x4(s,im,t=256,b=16):
    """im BGR uint8 -> BGR float 4x"""
    h,w=im.shape[:2]; P=cv2.copyMakeBorder(im,b,b+t,b,b+t,cv2.BORDER_REFLECT_101 if min(h,w)>b+t else cv2.BORDER_REPLICATE)[...,::-1].astype(np.float32)/255; o=np.zeros((h*4,w*4,3),np.float32)
    for y in range(0,h,t):
        for x in range(0,w,t):
            hh,ww=min(t,h-y),min(t,w-x); a=P[y:y+hh+2*b,x:x+ww+2*b].transpose(2,0,1)[None]
            r=s.run(None,{'x':np.ascontiguousarray(a)})[0][0].transpose(1,2,0)[b*4:(b+hh)*4,b*4:(b+ww)*4]; o[y*4:(y+hh)*4,x*4:(x+ww)*4]=r
    return np.clip(o[...,::-1]*255,0,255)
def sangra(p,n=6):
    """estende a cor para fora do contorno, para o recorte não puxar o fundo"""
    c=p[...,:3].astype(np.float32); m=(p[...,3]>200).astype(np.float32); c=c*m[...,None]
    for _ in range(n):
        k=cv2.blur(m,(3,3)); q=cv2.blur(c,(3,3)); nv=(m==0)&(k>0); c[nv]=q[nv]/k[nv][:,None]; m[nv]=1
    return np.where(m[...,None]>0,c,(24,14,18)).astype(np.uint8)
def rgba4(s,p,**k):
    c=x4(s,sangra(p),**k); a=x4(s,np.repeat(p[...,3:],3,2),**k).mean(2); return np.dstack([c,a])
