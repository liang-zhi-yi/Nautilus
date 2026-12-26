# Maintenance fittings and service clutter
rubber=mat("Cord","202020",.09,.62)
ceramic=mat("Ceramic","d2c7aa",.1,.2)
tape=mat("Tape","e4bd5a",.08,.59)
scarlet=mat("Safety","a52310",.24,.39)
paper=mat("Paper","d2c9ab",0,.77)
alloy=mat("Zinc","8e9087",.58,.44)
amber=mat("GlowBulb","ffe1a4")
gaugeglass=mat("GaugeGlass","244f55")
# Ring lights, exposed fasteners on all instruments
for j,y in enumerate([-2.24,-.75,.75,2.24]):
 box((-1.565,y,2.234),(.21,1.33,.059),iron,.011)
 box((-1.515,y,2.194),(.066,1.19,.02),amber if j in (1,3) else steel)
 for s in (-1,1):
  pipe((-1.22,y+.698*s,.11),(-1.22,y+.698*s,.959),.024,steel)
  for h in [.15,.88]:pipe((-1.46,y+.698*s,h),(-1.21,y+.698*s,h),.022,alloy)
  for v in [.068,.47]:
   disk((-1.159,y+s*v,1.02),X,.018,.04,black,6)
 for k in range(8):
  u=y-.545+.155*k
  label((-1.142,u,1.023),X,['RLY','VLV','FWD','AFT','RES','PWR','BYP','ISO'][k],.041,black,mono)
  if j==2:label((-1.482,y-.515+.148*k,1.221),X,'%02d'%(k+1),.033,ink,mono)
 if j!=1:
  for ky in range(3 if j==2 else 2):
   c=V((-1.52,y-.395+.395*ky,1.807) if j==2 else (-1.501,y-.299+.598*ky,1.808))
   r=.178 if j==2 else .19
   ring(c+.049*X,X,r*.821,.007,iron,40)
   disk(c+.067*X,X,r*.808,.006,gaugeglass,48)
   for v in range(7):
    a=(v-3)*.764
    label(c+.049*X+r*.42*(Y*sin(a)+Z*cos(a)),X,str(v*2),.023,black,mono)
   bolts(c+.035*X,X,r*.934,8,.009,steel)
 else:
  for side in [-1,1]:
   for k in range(4):
    c=V((-1.467,y+side*.536,1.352+.179*k))
    disk(c,X,.045,.005,black,24)
    disk(c+.007*X,X,.039,.015,iron,24,.002)
    label(c-.068*Z,X,['GAIN','TILT','FOCUS','BAND','RNG','MODE','NOISE','PULSE'][k+2+2*side],.027,ink,mono)
    th=random.random()*3.
    pipe(c+.016*X,c+.016*X+.035*(cos(th)*Y+sin(th)*Z),.003,ink,6)
 for i in range(7):
  k=y-.47+i*.155
  for t in [0,1]:disk((-1.27-.129*t,k,1.129),Z,.006,.012,steel,6)
 for s in [-1,1]:
  disk((-1.342,y+s*.641,1.15),Z,.024,.09,steel,6)
  pipe((-1.342,y+s*.641,1.176),(-1.303,y+s*.641,1.253),.012,steel)
  disk((-1.303,y+s*.641,1.253),Z,.016,.028,black,12)
