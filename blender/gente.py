import bpy, bmesh, json, math, random, os, sys
import numpy as np
from mathutils import Matrix, Vector, Euler, Quaternion, noise
S=os.path.dirname(os.path.abspath(__file__))
DUMP=os.path.join(S,'datos'); OUT=os.path.join(S,'renders')
# ---------- Roblox -> Blender: (x,y,z) -> (x,-z,y)
C4=Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1))); C4i=C4.inverted()
def cf(t):
    return Matrix(((t[3],t[4],t[5],t[0]),(t[6],t[7],t[8],t[1]),(t[9],t[10],t[11],t[2]),(0,0,0,1)))
def T(x,y,z): return Matrix.Translation((x,y,z))
def A(x,y,z): return Matrix.Rotation(x,4,'X')@Matrix.Rotation(y,4,'Y')@Matrix.Rotation(z,4,'Z')  # CFrame.Angles
def P(x,y,z): return Vector((x,-z,y))   # punto de Roblox a Blender
def look(frm,to):  # CFrame.lookAt en ejes Roblox (mira a -Z)
    f=(Vector(to)-Vector(frm)).normalized(); r=f.cross(Vector((0,1,0))).normalized(); u=r.cross(f)
    return Matrix(((r.x,u.x,-f.x,frm[0]),(r.y,u.y,-f.y,frm[1]),(r.z,u.z,-f.z,frm[2]),(0,0,0,1)))
def srgb(h):
    if isinstance(h,str): c=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    else: c=[v/255 for v in h]
    return tuple(v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4 for v in c)
def load(n): return json.load(open(os.path.join(DUMP,n+'.json'),encoding='utf8'))

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc=bpy.context.scene; sc.render.engine='CYCLES'
    p=bpy.context.preferences.addons['cycles'].preferences; p.compute_device_type='OPTIX'; p.get_devices()
    for d in p.devices: d.use=(d.type=='OPTIX')
    sc.cycles.device='GPU'
    return sc
# ---------- geometría
def shape_bm(shape,s,bev,seg):
    bm=bmesh.new(); x,y,z=s[0]/2,s[1]/2,s[2]/2
    if shape=='W':
        # cuña de Roblox: alta por detrás (+Z), filo delante abajo (-Z)
        v=[bm.verts.new(p) for p in [(-x,-y,-z),(x,-y,-z),(x,-y,z),(-x,-y,z),(-x,y,z),(x,y,z)]]
        for f in [(0,1,2,3),(3,2,5,4),(0,4,5,1),(0,3,4),(1,5,2)]: bm.faces.new([v[i] for i in f])
        bm.normal_update(); bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    elif shape=='C':
        r=min(y,z); n=40 if r>1 else 24
        bmesh.ops.create_cone(bm,cap_ends=True,segments=n,radius1=r,radius2=r,depth=2*x,matrix=Matrix.Rotation(math.pi/2,4,'Y'))
    elif shape in 'SE':
        bmesh.ops.create_uvsphere(bm,u_segments=28,v_segments=16,radius=1)
        r=(x,y,z) if shape=='E' else (min(s)/2,)*3
        for v in bm.verts: v.co=Vector((v.co.x*r[0],v.co.y*r[1],v.co.z*r[2]))
    elif shape=='K':
        v=[bm.verts.new(p) for p in [(-x,-y,-z),(x,-y,-z),(x,-y,z),(-x,-y,z),(x,y,-z)]]
        for f in [(0,1,2,3),(0,4,1),(1,4,2),(2,4,3),(3,4,0)]: bm.faces.new([v[i] for i in f])
        bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    else:
        bmesh.ops.create_cube(bm,size=1)
        for v in bm.verts: v.co=Vector((v.co.x*s[0],v.co.y*s[1],v.co.z*s[2]))
    if bev>0 and shape not in 'SE':
        ed=[e for e in bm.edges if len(e.link_faces)==2 and e.calc_face_angle(0)>.6]
        bmesh.ops.bevel(bm,geom=ed,offset=bev,segments=seg,affect='EDGES',profile=.5,clamp_overlap=True)
    return bm
class Builder:
    """Junta piezas por material en una sola malla, con color y coordenadas locales por vértice."""
    def __init__(self,name,bevel=.05,seg=2,bevmax=.35,coll=None):
        self.n=name; self.b=bevel; self.seg=seg; self.max=bevmax; self.d={}; self.rng=random.Random(name)
    def add(self,shape,size,M,color,mat='SmoothPlastic',transp=0,bevel=None,smooth=None,emis=None):
        """M en ejes Roblox."""
        s=[max(v,.02) for v in size]; mn=min(s)
        b=(self.b if bevel is None else bevel)
        w=min(mn*b*2 if b<1 else b-1,self.max,mn*.49)
        bm=shape_bm(shape,s,w,self.seg)
        key=mat+('T' if transp>.02 else '')+(emis or '')
        g=self.d.setdefault(key,dict(v=[],f=[],c=[],l=[],s=[],t=transp,mat=mat,n=0))
        W=C4@M; off=Vector([self.rng.uniform(0,200) for _ in range(3)])
        ax=sorted(range(3),key=lambda i:-s[i]) if mat in('Wood','WoodPlanks','Metal') else (0,1,2)
        bm.verts.index_update(); col=srgb(color) if isinstance(color,(str,)) or max(color)>3 else tuple(color)
        for v in bm.verts:
            g['v'].append(W@v.co); g['l'].append((v.co[ax[0]]+off[0],v.co[ax[1]]+off[1],v.co[ax[2]]+off[2])); g['c'].append(col)
        for f in bm.faces: g['f'].append([v.index+g['n'] for v in f.verts])
        g['n']+=len(bm.verts); bm.free()
    def mesh(self,verts,faces,color,mat='SmoothPlastic',M=None,emis=None):
        key=mat+(emis or ''); g=self.d.setdefault(key,dict(v=[],f=[],c=[],l=[],s=[],t=0,mat=mat,n=0))
        W=C4@(M or Matrix()); col=srgb(color) if isinstance(color,str) or max(color)>3 else tuple(color)
        for v in verts: g['v'].append(W@Vector(v)); g['l'].append(tuple(v)); g['c'].append(col)
        for f in faces: g['f'].append([i+g['n'] for i in f])
        g['n']+=len(verts)
    def done(self,angle=40,weighted=True):
        obs=[]
        for k,g in self.d.items():
            me=bpy.data.meshes.new(self.n+'_'+k); me.from_pydata([tuple(v) for v in g['v']],[],g['f'])
            a=me.attributes.new('Col','FLOAT_COLOR','POINT'); a.data.foreach_set('color',np.array([c+(1,) for c in g['c']],dtype=np.float32).ravel())
            a=me.attributes.new('loc','FLOAT_VECTOR','POINT'); a.data.foreach_set('vector',np.array(g['l'],dtype=np.float32).ravel())
            me.materials.append(material(g['mat'],g['t']))
            me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); me.set_sharp_from_angle(angle=math.radians(angle))
            me.update(); o=bpy.data.objects.new(me.name,me); bpy.context.scene.collection.objects.link(o)
            if weighted:
                m=o.modifiers.new('wn','WEIGHTED_NORMAL'); m.keep_sharp=True; m.weight=100
            obs.append(o)
        return obs
