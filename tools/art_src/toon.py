"""Tiny modelling language for toon props. Units: 1.0 = 100 px at home scale.
Each primitive: (kind, colour, pos, size, rot, extra). Rendered as colour index / shade / depth like the cats."""
import bpy,math,os,sys,numpy as np,json
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','tools'))
import palette as P
def _m(v,f):return np.array(v,float),f
def box(b=0):
    if b<=0:
        v=[(x,y,z) for x in(-.5,.5) for y in(-.5,.5) for z in(-.5,.5)];return _m(v,[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)])
    v,f=ball(24,16);s=np.sign(v);p=.28;return s*np.abs(v)**p*.5/ (np.abs(v)**p).max(),f
def ball(nu=24,nv=16):
    v=[(math.sin(math.pi*i/nv)*math.cos(2*math.pi*j/nu),math.sin(math.pi*i/nv)*math.sin(2*math.pi*j/nu),math.cos(math.pi*i/nv)) for i in range(nv+1) for j in range(nu)]
    return _m(v,[(i*nu+j,(i+1)*nu+j,(i+1)*nu+(j+1)%nu,i*nu+(j+1)%nu) for i in range(nv) for j in range(nu)])
def lathe(prof,k=28):
    v=[(r*math.cos(2*math.pi*j/k),r*math.sin(2*math.pi*j/k),z) for r,z in prof for j in range(k)];n=len(prof)
    f=[(i*k+j,i*k+(j+1)%k,(i+1)*k+(j+1)%k,(i+1)*k+j) for i in range(n-1) for j in range(k)]
    f+=[tuple(range(k-1,-1,-1)),tuple((n-1)*k+j for j in range(k))];return _m(v,f)
def torus(r2,k=28,m=12):
    v=[((1+r2*math.cos(2*math.pi*b/m))*math.cos(2*math.pi*a/k),(1+r2*math.cos(2*math.pi*b/m))*math.sin(2*math.pi*a/k),r2*math.sin(2*math.pi*b/m)) for a in range(k) for b in range(m)]
    return _m(v,[(a*m+b,((a+1)%k)*m+b,((a+1)%k)*m+(b+1)%m,a*m+(b+1)%m) for a in range(k) for b in range(m)])
def poly(pts,d):   # flat shape in xz, thickness d in y
    n=len(pts);v=[(x,-d/2,z) for x,z in pts]+[(x,d/2,z) for x,z in pts]
    return _m(v,[tuple(range(n)),tuple(range(2*n-1,n-1,-1))]+[(i,i+n,(i+1)%n+n,(i+1)%n) for i in range(n)])
def tubep(pts,r,k=10):
    from catrig import spline,tube
    C=spline([np.array(p,float) for p in pts],max(8,len(pts)*5));R=np.linspace(r[0],r[1],len(C)) if hasattr(r,'__len__') else np.full(len(C),r)
    v,f,_=tube(C,R,k,up=(.1,.3,.9));return v,f
class T:
    """prop builder: every method takes colour, position, size, rotation(deg xyz)"""
    def __init__(s):s.v=[];s.f=[];s.c=[];s.sm=[];s.n=0
    def add(s,vf,c,p=(0,0,0),sz=(1,1,1),r=(0,0,0),smooth=True):
        v,f=vf;sz=(sz,)*3 if not hasattr(sz,'__len__') else sz;v=v*np.array(sz,float);a,b,g=[math.radians(q) for q in r]
        Rx=np.array([[1,0,0],[0,math.cos(a),-math.sin(a)],[0,math.sin(a),math.cos(a)]]);Ry=np.array([[math.cos(b),0,math.sin(b)],[0,1,0],[-math.sin(b),0,math.cos(b)]]);Rz=np.array([[math.cos(g),-math.sin(g),0],[math.sin(g),math.cos(g),0],[0,0,1]])
        v=v@(Rz@Ry@Rx).T+np.array(p,float);s.v.append(v);s.f+=[tuple(i+s.n for i in q) for q in f]
        i=1 if c=='out' else 254 if c=='hold' else P.IDX[c.split(':')[0]]+(int(c.split(':')[1]) if ':' in c else 0)*0
        s.c+=[i]*len(f);s.sm+=[smooth]*len(f);s.n+=len(v);return s
    def b(s,c,p,sz,r=(0,0,0)):return s.add(box(),c,p,sz,r,False)
    def rb(s,c,p,sz,r=(0,0,0)):return s.add(box(1),c,p,sz,r)
    def s(self,c,p,sz,r=(0,0,0)):return self.add(ball(),c,p,sz,r)
    def cy(s,c,p,rad,h,r=(0,0,0),top=None):
        t=rad if top is None else top;return s.add(lathe([(rad,-.5*h),(t,.5*h)]),c,p,1,r,True)
    def co(s,c,p,rad,h,r=(0,0,0)):return s.add(lathe([(rad,-.5*h),(.01,.5*h)]),c,p,1,r)
    def la(s,c,p,prof,r=(0,0,0),sz=1):return s.add(lathe(prof),c,p,sz,r)
    def to(s,c,p,rad,r2,r=(0,0,0)):return s.add(torus(r2/rad),c,p,rad,r)
    def po(s,c,p,pts,d,r=(0,0,0),sz=1):return s.add(poly(pts,d),c,p,sz,r,False)
    def tu(s,c,pts,rad):return s.add(tubep(pts,rad),c)
