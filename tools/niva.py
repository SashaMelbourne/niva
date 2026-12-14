"""Build the three-door 4x4 and one wheel in Blender. Dimensions in metres.
Blender +Y is the nose, Z is height from road. glTF exports the nose along -Z."""
import bpy, bmesh, math, random
from mathutils import Vector
from math import sin, cos, pi
from pathlib import Path
random.seed(27)
root=Path(__file__).resolve().parents[1]/"assets/models"
bpy.ops.wm.read_factory_settings(use_empty=True)
def material(name,color,rough=.52,metal=.1,lit=0.0):
    m=bpy.data.materials.new(name)
    if bpy.app.version < (5,0,0): m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF')
    rgba=[(x/255)**2.2 for x in bytes.fromhex(color)]+[1]
    p.inputs['Base Color'].default_value=rgba
    p.inputs['Roughness'].default_value=rough
    p.inputs['Metallic'].default_value=metal
    if lit:
        p.inputs['Emission Color'].default_value=rgba
        p.inputs['Emission Strength'].default_value=lit
    return m
green=material("Эмаль","e0d6b9",.39,.36)
faded=material("Крыша","e3dabf",.46,.34)
glass=material("Стекло","2c3b42",.19,.47)
seal=material("Уплотнитель","151819",.73,.02)
tread=material("Резина","282724",.87,.0)
silver=material("Алюминий","a9a99f",.23,.79)
metal=material("Сталь","61615c",.55,.65)
red=material("Стоп","b52211",.27,.1,.33)
orange=material("Указатель","f18727",.34,.08,.2)
lamp=material("Фара","ffeaba",.26,.15,1.3)
plate=material("Номер","dddcd2",.7,.1)
rust=material("Ржавчина","66442e",.82)
dust=material("Грязь","66533b",.95,0)
part=None
def finish(obj,mat,bevel=0):
    if part:obj['moving']=part
    obj.data.materials.append(mat)
    if bevel:
        b=obj.modifiers.new("Кромка",'BEVEL')
        b.width=bevel
        b.segments=4 if bevel>=.009 else 2
        b.harden_normals=True
        obj.modifiers.new("Нормали",'WEIGHTED_NORMAL')
    return obj
def poly(vertices,faces,mat,b=0):
    me=bpy.data.meshes.new(mat.name)
    me.from_pydata(vertices,[],faces)
    me.update()
    o=bpy.data.objects.new(mat.name, me)
    bpy.context.collection.objects.link(o)
    return finish(o,mat,b)
def box(p,d,mat,b=0,rot=(0,0,0)):
    x,y,z=[s*.5 for s in d]
    v=[(a*x,c*y,e*z) for e in (-1,1) for c in (-1,1) for a in (-1,1)]
    o=poly(v,[(0,2,3,1),(4,5,7,6),(0,1,5,4),(1,3,7,5),(3,2,6,7),(2,0,4,6)],mat,b)
    # The grille, bumpers and registration plate must bend together under
    # a local impact. Give long rails a transverse section every 3.5 cm.
    if abs(p[1]) > 1.5 and d[0] > .2:
        mesh=bmesh.new()
        mesh.from_mesh(o.data)
        rails=[e for e in mesh.edges if abs(e.verts[0].co.x-e.verts[1].co.x)>.1]
        bmesh.ops.subdivide_edges(mesh,edges=rails,cuts=int(d[0]/.035),use_grid_fill=True)
        mesh.to_mesh(o.data)
        mesh.free()
        o.data.update()
    o.location=p
    o.rotation_euler=rot
    return o
def rod(a,b,r,mat,n=12,bevel=0):
    v=Vector(b)-Vector(a)
    vs=[(r*cos(t*2*pi/n),r*sin(t*2*pi/n),z) for z in (-v.length/2,v.length/2) for t in range(n)]
    faces=[tuple(reversed(range(n))),tuple(range(n,2*n))]
    faces.extend((i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n))
    o=poly(vs,faces,mat,bevel)
    o.location=(Vector(a)+Vector(b))*.5
    o.rotation_euler=v.to_track_quat('Z','Y').to_euler()
    return o
def save(name,group=None):
    for obj in bpy.context.scene.objects:obj.select_set(obj.get('moving')==group)
    bpy.context.view_layer.objects.active=bpy.context.selected_objects[0]
    bpy.ops.object.convert(target='MESH')
    bpy.ops.object.join()
    bpy.ops.object.transform_apply(location=True, rotation=True,scale=True)
    obj=bpy.context.active_object
    obj.name=name
    bpy.ops.export_scene.gltf(filepath=str(root/(name+".glb")),export_format='GLB',use_selection=True,export_yup=True,export_cameras=False,export_lights=False)
    bpy.ops.object.delete()