# ---------- materiales
MATS={}
NEON=[2.4]
class N:
    def __init__(s,nt): s.nt=nt; s.x=0
    def __call__(s,t,ins=None,**kw):
        n=s.nt.nodes.new(t); s.x+=1; n.location=(s.x*40,0)
        for k,v in kw.items(): setattr(n,k,v)
        for k,v in (ins or {}).items():
            i=n.inputs[k]
            if hasattr(v,'is_output') or isinstance(v,bpy.types.NodeSocket): s.nt.links.new(v,i)
            else: i.default_value=v
        return n
    def link(s,a,b): s.nt.links.new(a,b)
    def math(s,op,a,b=0,c=0,clamp=False):
        n=s.nt.nodes.new('ShaderNodeMath'); n.operation=op; n.use_clamp=clamp
        for i,v in enumerate((a,b,c)):
            if isinstance(v,bpy.types.NodeSocket): s.nt.links.new(v,n.inputs[i])
            else: n.inputs[i].default_value=v
        return n.outputs[0]
    def ramp(s,f,stops,interp='LINEAR'):
        n=s.nt.nodes.new('ShaderNodeValToRGB'); s.nt.links.new(f,n.inputs[0]); e=n.color_ramp.elements; n.color_ramp.interpolation=interp
        while len(e)<len(stops): e.new(1)
        for i,(p,c) in enumerate(stops):
            e[i].position=p; e[i].color=(c,c,c,1) if isinstance(c,(int,float)) else tuple(c)+(1,)
        return n.outputs[0]
    def mix(s,f,a,b,blend='MIX'):
        n=s.nt.nodes.new('ShaderNodeMix'); n.data_type='RGBA'; n.blend_type=blend
        for i,v in ((0,f),(6,a),(7,b)):
            if isinstance(v,bpy.types.NodeSocket): s.nt.links.new(v,n.inputs[i])
            else: n.inputs[i].default_value=v if i==0 else ((v,v,v,1) if isinstance(v,(int,float)) else tuple(v)[:3]+(1,))
        return n.outputs[2]
    def noise(s,vec,scale,detail=4,rough=.55,dist=0,sc=(1,1,1)):
        m=s('ShaderNodeMapping',{'Vector':vec,'Scale':sc}); return s('ShaderNodeTexNoise',{'Vector':m.outputs[0],'Scale':scale,'Detail':detail,'Roughness':rough,'Distortion':dist}).outputs[0]
def material(name,transp=0):
    key=(name,round(transp,2))
    if key in MATS: return MATS[key]
    m=bpy.data.materials.new(name+str(transp)); m.use_nodes=True; nt=m.node_tree; nt.nodes.clear(); n=N(nt)
    out=n('ShaderNodeOutputMaterial'); col=n('ShaderNodeAttribute',attribute_name='Col').outputs[0]; loc=n('ShaderNodeAttribute',attribute_name='loc').outputs[1]
    def finish(color,rough=.6,metal=0,height=None,dist=.05,strength=.6,spec=.4,**kw):
        ins={'Base Color':color,'Roughness':rough,'Metallic':metal,'Specular IOR Level':spec}; ins.update(kw)
        if height is not None: ins['Normal']=n('ShaderNodeBump',{'Height':height,'Distance':dist,'Strength':strength}).outputs[0]
        if transp>.02: ins['Alpha']=1-transp
        b=n('ShaderNodeBsdfPrincipled',ins); n.link(b.outputs[0],out.inputs[0]); return b
    if name=='Neon':
        # el brillo: núcleo saturado
        e=n('ShaderNodeEmission',{'Color':col,'Strength':NEON[0]}); n.link(e.outputs[0],out.inputs[0])
    elif name in('Slate','Rock','Basalt','Limestone'):
        a=n.noise(loc,.55,6,.6,.6); b=n.noise(loc,2.6,5,.6,.3,(1,2.2,1)); v=n('ShaderNodeTexVoronoi',{'Vector':loc,'Scale':.75},feature='DISTANCE_TO_EDGE').outputs[0]
        cr=n.ramp(v,[(0,0),(.05,1)]); h=n.math('ADD',n.math('MULTIPLY',a,.9),n.math('MULTIPLY',b,.45)); h=n.math('ADD',h,n.math('MULTIPLY',cr,.12))
        c=n.mix(1,col,n.ramp(h,[(.35,.5),(.62,1),(.95,1.45)]),'MULTIPLY'); finish(c,n.ramp(b,[(.3,.55),(.7,.85)]),0,h,.22,.75)
    elif name=='WoodPlanks':
        br=n('ShaderNodeTexBrick',{'Vector':loc,'Scale':1,'Mortar Size':.035,'Mortar Smooth':.4,'Brick Width':9,'Row Height':1.25,'Color1':(.82,.82,.82,1),'Color2':(1.18,1.18,1.18,1),'Mortar':(.25,.25,.25,1),'Bias':0})
        g=n.noise(loc,1.2,6,.6,1.0,(.16,2.6,2.6)); f=n.noise(loc,9,3,.6,0,(.06,1.6,1.6))
        c=n.mix(1,col,br.outputs[0],'MULTIPLY'); c=n.mix(1,c,n.ramp(g,[(.3,.62),(.55,1),(.8,1.25)]),'MULTIPLY')
        h=n.math('SUBTRACT',n.math('MULTIPLY',n.math('ADD',g,f),.35),n.math('MULTIPLY',br.outputs[1],1.0)); finish(c,.62,0,h,.07,.8)
    elif name=='Wood':
        g=n.noise(loc,1.1,6,.6,1.4,(.14,2.4,2.4)); f=n.noise(loc,8,3,.6,0,(.05,1.6,1.6))
        c=n.mix(1,col,n.ramp(g,[(.3,.6),(.52,1),(.8,1.3)]),'MULTIPLY'); finish(c,.6,0,n.math('ADD',g,f),.05,.7)
    elif name=='Fabric':
        w=n('ShaderNodeTexWave',{'Vector':loc,'Scale':7.5,'Distortion':.5}).outputs[1]; w2=n('ShaderNodeTexWave',{'Vector':loc,'Scale':7.5,'Distortion':.5},bands_direction='Y').outputs[1]
        a=n.noise(loc,1.3,5); c=n.mix(1,col,n.ramp(a,[(.3,.78),(.7,1.14)]),'MULTIPLY'); finish(c,.9,0,n.math('ADD',n.math('MULTIPLY',n.math('ADD',w,w2),.22),a),.035,.4,.2,**{'Sheen Weight':.25})
    elif name in('LeafyGrass','Grass'):
        a=n.noise(loc,1.7,6,.68,.4); v=n('ShaderNodeTexVoronoi',{'Vector':loc,'Scale':1.5 if name=='LeafyGrass' else 3}).outputs[0]
        h=n.math('SUBTRACT',a,n.math('MULTIPLY',v,.5)); c=n.mix(1,col,n.ramp(h,[(.05,.42),(.35,1.0),(.7,1.9)]),'MULTIPLY'); finish(c,.7,0,h,.3,.8,.3)
    elif name=='Leather':
        v=n('ShaderNodeTexVoronoi',{'Vector':loc,'Scale':3.2},feature='DISTANCE_TO_EDGE').outputs[0]; a=n.noise(loc,.9,5,.6,.4)
        h=n.math('ADD',n.ramp(v,[(0,0),(.12,.35)]),a); c=n.mix(1,col,n.ramp(a,[(.3,.74),(.7,1.18)]),'MULTIPLY'); finish(c,n.ramp(a,[(.3,.42),(.7,.6)]),0,h,.06,.55)
    elif name in('Metal','CorrodedMetal','DiamondPlate'):
        a=n.noise(loc,.9,6,.62,.5); f=n.noise(loc,5,3,.5,0,(.05,1.5,1.5))
        if name=='CorrodedMetal':
            r=n.ramp(a,[(.42,0),(.56,1)]); c=n.mix(r,n.mix(1,col,.8,'MULTIPLY'),n.mix(1,col,(1.5,.95,.7),'MULTIPLY')); finish(c,.7,.35,a,.08,.7)
        else: finish(n.mix(1,col,n.ramp(a,[(.3,1.0),(.7,1.4)]),'MULTIPLY'),n.math('ADD',n.math('MULTIPLY',f,.25),.2),.75,f,.012,.5,.5)
    elif name=='Cobblestone':
        v=n('ShaderNodeTexVoronoi',{'Vector':loc,'Scale':.8},feature='DISTANCE_TO_EDGE').outputs[0]; vc=n('ShaderNodeTexVoronoi',{'Vector':loc,'Scale':.8}).outputs[1]
        a=n.noise(loc,2.4,5); r=n.ramp(v,[(.0,0),(.12,1)]); c=n.mix(1,col,n.mix(r,.3,n.mix(.25,1.05,vc)),'MULTIPLY'); finish(c,.8,0,n.math('ADD',r,n.math('MULTIPLY',a,.4)),.2,.8)
    elif name in('Glass','ForceField'):
        finish(col,.06,0,None,spec=.8,**{'Transmission Weight':.5})
    elif name=='Ice': finish(col,.15,0,n.noise(loc,1.5,4),.05,.4,**{'Subsurface Weight':.4,'Subsurface Radius':(.4,.7,1)})
    elif name=='Skin': finish(col,.42,0,None,spec=.45,**{'Subsurface Weight':.12,'Subsurface Radius':(.5,.2,.1),'Coat Weight':.12,'Coat Roughness':.3})
    elif name=='Eye': finish(col,.08,0,None,spec=.7,**{'Coat Weight':.6})
    elif name=='SmoothPlastic': finish(col,.36,0,None,spec=.5,**{'Coat Weight':.1})
    else:
        a=n.noise(loc,2.2,5); finish(n.mix(1,col,n.ramp(a,[(.3,.85),(.7,1.1)]),'MULTIPLY'),.8,0,a,.05,.4)
    MATS[key]=m; return m
