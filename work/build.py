import bpy as b,math,os,random,sys,time
from mathutils import Vector as V, Matrix
from math import pi,sin,cos,tau
b.ops.wm.read_factory_settings(use_empty=True)
base=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
random.seed(65)
X,Y,Z=V((1,0,0)),V((0,1,0)),V((0,0,1))
mats={}; geom={}; textobs=[]
def mat(name,c,m=.36,r=.42):
 a=b.data.materials.new(name); a.diffuse_color=(*[pow(int(c[k:k+2],16)/255,2.2) for k in (0,2,4)],1)
 a.metallic=m;a.roughness=r
 bs=a.node_tree.nodes.get('Principled BSDF')
 bs.inputs['Base Color'].default_value=a.diffuse_color
 bs.inputs['Metallic'].default_value=m;bs.inputs['Roughness'].default_value=r
 mats[name]=a;return name
hull=mat('Ivory','bcb7a4');blue=mat('Baltic','405d5c'); black=mat('Gasket','111a1c',.13)
steel=mat('Steel','8b999b',.8,.3);iron=mat('Gunmetal','3c4b50',.57,.31);silver=mat('Chrome','c2c6bf',.86,.26)
brass=mat('Brass','ca8e48',.68,.32); red=mat('Vermilion','ae3520',.32,.33);yellow=mat('Stripe','dda347',.17)
floor=mat('Diamond','767a78',.58,.28); ink=mat('Stencil','efe6c8',.12); deep=mat('Ocean','0b3645')
green=mat('GlowGreen','52ffad'); hot=mat('GlowHot','ff6324'); white=mat('GlowCool','cdffff'); roi=mat('Radar','2aac88')
def data(m,be=0):return geom.setdefault((m,be),([],[],[]))
def box(c,d,m,be=.004,ax=(X,Y,Z)):
 vs,fs,sm=data(m,min(be,round(min(d)*.26,4)));i=len(vs)
 a,u,v=[ax[j]*(d[j]*.5) for j in range(3)]
 c=V(c)
 vs.extend([c+a*w+u*t+v*k for k in [-1,1] for w,t in [(-1,-1),(1,-1),(1,1),(-1,1)]])
 for face in [(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]:fs.append([i+q for q in face])
def basis(n):
 n=V(n).normalized();u=(Z if abs(n.z)<.96 else Y).cross(n).normalized()
 return u,n.cross(u),n
def disk(c,n,r,l,m,N=32,be=0):
 vs,fs,sm=data(m,be);i=len(vs);c=V(c);a,t,n=basis(n)
 for k in [-.5,.5]:
  vs.extend([c+n*(l*k)+r*(a*cos(tau*j/N)+t*sin(tau*j/N)) for j in range(N)])
 for j in range(N):
  u=i+j;v=i+(j+1)%N
  if N>8:sm.append(len(fs))
  fs.append((u,v,v+N,u+N))
 fs.extend([list(range(i+N-1,i-1,-1)), list(range(i+N,i+2*N))])
def pipe(a,d,r,m,N=16):
 a=V(a);d=V(d); disk((a+d)*.5,d-a,r,(d-a).length,m,N)
def curve(pts,r,m,N=10,cycle=False):
 vs,fs,sm=data(m);i=len(vs);pts=list(map(V,pts))
 if cycle:pts=pts+[pts[0]]
 t=None
 for j,p in enumerate(pts):
  front=pts[min(j+1,len(pts)-1)]-pts[max(0,j-1)]
  if cycle and j in (0,len(pts)-1):front=pts[1]-pts[-2]
  n=front.normalized()
  if not t:t=basis(n)[0]
  t=(t-n*t.dot(n)).normalized();v=n.cross(t)
  vs.extend([p+r*(t*cos(tau*k/N)+v*sin(tau*k/N)) for k in range(N)])
  if j:
   for k in range(N):
    u=i+(j-1)*N+k;w=i+(j-1)*N+(k+1)%N
    sm.append(len(fs));fs.append((u,w,w+N,u+N))
def ring(c,n,R,r,m,N=72):
 a,t,n=basis(n);curve([V(c)+R*(a*cos(tau*i/N)+t*sin(tau*i/N)) for i in range(N)],r,m,12,True)
def bolts(c,n,r,q,size=.022,m=steel):
 a,t,n=basis(n)
 for i in range(q):disk(V(c)+r*(a*cos(tau*i/q)+t*sin(tau*i/q)),n,size,size*.83,m,6)
def wheel(c,n,r):
 c=V(c);a,t,n=basis(n)
 disk(c-.064*n,n,.045,.165,steel,24,.005)
 for i in range(5):
  d=a*sin(tau*i/5)+t*cos(tau*i/5)
  pipe(c-.032*n,c+r*d,.015,red)
 ring(c,n,r,.021,red);disk(c,n,.053,.054,red,32,.006);disk(c+n*.03,n,.03,.024,brass,6)
_DISPLAY_FONTS={
 "win32":["C:/Windows/Fonts/impact.ttf","C:/Windows/Fonts/arialbd.ttf"],
 "darwin":["/System/Library/Fonts/Supplemental/Impact.ttf","/Library/Fonts/Impact.ttf","/System/Library/Fonts/Supplemental/Arial Bold.ttf","/System/Library/Fonts/Menlo.ttc","/System/Library/Fonts/SFNSMono.ttf"],
 "linux":["/usr/share/fonts/truetype/dejavu/DejaVuSansCondensed-Bold.ttf","/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf","/usr/share/fonts/truetype/liberation2/LiberationSans-Bold.ttf","/usr/share/fonts/truetype/noto/NotoSans-Bold.ttf","/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"],
}
_MONO_FONTS={
 "win32":["C:/Windows/Fonts/consolab.ttf","C:/Windows/Fonts/courbd.ttf"],
 "darwin":["/System/Library/Fonts/Menlo.ttc","/System/Library/Fonts/SFNSMono.ttf","/System/Library/Fonts/Supplemental/Courier New Bold.ttf","/Library/Fonts/SFMono-Bold.otf"],
 "linux":["/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf","/usr/share/fonts/truetype/liberation/LiberationMono-Bold.ttf","/usr/share/fonts/truetype/liberation2/LiberationMono-Bold.ttf","/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf","/usr/share/fonts/truetype/noto/NotoSansMono-Bold.ttf"],
}
def _font_candidates(table):
 if sys.platform.startswith("win"):order=["win32","darwin","linux"]
 elif sys.platform=="darwin":order=["darwin","win32","linux"]
 else:order=["linux","darwin","win32"]
 return [p for k in order for p in table[k]]
def _load_font(env_var,candidates,label):
 override=os.environ.get(env_var)
 if override:
  try:
   f=b.data.fonts.load(override)
   if f is not None:return f
   print("Warning: %s=%s could not be loaded; trying platform candidates."%(env_var,override))
  except Exception as exc:
   print("Warning: %s=%s could not be loaded (%s); trying platform candidates."%(env_var,override,exc))
 for path in candidates:
  if not path or not os.path.isfile(path):continue
  try:
   f=b.data.fonts.load(path)
   if f is not None:return f
   print("Warning: font candidate '%s' could not be loaded."%path)
  except Exception as exc:
   print("Warning: font candidate '%s' could not be loaded (%s)."%(path,exc))
 print("No %s font found; set %s to a font file or install a candidate font. Falling back to Blender's built-in font."%(label,env_var))
 return None
font=_load_font("NAUT_FONT_DISPLAY",_font_candidates(_DISPLAY_FONTS),"display")
mono=_load_font("NAUT_FONT_MONO",_font_candidates(_MONO_FONTS),"mono")
def label(c,n,word,h,m=ink,f=None):
 a,t,n=basis(n)
 d=b.data.curves.new('sign','FONT');d.body=word;d.font=f or font;d.size=h;d.align_x='CENTER';d.align_y='CENTER'
 o=b.data.objects.new('sign',d);b.context.collection.objects.link(o);o.location=c;o.rotation_euler=Matrix([a,t,n]).transposed().to_euler();d.materials.append(mats[m]);textobs.append(o)
def trim(x,y,z,L):
 box((x,y,z),(.12,L,.07),iron)
 for j in [-1,1]:box((x+j*.043,y,z+.038),(.011,L,.01),steel,.001)
# Pressure hull. 3 bays
for j in range(9):
 y=j-4
 box((0,y,-.057),(4.38,.994,.11),floor,.009)
 for s in [-1,1]:
  box((s*.82,y,.002),(.045,.98,.004),yellow,0)
  box((s*1.074,y,-.001),(.34,.996,.01),black,0)
  for k in range(18):box((s*1.074,y-.475+k*.055,.008),(.324,.026,.017),iron,0)
  for x in [.723,1.27]:
   for u in [-.44,.44]:disk((x*s,y+u,.003),Z,.021,.007,iron,6)
  box((s*.62,y,.001),(.016,.986,.005),iron,0)
  box((s*2.34,y,1.36),(.16,1,2.79),hull if j%3!=1 else blue)
  box((s*2.24,y,.42),(.13,.992,.86),blue)
  box((s*1.9,y,2.795),(1.17,.997,.126),hull,.01,(X*.707-Z*.707*s,Y,X*.707*s+Z*.707))
 box((0,y,3.23),(3.1,.995,.12),iron)
for y in [-4.42,-2.97,-1.49,0,1.49,2.97,4.42]:
 for s in (-1,1):
  box((s*2.166,y,1.2),(.19,.126,2.48),iron,.015)
  box((s*1.805,y,2.695),(1.106,.126,.182),iron,.014,(X*.707-Z*.707*s,Y,X*.707*s+Z*.707))
  for z in [1,1.19,2,2.19]:disk((s*2.067,y,z),X,.029,.038,steel,6)
 box((0,y,3.064),(2.94,.126,.15),iron)
for s in [-1,1]:
 for x,z,r,m in [(1.84,2.46,.125,steel),(1.62,2.625,.08,red),(1.46,2.8,.105,hull),(1.23,2.858,.054,brass),(.984,2.91,.079,iron),(.816,2.91,.055,steel),(1.991,.26,.11,blue),(1.948,.535,.078,brass)]:
  pipe((s*x,-4.5,z),(s*x,4.5,z),r,m,24)
  for y in [-4,-2.5,-1, .5,2,3.5]:
   disk((s*x,y,z),Y,r*1.25,.1,iron,20,.005)
   for k in [-.052,.052]:disk((s*x,y+k,z),Y,r*1.31,.018,steel,20)
 for j in range(6):
  for k in range(3):
   curve([(s*(1.96-.054*k),-4.45+j*1.49+t*1.49,2.33-.055*k-(.12+.05*k)*sin(pi*t)) for t in [v/16 for v in range(17)]],.022,black)
 for j in range(3):
  y=-3+j*3
  box((s*1.87,y,.16),(.17,1.23,.15),iron)
  box((s*1.78,y,.16),(.02,1.11,.042),hot)
for j in range(30):box((0,-4.35+j*.3,2.99),(1.05,.25,.05),black)
for x in [-.52,-.44,.44,.52]:pipe((x,-4.5,2.9),(x,4.5,2.9),.036,steel)
for y in [-3.5,-.52,2.45]:
 box((0,y,2.934),(.79,1.61,.132),iron,.027)
 box((0,y,2.86),(.684,1.5,.045),black,.012)
 for x in [-.195,0,.195]:
  pipe((x,y-.661,2.817),(x,y+.661,2.817),.047,white)
 for k in range(7):box((0,y-.643+k*.214,2.76),(.73,.015,.017),steel,0)
# Bulkhead and pressure hatch
for sign in [1,-1]:
 n=-Y*sign;c=V((0,sign*4.44,1.32))
 box(c+Z*.29,(4.6,.16,3.28),blue)
 for x in [-1.64,1.64]:
  box(c+n*.09+X*x,(.9,.08,2.6),hull,.04)
 for r,l,off,m in [(1.201,.13,.14,iron),(1.124,.12,.23,steel),(.997,.136,.278,black),(.939,.088,.326,hull),(.795,.058,.372,blue),(.73,.04,.403,hull)]:
  disk(c+n*off,n,r,l,m,96,.012)
 for r,off,th,m in [(1.15,.282,.026,steel),(1.01,.31,.02,brass),(.90,.373,.041,iron),(.81,.407,.017,steel),(.702,.426,.012,steel),(.339,.435,.024,iron)]:
  ring(c+n*off,n,r,th,m,96)
 bolts(c+n*.301,n,1.067,32,.033,iron)
 for i in range(8):
  d=X*sin(i*pi/4)+Z*cos(i*pi/4)
  a=X*cos(i*pi/4)-Z*sin(i*pi/4)
  box(c+n*.41+d*.901,(.135,.123,.284),iron,.015,(a,Y,d))
  disk(c+n*.485+d*.894,n,.048,.04,brass,6)
 for s in [-1,1]:
  box(c+X*s*.51+n*.442,(.218,.049,.066),steel)
  for z in [-.4,.4]:
   disk(c+X*1.06+n*.385+Z*z,Z,.083,.296,iron,24,.008)
   for k in [-.124,.124]:disk(c+X*1.06+n*.385+Z*(z+k),Z,.09,.032,brass)
 wheel(c+n*.601,n,.272)
 label(c+n*.427+Z*.508,n,'B - 0 3' if sign>0 else 'B - 0 2',.222,iron)
 label(c+n*.427-Z*.492,n,'KEEP  SHUT',.094,iron)
 label(c+n*.427-Z*.587,n,'MAX.  DIFFERENTIAL   4.2 MPa',.032,iron,mono)
 box(c+Z*1.381+n*.24,(1.06,.13,.25),black,.025)
 label(c+Z*1.381+n*.312,n,'BALLAST   //   03' if sign>0 else 'AFT   //   02',.152,ink)
 for s in [-1,1]:
  box(c+Z*1.358+n*.24+X*.792*s,(.408,.11,.095),hot)
  for k in range(2):
   x=s*(1.85+k*.18)
   pipe((x,4.15*sign,0),(x,4.15*sign,2.52),.073,red if k else steel)
   for z in [.36,.98,1.93,2.26]:disk((x,4.15*sign,z),Z,.088,.07,iron,20)
 box(c+n*.272-X*1.51,(.38,.209,.625),iron,.04)
 box(c+n*.391-X*1.51,(.318,.048,.552),black,.01)
 for j,col in enumerate([green,hot,hot]):
  disk(c+n*.423-X*1.571+Z*(.144-j*.14),n,.039,.024,col)
 label(c+n*.422-X*1.448,n,'SYS',.068)
 label(c+X*1.487+Z*.31+n*.139,n,'03',.395,iron)
 label(c+X*1.487+Z*.095+n*.139,n,'TRIM TANK',.077,iron)

# Side windows
for y in [-2.23,.746,2.235]:
 c=V((2.25,y,1.565));n=-X
 for r,t,m in [(.663,.069,iron),(.603,.13,steel),(.52,.164,black),(.471,.191,deep)]:
  disk(c+t*n,n,r,.091,m,80,.009)
 ring(c+.209*n,n,.492,.032,brass)
 ring(c+.181*n,n,.603,.019,steel)
 bolts(c+.177*n,n,.56,22,.027,iron)
 box((2.029,y,.785),(.18,1.18,.114),iron,.014)
 pipe((1.898,y-.54,.859),(1.898,y+.54,.859),.025,brass)
 for u in [-.53,.53]:pipe((1.898,y+u,.86),(2.12,y+u,.86),.025,brass)
for y in [-3.58,-.75,3.57]:
 for k in range(3):
  a=y-.31+k*.317
  pipe((2.02,a,.13),(2.02,a,2.28),.102,[blue,silver,red][k])
  for z in [.65,1.25,1.55,2.03]:disk((2.02,a,z),Z,.136,.076,iron,24,.005)
 wheel((1.777,y,1.403),-X,.201)
 box((1.858,y,1.825),(.093,.46,.15),black)
 label((1.803,y,1.825),-X,['OXYGEN','BALLAST','PURGE'][[-3.58,-.75,3.57].index(y)],.092)
def gauge(c,r):
 c=V(c)
 for k,off,m in [(1,.0,black),(.89,.022,brass),(.78,.034,ink)]:disk(c+off*X,X,k*r,.028,m,40,.003)
 for i in range(25):
  a=(i-12)*.191
  p=Y*sin(a)+Z*cos(a)
  box(c+X*.05+p*r*.64,(.004,.008,r*(.18 if i%4==0 else .079)),red if i>19 else iron,0,(X,Y*cos(a)-Z*sin(a),p))
 a=random.uniform(-1.46,1.36)
 p=Y*sin(a)+Z*cos(a)
 pipe(c+.055*X-.19*r*p,c+.055*X+p*r*.598,.006,red,8)
 disk(c+.055*X,X,r*.096,.02,black,12)
 label(c+.052*X-.336*r*Z,X,'MPa',r*.225,iron,mono)
for i,y in enumerate([-2.24,-.75,.75,2.24]):
 box((-1.928,y,1.23),(.506,1.45,2.34),blue,.042)
 box((-1.662,y,1.596),(.1,1.383,1.323),iron,.033)
 box((-1.588,y,1.596),(.063,1.325,1.25),blue,.02)
 box((-1.567,y,.525),(.37,1.419,.963),iron,.032)
 box((-1.51,y,1.021),(.728,1.455,.112),steel,.024)
 box((-1.359,y,1.093),(.369,1.331,.061),black,.009)
 for k in range(8):
  y1=y-.545+.155*k
  box((-1.316,y1,.54),(.145,.067,.655),black,.008)
  for u in [0,1]:
   box((-1.27-.129*u,y1,1.134),(.07,.105,.026),iron,.004)
   box((-1.27-.129*u,y1,1.154),(.042,.073,.02),random.choice([green,hot,red,black,black]),.003)
 for sign in [-1,1]:
  for z in [1.225,2.158]:disk((-1.545,y+.61*sign,z),X,.024,.03,silver,6)
 label((-1.549,y,2.104),X,['ELECTRICAL   /   1','PASSIVE SONAR','TANK MONITOR','HYDRAULICS'][i],.092)
 if i==1:
  for r,o,m in [(.455,-1.514,iron),(.398,-1.451,black),(.363,-1.414,roi)]:disk((o,y,1.61),X,r,.093,m,64,.012)
  ring((-1.354,y,1.61),X,.363,.017,steel)
  bolts((-1.464,y,1.61),X,.427,12,.017)
  for a in [-.536,.536]:
   for k in range(4):disk((-1.518,y+a,1.352+.179*k),X,.052,.1,steel,18,.006)
 elif i==2:
  for k in range(3):gauge((-1.52,y-.395+.395*k,1.807),.178)
  for k in range(8):
   u=y-.515+k*.148
   box((-1.528,u,1.39),(.07,.127,.39),iron,.008)
   for a in range(7):box((-1.483,u,1.263+.04*a),(.024,.065,.019),green if a<4+k%3 else black,.002)
 else:
  for k in range(2):
   gauge((-1.501,y-.299+.598*k,1.808),.19)
   for j in range(8):box((-1.503,y-.291+k*.582,1.219+.041*j),(.108,.496,.019),black,.003)
for s in [-1,1]:
 for y in [-3.11,0,3.11]:
  x=s*1.707
  box((x,y,2.228),(.158,.23,.333),iron,.028)
  disk((x-s*.099,y,2.228),X,.104,.102,hot,28,.012)
  for z in [2.18,2.265]:box((x-s*.155,y,z),(.018,.241,.012),iron,0)
exec(compile(open(os.path.join(base,'work','finish.py'),encoding='utf-8-sig').read(),'finish.py','exec'))
# assembly
b.context.preferences.edit.use_global_undo=False
for (m,be),(vs,fs,sm) in geom.items():
 me=b.data.meshes.new(m);me.from_pydata(vs,[],fs);me.update()
 for j in sm:me.polygons[j].use_smooth=True
 me.materials.append(mats[m])
 o=b.data.objects.new(m,me);b.context.collection.objects.link(o)
 if be:
  f=o.modifiers.new('Machined edge','BEVEL');f.width=be;f.segments=2;f.harden_normals=True
  b.context.view_layer.objects.active=o
  b.ops.object.modifier_apply(modifier=f.name)
 uv=me.uv_layers.new()
 for p in me.polygons:
  axis=max(range(3),key=lambda j:abs(p.normal[j]))
  for k in p.loop_indices:
   x,y,z=me.vertices[me.loops[k].vertex_index].co
   uv.data[k].uv=([(y,z),(x,z),(x,y)][axis])
b.ops.object.select_all(action='DESELECT')
for o in textobs:o.select_set(True)
b.context.view_layer.objects.active=textobs[0]
b.ops.object.convert(target='MESH')
b.ops.object.join()
b.context.object.name='Markings'
b.ops.object.select_all(action='DESELECT')
for a in list(mats.keys()):
 objs=[o for o in b.context.scene.objects if o.name!='Markings' and o.type=='MESH' and o.data.materials[0].name==a]
 if not objs:continue
 for o in objs:o.select_set(True)
 b.context.view_layer.objects.active=objs[0]
 if len(objs)>1:b.ops.object.join()
 objs[0].name=a
 b.ops.object.select_all(action='DESELECT')
b.ops.object.camera_add(location=(.05,-2.92,1.56),rotation=(pi/2-.045,0,0))
b.context.scene.camera=b.context.object;b.context.object.data.lens=20
for y in [-3.5,-.52,2.45]:
 b.ops.object.light_add(type='AREA',location=(0,y,2.68))
 l=b.context.object.data;l.shape='RECTANGLE';l.size=.6;l.size_y=1.4;l.energy=90;l.color=(.59,.83,1)
b.context.preferences.filepaths.save_version=0
b.ops.wm.save_as_mainfile(filepath=os.path.join(base,'Pressure.blend'))
b.ops.export_scene.gltf(filepath=os.path.join(base,'game','cabin.glb'),export_cameras=False,export_lights=False,export_yup=True)