# Crown and edge radii of the stampings are actual surfaces so highlights
# follow the panel curvature, even with a long orthographic lens.
def sat(t):
    return min(1.,max(0.,t))
def ease(t):
    t=sat(t)
    return t*t*(3.-2.*t)
def falloff(x,w):
    return math.exp(-(x/w)**2)
def skin(rows,mat,flip=False):
    n=len(rows[0])
    faces=[]
    for j in range(len(rows)-1):
        for i in range(n-1):
            a=j*n+i
            f=(a,a+1,a+n+1,a+n)
            faces.append(f[::-1] if flip else f)
    obj=poly([p for row in rows for p in row],faces,mat)
    for face in obj.data.polygons:face.use_smooth=True
    return obj
def sweep(points,r,mat,sides=8,closed=False):
    # Parallel transport along each trim piece, no capped cylinders at bends.
    pts=[Vector(p) for p in points]
    cross=None
    rows=[]
    for i,pt in enumerate(pts):
        tangent=(pts[(i+1)%len(pts) if closed else min(i+1,len(pts)-1)]-
                 pts[i-1 if closed else max(0,i-1)]).normalized()
        if cross is None:cross=tangent.orthogonal()
        axis=tangent.cross(cross).normalized()
        cross=axis.cross(tangent).normalized()
        rows.append([pt+r*(cross*cos(k*2*pi/sides)+axis*sin(k*2*pi/sides)) for k in range(sides+1)])
    if closed:rows.append(rows[0])
    return skin(rows,mat)
def abscissa(count):
    return [-cos(i*pi/count) for i in range(count+1)]
# Cross sections of the user's 3MF, after aligning the hubs with the suspension.
import numpy as np
from functools import lru_cache

with np.load(Path(__file__).with_name('shell.npz')) as sections:
    shell={key:sections[key].tolist() for key in sections.files}

def sample(name,a,b):
    # Bilinear interpolation of the 1 cm scans. All elevations are road relative.
    grid=shell[name]
    x=a*100+(195 if name=='side' else 0)
    y=b*100+(195 if name=='top' else -30)
    i,j=int(x),int(y)
    dx,dy=x-i,y-j
    return ((1.-dx)*((1.-dy)*grid[i][j]+dy*grid[i][j+1])+
            dx*((1.-dy)*grid[i+1][j]+dy*grid[i+1][j+1]))

def filtered(name,x,y,r=.012):
    return (.5*sample(name,x,y)+.125*sum(sample(name,abs(x+i) if name!='side' else x+i,y+j)
                                         for i,j in [(r,0),(-r,0),(0,r),(0,-r)]))

def bounded(value,reference,tolerance):
    return max(reference-tolerance,min(reference+tolerance,value))

Y0,Y1=-1.751,1.52
HOOD=.661
@lru_cache(None)
def shoulder(y):
    # The upper scan also sees the cabin. Cut it at the sill of the windows.
    ledge=1.054-.013*y-.061*ease((-y-1.6)/.17)
    return min(ledge,filtered('top',HOOD,y))

def hip(y):
    return shoulder(y)-.048

@lru_cache(None)
def width(y,z):
    # Fill the original tyre openings, mirror stalks and handles with the
    # adjoining body profile before cutting moving wheel wells.
    edge=filtered('side',y,.817,.021)
    base=edge+.005-.039*((z-.70)/.37)**2-.027*ease((.49-z)/.1)
    read=filtered('side',y,z,.016)
    if read<base-.037 or read>base+.041:read=base
    arch=math.hypot(abs(y)-1.10,z-.378)
    lip=.026*falloff(arch-.428,.043)
    return max(read,base+lip)-.007*falloff(z-.858,.014)

def opening(y):
    t=(abs(y)-1.1)/.406
    return .378+.394*math.sqrt(max(0.,1-t*t))

def roll(y,t):
    edge=width(y,hip(y))
    return (HOOD+(edge-HOOD)*cos(t*pi/2),y,hip(y)+.048*sin(t*pi/2))

box((0,-.091,.348),(1.142,3.223,.096),seal,.037)
box((0,-.575,.37),(1.383,2.218,.06),green,.024)
box((0,-1.15,.608),(1.383,1.03,.453),seal,.049)
box((0,1.085,.583),(1.297,.975,.462),seal,.031)
box((0,1.053,.847),(1.297,.990,.128),seal,.031)
ys=sorted({round(y,7) for y in
    [Y0+(Y1-Y0)*i/160 for i in range(161)]+
    [c+.406*cos(pi*i/48) for c in (-1.1,1.1) for i in range(49)]+[.635,-.488,.544]})