# ---------- modelos del juego
def parts(B,recs,M=Matrix(),skip=None,tint=None,bevel=None):
    for p in recs:
        if p[5]>=.98 or p[0] in 'MX' : continue
        if skip and skip(p): continue
        col=p[4]; mat=p[3]
        if tint:
            r=tint(p)
            if r: col,mat=r
        B.add(p[0] if p[0]!='U' else 'B',p[6],M@cf(p[7]),col,mat,p[5],bevel)
class Puppet:
    def __init__(s,d): s.d=d; s.k=d['scale']; s.piv={n:cf(t) for n,t in d['bones'].items()}; s.pose={n:Matrix() for n in s.piv}; s.world={}; s.whole=Matrix(); s.hide=set()
    def state(s,key):
        st=s.d['states'][key]; s.whole=cf(st['whole'])
        for n,b in st['bones'].items():
            s.pose[n]=cf(b['pose'])
            if b.get('world'):
                s.world[n]=cf(b['world'])
                if b['world'][1]<-1000: s.hide.add(n)
        return s
    def follow(s,name,parent,frame=Matrix()):
        b,l=s.piv[name],s.piv[parent]; s.pose[name]=b.inverted()@l@s.pose[parent]@l.inverted()@b@frame
    def bone(s,n): return s.world[n] if n in s.world else s.whole@s.piv[n]@s.pose[n]
    def build(s,B,M,skip=None,tint=None):
        for p in s.d['pieces']:
            if p[2] in s.hide or p[5]>=.98 or (skip and skip(p)): continue
            col,mat=p[4],p[3]
            if tint:
                r=tint(p)
                if r: col,mat=r
            B.add(p[0],p[6],M@s.bone(p[2])@cf(p[7]),col,mat,p[5])
# ---------- personajes: proporciones de Roblox (torso 2x2x1), con codos y rodillas
def curve_patch(B,M,poly,color,r=.62,lift=.012,mat='Eye',ry=None):
    """Dibuja un polígono 2D (x,y) sobre el cilindro de la cabeza, por delante (-Z)."""
    n=len(poly); cx=sum(p[0] for p in poly)/n; cy=sum(p[1] for p in poly)/n
    rings=[]; K=5
    for k in range(1,K+1): rings+= [((cx+(p[0]-cx)*k/K),(cy+(p[1]-cy)*k/K)) for p in poly]
    pts=[(cx,cy)]+rings; vs=[]
    for x,y in pts:
        a=x/r; q=r+lift; vs.append((math.sin(a)*q,y,-math.cos(a)*q))
    fs=[(0,1+i,1+(i+1)%n) for i in range(n)]
    for k in range(K-1):
        a=1+k*n; b=a+n
        for i in range(n): fs.append((a+i,b+i,b+(i+1)%n,a+(i+1)%n))
    B.mesh(vs,fs,color,mat,M)
def oval(cx,cy,w,h,n=22,rot=0): return [(cx+math.cos(t)*w*math.cos(rot)-math.sin(t)*h*math.sin(rot),cy+math.cos(t)*w*math.sin(rot)+math.sin(t)*h*math.cos(rot)) for t in [i/n*2*math.pi for i in range(n)]]
def head_mesh(B,M,skin,r=.62,h=1.24,bev=.2):
    prof=[]; 
    for i in range(7): a=i/6*math.pi/2; prof.append((r-bev+math.sin(a)*bev,-h/2+bev-math.cos(a)*bev))
    for i in range(7): a=i/6*math.pi/2; prof.append((r-bev+math.cos(a)*bev,h/2-bev+math.sin(a)*bev))
    n=48; vs=[]; fs=[]
    for (q,y) in prof:
        for i in range(n): t=i/n*2*math.pi; vs.append((math.sin(t)*q,y,math.cos(t)*q))
    for k in range(len(prof)-1):
        for i in range(n): a=k*n; fs.append((a+i,a+(i+1)%n,a+n+(i+1)%n,a+n+i))
    fs.append(tuple(range(n))[::-1]); fs.append(tuple((len(prof)-1)*n+i for i in range(n)))
    B.mesh(vs,fs,skin,'Skin',M)
def face(B,M,kind='happy',eye='181418',look=(0,0),brow=None,cheek=None):
    dx,dy=look
    for s in(-1,1):
        x=s*.225
        if kind=='wink' and s>0:
            curve_patch(B,M,[(x-.13,.04),(x,.13),(x+.13,.04),(x+.12,.0),(x,.075),(x-.12,.0)],eye,lift=.02); continue
        big=1.25 if kind in('wow','scared') else 1
        curve_patch(B,M,oval(x,.09,.135*big,.185*big),'F6F3EC',lift=.010)
        curve_patch(B,M,oval(x+dx*.06,.08+dy*.07,.088,.135),eye,lift=.018)
        curve_patch(B,M,oval(x+dx*.06+.03,.135+dy*.07,.03,.042),'FFFFFF',lift=.026)
    bc=brow or '2A1D18'
    for s in(-1,1):
        x=s*.235; t={'angry':-.42,'fierce':-.3,'happy':.16,'wow':.22,'scared':.42,'wink':.1,'grin':-.12}.get(kind,0)*s
        y=.36+(.07 if kind in('wow','scared') else 0)-(.05 if kind in('angry','fierce','grin') else 0)
        c,q=math.cos(-t),math.sin(-t); curve_patch(B,M,[(x+a*c-b*q,y+a*q+b*c) for a,b in [(-.15,-.035),(.15,-.035),(.15,.035),(-.15,.035)]],bc,lift=.03,mat='Fabric')
    def mouth(w,h,y,flat=.0):
        top=[(-w+2*w*i/12,y+flat*math.sin(i/12*math.pi)*-1) for i in range(13)]; bot=[(w*math.cos(i/14*math.pi),y-h*math.sin(i/14*math.pi)) for i in range(1,14)]
        curve_patch(B,M,top+bot,'4A1216',lift=.012)
        tw=w*.86; curve_patch(B,M,[(-tw,y-.012),(tw,y-.012),(tw*.9,y-h*.32),(-tw*.9,y-h*.32)],'FFFFFF',lift=.019)
        curve_patch(B,M,oval(0,y-h*.78,w*.48,h*.17),'D8505A',lift=.019)
    if kind in('happy','wink'): mouth(.25,.27,-.16,.02)
    elif kind=='grin':
        curve_patch(B,M,[(-.24,-.17),(0,-.215),(.26,-.12),(.27,-.2),(.2,-.29),(0,-.34),(-.2,-.28)],'4A1216'); curve_patch(B,M,[(-.21,-.185),(0,-.228),(.235,-.145),(.235,-.2),(.18,-.262),(0,-.31),(-.18,-.25)],'FFFFFF',lift=.02)
    elif kind in('angry','fierce'):
        curve_patch(B,M,[(-.24,-.17),(.24,-.17),(.27,-.36),(-.27,-.36)],'4A1216'); curve_patch(B,M,[(-.21,-.185),(.21,-.185),(.215,-.25),(-.215,-.25)],'FFFFFF',lift=.02); curve_patch(B,M,[(-.225,-.29),(.225,-.29),(.24,-.345),(-.24,-.345)],'FFFFFF',lift=.02)
    elif kind=='wow': curve_patch(B,M,oval(0,-.26,.15,.2),'4A1216'); curve_patch(B,M,oval(0,-.36,.09,.06),'D8505A',lift=.02)
    elif kind=='scared':
        up=[(.24*math.cos(i/14*math.pi),-.36+.24*math.sin(i/14*math.pi)) for i in range(15)]; curve_patch(B,M,up+[(-.2,-.41),(.2,-.41)],'4A1216'); curve_patch(B,M,[(-.15,-.19),(.15,-.19),(.19,-.25),(-.19,-.25)],'FFFFFF',lift=.02); curve_patch(B,M,oval(0,-.36,.13,.045),'D8505A',lift=.02)
    if cheek:
        for s in(-1,1): curve_patch(B,M,oval(s*.42,-.1,.09,.055),cheek,lift=.008,mat='Skin')
