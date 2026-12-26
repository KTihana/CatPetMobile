"""A quick look at any prop, painted straight onto a picture: no Blender, no engine, about half a minute.
  python tools/still.py module id[,id] out_@.png [views: letters of VW] [zoom] [-d brush strokes] [-c clear background] [-k keep the last clay]"""
import sys, os, time
sys.path.insert(0,'tools/blender')
import numpy as np, prop, paint, importlib
from PIL import Image
VW={'q':(-35,16),'s':(0,4),'f':(-90,6),'b':(90,8),'t':(0,89),'r':(145,20),'Q':(35,25),'h':(-28,35),'F':(0,6),'H':(-40,9)}
class Cam(paint.Bake):
    views='qsrf'; W=640; H=420; out='x.png'; zoom=1; clear=False
    def __init__(s,npz,size):
        d=np.load(npz); s.d=d; P,Q,N=d['P'],d['Q'],d['N']; W,H=s.W_,s.H_=Cam.W,Cam.H; nv=len(Cam.views); s.T=1<<14; cols=min(2,nv) if nv<5 else 3; s.cols=cols; T=np.concatenate([Q[:,[0,1,2]],Q[:,[0,2,3]]]); c=(P.min(0)+P.max(0))/2; R=np.linalg.norm(P.max(0)-P.min(0))/2
        pix=[];VV=[];WW=[];ND=[]; s.fw,s.fh=W*cols,H*((nv+cols-1)//cols)
        for i,v in enumerate(Cam.views):
            y,p=np.radians(VW[v]); y=-y; M=np.array([[1,0,0],[0,np.cos(p),-np.sin(p)],[0,np.sin(p),np.cos(p)]])@np.array([[np.cos(y),0,np.sin(y)],[0,1,0],[-np.sin(y),0,np.cos(y)]]); q=(P-c)@M.T; D=R*(3 if Cam.clear else 5); f=D/(D-q[:,2]); k=min(W,H*1.55)*.49/R*Cam.zoom; X=np.stack([q[:,0]*f*k+W/2,H/2-q[:,1]*f*k],1)
            A,B,C=X[T[:,0]],X[T[:,1]],X[T[:,2]]; den=(B[:,0]-A[:,0])*(C[:,1]-A[:,1])-(B[:,1]-A[:,1])*(C[:,0]-A[:,0]); g=den<-1e-9; t=T[g];A,B,C,den=A[g],B[g],C[g],den[g]; al=np.stack([A,B,C],1); lo=np.clip(np.floor(al.min(1)-.5).astype(int),0,[W-1,H-1]); hi=np.clip(np.ceil(al.max(1)).astype(int),0,[W-1,H-1]); w,h=(hi-lo+1).T; n=w*h; kk=np.repeat(np.arange(len(t)),n); o=np.arange(n.sum())-np.repeat(np.r_[0,np.cumsum(n)[:-1]],n); x=lo[kk,0]+o%w[kk]; yy=lo[kk,1]+o//w[kk]; px,py=x+.5,yy+.5
            b=((px-A[kk,0])*(C[kk,1]-A[kk,1])-(py-A[kk,1])*(C[kk,0]-A[kk,0]))/den[kk]; g2=((B[kk,0]-A[kk,0])*(py-A[kk,1])-(B[kk,1]-A[kk,1])*(px-A[kk,0]))/den[kk]; m=(b>-1e-6)&(g2>-1e-6)&(b+g2<1+1e-6); x,yy,kk,b,g2=x[m],yy[m],kk[m],b[m],g2[m]; w3=np.stack([1-b-g2,b,g2],1); z=(q[t[kk],2]*w3).sum(1); o=np.lexsort((-z,yy*W+x)); id_=(yy*W+x)[o]; _,u=np.unique(id_,return_index=True); o=o[u]
            ox,oy=(i%cols)*W,(i//cols)*H; pix.append((yy[o]+oy)*s.fw+x[o]+ox); VV.append(t[kk[o]]); WW.append(w3[o]); ND.append(np.stack([z[o]/R,np.full(len(o),i)],1)); s.M=getattr(s,'M',[])+[M]
        s.pix=np.concatenate(pix); s.V=np.concatenate(VV); s.W=np.concatenate(WW); s.nd=np.concatenate(ND); s.P=s.at(P); s.N=s.at(N); s.N/=np.linalg.norm(s.N,axis=1)[:,None]+1e-9
    def save(s,col,path,q=92):
        a=col[:,3] if col.shape[1]>3 else np.ones(len(col)); c=np.clip(col[:,:3],0,1); n=s.N; i=s.nd[:,1].astype(int); M=np.array(s.M); vn=np.einsum('nij,nj->ni',M[i],n); L=np.array([-.45,.75,.5]);L/=np.linalg.norm(L); ao=s.at(s.d['ao']); d=vn@L+(ao-.75)*.45; dark=c*[.60,.52,.78]; lit=c*[1.03,1,.95]; hi=lit*[1.17,1.13,1.04]; o=np.where(d[:,None]>.62,hi,np.where(d[:,None]>.06,lit,dark)); hv=L+[0,0,1];hv/=np.linalg.norm(hv); o=np.where(((vn@hv)>.985)[:,None]&(a<.9)[:,None]&(a>.4)[:,None],1,o); o=np.where((a<.2)[:,None],c,o)
        im=np.ones((s.fh*s.fw,3))*[.86,.79,.71]; im[s.pix]=np.clip(o,0,1); z=np.full(s.fh*s.fw,-9.); z[s.pix]=s.nd[:,0]; z=z.reshape(s.fh,s.fw); im=im.reshape(s.fh,s.fw,3); from scipy.ndimage import maximum_filter; e=maximum_filter(z,3)-z>.10; e2=maximum_filter(z,5)-z>1; im[e|e2]=[.055,.04,.08]; al=((maximum_filter(z,5)>-8)*255)[...,None]; im=(np.clip(im,0,1)*255).astype(np.uint8); Image.fromarray(np.concatenate([im,al.astype(np.uint8)],2) if Cam.clear else im).save(Cam.out); print('saw',Cam.out)
if __name__=='__main__':
    sys.path.insert(0,'tools'); import gate; gate.enter('light')
    mod,ids,out=sys.argv[1:4]; Cam.views=sys.argv[4] if len(sys.argv)>4 and sys.argv[4][0]!='-' else 'qsrf'; Cam.zoom=float(sys.argv[5]) if len(sys.argv)>5 and sys.argv[5][0]!='-' else 1; prop.Bake=Cam; Cam.clear='-c' in sys.argv; Cam.W,Cam.H=(1080,700) if Cam.clear else (640,420); m=importlib.import_module(mod)
    for i in ids.split(','):
        t=time.time(); s={**m.P_,**getattr(m,'R_',{})}[i](); s.look={}; s.step=s.step if '-d' in sys.argv else 0; o='build/art/pv'; os.makedirs(o,exist_ok=True); os.makedirs('build/art/pvs',exist_ok=True)
        big=hasattr(s,'sc')
        if '-k' not in sys.argv: s.build('build/art/pvs') if big else prop.Prop.build(s,o); print('clay %.1f'%(time.time()-t))
        o='build/art/pvs/big' if big else o
        Cam.out=out.replace('@',i); prop.Prop.paint(s,o); print('all %.1f'%(time.time()-t))