for s in (-1,1):
    def X(x):return s*x
    sheet=[]
    for t in (0,.034,.095,.16,.28,.45,.60,.77,.91,.98,1):
        sheet.append([(s*width(y,z),y,z) for y in ys for z in [opening(y)+t*(.804-opening(y))]])
    for offset in (.016,.034,.046,.054,.062,.075):
        sheet.append([(s*width(y,z),y,z) for y in ys for z in [.804+offset]])
    for t in (.24,.48,.69,.88,1):
        sheet.append([(s*width(y,z),y,z) for y in ys for z in [.879+(hip(y)-.879)*t]])
    for t in (.18,.36,.54,.73,.89,1):
        sheet.append([(s*x,y,z) for y in ys for x,y,z in [roll(y,t)]])
    if s<0:
        start,end=ys.index(-.488),ys.index(.544)
        for a,b,part in ((0,start,None),(start,end,'Door'),(end,len(ys)-1,None)):
            skin([row[a:b+1] for row in sheet],green,True)
            sweep([(s*(width(y,.86)+.003),y,.86) for y in ys[a:b+1]],.005,metal)
    else:
        skin(sheet,green,False)
        sweep([(width(y,.86)+.003,y,.86) for y in ys],.005,metal)
    for axle in [-1.1,1.1]:
        opening_pts=[(axle+.406*cos(pi*i/48),.378+.394*sin(pi*i/48)) for i in range(49)]
        arc=[(s*width(y,z),y,z) for y,z in opening_pts]
        skin([arc,[(s*.566,y,z-.015) for y,z in opening_pts]],seal,s<0)
        sweep(arc,.012,seal)
        lip=[]
        for i,(y,z) in enumerate(opening_pts):
            y+=.029*cos(i*pi/48)
            z+=.029*sin(i*pi/48)
            lip.append((s*width(y,z),y,z))
        sweep(lip,.006,faded)
        box((X(.688),axle-(.525 if axle<0 else .494),.339),(.201,.017,.278),tread,.01,(.09,0,0))
    sweep([(s*(width(y,.406)+.016),y,.406) for y in ys if abs(y)<.69],.026,seal)
    for y0 in [-.488,.544]:
        seam=[(X(width(y0,z)+.002),y0,z) for z in [.417+(hip(y0)-.417)*i/36 for i in range(37)]]
        seam.extend((s*x,y,z) for x,y,z in (roll(y0,.2*i) for i in range(1,5)))
        sweep(seam,.005,seal)
    part='Door' if s<0 else None
    box((X(.812),-.359,.963),(.025,.167,.041),seal,.014)
    box((X(.824),-.359,.974),(.021,.134,.016),silver,.007)
    part=None
    box((X(width(1.34,.83)),1.34,.83),(.023,.104,.045),orange,.011,(0,0,-s*.10))
    for j in range(67):
        y=random.uniform(-.661,.661)
        z=.415+random.random()**3*.16
        part='Door' if s<0 and -.488<y<.544 else None
        box((s*width(y,z),y,z),(.004,random.uniform(.006,.032),random.uniform(.005,.017)),dust if j%5 else rust,.001)
    part=None

def hood(u,v):
    y=.635+(Y1-.635)*v
    x=u*HOOD
    h=filtered('top',abs(x),y,.021)
    return (x,y,h+(shoulder(y)-filtered('top',HOOD,y,.021))*u*u)

us=abscissa(60)
vs=[(u+1)*.5 for u in abscissa(34)]
skin([[hood(u,v) for u in us] for v in vs],green)
for s in [-1,1]:
    sweep([hood(s,v) for v in vs],.005,seal)
    for j in range(13):
        u=s*(.038+.026*j)
        sweep([hood(u,v) for v in [.085,.097,.113,.132,.146]],.005,seal,6)
sweep([hood(u,.006) for u in us],.006,seal)

# Wrap the nose and tail into the sampled haunches. Roll the bonnet over
# the headlamps and keep the rear sill continuous with the hatch glass.
def cap(u,s):
    if s>0:return hood(u,1)
    return (HOOD*u,Y0,1.053+(shoulder(Y0)-1.053)*u*u)

# Lower tailgate, pressed number plate well and separate short lamps.
# The well is part of the depth scan, along with the rolled panel below it.
def tail_depth(x,z):
    x=abs(x)
    return bounded(filtered('rear',x,z,.008),-1.823+.054*(x/.74)**4,.076)