def weapon(B,mods,id,M,scale=1,skip=None,tint=None):
    S4=Matrix.Diagonal((scale,)*3+(1,))
    for p in mods['weapons'][id]:
        if p[5]>=.98 or p[0]=='M': continue
        c=cf(p[7]); c.translation*=scale
        B.add(p[0] if p[0]!='U' else 'B',[v*scale for v in p[6]],M@c,(fire(p) or (p[4],0))[0],p[3],p[5])
class Crew:
    """Ángulos en radianes (x>0 levanta hacia delante). M = CFrame de los pies, en ejes Roblox."""
    def __init__(s,name,M,look,pose,mods,scale=1):
        s.B=Builder(name,.12,3,.16); s.M=M; s.L=look; s.mods=mods; p=dict(torso=(0,0,0),head=(0,0,0),armR=(0,0,.1),armL=(0,0,-.1),elR=.2,elL=.2,legR=(0,0,.03),legL=(0,0,-.03),knR=0,knL=0,hip=0,face='happy',look=(0,0)); p.update(pose); s.p=p; s.k=scale; s.build()
    def build(s):
        B,p,L=s.B,s.p,s.L; sk=L['skin']; top=L['top']; leg=L['legs']; boot=L['boots']; slv=L.get('sleeve',top)
        root=s.M@T(0,2.05+p['hip'],0)@A(*p.get('root',(0,0,0)))
        to=root@A(*p['torso'])
        B.add('B',(2,1.62,1),to@T(0,1.16,0),top,L.get('tmat','Fabric')); B.add('B',(1.98,.5,.98),to@T(0,.16,0),leg,'Fabric')
        s.torso=to; head=to@T(0,2.02,0)@A(*p['head'])@T(0,.6,0); s.head=head
        B.add('C',(.3,.6,.6),to@T(0,2.02,0)@A(0,0,math.pi/2),sk,'Skin')
        head_mesh(B,head,sk); face(B,head,p['face'],L.get('eye','181418'),p['look'],L.get('brow'),L.get('cheek'))
        s.hand={}
        for side,sg in(('R',1),('L',-1)):
            sh=to@T(sg*1.0,1.72,0)@A(*p['arm'+side])@T(sg*.5,0,0)
            B.add('B',(.96,1.05,.96),sh@T(0,-.28,0),slv,'Fabric')
            el=sh@T(0,-.76,0)@A(p['el'+side],0,0)
            bare=L.get('bare',True); B.add('B',(.9,.78,.9),el@T(0,-.3,0),sk if bare else slv,'Skin' if bare else 'Fabric')
            if L.get('cuff'): B.add('B',(1.02,.26,1.02),el@T(0,-.5,0),L['cuff'],'Leather')
            ha=el@T(0,-.86,0); B.add('B',(.92,.42,.92),ha,L.get('glove',sk),'Leather' if L.get('glove') else 'Skin'); s.hand[side]=ha
            hp=root@T(sg*.5,0,0)@A(*p['leg'+side]); B.add('B',(.97,1.12,.97),hp@T(0,-.46,0),leg,'Fabric')
            kn=hp@T(0,-1.0,0)@A(-p['kn'+side],0,0); B.add('B',(.95,.72,.95),kn@T(0,-.3,0),leg,'Fabric'); B.add('B',(1.03,.5,1.16),kn@T(0,-.8,-.08),boot,'Leather'); B.add('B',(1.08,.14,1.2),kn@T(0,-1.0,-.08),L.get('sole','2A2320'),'Leather')
        for fn in L.get('dress',[]): fn(s)
        if p.get('hold'):
            for side,(w,G) in p['hold'].items(): weapon(B,s.mods,w,s.hand[side]@G)
        s.objs=B.done()
# ropa
def belt(c='5A3A24',b='E0B04A'):
    def f(s): s.B.add('B',(2.1,.32,1.1),s.torso@T(0,.42,0),c,'Leather'); s.B.add('B',(.5,.42,.12),s.torso@T(0,.42,-.56),b,'Metal')
    return f
def bandana(c,dots=None):
    def f(s):
        H=s.head; s.B.add('C',(.36,1.36,1.36),H@T(0,.42,0)@A(0,0,math.pi/2),c,'Fabric',bevel=.18); s.B.add('E',(1.34,.66,1.34),H@T(0,.56,0),c,'Fabric')
        s.B.add('B',(.3,.26,.26),H@T(.35,.36,.62),c,'Fabric'); s.B.add('B',(.26,.75,.1),H@T(.52,.02,.74)@A(.3,0,.35),c,'Fabric'); s.B.add('B',(.26,.6,.1),H@T(.26,.0,.78)@A(.35,0,-.05),c,'Fabric')
    return f
def captain(c='1E2B4E',trim='E4B24A'):
    def f(s):
        H=s.head@T(0,.5,0)@A(-.06,0,0)
        s.B.add('C',(.34,1.5,1.5),H@T(0,.06,0)@A(0,0,math.pi/2),'F0EDE4','Fabric',bevel=.1); s.B.add('C',(.2,1.54,1.54),H@T(0,-.02,0)@A(0,0,math.pi/2),trim,'Metal')
        s.B.add('C',(.42,1.95,1.95),H@T(0,.42,.02)@A(.1,0,0)@A(0,0,math.pi/2),'F4F1E8','Fabric',bevel=.3); s.B.add('B',(1.2,.1,.62),H@T(0,-.1,-.78)@A(-.25,0,0),'15171E','Leather',bevel=.3)
        s.B.add('B',(.42,.42,.12),H@T(0,.3,-.86)@A(0,0,math.pi/4),trim,'Metal')
    return f
def tricorn(c='3A2430',trim='E4B24A'):
    def f(s):
        H=s.head@T(0,.5,0)
        s.B.add('C',(.62,1.36,1.36),H@T(0,.25,0)@A(0,0,math.pi/2),c,'Leather',bevel=.2)
        for a in (0,2.094,4.189):
            R=H@A(0,a+math.pi,0); s.B.add('B',(2.1,.62,.14),R@T(0,.2,-.78)@A(.38,0,0),c,'Leather'); s.B.add('B',(2.14,.1,.18),R@T(0,.49,-.9)@A(.38,0,0),trim,'Metal')
    return f
def straw(c='E2BC62',band='C03A34'):
    def f(s):
        H=s.head@T(0,.42,0)@A(.1,0,.04); s.B.add('C',(.12,2.5,2.5),H@A(0,0,math.pi/2),c,'Fabric',bevel=.3); s.B.add('C',(.62,1.42,1.42),H@T(0,.32,0)@A(0,0,math.pi/2),c,'Fabric',bevel=.2); s.B.add('C',(.2,1.46,1.46),H@T(0,.14,0)@A(0,0,math.pi/2),band,'Fabric')
    return f
def beanie(c,pom='F2EFE6'):
    def f(s):
        H=s.head; s.B.add('C',(.34,1.42,1.42),H@T(0,.38,0)@A(0,0,math.pi/2),pom,'Fabric',bevel=.25); s.B.add('E',(1.34,1.1,1.34),H@T(0,.5,0),c,'Fabric'); s.B.add('S',(.46,.46,.46),H@T(0,1.12,0),pom,'Fabric')
    return f
