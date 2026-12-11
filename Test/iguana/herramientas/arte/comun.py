"""Utilidades comunes: modelado por codigo y render con Blender (Cycles)."""
import bpy, bmesh, math, random, os, sys
from mathutils import Vector, Matrix, Euler
OUT = os.environ.get('SALIDA', '.')
RAPIDO = float(os.environ.get('CALIDAD', '1'))
V = Vector
class G: padre=None; focos=[]; emis=[]; soles=[]

def nueva():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    G.padre=None; G.focos=[]; G.emis=[]; G.soles=[]; _m.clear()
    s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.device='CPU'
    s.cycles.use_denoising=True; s.cycles.max_bounces=5; s.cycles.use_adaptive_sampling=True
    s.render.film_transparent=True; s.render.image_settings.file_format='PNG'
    s.render.image_settings.color_mode='RGBA'; s.render.use_persistent_data=True
    s.view_settings.view_transform='AgX'; s.view_settings.look='AgX - Punchy'
    w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True
def mundo(col,f):
    b=bpy.context.scene.world.node_tree.nodes['Background']
    b.inputs[0].default_value=(*col,1); b.inputs[1].default_value=f
_m={}
def mat(n,col=(.8,.8,.8),rough=.65,metal=0,emit=0,var=.0,scale=3,bump=0,bscale=20,estira=(1,1,1),sss=0,voronoi=False):
    if n in _m: return _m[n]
    m=bpy.data.materials.new(n); m.use_nodes=True; t=m.node_tree; N=t.nodes; L=t.links
    p=N['Principled BSDF']; I=p.inputs
    I['Base Color'].default_value=(*col,1); I['Roughness'].default_value=rough; I['Metallic'].default_value=metal
    if sss: I['Subsurface Weight'].default_value=sss; I['Subsurface Radius'].default_value=(.1,.04,.02)
    if emit:
        I['Emission Color'].default_value=(*col,1); I['Emission Strength'].default_value=emit; G.emis.append((I['Emission Strength'],emit))
    if var or bump:
        tc=N.new('ShaderNodeTexCoord'); mp=N.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=estira
        L.new(tc.outputs['Object'],mp.inputs[0])
    if var:
        no=N.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=scale; no.inputs['Detail'].default_value=8
        no.inputs['Roughness'].default_value=.65
        L.new(mp.outputs[0],no.inputs['Vector']); r=N.new('ShaderNodeValToRGB')
        r.color_ramp.elements[0].position=.33; r.color_ramp.elements[1].position=.68
        r.color_ramp.elements[0].color=(*[c*(1-var*1.6) for c in col],1); r.color_ramp.elements[1].color=(*[min(1,c*(1+var*.5)) for c in col],1)
        L.new(no.outputs[0],r.inputs[0]); L.new(r.outputs[0],I['Base Color'])
    if bump:
        if voronoi: bt=N.new('ShaderNodeTexVoronoi')
        else: bt=N.new('ShaderNodeTexNoise')
        bt.inputs['Scale'].default_value=bscale; L.new(tc.outputs['Object'],bt.inputs['Vector'])
        bu=N.new('ShaderNodeBump'); bu.inputs['Strength'].default_value=bump; bu.inputs['Distance'].default_value=.04
        bu.invert=voronoi
        L.new(bt.outputs[0],bu.inputs['Height']); L.new(bu.outputs[0],I['Normal'])
    _m[n]=m; return m
def vidrio(n,col,emit):
    """Ventana: se enciende solo cuando vuelve la luz."""
    if n in _m: return _m[n]
    m=mat(n,col,.15,0,emit); m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.03,.045,.08,1); return m

def obj(me,m,smooth=False):
    o=bpy.data.objects.new('o',me); bpy.context.scene.collection.objects.link(o)
    if m: me.materials.append(m)
    if smooth:
        for p in me.polygons: p.use_smooth=True
    if G.padre: o.parent=G.padre
    return o
def malla(v,f,m,smooth=False):
    me=bpy.data.meshes.new('m'); me.from_pydata([tuple(x) for x in v],[],f); me.update(); return obj(me,m,smooth)