def hatch_handle():
    for s in (-1,1):
        # The lenses wrap toward the sides. The outer third of each light
        # follows the shoulder instead of protruding past the rear corner.
        for mat,start,end,h,z in [(seal,.562,.748,.267,.75),(orange,.577,.738,.064,.844),
                                   (red,.577,.738,.118,.748),(plate,.577,.642,.047,.655),
                                   (red,.646,.738,.047,.655)]:
            x=(start+end)*.5
            y=-1.795 if mat==seal else -1.823
            box((s*x,y,z),(end-start,.045 if mat==seal else .021,h),mat,.012,(0,0,s*.276))
        for k in range(10):
            x=.586+k*.016
            box((s*x,-1.835+.28*(x-.658),.844),(.002,.003,.055),orange)
        sweep([(s*x,tail_depth(x,z)-.003,z) for z in (.666,.705,.778,.82,.863,.901,.944,.99,1.02)
               for x in [.563+.064*ease((z-.868)/.147)]],.0045,seal)
    sweep([(x,tail_depth(x,.669)-.003,.669) for x in [u*.566 for u in us]],.005,seal)
    box((0,-1.847,.863),(.639,.052,.054),green,.021,(-.17,0,0))
    box((0,-1.854,.836),(.588,.041,.013),seal,.004)
    box((0,-1.839,.621),(.136,.04,.039),metal,.008)
    rod((-.369,-1.671,.414),(-.369,-1.914,.415),.028,metal,18)
    rod((-.369,-1.914,.415),(-.369,-1.917,.415),.020,seal,18)

def rear_pane(u,v):
    # Physical width 1.10 m at the base, tapering to 1.00 m at top.
    t=.081+.793*v
    return wind(u*(.550-.051*v)/(.704-.084*t),t,False)

def rear_frame():
    for end in (-1,1):
        v=.5+.5*end
        bridge([wind(u,v,False) for u in us],[rear_pane(u,v) for u in us],green,end>0)
        rows=[]
        for t in (0.,.16,.41,.69,.89,1.):
            row=[]
            for v in levels:
                u=end*(1.-t)+end*t*(.550-.051*v)/(.704-.084*(.081+.793*v))
                row.append(wind(u,v*(1.-t)+(.081+.793*v)*t,False))
            rows.append(row)
        skin(rows,green,end>0)
        sweep([wind(end*(.937-.018*v),v,False) for v in levels],.005,seal)
    sweep([wind(.92*u,.956,False) for u in us],.004,seal)
    glazing(rear_pane,.10,False)
    for i in range(7):
        sweep([rear_pane(u,.14+i*.11) for u in abscissa(14)],.00125,metal,4)
    blade=[]
    for j in range(14):
        x,y,z=rear_pane(.071+.647*j/13,.021+.687*j/13)
        blade.append((x,y-.012,z+.003))
    sweep(blade,.010,seal)
    rod((0,-1.79,1.029),blade[5],.009,metal)
    rod((0,-1.774,1.029),(0,-1.802,1.029),.017,seal)
    for s in (-1,1):
        box((.406*s,-1.476,1.516),(.069,.089,.027),metal,.009,(.47,0,0))

for s in (-1,1):
    y=Y1 if s>0 else Y0
    rows=[]
    levels=[.378,.417,.49,.56,.58,.60,.625,.65,.668,.678,.696,.717,.746,.78,.809,.821,.836,.85,.872,.901,.929]
    for z in [a for a in levels if a<hip(y)]+[hip(y)]:
        row=[]
        for u in us:
            x=u*width(y,z)
            if s>0:
                depth=(.041+.015*ease((z-.82)/.1))*(1-u**6)
            else:
                scan=(y-tail_depth(x,max(.595,z)))*(1.-ease((abs(u)-.91)/.09))
                t=ease((z-.52)/.092)
                depth=.054*(1-u**6)*(1.-t)+scan*t
            row.append((x,y+s*depth,z))
        rows.append(row)
    for t in (.18,.36,.54,.73,.89,1.):
        x,_,z=roll(y,t)
        rows.append([(u*x,y+s*(.056 if s>0 else .079)*(1-u**6)*cos(t*pi/2),
                     z+(cap(u,s)[2]-shoulder(y))*sin(t*pi/2)) for u in us])
    skin(rows,green,s>0)

# Underbody details visible between the tyres at low viewing angles.
for y in (-1.1,1.1):
    rod((-.591,y,.313),(.591,y,.313),.043,metal,18)
    rod((-.089,y,.307),(.089,y,.307),.123,seal,24,.027)