def hair(c,kind='short'):
    def f(s):
        H=s.head; B=s.B
        def b(sz,M,bev=.3): B.add('B',sz,H@M,c,'Fabric',bevel=bev)
        B.add('E',(1.42,.95,1.42),H@T(0,.38,.05),c,'Fabric')
        b((1.3,.95,.5),T(0,.1,.45))
        if kind!='bald':
            for x,r,q in((-.42,.25,.36),(-.12,.08,.42),(.2,-.12,.4),(.46,-.3,.34)): b((.36,.36,.3),T(x,.45,-.55)@A(.2,0,r))
        if kind=='long':
            b((1.36,1.7,.42),T(0,-.45,.6)@A(-.08,0,0)); 
            for g in(-1,1): b((.28,1.35,.5),T(g*.62,-.25,.12)@A(0,0,g*.05))
        if kind=='pony':
            b((.44,.44,.4),T(0,.42,.82)); b((.52,1.1,.46),T(0,-.05,1.12)@A(-.35,0,0)); b((.4,.9,.36),T(0,-.8,1.5)@A(-.5,0,0))
        if kind=='spiky':
            for x,y,z,rx,rz in((-.4,.85,-.1,.2,.4),(0,1.0,-.2,.3,0),(.4,.85,-.1,.2,-.4),(-.25,.9,.35,-.4,.25),(.28,.9,.35,-.4,-.25),(0,.7,.65,-.9,0)): b((.42,.7,.42),T(x,y,z)@A(rx,0,rz),.35)
        if kind=='buns':
            for g in(-1,1): B.add('S',(.66,.66,.66),H@T(g*.55,.85,.1),c,'Fabric')
    return f
def vest(c='E8641E',strap='F4F0E4'):
    def f(s):
        to=s.torso
        for g in(-1,1): s.B.add('B',(.86,1.4,.34),to@T(g*.5,1.2,-.58),c,'Fabric'); s.B.add('B',(.5,.24,1.3),to@T(g*.55,1.98,0),c,'Fabric')
        s.B.add('B',(1.96,1.4,.34),to@T(0,1.2,.58),c,'Fabric')
        for y in(.85,1.45): s.B.add('B',(2.08,.17,1.6),to@T(0,y,0),strap,'Fabric')
        s.B.add('B',(.3,.26,.12),to@T(0,.85,-.82),'2A2A30','SmoothPlastic')
    return f
def coat(c,trim='E4B24A'):
    def f(s):
        to=s.torso
        for g in(-1,1):
            s.B.add('B',(.66,1.7,.16),to@T(g*.72,1.14,-.54),c,'Fabric'); s.B.add('B',(.1,1.7,.2),to@T(g*.4,1.14,-.56),trim,'Metal'); s.B.add('B',(.7,1.3,.16),to@T(g*.72,-.3,-.56)@A(.1,0,0),c,'Fabric')
            s.B.add('B',(.16,1.3,1.1),to@T(g*1.02,-.3,0)@A(0,0,g*.06),c,'Fabric'); s.B.add('B',(.7,.18,1.12),to@T(g*1.08,1.98,0),trim,'Metal')
        s.B.add('B',(2.06,3,.16),to@T(0,.55,.55)@A(-.06,0,0),c,'Fabric')
    return f
def scarf(c):
    def f(s): s.B.add('B',(1.5,.38,1.36),s.torso@T(0,2.0,0),c,'Fabric',bevel=.3); s.B.add('B',(.4,1.2,.16),s.torso@T(.4,1.4,-.62)@A(0,0,.1),c,'Fabric')
    return f
def goggles(c='E0B04A',glass='3FC4E8'):
    def f(s):
        H=s.head; s.B.add('C',(.2,1.33,1.33),H@T(0,.4,0)@A(0,0,math.pi/2),'3A2A22','Leather')
        for g in(-1,1): s.B.add('C',(.2,.5,.5),H@T(g*.27,.42,-.62)@A(0,math.pi/2+g*.4,0),c,'Metal'); s.B.add('C',(.22,.36,.36),H@T(g*.275,.42,-.635)@A(0,math.pi/2+g*.4,0),glass,'Eye')
    return f
def stripes(c):
    def f(s):
        for y in(.72,1.18,1.64): s.B.add('B',(2.03,.22,1.03),s.torso@T(0,y,0),c,'Fabric')
    return f
def patch():
    def f(s):
        curve_patch(s.B,s.head,oval(.225,.09,.2,.2),'15131A',lift=.04,mat='Leather'); s.B.add('C',(.09,1.28,1.28),s.head@T(0,.2,0)@A(0,0,math.pi/2+.35),'15131A','Leather')
    return f
def beard(c):
    def f(s): s.B.add('B',(1.1,.62,.34),s.head@T(0,-.5,-.52),c,'Fabric',bevel=.3); s.B.add('B',(.7,.4,.3),s.head@T(0,-.85,-.52),c,'Fabric',bevel=.3)
    return f
CREW={
 'cap':dict(skin='C68B5E',top='F0EAD8',sleeve='24406E',legs='26304A',boots='4A2E1E',bare=False,glove='6A4630',dress=[coat('24406E'),belt(),captain()],brow='3A2418'),
 'red':dict(skin='F0C29A',top='F4F0E6',legs='3A4660',boots='5A3A24',dress=[stripes('C8342E'),belt(),hair('4A2C1C'),bandana('D0342C')],brow='4A2C1C'),
 'girl':dict(skin='F2C8A4',top='18A0A0',legs='F0E6D2',boots='7A4A2C',dress=[belt('7A4A2C'),hair('E8762A','pony'),goggles()],brow='A84E18',cheek='F09A84'),
 'vest':dict(skin='8A5A3C',top='F2D24A',legs='2E5E8A',boots='F0EDE4',dress=[vest(),hair('1E1614','spiky')],brow='1E1614'),
 'bean':dict(skin='F6D2B4',top='7A4AC0',legs='2C2A3C',boots='E0DCD0',dress=[scarf('F2C23E'),hair('6A3AB0'),beanie('5A34A0')],brow='4A2C7A',cheek='F0A090'),
 'straw':dict(skin='D89A6C',top='4C9A46',legs='7A5A3A',boots='3A2A20',dress=[belt(),hair('2A1C14','long'),straw(band='3E7EC8')],brow='2A1C14',cheek='D87A60'),
}
# ---------- cielo, mar, luz, cámara
def camera(frm,to,lens=28,roll=0,dof=None,f=4):
    c=bpy.data.cameras.new('cam'); o=bpy.data.objects.new('cam',c); bpy.context.scene.collection.objects.link(o)
    a,b=P(*frm),P(*to); q=(b-a).to_track_quat('-Z','Y'); o.matrix_world=Matrix.Translation(a)@q.to_matrix().to_4x4()@Matrix.Rotation(roll,4,'Z'); c.lens=lens; c.clip_end=20000; c.clip_start=.1
    if dof: c.dof.use_dof=True; c.dof.focus_distance=(P(*dof)-a).length; c.dof.aperture_fstop=f
    bpy.context.scene.camera=o; return o
def sun(direction,color,strength,angle=2):
    l=bpy.data.lights.new('sun','SUN'); l.energy=strength; l.color=color; l.angle=math.radians(angle); o=bpy.data.objects.new('sun',l); bpy.context.scene.collection.objects.link(o)
    d=P(*direction); o.rotation_euler=(-d).to_track_quat('-Z','Y').to_euler(); return o   # direction = hacia el sol
def area(pos,to,color,power,size=20):
    l=bpy.data.lights.new('area','AREA'); l.energy=power; l.color=color; l.size=size; o=bpy.data.objects.new('area',l); bpy.context.scene.collection.objects.link(o)
    o.location=P(*pos); o.rotation_euler=(P(*to)-P(*pos)).to_track_quat('-Z','Y').to_euler(); o.visible_camera=False; return o
def point(pos,color,power,r=1):
    l=bpy.data.lights.new('pt','POINT'); l.energy=power; l.color=color; l.shadow_soft_size=r; o=bpy.data.objects.new('pt',l); bpy.context.scene.collection.objects.link(o); o.location=P(*pos); return o