def _bm(fn,m,smooth=False):
    b=bmesh.new(); fn(b); me=bpy.data.meshes.new('m'); b.to_mesh(me); b.free(); return obj(me,m,smooth)
def grupo(x=0,y=0,z=0,giro=0,esc=1):
    e=bpy.data.objects.new('g',None); bpy.context.scene.collection.objects.link(e)
    e.location=(x,y,z); e.rotation_euler=(0,0,math.radians(giro)); e.scale=(esc,)*3; G.padre=e; return e
def caja(x0,x1,y0,y1,z0,z1,m,bisel=0):
    v=[(x,y,z) for z in(z0,z1) for y in(y0,y1) for x in(x0,x1)]
    o=malla(v,[(0,2,3,1),(4,5,7,6),(0,1,5,4),(2,6,7,3),(0,4,6,2),(1,3,7,5)],m)
    if bisel:
        k=o.modifiers.new('b','BEVEL'); k.width=bisel; k.segments=2
    return o
def elip(c,r,m,rot=(0,0,0)):
    if not hasattr(r,'__len__'): r=(r,r,r)
    M=Matrix.LocRotScale(V(c),Euler(rot),V(r))
    return _bm(lambda b:bmesh.ops.create_uvsphere(b,u_segments=28,v_segments=18,radius=1,matrix=M),m,True)
def _tubo(b,a,c,ra,rc,n=18):
    a,c=V(a),V(c); d=c-a; M=Matrix.Translation((a+c)/2)@d.to_track_quat('Z','Y').to_matrix().to_4x4()
    bmesh.ops.create_cone(b,cap_ends=True,segments=n,radius1=ra,radius2=rc,depth=d.length,matrix=M)
def tubo(a,c,ra,rc,m,n=18,smooth=True):
    o=_bm(lambda b:_tubo(b,a,c,ra,rc,n),m,smooth)
    if smooth:
        k=o.modifiers.new('e','EDGE_SPLIT'); k.split_angle=.8
    return o
def capsula(a,c,ra,rc,m):
    def f(b):
        _tubo(b,a,c,ra,rc)
        for p,r in((a,ra),(c,rc)): bmesh.ops.create_uvsphere(b,u_segments=18,v_segments=12,radius=r,matrix=Matrix.Translation(V(p)))
    return _bm(f,m,True)
def torno(x,y,perfil,m,n=24,smooth=True):
    v=[];f=[]
    for r,z in perfil:
        for i in range(n):
            a=2*math.pi*(i+.5)/n; v.append((x+r*math.cos(a),y+r*math.sin(a),z))
    for j in range(len(perfil)-1):
        for i in range(n):
            k=(i+1)%n; f.append((j*n+i,j*n+k,(j+1)*n+k,(j+1)*n+i))
    f.append(tuple(range((len(perfil)-1)*n,len(perfil)*n)))
    o=malla(v,f,m,smooth)
    if smooth: k=o.modifiers.new('e','EDGE_SPLIT'); k.split_angle=.7
    return o
def panel(poly,lado,o,d,m):
    x,y,z=o
    def P(u,w,e):
        return {'S':(x+u,y-e,z+w),'E':(x+e,y+u,z+w),'W':(x-e,y-u,z+w)}[lado]
    n=len(poly); v=[P(u,w,d) for u,w in poly]+[P(u,w,0) for u,w in poly]
    return malla(v,[tuple(range(n))]+[(i,i+n,(i+1)%n+n,(i+1)%n) for i in range(n)],m)
def arco(w,h,n=14):
    r=w/2; return [(-r,0),(r,0)]+[(r*math.cos(math.pi*i/n),h-r+r*math.sin(math.pi*i/n)) for i in range(n+1)]
def rect(w,h): return [(-w/2,0),(w/2,0),(w/2,h),(-w/2,h)]
def ventana(lado,o,w,h,vid,marco,ar=True,b=.06):
    f=arco if ar else rect
    panel(f(w+2*b,h+b),lado,(o[0],o[1],o[2]-b/2),.04,marco)
    panel(f(w,h),lado,o,.046,vid)
    panel(rect(.025,h),lado,o,.06,marco); panel(rect(w,.025),lado,(o[0],o[1],o[2]+h*.5),.06,marco)
    panel(rect(w+.2,.05),lado,(o[0],o[1],o[2]-.06),.09,marco)