hatch_handle()

# Open cabin. The roof can be hidden for the interior view.
cloth=material("Пыльный велюр","706456",.92,0)
vinyl=material("Дерматин","473c35",.82,0)
worn=material("Вата","ae9465",.99,0)
paper=material("Бумага","b8ad89",.92,0)
dash=material("Пыльная панель","48453e",.94,0)
bag=material("Тряпка","757759",.9,0)
box((0,-.55,.401),(1.478,2.29,.032),vinyl)
box((0,-.083,.478),(.17,1.19,.146),seal,.036)
for x in (-.48,-.356,-.238):
    rod((x,.39,.66),(x,.477,.514),.009,metal)
    box((x,.472,.514),(.061,.02,.081),tread,.009,(-.29,0,0))
for s in [-1,1]:
    def X(x):return s*x
    part='Door' if s<0 else None
    box((X(.744),.028,.743),(.087,1.022,.622),green,.023)
    box((X(.701),.028,.771),(.023,.982,.515),vinyl,.018)
    box((X(.684),-.04,.803),(.056,.373,.063),seal,.015)
    box((X(.681),.198,.974),(.027,.142,.028),silver,.009)
    part=None
    box((X(.738),-.92,.74),(.069,.846,.588),vinyl,.021)
front_seats=set(bpy.context.scene.objects)
for s in [-1,1]:
    def X(x):return s*x
    box((X(.383),-.282,1.068),(.548,.563,.118),vinyl,.054)
    box((X(.383),-.519,1.385),(.544,.129,.621),cloth,.049,(.104,0,0))
    box((X(.383),-.549,1.824),(.292,.128,.212),vinyl,.041,(.1,0,0))
    for j in range(6):
        x=X(.197+.071*j)
        box((x,-.248,1.125),(.063,.404,.021),cloth,.01)
        box((x,-.457,1.394),(.063,.021,.483),vinyl,.009,(.1,0,0))
    for j in range(26):
        box((X(.231+random.uniform(-.041,.051)),-.254+random.uniform(-.107,.12),1.142),
            (random.uniform(.013,.072),.03,.011),random.choice([worn,worn,seal,vinyl]),.003,(0,0,random.uniform(-1,1)))
rear_seats=set(bpy.context.scene.objects)
box((0,-1.12,1.074),(1.357,.457,.133),cloth,.059)
box((0,-1.34,1.186),(1.357,.165,.313),vinyl,.055,(.17,0,0))
for j in range(12):
    box((-.534+.094*j,-1.11,1.141),(.085,.344,.024),vinyl,.01)
for j in range(7):
    box((random.uniform(.12,.53),random.uniform(-1.238,-.968),1.158+j*.004),(.161,.105,.006),random.choice([paper,dust]),0,(0,0,random.uniform(-.9,.9)))
box((-.373,-1.076,1.181),(.371,.192,.092),bag,.04)
trash=set(bpy.context.scene.objects)
for j in range(30):
    box((random.uniform(.11,.618),random.uniform(.031,.371),1.03),(.056,.026,.008),random.choice([paper,worn,dust,bag]),0,(0,0,random.uniform(-1,1)))
instrument_panel=set(bpy.context.scene.objects)
box((0,.521,1.102),(1.416,.31,.197),dash,.051)
box((-.344,.405,1.174),(.471,.217,.138),seal,.025)
for x in [-.45,-.28]:
    rod((x,.284,1.178),(x,.312,1.178),.057,metal)
    rod((x,.279,1.178),(x,.284,1.178),.047,tread)
    rod((x,.275,1.178),(x+.018,.275,1.21),.004,orange)
wheel_start=set(bpy.context.scene.objects)
center=Vector((-.351,.064,1.011))
rod((-.351,.361,.864),center,.035,seal)
part='Steering'
def rim(i):
    a=2*pi*i/24
    return center+Vector((.174*cos(a),.174*.6*sin(a),.174*.8*sin(a)))
for j in range(24):rod(rim(j),rim(j+1),.015,seal,8)
for j in [0,12,18]:rod(center,rim(j),.015,tread)
rod(center+Vector((0,.02,-.015)),center+Vector((0,-.04,.03)),.047,seal,24)
part=None
rod((0,.08,.51),(.032,.024,.774),.011,metal)
rod((.032,.024,.774),(.037,.016,.807),.027,seal)
dust_start=set(bpy.context.scene.objects)
for j in range(120):
    box((random.uniform(-.684,.68),random.uniform(.405,.602),1.203),(.009,.008,.003),paper)