def world(top,mid,low,cloud_lit,cloud_dark,cover=.5,scale=1.6,sun_dir=(0,.5,-1),sun_col=(1,.8,.5),sun_glow=0,strength=1,seed=0,soft=.16,stretch=1,light=None):
    w=bpy.data.worlds.new('w'); bpy.context.scene.world=w; w.use_nodes=True; nt=w.node_tree; nt.nodes.clear(); n=N(nt)
    d=n('ShaderNodeTexCoord').outputs[0]; sp=n('ShaderNodeSeparateXYZ',{0:d}); z=sp.outputs[2]
    base=n.ramp(n.math('ADD',n.math('MULTIPLY',z,1),0),[(0,low),(.16,mid),(.62,top)])
    zz=n.math('ADD',n.math('MAXIMUM',z,0),.16); u=n.math('DIVIDE',sp.outputs[0],zz); v=n.math('DIVIDE',sp.outputs[1],zz)
    vec=n('ShaderNodeCombineXYZ',{0:u,1:v,2:seed}).outputs[0]
    sd=P(*sun_dir).normalized(); off=n('ShaderNodeVectorMath',{0:vec,1:(sd.x*.22,sd.y*.22,0)},operation='ADD').outputs[0]
    a=n.noise(vec,scale*.5,9,.56,.25,(1,stretch,1)); b=n.noise(off,scale*.5,5,.56,.25,(1,stretch,1))
    mask=n.ramp(a,[(max(0,1-cover-soft),0),(min(1,1-cover+soft),1)],'EASE')
    lit=n.math('ADD',n.math('MULTIPLY',n.math('SUBTRACT',a,b),4.0),.5,clamp=True); thick=n.ramp(a,[(1-cover,1),(min(1,1-cover+.3),.55)])
    cc=n.mix(n.math('MULTIPLY',lit,thick),cloud_dark,cloud_lit)
    fade=n.ramp(z,[(0,0),(.09,1)]); c=n.mix(n.math('MULTIPLY',mask,fade),base,cc)
    if sun_glow:
        dt=n('ShaderNodeVectorMath',{0:d,1:tuple(sd)},operation='DOT_PRODUCT').outputs[1]; dt=n.math('MAXIMUM',dt,0)
        g=n.math('ADD',n.math('MULTIPLY',n.math('POWER',dt,60),1.0),n.math('MULTIPLY',n.math('POWER',dt,7),.35)); c=n.mix(1,c,n.mix(n.math('MULTIPLY',g,sun_glow),0,sun_col),'ADD'); 
        nt.nodes[-1].clamp_result=False; nt.nodes[-2].clamp_factor=False
    bg=n('ShaderNodeBackground',{'Color':c,'Strength':strength}); o=n('ShaderNodeOutputWorld')
    if light:  # la luz ambiente, aparte de lo que ve la cámara
        b2=n('ShaderNodeBackground',{'Color':tuple(light[0])+(1,),'Strength':light[1]}); lp=n('ShaderNodeLightPath'); mx=n('ShaderNodeMixShader',{0:n.math('MAXIMUM',lp.outputs['Is Camera Ray'],lp.outputs['Is Glossy Ray']),1:b2.outputs[0],2:bg.outputs[0]}); n.link(mx.outputs[0],o.inputs[0])
    else: n.link(bg.outputs[0],o.inputs[0])
    return w
def water_mat(deep,shallow,foam=.5,rough=.07,hgt=(0,3),foamcol=(.86,.95,.98)):
    m=bpy.data.materials.new('agua'); m.use_nodes=True; nt=m.node_tree; nt.nodes.clear(); n=N(nt); out=n('ShaderNodeOutputMaterial')
    g=n('ShaderNodeNewGeometry'); pos=g.outputs[0]; z=n('ShaderNodeSeparateXYZ',{0:pos}).outputs[2]
    t=n.ramp(n.math('DIVIDE',n.math('SUBTRACT',z,hgt[0]),hgt[1]-hgt[0]),[(0,deep),(1,shallow)])
    big=n.noise(pos,.02,3); t=n.mix(1,t,n.ramp(big,[(.35,.8),(.65,1.15)]),'MULTIPLY')
    fa=n('ShaderNodeAttribute',attribute_name='foam').outputs[2]; fn=n.noise(pos,.35,7,.7,.8); fv=n('ShaderNodeTexVoronoi',{'Vector':pos,'Scale':.33},feature='DISTANCE_TO_EDGE').outputs[0]
    net=n.math('SUBTRACT',1,n.ramp(fv,[(.0,0),(.22,1)])); f=n.math('ADD',n.math('MULTIPLY',fa,1.6),n.math('SUBTRACT',n.math('ADD',n.math('MULTIPLY',net,.45),fn),1.25)); f=n.math('MULTIPLY',n.ramp(f,[(0,0),(.35,1)]),n.ramp(fa,[(.02,0),(.12,1)])); f=n.math('MULTIPLY',f,foam,clamp=True)
    c=n.mix(f,t,foamcol); h=n.math('ADD',n.noise(pos,.5,6,.6,.4),n.math('MULTIPLY',f,.3))
    b=n('ShaderNodeBsdfPrincipled',{'Base Color':c,'Roughness':n.math('ADD',n.math('MULTIPLY',f,.5),rough),'IOR':1.33,'Specular IOR Level':.5,'Normal':n('ShaderNodeBump',{'Height':h,'Distance':.5,'Strength':.35}).outputs[0]}); n.link(b.outputs[0],out.inputs[0]); return m
def sea(mat,center=(0,0),near=500,res=900,far=9000,waves=((38,1.1,.3),(23,.7,1.2),(13,.38,-.5),(7,.17,.8),(4,.08,2.1)),fn=None,foamfn=None,seed=1,calm=None):
    """Malla densa cerca y rala lejos. fn(x,z)->altura extra; foamfn(x,z,h)->espuma. Ejes Roblox."""
    t=np.linspace(-1,1,res); k=np.sign(t)*(np.abs(t)*near*.55+np.abs(t)**6*(far-near*.55))
    X,Z=np.meshgrid(center[0]+k,center[1]+k,indexing='ij'); H=np.zeros_like(X); DX=np.zeros_like(X); DZ=np.zeros_like(X); rng=np.random.RandomState(seed)
    R=np.sqrt((X-center[0])**2+(Z-center[1])**2); att=np.exp(-(R/(near*2.2))**2)
    for L,Am,an in waves:
        for j in range(3):
            a=an+rng.uniform(-.55,.55); l=L*rng.uniform(.8,1.25); q=2*np.pi/l; ph=q*(X*np.cos(a)+Z*np.sin(a))+rng.uniform(0,6.28); am=Am*rng.uniform(.4,.8)
            fade=att if l<60 else 1; H+=am*np.sin(ph)*fade; DX+=.8*am*np.cos(a)*np.cos(ph)*fade; DZ+=.8*am*np.sin(a)*np.cos(ph)*fade
    if calm is not None: k2=calm(X,Z); H*=k2; DX*=k2; DZ*=k2
    crest=np.clip((H-np.percentile(H[R<near],90))/max(1e-6,H.max()-np.percentile(H[R<near],90)),0,1)*att
    foam=crest*.75
    if fn is not None: H=H+fn(X,Z)
    if foamfn is not None: foam=np.maximum(foam,foamfn(X,Z,H))
    V=np.stack([X+DX,-(Z+DZ),H],-1).reshape(-1,3); i=np.arange(res*res).reshape(res,res)
    F=np.stack([i[:-1,:-1],i[:-1,1:],i[1:,1:],i[1:,:-1]],-1).reshape(-1,4)
    me=bpy.data.meshes.new('mar'); me.vertices.add(len(V)); me.vertices.foreach_set('co',V.astype(np.float32).ravel()); me.loops.add(F.size); me.loops.foreach_set('vertex_index',F.astype(np.int32).ravel()); me.polygons.add(len(F)); me.polygons.foreach_set('loop_start',np.arange(0,F.size,4,dtype=np.int32)); me.update(calc_edges=True)
    n0=me.polygons[0].normal.z
    if n0<0: me.flip_normals()
    a=me.attributes.new('foam','FLOAT','POINT'); a.data.foreach_set('value',np.clip(foam,0,1).astype(np.float32).ravel()); me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); me.materials.append(mat)
    o=bpy.data.objects.new('mar',me); bpy.context.scene.collection.objects.link(o); return o
def instances(name,pts,sizes,mat,shape='cube',rots=None,rng=None):
    """Muchas gotas o chispas, en una sola malla."""
    bm=bmesh.new()
    if shape=='cube': bmesh.ops.create_cube(bm,size=1); bmesh.ops.bevel(bm,geom=bm.edges[:],offset=.14,segments=2,affect='EDGES',profile=.5)
    else: bmesh.ops.create_icosphere(bm,subdivisions=2,radius=.5)
    bv=np.array([v.co[:] for v in bm.verts]); bm.verts.index_update(); bf=[[v.index for v in f.verts] for f in bm.faces]; bm.free(); rng=rng or np.random.RandomState(3); V=[];F=[]
    for i,(p,s) in enumerate(zip(pts,sizes)):
        q=Euler(rng.uniform(0,6.28,3)).to_matrix(); s=np.array(s if hasattr(s,'__len__') else (s,)*3); w=(bv*s)@np.array(q).T+np.array(P(*p)); o=i*len(bv); V.append(w); F+= [[k+o for k in f] for f in bf]
    me=bpy.data.meshes.new(name); me.from_pydata(np.concatenate(V).tolist(),[],F); me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); me.materials.append(mat); me.set_sharp_from_angle(angle=.7); o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o); return o