# Bulkhead manual drive pawls and frame
for sign in [1,-1]:
 n=-Y*sign
 c=V((0,sign*4.44,1.32))
 for k in range(12):
  th=tau*(k+.5)/12
  d=X*sin(th)+Z*cos(th);t=X*cos(th)-Z*sin(th)
  disk(c+n*.441+d*.667,n,.021,.041,steel,6)
  if k not in [0,5,6,11]:
   box(c+n*.429+d*.591,(.052,.035,.195),alloy,.009,(t,Y,d))
   disk(c+n*.45+d*.57,n,.014,.03,iron,6)
 for k in range(4):
  th=tau*(k+.5)/4
  d=X*sin(th)+Z*cos(th)
  pipe(c+n*.445+d*.32,c+n*.445+d*.596,.023,iron)
  pipe(c+n*.45+d*.47,c+n*.45+d*.588,.032,alloy)
 for i in range(21):
  th=.98+i*.058
  d=X*sin(th)+Z*cos(th);t=X*cos(th)-Z*sin(th)
  box(c+n*.43+d*.39,(.01,.014,.062 if i%5==0 else .026),red if i<4 else iron,.001,(t,Y,d))
 label(c+n*.46+.425*X-.274*Z,n,'LOCK',.048,iron,mono)
 for s in [-1,1]:
  for x in [.815,1.14]:
   for z in [.48,2.46]:
    disk((x*s,4.23*sign,z),Y,.056,.159,steel,6)
  for z in [.16,.28,.39,2.31,2.43,2.55]:
   box((1.47*s,4.282*sign,z),(.567,.03,.012),iron,.001)
  for k in range(3):
   curve([(s*(1.23+k*.078+.32*sin(t*2.64)),sign*(3.981+.05*k),2.94-.77*t-.027*k) for t in [j/20 for j in range(21)]],.022,rubber)
  for z in [.52,.845,1.02,2.09]:
   box((1.67*s,4.269*sign,z),(.043,.05,.079),iron)
  for i in range(4):
   x=s*(.652+.09*i)
   box((x,sign*4.135,2.68),(.009,.023,.117),iron,0)
  for z in [.09,2.625]:pipe((1.18*s,4.166*sign,z),(1.85*s,4.166*sign,z),.027,steel)
 # rubber threshold
 box((0,3.985*sign,.079),(1.93,.314,.164),iron,.023)
 box((0,3.891*sign,.168),(1.86,.108,.018),tape,.002)
 for k in range(15):
  box((-.839+.12*k,3.89*sign,.18),(.074,.159,.009),black,.001,(X*.866+Y*.5,Y*.866-X*.5,Z))
 # protective cage around junction box
 for z in [.916,1.719]:
  pipe((-1.766,3.845*sign,z),(-1.264,3.845*sign,z),.018,steel)
  for xx in [-1.766,-1.264]:pipe((xx,3.845*sign,z),(xx,4.32*sign,z),.018,iron)
 for xx in [-1.765,-1.264]:pipe((xx,3.845*sign,.916),(xx,3.845*sign,1.719),.016,steel)
 for k in range(4):
  curve([(-1.649+.082*k+.114*sin(7*t),sign*(4.112-.11*t),1.035-.983*t) for t in [u/18 for u in range(19)]],.026,rubber)
# Service marks on pipes and window retaining clamps
for side in [-1,1]:
 for y in [-2.71,-.81,1.355,3.4]:
  for x,z,r in [(1.84,2.46,.125),(1.46,2.8,.105),(1.62,2.625,.08)]:
   for dy,m in [(0,tape),(.038,black),(.073,tape)]:
    disk((side*x,y+dy,z),Y,r+.003,.034,m,24)
 for j in [-2.88,-1.46,.0,1.49,2.99]:
  for k in range(4):pipe((side*(.67+k*.088),j,2.691),(side*(.67+k*.088),j,3.167),.012,steel,8)
  box((side*1.079,j,2.68),(.941,.053,.031),iron,.004)
 for h in [2.926,2.842]:
  for x in [.601,.664,.728]:
   pipe((side*x,-4.47,h),(side*x,4.47,h),.028,rubber,10)
 for k in range(3):
  y=-3.11+k*3.11
  for v in [-.076,0,.076]:
   box((side*1.55,y+v,2.228),(.013,.012,.253),iron,.001)
for y in [-2.23,.746,2.235]:
 c=V((2.25,y,1.565))
 for k in range(4):
  a=(k+.5)*tau/4
  d=Z*cos(a)+Y*sin(a);t=Y*cos(a)-Z*sin(a)
  box(c-.20*X+d*.561,(.071,.081,.196),alloy,.012,(X,t,d))
  disk(c-.244*X+d*.603,X,.023,.044,iron,6)
  disk(c-.244*X+d*.511,X,.022,.032,brass,6)
 ring(c-.234*X,X,.455,.019,black)
 ring(c-.248*X,X,.472,.009,steel)
 label(c-.324*X-.779*Z,-X,'DEPTH LIMIT    800 M',.051,ink,mono)
for i,y in enumerate([-3.58,-.75,3.57]):
 for u in [-.31,0,.31]:
  for z in [1.043,1.112]:
   disk((2.02,y+u,z),Z,.105,.043,tape if u else black,24)
  for z in [.7,1.213,1.606,2.059]:
   bolts((2.02,y+u,z),Z,.116,8,.013,steel)
 for yy in [y-.193,y+.193]:
  disk((1.802,yy,1.825),-X,.012,.027,steel,6)
 box((1.815,y,1.095),(.06,.36,.123),iron)
 label((1.781,y,1.096),-X,'V - 0'+str(3+i),.075,ink,mono)