# Fit seats to the driver's hips and leave a real footwell below the dashboard.
from mathutils import Matrix
bpy.context.view_layer.update()
for objects,dz in ((rear_seats-front_seats,-.491),(trash-rear_seats,-.131),
                   (instrument_panel-trash,-.529),(wheel_start-instrument_panel,-.078),
                   (set(bpy.context.scene.objects)-dust_start,-.078)):
    fit=Matrix.Translation((0,-.092,dz)) @ Matrix.Diagonal((.923,.857,.923,1.))
    for obj in objects:
        obj.data.transform(fit @ obj.matrix_world)
        obj.matrix_world=Matrix.Identity(4)

# Curved, gasket-mounted glass. Radius is expressed as a fraction of half-width.
def glazing(fn,r,flip):
    ulist=abscissa(22)
    vlist=abscissa(16)
    def xy(u,v):
        q=sat((abs(v)-.79)/.21)
        return fn(u*(1.-r*(1.-math.sqrt(max(0.,1.-q*q)))),(v+1)*.5)
    rows=[[xy(u,v) for u in ulist] for v in vlist]
    skin(rows,glass,flip)
    border=rows[0][:-1]+[a[-1] for a in rows[:-1]]+rows[-1][:0:-1]+[a[0] for a in rows[:0:-1]]
    sweep(border,.013,seal,10,True)

# Match the cutout in the sampled shell. Bound the mirror and wiper hits
# in the scans so their solid print geometry does not ripple the glass.
def wind(u,v,front):
    z=(1.077+.425*v if front else 1.073+.415*v)
    x=u*(.704-.084*v)
    guide=(.633-.398*v-.109*u*u+.023*v*u*u if front else -1.757+.274*v+.034*u*u)
    y=bounded(filtered('front' if front else 'rear',abs(x),z,.015),guide,.011)
    return (x,y,z)

def side_pt(s,y,v):
    z=1.096+.364*v
    x=bounded(filtered('side',y,z),.747-.073*v,.008)
    return (s*x,y,z)

def roof_top(u,v):
    x=.664*u
    y=-.623+.846*v-.077*v*u**4
    z=max(1.498,filtered('top',abs(x),y,.015))
    return (x,y,z)

def side_limits(v):
    return -1.322+.131*v,-.549,-.433,.443-.318*v

def bridge(a,b,mat,flip=False):
    skin([a,b],mat,flip)

levels=[(t+1)/2 for t in abscissa(20)]
for s in (-1,1):
    def window(u,v,index):
        ends=side_limits(v)
        y=ends[index]+(.5+.5*u)*(ends[index+1]-ends[index])
        return side_pt(s,y,v)
    def quarter(u,v):return window(u,v,0)
    def door(u,v):return window(u,v,2)
    part='Door' if s<0 else None
    glazing(door,.079,s<0)
    part=None
    glazing(quarter,.158,s<0)
    # Centre pillar, sail panel and A pillar meet the exact glass boundaries.
    bridge([quarter(1,v) for v in levels],[door(-1,v) for v in levels],green,s>0)
    pillar_edges={}
    for front in (False,True):
        corner=[wind(s,v,front) for v in levels]
        frame=[door(1,v) if front else quarter(-1,v) for v in levels]
        rows=[]
        for t in [0,.15,.37,.62,.86,1.]:
            row=[]
            for a,b in zip(frame,corner):
                point=Vector(a).lerp(Vector(b),t)
                if front:
                    point.x+=s*sin(t*pi)*.012
                else:
                    # Wide C pillar with the original profile near the vents.
                    profile=filtered('side',point.y,point.z,.012)
                    point.x+=s*sin(t*pi)*bounded(profile-abs(point.x),.014,.011)
                row.append(point)
            rows.append(row)
        pillar_edges[front]=rows
        skin(rows,green,(s>0)==front)
        sweep(frame,.011,green,10)
    # Inner window sill and header rail remain visible with the roof removed.
    for level in (0,1):
        rear=wind(s,level,False)
        nose=wind(s,level,True)
        rim=[row[-level] for row in reversed(pillar_edges[False][1:])]
        rim.extend(side_pt(s,y,level) for y in [side_limits(level)[0]+
            (side_limits(level)[3]-side_limits(level)[0])*i/64 for i in range(65)])
        rim.extend(row[-level] for row in pillar_edges[True][1:])
        if level==0:
            lower=[(s*HOOD,y,shoulder(y)) for x,y,z in rim]
            # Extend the folded window sill to the top of the stampings.
            bend=[(s*max(.706,abs(x)-.006),y,shoulder(y)+.002) for x,y,z in rim]
            ends=[0,len(rim)-1]
            if s<0:
                # Cut the sill at the same two seams as the outer metal.
                for y in (-.488,.443):
                    i=next(i for i,pt in enumerate(rim) if pt[1]>y)
                    for row in (rim,lower,bend):
                        a,b=Vector(row[i-1]),Vector(row[i])
                        row.insert(i,a.lerp(b,(y-a.y)/(b.y-a.y)))
                    ends.insert(-1,i)
                    ends[-1]+=1
            for j,(a,b) in enumerate(zip(ends,ends[1:])):
                part='Door' if j==1 else None
                skin([row[a:b+1] for row in (lower,bend,rim)],green,s<0)
                sweep(rim[a:b+1],.010,green)
            part=None
        else:
            strip=[roof_top(s,-1.+2.*i/(len(rim)-1)) for i in range(len(rim))]
            bridge(rim,strip,green,s<0)
            sweep(rim,.013,green)
    part='Door' if s<0 else None
    rod((s*.764,.433,1.035),(s*.903,.431,1.105),.023,seal)
    box((s*.924,.437,1.135),(.182,.088,.134),seal,.037,(0,0,-s*.2))
    box((s*.924,.394,1.135),(.15,.012,.098),silver,.005,(0,0,-s*.2))
    part=None
    for j in range(3):
        v=.39+.193*j
        x,y,z=quarter(-1,v)
        x=filtered('side',y-.126,z)
        box((s*(x+.006),y-.126,z),(.014,.047,.021),seal,.005,(.13,s*-.17,0))