def simple(name,color,rough=.3,emis=None,strength=0,alpha=1,sss=0,trans=0):
    m=bpy.data.materials.new(name); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=tuple(color)+(1,); b.inputs['Roughness'].default_value=rough; b.inputs['Alpha'].default_value=alpha; b.inputs['Subsurface Weight'].default_value=sss; b.inputs['Transmission Weight'].default_value=trans; b.inputs['IOR'].default_value=1.33
    if emis: b.inputs['Emission Color'].default_value=tuple(emis)+(1,); b.inputs['Emission Strength'].default_value=strength
    return m
TCOL={'Sand':'C8B07A','Grass':'4F9440','LeafyGrass':'3F8A3C','Ground':'74604E','Rock':'80828A','Slate':'787A84','Basalt':'484450','Sandstone':'967C64','Limestone':'A8A08E','Mud':'2A6A70','Air':'2A6A70'}
def terrain(j,shift=(0,0,0),crop=None,colors={},detail=2,rock=1.2):
    """El terreno de la isla, con su altura y sus materiales. shift en ejes Roblox."""
    H=np.array(j['H'],float)/10; M=np.array(j['M']); n=j['n']; xs=j['x0']+np.arange(n)*4.0; zs=j['z0']+np.arange(n)*4.0
    if crop: a=(xs>crop[0])&(xs<crop[1]); b=(zs>crop[2])&(zs<crop[3]); H=H[a][:,b]; M=M[a][:,b]; xs=xs[a]; zs=zs[b]
    C=dict(TCOL); C.update(colors); pal=np.array([srgb(C[m]) for m in j['mats']]); col=pal[M]; hard=np.array([m in('Rock','Basalt','Slate','Sandstone','Limestone') for m in j['mats']])[M].astype(float)
    def up(a):
        r=np.repeat(np.repeat(a,2,0),2,1)[:-1,:-1].astype(float); r[1::2]=(r[:-1:2]+r[2::2])/2; r[:,1::2]=(r[:,:-1:2]+r[:,2::2])/2; return r
    for _ in range(detail):
        H=up(H); hard=up(hard); col=np.stack([up(col[...,k]) for k in range(3)],-1); xs=np.linspace(xs[0],xs[-1],H.shape[0]); zs=np.linspace(zs[0],zs[-1],H.shape[1])
    X,Z=np.meshgrid(xs,zs,indexing='ij'); gx,gz=np.gradient(H,xs,zs); slope=np.sqrt(gx**2+gz**2)
    V=np.zeros((X.size,3)); xr,zr,hr,hd,sl=X.ravel(),Z.ravel(),H.ravel(),hard.ravel(),slope.ravel()
    for i in range(X.size):
        if hd[i]>.2 and sl[i]>.35:
            p=Vector((xr[i]*.09,hr[i]*.13,zr[i]*.09)); d=noise.cell_vector(p*1.4)*.5+noise.noise_vector(p*2.4)*.7; k=rock*hd[i]*min(sl[i],1.5)*1.6; V[i]=(xr[i]+d.x*k,hr[i]+d.y*k*.7,zr[i]+d.z*k)
        else: V[i]=(xr[i],hr[i],zr[i])
    V+=np.array(shift); W=np.stack([V[:,0],-V[:,2],V[:,1]],-1); a,b=H.shape; i=np.arange(a*b).reshape(a,b); F=np.stack([i[:-1,:-1],i[:-1,1:],i[1:,1:],i[1:,:-1]],-1).reshape(-1,4)
    me=bpy.data.meshes.new('terreno'); me.from_pydata(W.tolist(),[],F.tolist()); 
    if me.polygons[0].normal.z<0: me.flip_normals()
    at=me.attributes.new('Col','FLOAT_COLOR','POINT'); at.data.foreach_set('color',np.concatenate([col.reshape(-1,3),np.ones((a*b,1))],1).astype(np.float32).ravel())
    at=me.attributes.new('hard','FLOAT','POINT'); at.data.foreach_set('value',hd.astype(np.float32))
    me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); me.set_sharp_from_angle(angle=.55)
    m=bpy.data.materials.new('terreno'); m.use_nodes=True; nt=m.node_tree; nt.nodes.clear(); q=N(nt); out=q('ShaderNodeOutputMaterial'); c=q('ShaderNodeAttribute',attribute_name='Col').outputs[0]; pos=q('ShaderNodeNewGeometry').outputs[0]
    hh=q('ShaderNodeAttribute',attribute_name='hard').outputs[2]
    n1=q.noise(pos,.35,8,.65,.3); n2=q.noise(pos,2.2,6,.7,.2); h=q.math('ADD',n1,q.math('MULTIPLY',n2,.6)); c=q.mix(1,c,q.ramp(h,[(.45,.55),(.8,1.05),(1.15,1.5)]),'MULTIPLY')
    b=q('ShaderNodeBsdfPrincipled',{'Base Color':c,'Roughness':.85,'Specular IOR Level':.25,'Normal':q('ShaderNodeBump',{'Height':h,'Distance':.7,'Strength':.7}).outputs[0]}); q.link(b.outputs[0],out.inputs[0]); me.materials.append(m)
    o=bpy.data.objects.new('terreno',me); bpy.context.scene.collection.objects.link(o); return o
def haze(density,color,box=6000,height=400,aniso=.3,center=(0,0,0)):
    m=bpy.data.materials.new('bruma'); m.use_nodes=True; nt=m.node_tree; nt.nodes.clear(); n=N(nt); o=n('ShaderNodeOutputMaterial'); v=n('ShaderNodeVolumePrincipled',{'Color':tuple(color)+(1,),'Density':density,'Anisotropy':aniso}); n.link(v.outputs[0],o.inputs[1])
    bpy.ops.mesh.primitive_cube_add(size=1,location=P(center[0],height/2-1+center[1],center[2])); q=bpy.context.object; q.scale=(box,box,height); q.data.materials.append(m); return q
# ---------- render y acabado
def render(name,w=1920,h=1080,spp=64,passes=True):
    sc=bpy.context.scene; sc.render.resolution_x=w; sc.render.resolution_y=h; sc.render.resolution_percentage=100; sc.cycles.samples=spp; sc.cycles.use_adaptive_sampling=True; sc.cycles.adaptive_threshold=.03
    sc.cycles.use_denoising=True; sc.cycles.denoiser='OPENIMAGEDENOISE'
    try: sc.cycles.denoising_use_gpu=True
    except Exception: pass
    sc.cycles.max_bounces=8; sc.cycles.transparent_max_bounces=24; sc.cycles.volume_bounces=0; sc.cycles.sample_clamp_indirect=8; sc.cycles.caustics_reflective=False; sc.cycles.caustics_refractive=False
    sc.view_layers[0].use_pass_z=True; sc.view_settings.view_transform='Raw' if 'Raw' in [i.identifier for i in sc.view_settings.bl_rna.properties['view_transform'].enum_items] else 'Standard'
    im=sc.render.image_settings
    try: im.media_type='MULTI_LAYER_IMAGE'
    except Exception: pass
    im.file_format='OPEN_EXR_MULTILAYER'; im.color_depth='16'; im.exr_codec='ZIP'
    f=os.path.join(OUT,name+'.exr'); sc.render.filepath=f; import time; t=time.time(); bpy.ops.render.render(write_still=True); print('RENDER',name,w,h,spp,round(time.time()-t,1),'s',flush=True); return f

