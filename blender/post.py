import numpy as np, os, bpy
S=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); OUT=os.path.join(S,'shots')
def read(f):
    import OpenImageIO as oiio
    i=oiio.ImageInput.open(f); names=[]; P=[]; k=0
    while i.seek_subimage(k,0):
        sp=i.spec(); a=np.asarray(i.read_image(k,0,0,sp.nchannels,'float')).reshape(sp.height,sp.width,-1); names+=[str(n) if '.' in str(n) else 'x.'+str(n) for n in sp.channelnames]; P.append(a); k+=1
    i.close(); px=np.concatenate(P,-1)
    def g(*k):
        for q in k:
            for j,n in enumerate(names):
                if n.endswith(q): return px[...,j]
        raise KeyError((k,names))
    rgb=np.stack([g('Combined.R'),g('Combined.G'),g('Combined.B')],-1); z=g('Depth.Z','Depth.V','Z.V','Depth.X'); return rgb.copy(),z.copy()
def blur(a,s):
    if s<.4: return a
    d=1
    while s/d>5: d*=2
    h,w=a.shape[:2]
    if d>1:
        H,W=(h//d+1)*d,(w//d+1)*d; b=np.pad(a,((0,H-h),(0,W-w))+((0,0),)*(a.ndim-2),mode='edge'); b=b.reshape((H//d,d,W//d,d)+a.shape[2:]).mean((1,3)); b=blur(b,s/d)
        yi=np.clip((np.arange(h)+.5)/d-.5,0,b.shape[0]-1); xi=np.clip((np.arange(w)+.5)/d-.5,0,b.shape[1]-1); y0=yi.astype(int); x0=xi.astype(int); y1=np.minimum(y0+1,b.shape[0]-1); x1=np.minimum(x0+1,b.shape[1]-1)
        fy=(yi-y0).reshape((-1,1)+(1,)*(a.ndim-2)); fx=(xi-x0).reshape((1,-1)+(1,)*(a.ndim-2)); r=b[y0]*(1-fy)+b[y1]*fy; return r[:,x0]*(1-fx)+r[:,x1]*fx
    r=int(3*s+1); k=np.exp(-np.arange(-r,r+1)**2/(2*s*s)); k/=k.sum()
    for ax in (0,1):
        p=[(0,0)]*a.ndim; p[ax]=(r,r); q=np.pad(a,p,mode='edge'); o=np.zeros_like(a); n=a.shape[ax]
        for i,v in enumerate(k): o+=v*(q[i:i+n] if ax==0 else q[:,i:i+n])
        a=o
    return a
def lum(c): return c@np.array([.2126,.7152,.0722])
def tone(c):
    """Khronos PBR Neutral: conserva el color y solo comprime lo muy claro."""
    x=c.min(-1); off=np.where(x<.08,x-6.25*x*x,.04)[...,None]; c=c-off; p=c.max(-1); st=.8-.04; d=1-st; new=1-d*d/(np.maximum(p,st)+d-st); k=np.where(p<st,1,new/np.maximum(p,1e-6))[...,None]; c=c*k; g=(1-1/(.15*(np.maximum(p,st)-new)+1))[...,None]*(p>=st)[...,None]; return c*(1-g)+new[...,None]*g
def smooth(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def finish(name,exposure=1,fog=None,bloom=.12,thr=1.0,sat=1.12,contrast=1.1,lift=(0,0,0),gain=(1,1,1),vig=.25,shadows=None,highs=None,sharpen=.35,extra=None,glow=None,mini=True,pre=None,tag=''):
    rgb,z=read(os.path.join(OUT,name+'.exr')); h,w=z.shape; sc=w/1920; rgb=np.nan_to_num(rgb,posinf=50).clip(0,200)
    yy,xx=np.mgrid[0:h,0:w]; u=(xx+.5)/w; v=(yy+.5)/h
    if fog:   # (color, inicio, fin, máximo) o función
        col,a,b,mx=fog[:4]; f=smooth(a,b,z)*mx*(z<fog[4] if len(fog)>4 else 1); rgb=rgb*(1-f[...,None])+np.array(col)*f[...,None]
    if pre: rgb=pre(rgb,z,u,v)
    rgb*=exposure
    l=lum(rgb); br=rgb*smooth(thr*.7,thr*1.6,l)[...,None]; br=np.minimum(br,8); B=sum(w_*blur(br,s*sc) for s,w_ in ((4,.35),(14,.3),(44,.22),(120,.13))); rgb=rgb+B*bloom*4
    if extra: rgb=extra(rgb,z,u,v)
    c=tone(rgb).clip(0,1); c=np.where(c<=.0031308,c*12.92,1.055*np.power(c,1/2.4,where=c>0,out=np.zeros_like(c))-.055)
    c=c*np.array(gain)+np.array(lift)*(1-c); c=(c-.5)*contrast+.5; L=lum(c)[...,None]; c=L+(c-L)*sat
    if shadows is not None: k=(1-smooth(0,.5,L)); c=c*(1-k*.35)+c*np.array(shadows)*k*.35
    if highs is not None: k=smooth(.5,1,L); c=c*(1-k*.35)+c*np.array(highs)*k*.35
    d=c-blur(c,1.3*sc); c=c+d*sharpen; d=c-blur(c,28*sc); c=c+d*.10
    r2=((u-.5)/.62)**2+((v-.5)/.62)**2; c=c*(1-vig*smooth(.45,1.5,r2))[...,None]
    save(c.clip(0,1),os.path.join(OUT,name+tag+'.png')); 
    return c
def save(c,f):
    h,w=c.shape[:2]; im=bpy.data.images.new('o',w,h,alpha=False,float_buffer=False); a=np.ones((h,w,4),np.float32); a[...,:3]=c[::-1]; im.pixels.foreach_set(a.ravel()); im.filepath_raw=f; im.file_format='PNG'; im.save(); bpy.data.images.remove(im); print('PNG',f,flush=True)