def star(n=5,r=1,q=.45,a0=90):return [((r if i%2==0 else r*q)*math.cos(math.radians(a0+i*180/n)),(r if i%2==0 else r*q)*math.sin(math.radians(a0+i*180/n))) for i in range(2*n)]
def heart(r=1):return [(r*.058*16*math.sin(t)**3,r*.058*(13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t))) for t in np.linspace(0,2*math.pi,25)[:-1]]
def crescent(r=1,k=.62):
    A=[(r*math.cos(t),r*math.sin(t)) for t in np.linspace(math.radians(50),math.radians(310),16)];B=[(r*.42+r*k*math.cos(t)*1.05,r*k*math.sin(t)*1.22) for t in np.linspace(math.radians(290),math.radians(70),12)];return A+B
_mat=None
def setup():
    global _mat
    bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene;sc.render.engine='BLENDER_EEVEE';sc.eevee.taa_render_samples=1;sc.render.filter_size=0;sc.render.film_transparent=True
    sc.view_settings.view_transform='Raw';sc.render.dither_intensity=0;sc.render.image_settings.file_format='PNG';sc.render.image_settings.color_mode='RGBA'
    cam=bpy.data.cameras.new('c');cam.type='ORTHO';co=bpy.data.objects.new('c',cam);sc.collection.objects.link(co);sc.camera=co
    m=bpy.data.materials.new('id');m.use_nodes=True;n=m.node_tree.nodes;L=m.node_tree.links;n.clear()
    def M(op,x,y):
        q=n.new('ShaderNodeMath');q.operation=op
        for i,v in enumerate((x,y)):
            if hasattr(v,'node'):L.new(v,q.inputs[i])
            else:q.inputs[i].default_value=v
        return q.outputs[0]
    at=n.new('ShaderNodeAttribute');at.attribute_name='zone';ge=n.new('ShaderNodeNewGeometry');vt=n.new('ShaderNodeVectorTransform');vt.vector_type='NORMAL';vt.convert_from='WORLD';vt.convert_to='CAMERA';L.new(ge.outputs['Normal'],vt.inputs['Vector'])
    d=n.new('ShaderNodeVectorMath');d.operation='DOT_PRODUCT';L.new(vt.outputs[0],d.inputs[0]);d.inputs[1].default_value=(-.42,.78,-.46);d=d.outputs['Value']
    sh=M('ADD',M('GREATER_THAN',d,.22),M('GREATER_THAN',d,-.30));cd=n.new('ShaderNodeCameraData');dep=M('MULTIPLY',M('SUBTRACT',cd.outputs['View Z Depth'],6.),.125)
    cb=n.new('ShaderNodeCombineColor');L.new(at.outputs['Fac'],cb.inputs[0]);L.new(M('MULTIPLY',sh,.25),cb.inputs[1]);L.new(dep,cb.inputs[2])
    e=n.new('ShaderNodeEmission');L.new(cb.outputs[0],e.inputs[0]);o=n.new('ShaderNodeOutputMaterial');L.new(e.outputs[0],o.inputs[0]);_mat=m;return sc,co
_ob=None
def render(t,path,ppu,W,H,cx=0,cz=0,el=12,yaw=0,extra=None):
    """orthographic; (cx,cz) world point at image centre"""
    global _ob
    sc=bpy.context.scene;co=sc.camera;v=np.concatenate(t.v);a=math.radians(yaw);v=v@np.array([[math.cos(a),-math.sin(a),0],[math.sin(a),math.cos(a),0],[0,0,1]]).T
    me=bpy.data.meshes.new('p');me.from_pydata(v.tolist(),[],t.f);me.materials.append(_mat);me.attributes.new('zone','FLOAT','FACE').data.foreach_set('value',np.array(t.c,'f')/255.);me.polygons.foreach_set('use_smooth',t.sm);me.update()
    if _ob:
        o=_ob.data;_ob.data=me;bpy.data.meshes.remove(o)
    else:_ob=bpy.data.objects.new('p',me);sc.collection.objects.link(_ob)
    e=math.radians(el);co.location=(cx,-10*math.cos(e),cz+10*math.sin(e));co.rotation_euler=(math.pi/2-e,0,0)
    sc.render.resolution_x=W;sc.render.resolution_y=H;co.data.ortho_scale=max(W,H)/ppu;sc.render.filepath=path;bpy.ops.render.render(write_still=True)