def bolt(p0,p1,color,r=.25,jag=.12,seg=14,seed=0,strength=30,branches=2):
    rng=random.Random(seed); a,b=Vector(p0),Vector(p1); L=(b-a).length; pts=[a]
    for i in range(1,seg): pts.append(a.lerp(b,i/seg)+Vector([rng.uniform(-1,1)*L*jag*.5 for _ in range(3)]))
    pts.append(b); m=simple('rayo',(0,0,0),1,color,strength)
    def tube(ps,r):
        c=bpy.data.curves.new('rayo','CURVE'); c.dimensions='3D'; c.bevel_depth=r; c.bevel_resolution=2; sp=c.splines.new('POLY'); sp.points.add(len(ps)-1)
        for i,p in enumerate(ps): sp.points[i].co=tuple(P(*p))+(1,); sp.points[i].radius=1-.55*i/len(ps)
        c.materials.append(m); o=bpy.data.objects.new('rayo',c); bpy.context.scene.collection.objects.link(o)
    tube(pts,r)
    for k in range(branches):
        i=rng.randrange(2,seg-3); q=[pts[i]]; d=(b-a).normalized()*L*.05
        for _ in range(rng.randrange(3,6)): q.append(q[-1]+d+Vector([rng.uniform(-1,1)*L*.05 for _ in range(3)]))
        tube(q,r*.5)
def mist(center,size,density,color,scale=.05,emis=0,seed=0):
    m=bpy.data.materials.new('niebla'); m.use_nodes=True; nt=m.node_tree; nt.nodes.clear(); n=N(nt); o=n('ShaderNodeOutputMaterial'); g=n('ShaderNodeTexCoord').outputs[3]; p=n('ShaderNodeNewGeometry').outputs[0]
    L=n('ShaderNodeVectorMath',{0:g},operation='LENGTH').outputs[1]; fall=n.ramp(L,[(.15,1),(.98,0)],'EASE'); q=n.noise(n('ShaderNodeVectorMath',{0:p,1:(seed*13.1,seed*7.7,0)},operation='ADD').outputs[0],scale,5,.6,.5); d=n.math('MULTIPLY',n.math('MULTIPLY',fall,n.ramp(q,[(.42,0),(.68,1)])),density)
    v=n('ShaderNodeVolumePrincipled',{'Color':tuple(color)+(1,),'Density':d,'Anisotropy':.35,'Emission Strength':emis,'Emission Color':tuple(color)+(1,)}); n.link(v.outputs[0],o.inputs[1])
    bpy.ops.mesh.primitive_uv_sphere_add(radius=1,location=P(*center)); b=bpy.context.object; b.scale=(size[0],size[2],size[1]); b.data.materials.append(m); return b
def splash(center,radius,count,height,mats,seed=1,size=(.3,1.6),lean=(0,0),inner=.6,shape='cube',power=2):
    """Corona de agua: gotas que suben desde un anillo."""
    rng=np.random.RandomState(seed); pts=[];sz=[]
    for i in range(count):
        a=rng.uniform(0,6.283); clump=.55+.45*math.sin(a*5+seed)*math.sin(a*3+seed*2); h=height*(rng.uniform(0,1)**power)*(.45+.55*clump); r=radius*(inner+(1-inner)*rng.uniform(0,1))+h*.28*rng.uniform(.4,1.3)
        pts.append((center[0]+math.cos(a)*r+lean[0]*h,center[1]+h,center[2]+math.sin(a)*r+lean[1]*h)); sz.append((size[0]+(size[1]-size[0])*rng.uniform(0,1)**2.5)*(1.25-.75*h/height))
    k=len(mats); 
    for j in range(k): instances('gotas',pts[j::k],sz[j::k],mats[j],shape,rng=np.random.RandomState(seed+j))
def rain(cam,to,count,seed,color=(.6,.75,.9),depth=(8,70),slant=(.18,0),width=.018,length=2.2,alpha=.35,strength=.5):
    rng=np.random.RandomState(seed); f=(Vector(to)-Vector(cam)).normalized(); r=f.cross(Vector((0,1,0))).normalized(); u=r.cross(f); V=[];F=[]
    for i in range(count):
        d=rng.uniform(0,1)**.6*(depth[1]-depth[0])+depth[0]; p=Vector(cam)+f*d+r*rng.uniform(-.85,.85)*d+u*rng.uniform(-.5,.5)*d; w=width*(d/14)**.6; L=length*rng.uniform(.6,1.4)*(d/18)**.5; dn=Vector((slant[0],-1,slant[1])).normalized()*L; a=r*w; k=len(V); V+=[P(*(p-a)),P(*(p+a)),P(*(p+a*.3+dn)),P(*(p-a*.3+dn))]; F.append((k,k+1,k+2,k+3))
    me=bpy.data.meshes.new('lluvia'); me.from_pydata([tuple(v) for v in V],[],F); m=simple('lluvia',(0,0,0),1,color,strength,alpha); me.materials.append(m); o=bpy.data.objects.new('lluvia',me); bpy.context.scene.collection.objects.link(o); o.visible_shadow=False; o.visible_diffuse=False; o.visible_glossy=False; return o
def boat(B,M=Matrix(),plank=False,skip=None):
    j=load('barco'); bi=cf(j['boat']).inverted(); parts(B,j['parts'],M@bi,skip=lambda p:(p[1]=='Pasarela' and not plank) or p[2]=='Puas' or (skip and skip(p)))
def args():
    a=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []; return a[0] if a else 'low'
def go(name,**kw):
    q=args(); w,h,s=dict(low=(800,450,16),mid=(1280,720,40),high=(1920,1080,220),ultra=(2560,1440,200))[q]; n=name if q!='low' else name+'_b'; render(n,w,h,s); return n
def move(obs,M):
    for o in obs: o.matrix_world=C4@M@C4i
FIRE={'c44e16':((1,.17,.006),'Neon'),'de7828':((1.3,.66,.05),'Neon'),'ce4e0a':((1.1,.36,.02),'Neon'),'b02e04':((1,.18,.008),'Neon'),'bc4a1a':((1,.24,.012),'Neon')}
def fire(q): return FIRE.get(q[4].lower()) if q[3]=='Neon' else None
def flames(M,z0,z1,n,size,seed=1,up=(0,1,0),half=.6):
    """Llamas a bloques a lo largo de una hoja (el eje -Z de M)."""
    rng=np.random.RandomState(seed)
    for k,(col,st,fr) in enumerate((((1,.62,.06),1.5,.35),((1,.27,.008),1.15,.75),((.85,.08,.003),1.0,1.0))):
        pts=[];sz=[]
        for i in range(n):
            t=rng.uniform(0,1); h=rng.uniform(0,1)**1.5*fr; p=M@Vector((rng.normal(0,.12)*size,rng.uniform(-half,half),z0+(z1-z0)*t)); p=p+Vector(up)*h*size*3.2+Vector((rng.normal(0,.35)*h*size,0,rng.normal(0,.35)*h*size)); pts.append(tuple(p)); s=size*(.42*(1-h/fr*.8)+.05)*rng.uniform(.5,1.2); sz.append((s,s*1.3,s))
        instances('llama',pts,sz,simple('llama%d'%k,(0,0,0),1,col,st),rng=np.random.RandomState(seed+k))

def screen(p):
    from bpy_extras.object_utils import world_to_camera_view as w; bpy.context.view_layer.update(); v=w(bpy.context.scene,bpy.context.scene.camera,P(*p)); return v.x,1-v.y,v.z
def aim(fn,targets,lo,hi,n=5000,seed=1,reg=.004,mid=None):
    """Busca los ángulos que llevan fn(x)->[puntos] a esos sitios de la pantalla."""
    cam=bpy.context.scene.camera; bpy.context.view_layer.update(); V=cam.matrix_world.inverted(); f=cam.data.lens/18.0; lo,hi=np.array(lo,float),np.array(hi,float); rng=np.random.RandomState(seed); best=None
    def cost(x):
        e=0
        for p,t in zip(fn(x),targets):
            q=V@P(*p); u=.5+.5*f*q.x/-q.z; v=.5-.5*f*q.y/-q.z*16/9; e+=(u-t[0])**2+((v-t[1])*.6)**2
        return e+reg*float((((x-(mid if mid is not None else (lo+hi)/2))/(hi-lo))**2).sum())
    for i in range(n):
        x=lo+(hi-lo)*rng.uniform(0,1,len(lo)) if i<n*.5 else np.clip(best[1]+rng.normal(0,.12*(1-i/n)+.01,len(lo))*(hi-lo),lo,hi); c=cost(x)
        if best is None or c<best[0]: best=(c,x)
    print('RENDER aim',round(best[0],5),[round(float(v),2) for v in best[1]],flush=True); return [float(v) for v in best[1]]