def prisma(x0,x1,y0,y1,z0,z1,m,eje='y'):
    """Techo a dos aguas con cumbrera a lo largo de eje."""
    if eje=='y':
        c=(x0+x1)/2; v=[(x0,y0,z0),(x1,y0,z0),(c,y0,z1),(x0,y1,z0),(x1,y1,z0),(c,y1,z1)]
        return malla(v,[(0,1,2),(3,5,4),(0,2,5,3),(1,4,5,2),(0,3,4,1)],m)
    c=(y0+y1)/2; v=[(x0,y0,z0),(x0,y1,z0),(x0,c,z1),(x1,y0,z0),(x1,y1,z0),(x1,c,z1)]
    return malla(v,[(0,2,1),(3,4,5),(0,3,5,2),(1,2,5,4),(0,1,4,3)],m)
def texto(t,x,y,z,tam,m,giro=0,fuente='C:/Windows/Fonts/impact.ttf'):
    c=bpy.data.curves.new('t','FONT'); c.body=t; c.size=tam; c.align_x='CENTER'; c.align_y='CENTER'; c.extrude=.015
    c.font=bpy.data.fonts.load(fuente,check_existing=True); c.materials.append(m)
    o=bpy.data.objects.new('t',c); bpy.context.scene.collection.objects.link(o)
    o.location=(x,y,z); o.rotation_euler=(math.pi/2,0,math.radians(giro)); o.parent=G.padre; return o
def foco(p,col,e,r=.2):
    l=bpy.data.lights.new('f','POINT'); l.color=col; l.energy=e; l.shadow_soft_size=r
    o=bpy.data.objects.new('f',l); bpy.context.scene.collection.objects.link(o); o.location=p
    if G.padre:o.parent=G.padre
    G.focos.append((l,e)); return o
def sol(rot,col,e,ang=.1):
    l=bpy.data.lights.new('s','SUN'); l.color=col; l.energy=e; l.angle=ang
    o=bpy.data.objects.new('s',l); bpy.context.scene.collection.objects.link(o); o.rotation_euler=[math.radians(a) for a in rot]; return l
def luz(on):
    for l,e in G.focos: l.energy=e if on else 0
    for s,e in G.emis: s.default_value=e if on else 0
def camara(x0,x1,z0,z1,ppu=150,tilt=5):
    s=bpy.context.scene; c=bpy.data.cameras.new('c'); c.type='ORTHO'; w,h=x1-x0,z1-z0; c.ortho_scale=max(w,h); c.clip_end=300
    o=bpy.data.objects.new('c',c); s.collection.objects.link(o); s.camera=o; t=math.radians(tilt)
    o.location=((x0+x1)/2,-60*math.cos(t),(z0+z1)/2+60*math.sin(t)); o.rotation_euler=(math.pi/2-t,0,0)
    s.render.resolution_x=round(w*ppu*min(1,RAPIDO)); s.render.resolution_y=round(h*ppu*min(1,RAPIDO))
def render(n,muestras=48):
    s=bpy.context.scene; s.cycles.samples=max(8,int(muestras*RAPIDO)); s.render.filepath=os.path.join(OUT,n+'.png')
    bpy.ops.render.render(write_still=True); print('LISTO',n,flush=True)
def noche_y_dia(n,muestras=48):
    """Dos versiones identicas: apagon (luna) y con la luz de vuelta."""
    luna=sol((48,0,-38),(.62,.74,1),1.5); tib=sol((50,0,35),(1,.74,.45),.0)
    mundo((.22,.30,.62),.42); luz(False); render(n+'_o',muestras)
    tib.energy=1.5; luna.energy=1.3; mundo((.42,.40,.62),.55); luz(True); render(n+'_l',muestras)
def elegidos():
    a=sys.argv; return a[a.index('--')+1:] if '--' in a else []