for front in (True,False):
    def pane(u,v):return wind(u,v,front)
    if front:glazing(pane,.095,True)
    else:rear_frame()
    under=[pane(u,0.) for u in us]
    lower=[hood(u,0.) if front else cap(u,-1) for u in us]
    bridge(lower,under,green,front)
    above=[pane(u,1.) for u in us]
    bridge(above,[roof_top(u,1 if front else -1) for u in us],green,front)
    for s in (-1,1):
        y=.635 if front else Y0
        corner=pane(s,0)
        poly([corner,(s*HOOD,corner[1],shoulder(corner[1])),(s*HOOD,y,shoulder(y))],[(0,1,2)],green)
        a=pane(s,1.)
        b=side_pt(s,side_limits(1)[3 if front else 0],1.)
        poly([a,b,roof_top(s,1 if front else -1)],[(0,1,2)],green)
    if front:
        for x in [-.84,.041]:
            pts=[]
            for j in range(12):
                a=pane(x+.691*j/11,.042+.109*j/11)
                pts.append((a[0],a[1]+.014,a[2]+.01))
            sweep(pts,.009,seal)
            root_pt=pane(x+.095,.0)
            rod(root_pt,pts[5],.007,metal)

# Recessed grille, headlight reflectors, convex fluted lenses.
trim_start=set(bpy.context.scene.objects)
box((0,1.807,.734),(1.475,.081,.271),seal,.038)
for z in [.621,.657,.693,.729,.765,.801,.837]:
    box((0,1.852,z),(.917,.022,.012),metal,.006)
for x in [-.394,-.199,0,.199,.394]:
    box((x,1.844,.731),(.017,.017,.302),seal,.007)
box((0,1.874,.747),(.083,.017,.107),silver,.008)
box((0,1.885,.747),(.064,.012,.089),seal,.006)
for a,b in [((-.023,1.895,.724),(.023,1.895,.724)),((.0,1.895,.779),(.0,1.895,.724)),((.0,1.895,.776),(.021,1.895,.748))]:
    rod(a,b,.004,silver)