# Portable extinguisher on end-wall
for s in [1,-1]:
 c=V((s*1.445,s*3.81,.567));n=-Y*s
 box(c-.216*n,(.39,.109,1.),iron,.022)
 disk(c,Z,.153,.731,scarlet,32,.024)
 for r,z,m in [(.157,-.33,rubber),(.154,.31,iron),(.127,.368,scarlet),(.095,.397,scarlet),(.062,.431,brass),(.044,.501,steel)]:
  disk(c+z*Z,Z,r,.081,m,24,.008)
 for z in [.195,-.193]:
  disk(c+z*Z,Z,.158,.047,alloy)
  box(c+.166*n+z*Z,(.082,.032,.061),iron)
 box(c+.156*n,(.177,.008,.24),paper,.002)
 label(c+.162*n+Z*.053,n,'CO2',.085,red)
 for v in range(5):box(c+.163*n-Z*(.02+v*.014),(.141,.004,.005),iron,0)
 box(c+.53*Z+.061*X,(.256,.062,.027),scarlet)
 box(c+.488*Z+.067*X,(.236,.036,.021),iron)
 curve([c+.495*Z-X*.039,c+.478*Z-X*.17,c+.352*Z-X*.22,c-.064*Z-X*.222,c-.172*Z-X*.23],.026,rubber)
 disk(c-.183*Z-.231*X,Z,.046,.242,black)
# Two untidy loops of supply hose on the starboard deck and exposed termination
for k in range(3):
 curve([(1.206+.439*cos(t)+.084*k+.07*sin(t*2),1.382+.76*sin(t)+k*.175,.042+.021*k+.013*sin(t*3.+k)) for t in [u*tau/56 for u in range(56)]],.026,rubber,10,True)
def slack(points):
 pts=list(map(V,points))
 for k in range(4):
  pts=[pts[0]]+[a.lerp(d,f) for a,d in zip(pts,pts[1:]) for f in (.25,.75)]+[pts[-1]]
 return pts
curve(slack([(1.761,.61,.061),(1.354,.12,.04),(.78,.46,.042),(.348,1.28,.039),(.378,1.608,.036),(.573,1.72,.038),(.923,1.725,.05)]),.031,rubber,9)
for x,r,m in [(.937,.043,brass),(.976,.051,iron),(1.016,.039,brass)]:disk((x,1.724,.054),X,r,.042,m,12)
# Service lead suspended across overhead pipes
for j in range(3):
 curve([(-1.69+3.402*t,3.157+.224*sin(t*pi*2)+j*.067,2.505+.071*j-.342*sin(t*pi)) for t in [k/32 for k in range(33)]],.016,rubber)
# Hanging filament inspection light
p=V((-1.024,3.116,1.9))
curve([p+Z*.133,p+Z*.388,p+Z*.627+Y*.051,p+Z*.814+Y*.08],.015,rubber)
disk(p,Z,.065,.216,amber,20,.012)
for h in [-.124,.124]:disk(p+Z*h,Z,.096,.028,iron,32,.006)
disk(p+.164*Z,Z,.061,.072,rubber,24,.01)
ring(p,Z,.089,.005,iron,24)
for j in range(8):
 v=.088*(cos(tau*j/8)*X+sin(tau*j/8)*Y)
 pipe(p+v+Z*.124,p+v-Z*.124,.005,iron,6)

# Shift log hanging from the hydraulic panel
p=V((-1.408,2.552,1.378))
box(p,(.033,.323,.416),brass,.008)
box(p+.019*X,(.009,.295,.392),paper,.003)
box(p+.034*X+.185*Z,(.033,.108,.039),steel,.005)
label(p+.027*X+.139*Z,X,'BALLAST LOG',.043,iron)
label(p+.027*X+.098*Z,X,'26/12     SHIFT  C',.022,iron,mono)
for j in range(7):
 box(p+.025*X+(.067-j*.032)*Z,(.002,.261,.0015),alloy,0)
 if j<5:label(p+.027*X+(.052-j*.032)*Z,X,['00:00   0433   OK','00:30   0457   OK','01:00   0491   OK','01:30   0501   OK','01:47   0522   !!'][j],.021,iron if j<4 else red,mono)
for y in [-1.476,1.49]:
 for h in [1.26,1.857]:
  box((-1.441,y,h),(.217,.109,.076),iron,.016)
 pipe((-1.329,y,1.26),(-1.329,y,1.857),.029,steel)
 disk((-1.329,y,1.559),Z,.036,.396,rubber,18)
# Telephone handset & spiral
y=1.951
for z in [1.265,1.517]:
 box((-1.406,y,z),(.121,.165,.123),black,.029)
 disk((-1.417,y,z),X,.075,.112,rubber,22,.008)
box((-1.332,y,1.398),(.067,.083,.32),rubber,.016)
curve([(-1.335+.019*sin(t*31*tau),y+.676*t,-.463*sin(t*pi)+1.203+.023*cos(t*31*tau)) for t in [i/260 for i in range(261)]],.007,black,6)
for h in [-.18,.18]:
 pipe((-1.572,1.479,1.56+h),(-1.327,1.479,1.56+h),.02,steel)
# Colored locking seals
for y in [-2.23,.746,2.235]:
 for k in range(5):
  disk((1.898,y-.04+k*.03,.859),Y,.027,.029,black if k%2==0 else tape,16)