for s in [-1,1]:
    def X(x):return s*x
    x=s*.585
    rod((x,1.84,.743),(x,1.867,.743),.119,tread,44,.006)
    for radius,y,r,mat in [(.106,1.868,.008,silver),(.098,1.877,.004,seal)]:
        sweep([(x+radius*cos(i*pi/27),y,.743+radius*sin(i*pi/27)) for i in range(54)],r,mat,8,True)
    rows=[]
    for i in range(13):
        r=.098*(.002+.998*sin(i*pi/24))
        rows.append([(x+r*cos(a*pi/28),1.873+.018*cos(i*pi/24),.743+r*sin(a*pi/28)) for a in range(57)])
    skin(rows,lamp)
    box((x,1.788,.943),(.261,.085,.081),seal,.019)
    box((x,1.834,.943),(.238,.023,.06),orange,.009)
    box((X(.567),1.846,.943),(.128,.012,.059),lamp,.005)
    y=s*1.845
    box((0,y,.461),(1.632,.166,.099),silver,.022)
    box((0,y+s*.081,.468),(1.568,.021,.03),seal,.009)
    for a in [-1,1]:
        box((a*.77,y-s*.051,.463),(.126,.222,.111),seal,.042)
    zp=.486 if s>0 else .765
    yp=1.939 if s>0 else -1.824
    box((0,yp,zp),(.537,.025,.124),seal,.006)
    box((0,yp+s*.015,zp),(.51,.006,.11),plate,.003)
    # Geometry for the number plate instead of a texture decal
    font=bpy.data.curves.new('Registration','FONT')
    font.body="K 212 HA  44"
    font.align_x='CENTER'
    font.align_y='CENTER'
    font.size=.094
    font.extrude=.001
    o=bpy.data.objects.new('Registration',font)
    bpy.context.collection.objects.link(o)
    o.location=(0,yp+s*.019,zp)
    o.rotation_euler=(pi/2,0,pi if s>0 else 0)
    o.scale.x=.81
    finish(o,seal)

# Move the external hardware to the new valances, allowing for the
# asymmetrical overhangs. Apply the fit in car space, including trim sweeps.
bpy.context.view_layer.update()
for obj in set(bpy.context.scene.objects)-trim_start:
    center=obj.matrix_world @ (sum((Vector(c) for c in obj.bound_box),Vector())/8)
    translation=(0,-.271,-.064) if center.y>0 else (0,.002,0)
    if center.y>0 and center.z>.873:
        translation=(0,-.238,-.074)
    if center.z<.57:
        translation=(0,-.225,.022) if center.y>0 else (0,-.012,.056)
    fit=Matrix.Translation(translation) @ Matrix.Diagonal((.95,1.,1.,1.))
    if obj.type=='FONT':
        obj.matrix_world=fit @ obj.matrix_world
    else:
        obj.data.transform(fit @ obj.matrix_world)
        obj.matrix_world=Matrix.Identity(4)

save("Door","Door")
save("Steering","Steering")
save("Niva")

# Separate, curved roof panel sampled from the 3MF.
us=abscissa(76)
vs=abscissa(54)
panel_mesh=skin([[roof_top(u,v) for u in us] for v in vs],faded)
panel_mesh.modifiers.new("Толщина крыши","SOLIDIFY").thickness=.021
for s in [-1,1]:
    sweep([roof_top(s,v) for v in vs],.012,silver)
    sweep([roof_top(u,s) for u in us],.012,faded)
save("Roof")

# Revolved section through tyre, rolled bead, dished wheel and rim.
def lathe(profile,mat):
    skin([[(x,r*cos(i*pi/32),r*sin(i*pi/32)) for i in range(65)] for x,r in profile],mat)
half=[(.0,.336),(.053,.336),(.077,.331),(.094,.316),(.102,.296),(.107,.266),(.104,.234),(.095,.215),(.089,.197)]
lathe([(-x,r) for x,r in half[:0:-1]]+half,tread)
for i in range(38):
    a=2*pi*i/38
    for s in [-1,1]:
        box((s*.045,-.335*sin(a),.335*cos(a)),(.081,.036,.019),seal,.005,(a,0,s*.175))
for s in [-1,1]:
    rim_profile=[(.10,.211),(.11,.208),(.11,.197),(.083,.182),(.064,.166),(.071,.139),(.102,.116),(.12,.078)]
    lathe([(x*s,r) for x,r in (rim_profile if s<0 else rim_profile[::-1])],silver)
    lathe([(.105*s,.26),(.109*s,.254),(.104*s,.25)],seal)
    rod((s*.042,0,0),(s*.13,0,0),.078,metal,32,.005)
    rod((s*.125,0,0),(s*.148,0,0),.051,silver,24,.009)
    for j in range(10):
        a=j*2*pi/10
        rod((s*.062,.152*sin(a),.152*cos(a)),(s*.082,.152*sin(a),.152*cos(a)),.021,seal)
        if j%2==0:
            rod((s*.103,.091*sin(a),.091*cos(a)),(s*.133,.091*sin(a),.091*cos(a)),.012,metal,6)
# Retain the revolved wheel and tread pattern, fit the print tyre section.
bpy.context.view_layer.update()
for obj in bpy.context.scene.objects:
    obj.data.transform(Matrix.Diagonal((.81,.913,.913,1.)) @ obj.matrix_world)
    obj.matrix_world=Matrix.Identity(4)
save("Wheel")
