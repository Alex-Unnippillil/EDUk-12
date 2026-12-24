"""Island of lanterns. Rebuild with Blender 4.3.2 from the repository root.

blender --background --factory-startup --python-exit-code 1 --python game/village/art/build_village.py

The earth, paths, buildings and trees share vertex paint and baked occlusion.
The local X/Y ground plane maps to Godot X/-Z. The windmill has a real pivot.
The shape utilities are adapted from tools/make_shore.py.
"""
import math
import random
from pathlib import Path

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

rng = random.Random(887)
u, pick = rng.uniform, rng.choice
cos, sin, tau = math.cos, math.sin, math.tau
bpy.ops.wm.read_factory_settings(use_empty=True)
out = Path(__file__).resolve().parent / 'village.glb'
out.parent.mkdir(parents=True, exist_ok=True)
verts, faces, colors, glowing, smooth = [], [], [], [], []
batches = {'Island': []}
batch = 'Island'
lamps = []


def rgb(hexcode, gain=1):
    channels = [int(hexcode[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(min(1, ((v + 0.055) / 1.055) ** 2.4 * gain) for v in channels) + (1,)


def face(ids, soft=True, glow=False):
    batches[batch].append(len(faces))
    faces.append(ids)
    glowing.append(int(glow))
    smooth.append(soft)


def lathe(center, rings, color, n=8, scale=(1, 1, 1), axis=(0, 0, 1),
          soft=True, glow=False, lobes=0):
    """Rows run from base to crown. Each row is height, radius, light gain."""
    offset = len(verts)
    q = Vector(axis).to_track_quat('Z', 'Y') if tuple(axis) != (0, 0, 1) else None
    for j, (z, radius, gain) in enumerate(rings):
        for i in range(n):
            a = tau * i / n
            r = radius * (1 + lobes * cos(a * 6))
            local = Vector((r * cos(a) * scale[0], r * sin(a) * scale[1], z * scale[2]))
            verts.append(Vector(center) + (q @ local if q else local))
            colors.append(rgb(color, gain))
            if j:
                k = offset + n * j
                p, b = k + i, k + (i + 1) % n
                face((p - n, b - n, b, p), soft, glow)
    face(tuple(reversed(range(offset, offset + n))), soft, glow)
    face(tuple(range(len(verts) - n, len(verts))), soft, glow)


def oval(x, y, z, w, d, h, c, n=7, **kw):
    lathe((x, y, z), [(-.94, .32, .36), (-.38, .94, .62), (.32, 1, .95),
                      (.83, .62, 1.13), (1, .2, 1.18)], c, n, (w, d, h), **kw)


def rod(a, b, r, c, end=None, n=6, **kw):
    v = Vector(b) - Vector(a)
    lathe(a, [(0, r, .77), (v.length, end or r, 1.1)], c, n, axis=v, **kw)


def rock(x, y, z, size):
    oval(x, y, z, size, size * .79, size * u(.6, .94),
         pick(['8390a4', '697f94', '646488', '987c91', '67868b']), 6, soft=False)


def pine(x, y, z, h, c):
    rod((x, y, z), (x, y, z + h * .77), h * .043, '5c4354', h * .022, 5)
    for i in range(3):
        r = .205 - i * .038
        lathe((x, y, z + h * (.2 + i * .208)),
              [(0, r * .72, .42), (.035, r, .76), (.21, r * .43, 1),
               (.385, .008, 1.31)], c, 7, (h, h, h))


def flower(x, y, z, size, c):
    for i in range(5):
        a = tau * i / 5
        lathe((x, y, z), [(0, size * .1, .8), (size * .66, size * .41, 1.2),
                          (size, size * .15, 1.4)], c, 4, axis=(cos(a), sin(a), .8))
    rod((x, y, z), (x, y, z + size * .66), size * .23, 'ffdc67', n=5, glow=True)


def leaf(a, b, width, lift, color, fold=.35):
    """A ribbed, two-sided blade with a curved centre vein."""
    start, end = Vector(a), Vector(b)
    side = (end - start).cross(Vector((0, 0, 1))).normalized() * width
    mid = (start + end) * .5 + Vector((0, 0, lift))
    base = len(verts)
    verts.extend([start, mid - side, mid + Vector((0, 0, width * fold)), mid + side, end])
    colors.extend(rgb(color, v) for v in (.5, .87, 1.28, .79, 1.17))
    for ids in [(0, 1, 2), (0, 2, 3), (2, 1, 4), (2, 4, 3)]:
        # Closed underside, with its own low centre to preserve front normals.
        face(tuple(base + j for j in reversed(ids)), False)
    verts.append(mid - Vector((0, 0, width * .28)))
    colors.append(rgb(color, .39))
    for ids in [(0, 1, 5), (0, 5, 3), (5, 1, 4), (5, 4, 3)]:
        face(tuple(base + j for j in ids), False)



wood, beam, honey, milk = 'a95132', '663446', 'ffb327', 'fff0c3'
pivots = {}


def group(name, pivot=(0, 0, 0)):
    global batch
    batch = name
    batches.setdefault(name, [])
    pivots[name] = Vector(pivot)


def tile(x, y, z, w, d, c, n=12):
    # Projected ground decals use opaque geometry and graded baked edges.
    k = len(verts)
    for i in range(n):
        a = tau*i/n
        verts.append(Vector((x+w*cos(a), y+d*sin(a), z)))
        colors.append(rgb(c, .78))
    verts.append(Vector((x, y, z)))
    colors.append(rgb(c, 1.16))
    for i in range(n):
        face((k+i, k+(i+1)%n, k+n))


def box(x, y, z, w, d, h, color, angle=0, pitch=0):
    k = len(verts)
    for sign in [-1, 1]:
        for xx, yy in [(-w,-d), (w,-d), (w,d), (-w,d)]:
            a = xx*cos(angle)-yy*sin(angle)
            b = xx*sin(angle)+yy*cos(angle)
            verts.append(Vector((x+a*.5, y+b*.5, z+sign*h*.5 + pitch*xx*.5)))
            colors.append(rgb(color, .56 if sign<0 else 1.15))
    for f in [(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]:
        face(tuple(k+i for i in f),False)


def tree(x,y,z,h,c,top='93c845'):
    rod((x,y,z), (x,y,z+h*.78), h*.10, '764142', h*.045, 7)
    for sign in [-1,1]:
        rod((x,y,z+h*.31),(x+sign*.23*h,y-.05*h,z+h*.63),.06*h,'a5553f',.024*h)
    for i in range(3):
        a = i*tau/3-.43
        oval(x+.19*h*cos(a), y+.15*h*sin(a), z+h*(.63+.026*i), .26*h,.26*h,.21*h,c,7)
    oval(x,y,z+.79*h,.29*h,.27*h,.26*h,top,8)


def light(x,y,h=1.65):
    tile(x,y,.092,.39,.33,'718941')
    rod((x,y,0),(x,y,h),.085,beam,.045)
    rod((x,y,.04),(x,y,.39),.15,wood,.091)
    rod((x,y,h-.09),(x,y,h),.19,'ce6b35')
    lathe((x,y,h),[(0,.13,1),(.22,.20,1.2),(.37,.14,1.4)],'ffe06e',7,glow=True)
    lathe((x,y,h+.38),[(0,.247,.67),(.13,.104,1),(.19,.046,1.1)],beam,7)
    lamps.append((Vector((x,y,h+.22)),1.5))


# A rounded green bluff with multiple courses of sandstone, grass and moss.
lathe((0,1.35,0),[(-1.08,.995,.38),(-.34,1.012,.78),(-.12,1,.96)],
      'a56354',56,(14.6,9,1))
lathe((0,1.35,0),[(-.23,1,.58),(-.12,1.02,1),(0,1,1.05),(.01,.975,1.08)],
      '98d572',56,(14.6,9,1))
for idx, (x,y) in enumerate([(0,-6.28),(-9.75,0),(0,6.1),(9.75,0),(-6.66,4.35),(6.66,4.35)]):
    # Winding paths are ribbons with tapered borders and a warm centre stripe.
    angle = math.atan2(y,x)
    length = math.hypot(x,y)
    normal = Vector((-sin(angle),cos(angle),0))
    stones = []
    start = len(verts)
    for i in range(13):
        t = i/12
        shift = .37*sin(6.283*t) * (1 if idx%2 else -1)
        centre = Vector((x*t,y*t,.026+.005*idx))+normal*shift
        for j, offset in enumerate([-1,-.85,.0,.85,1.0]):
            verts.append(centre+normal*offset*(1+.15*cos(9*t)))
            colors.append(rgb(['b4d575','f2c793','ffe6b2','ffd48c','b3ce74'][j],u(.95,1.08)))
            if j>0 and i>0:
                k = start+i*5+j
                face((k-6,k-1,k,k-5))
        if 3<i<10 and length*t>2.35:
            for _ in range(2):
                pos = centre + normal*u(-.73,.73)
                stones.append((pos.x,pos.y,.057,u(.06,.19),u(.05,.10),pick(["fff2bc","d6a665"]),6))
    for stone in stones:
        tile(*stone)
    tile(x,y,.066,1.33,1.29,'c58247',18)
    tile(x,y,.071,1.22,1.18,'ffe095',18)

# The plaza is a sun mosaic edged by a ring of stepping stones.
for i, (r, c) in enumerate([(2.53,'ca854e'), (2.41,'ffde97'), (1.91,'cb9258'),
                            (1.81,'ffd179'),(1.63,'f9e2ab')]):
    tile(0,0,.061+i*.004,r,r,c,36)
for i in range(20):
    a = i*tau/20
    box(cos(a)*2.15, sin(a)*2.15,.083,.36,.59,.021,['f6ba70','ef9b55'][i%2],a)
for i in range(8):
    a = i*tau/8
    k=len(verts)
    for r,b in [(.73,a-.28),(1.54,a),(.73,a+.28),(.41,a)]:
        verts.append(Vector((r*cos(b),r*sin(b),.092)))
        colors.append(rgb(['ff8b37','ffb539'][i%2]))
    face((k,k+1,k+2,k+3))
tile(0,0,.105,.67,.67,'e57834')
tile(0,0,.11,.53,.53,'ffcc2d')

# An over-water jetty with lashing, brass caps and lamps.
for i in range(12):
    box(0,-7.23-i*.26,.057,2.94+u(-.06,.06),.245,.17,pick(['d58742','e9ae63','cf7940']))
for s in [-1,1]:
    for j in range(3):
        y=-7.46-1.18*j
        rod((1.42*s,y,-.77),(1.42*s,y,.51),.13,wood,n=8)
        rod((1.42*s,y,.45),(1.42*s,y,.55),.14,honey,n=8)
        if j<2:
            for sign in [-1,1]:
                rod((1.42*s,y-.59,.255),(1.42*s,y-.59+.59*sign,.44),.033,'fae2a2')
    light(s*1.61,-6.97,1.25)


def cottage(x,y,roof,cap,body,angle,mode):
    first = len(verts)
    def window(a):
        def p(r,h=1.33,t=0):
            return (x+r*sin(a)+t*cos(a),y-r*cos(a)+t*sin(a),h)
        for r,w,c in [(1.44,.433,beam),(1.54,.38,wood),(1.62,.30,'ffca48')]:
            rod(p(r-.12),p(r),w,c,n=12,glow=c=='ffca48')
        rod(p(1.635,1.02),p(1.635,1.64),.033,beam, n=4)
        rod(p(1.636,t=-.3),p(1.636,t=.3),.031,beam,n=4)
        rod(p(1.59,.86,-.47),p(1.59,.86,.47),.064,wood)
    tile(x,y,.076,2.07,1.97,'66943d',20)
    lathe((x,y,0),[(0,1.52,.56),(.27,1.61,1),(.36,1.51,1.11)],wood,16)
    lathe((x,y,0),[(.31,1.46,.63),(.83,1.52,1.04),(1.84,1.47,1.05),
                   (2.29,1.42,.54)],body,16)
    window(-.87)
    window(.87)
    for r,z,c in [(.61,-1.43,beam),(.52,-1.5,roof),(.446,-1.56,wood)]:
        lathe((x,y+z,.21),[(0,r,.65),(.98,r,.94),(1.24,r*.78,1.16),(1.4,.07,1)],
              c,12,(1,.31,1))
    for s in [-1,1]:
        rod((x+.17*s,y-1.69,.34),(x+.17*s,y-1.69,1.21),.018,beam,n=4)
    rod((x+.29,y-1.64,.77),(x+.29,y-1.745,.77),.067,honey)
    rod((x,y-1.66,1.17),(x,y-1.72,1.17),.17,'fff797',n=10,glow=True)
    for i in range(2):
        oval(x,y-1.72-i*.27,.18-i*.095,.74,.39,.13,'fcbc69',9)
    rod((x,y,2.05),(x,y,2.23),1.68,beam,n=18)
    for layer,(z,r,c) in enumerate([(2.18,1.94,roof),(2.88,1.52,cap)]):
        lathe((x,y,z),[(0,r*.83,.57),(.089,r,.76),(.26,r*.95,1.09),
              (.81,r*.53,1.24),(1.19,.137,1.39)],c,28,lobes=.052)
        for i in range(14):
            a=tau*(i+.5*layer)/14
            leaf((x+.10*cos(a),y+.10*sin(a),z+1.187),
                 (x+r*1.061*cos(a),y+r*1.061*sin(a),z+.048),r*.19,.20,c)
    if mode=='grove':
        # Oversized open storybook mounted above the door.
        for s in [-1,1]:
            box(x+.37*s,y-1.68,2.22,.785,.21,.98,roof,angle=.21*s)
            box(x+.36*s,y-1.78,2.22,.687,.15,.84,milk,angle=.21*s)
            for j in range(3):
                box(x+.37*s,y-1.869,2.45-.18*j,.41,.033,.043,'ce8e5a',angle=.21*s)
        rod((x,y,3.95),(x,y,4.63),.084,beam)
        for i in range(3):
            a=i*tau/3
            leaf((x,y,4.42),(x+.67*cos(a),y+.65*sin(a),4.66),.26,.24,'a2d84a')
    if mode=='safari':
        # The hut is a smiling tiger cub with round ears and a paw-shaped finial.
        for s in [-1,1]:
            for dy,w,c in [(.0,.538,beam),(-.19,.396,'ff9f61'),(-.29,.273,'f16353')]:
                oval(x+s*.98,y+dy,3.69,w,w*.49,w,c,9)
            oval(x+.42*s,y-1.32,3.27,.128,.15,.156,beam)
            oval(x+.212*s,y-1.61,2.99,.26,.17,.178,milk)
        oval(x,y-1.769,3.09,.125,.055,.089,beam)
    if mode=='pier':
        for j in range(8):
            a=tau*j/8
            oval(x+1.91*cos(a),y+1.91*sin(a),2.27,.22,.21,.21,
                 [honey,'1ce9c6','ff79a7','1ce9c6'][j%4])
        rod((x,y,4),(x,y,5.03),.069,wood)
        for i,c in enumerate(['ff8465','43f7c9','ff8465']):
            oval(x,y,4.21+.33*i,.20,.18,.18,c)
    if mode=='lily':
        for j in range(8):
            a=tau*j/8
            leaf((x,y,4),(x+.89*cos(a),y+.89*sin(a),4.42),.31,.22,'ffa0b5')
        oval(x,y,4.4,.31,.31,.27,honey)
    # Slight inward yaw keeps every entrance visible from the plaza.
    for v in verts[first:]:
        a, b = v.x-x, v.y-y
        v.x,v.y=x+a*cos(angle)-b*sin(angle),y+a*sin(angle)+b*cos(angle)


group('BookNook')
cottage(-7.73,7.07,'338fc0','7de2da','ffe8af',.28,'grove')
group('TigerDen')
cottage(7.73,7.07,'e56546','ffaf55','ffd794',-.28,'safari')
group('PatternHall')
cottage(-12.06,1.41,'b761b4','ffa6b2','ffe6b2',.79,'pier')
group('LotusHouse')
cottage(12.06,1.41,'2ca590','b2d650','fbd792',-.79,'lily')

# Clover mill and a rotating four-petal wind wheel.
group('CloverMill')
tile(0,8.89,.074,2.03,1.97,'6c913e',18)
lathe((0,8.89,0),[(0,1.62,.6),(.32,1.76,1.1),(.41,1.54,1)],wood,18)
lathe((0,8.89,.37),[(0,1.56,.68),(1.05,1.34,1),(3.34,1.11,1),(3.51,1.06,.56)],
      'ffe6ad',18)
for h,r,c in [(2.11,1.37,wood),(3.63,1.37,beam)]:
    rod((0,8.89,h),(0,8.89,h+.14),r,c,n=16)
lathe((0,8.89,3.78),[(0,1.54,.63),(.13,1.61,1),(.61,1.195,1.11),(1.71,.055,1.25)],
      'f55c72',24,lobes=.051)
rod((0,8.89,5.43),(0,8.89,5.97),.048,wood)
oval(0,8.89,5.59,.19,.18,.17,honey)
box(.36,8.89,5.86,.64,.059,.31,'50d7cd')
for r,c,b in [(.58,beam,7.49),(.49,'148692',7.38)]:
    lathe((0,b,.21),[(0,r,.56),(.95,r,1.02),(1.27,r*.73,1.17),(1.45,.076,1.4)],c,12,(1,.52,1))
rod((0,7.17,1.21),(0,7.11,1.21),.191,honey,n=10,glow=True)
for i in range(3):
    oval(0,7.07-i*.19,.21-i*.062,.73,.31,.088,'eea75e')
for sign in [-1,1]:
    rod((sign,8.14,1.36),(sign,7.83,1.36),.315,wood,n=10)
    rod((sign,7.87,1.36),(sign,7.78,1.36),.24,honey,n=10,glow=True)
rod((0,8.11,3.37),(0,7.16,3.37),.19,wood)
group('Wheel',(0,7.12,3.37))
for i in range(4):
    a=tau*(i+.17)/4
    def ray(length, width=0):
        return (length*cos(a)-width*sin(a),7.12,3.37+length*sin(a)+width*cos(a))
    rod(ray(.09),ray(1.91),.067,beam)
    for j in range(5):
        length=.56+.283*j
        w=.127+.045*j
        rod(ray(length,-w),ray(length,w),.168,[milk,'29bbb1'][j%2],n=7)
rod((0,7.19,3.37),(0,6.94,3.37),.32,'d34837',n=12)
rod((0,6.98,3.37),(0,6.87,3.37),.209,honey,n=12,glow=True)

# Parallax layers of forest and hills on the opposite shore.
group('Evergreen')
for i in range(24):
    x=(i-11.5)*2.4
    oval(x,17.45,-1.1,3.4,3.3,u(3.2,8.75),'368cb9',8)
    oval(x,13.9,-.66,2.9,2.35,u(1.52,3.6),'1d8270',8)
    pine(x+u(-.8,.8),12.9,.37,u(3.8,7.9),pick(['156560','1f8071','246f89']))
for sign in [-1,1]:
    for i in range(6):
        x,y = sign*(15+u(0,1.5)),i*2.7-3.8
        oval(x,y,-.81,2.39,2.5,1.77,'59a347')
        pine(x,y,.42,u(2.7,6.2),'238b6a')
    for x,y,h in [(2.9,8.59,4.7),(5.7,8.4,3.4),(10.1,5.49,4.2),
                  (10.7,3.9,3.1),(11.9,-1.74,3.08),(10.58,-3.39,2.7)]:
        tree(sign*x,y,0,h,'319f77' if x<6 else '66b45b','ff99ac' if abs(x-5.7)<.2 else '9cd35f')
        tile(sign*x,y,.065,h*.33,h*.224,'72a535')
    for x,y in [(2.1,6.98),(4.44,6.72),(9.28,3.74),(12.5,3.97),(6.16,8.09)]:
        pine(sign*x,y,-.1,u(1.97,3.78),pick(['168467','198563','1d7b79']))
    for x,y in [(1.47,5.65),(6.98,2.74),(9.97,-1.74)]:
        light(sign*x,y,1.34)
    for start,end in [((1.83,5.7),(4.6,5.55)),((3,-6.23),(6.38,-5.26)),
                      ((8.34,3.53),(9.61,1.51))]:
        for j in range(5):
            t=j/4
            x=sign*(start[0]+t*(end[0]-start[0]))
            y=start[1]+t*(end[1]-start[1])
            if j:
                rod((px,py,.335),(x,y,.335),.075,'bc7644')
            rod((x,y,0),(x,y,.59),.097,wood)
            rod((x,y,.59),(x,y,.70),.109,'ffb957')
            px,py=x,y

# Flowers, moss, boulders, reeds and lily beds.
group('Blossoms')
for s in [-1,1]:
    for i in range(21):
        a=(i+.3)*math.pi/21
        x,y = s*14.11*sin(a),1.35+8.94*cos(a)
        if abs(x)<2.23:
            continue
        if y < -1.6 or y>6:
            oval(x,y,-.12,u(.45,.84),u(.52,.83),u(.43,.75),
                 pick(['717d9d','8099a1','736e89','a37c7c']),6)
        if i%2:
            oval(x*.95,y*.93,.057,.76,.84,u(.39,.73),'489e49',7)
    for x,y in [(2.33,-7.77),(4.71,-7.28),(6.66,-7.49),(8.53,-6.57),
                (10.84,-5.58),(12.12,-5.01),(13.14,-3.69),(14.31,-3.21)]:
        r=u(.37,.72)
        lathe((s*x,y,-.59),[(0,r,.66),(.098,r*.95,1.11),(.112,r*.24,1.3)],'6ac046',12)
        if r>.48:
            flower(s*x,y,-.46,r*.56,pick(['ffbbad','fff8bd','ff8ac8']))
    for x,y,r in [(3.07,6.46,1.1),(5.26,6.27,1.31),(8.89,4.39,1.11),
                  (10.74,2.58,1.27),(1.62,-6.35,.78),(5.24,-5.97,1.01),
                  (9.76,-3.17,.81),(10.74,-.42,.82),(3.93,-3.66,.64)]:
        for j in range(3):
            dx = x+u(-.51,.51)
            dy = y+u(-.49,.49)
            oval(s*dx,dy,.125,r*.56,r*.56,r*u(.35,.72),pick(['409739','5fa440','97c643']),6)
        for j in range(4):
            dx,dy = x+.44*j-.67,y-.62
            for k in range(4):
                a=k*tau/4+u(-.3,.3)
                leaf((s*dx,dy,.06),(s*dx+.43*cos(a),dy+.47*sin(a),u(.23,.69)),.122,.109,
                     pick(['9ac546','62b643','4ea946']))
            if j%2:
                flower(s*dx,dy,.436,.212,pick(['ff7979','ffd557','ffc8df','fff6bc']))
    for j in range(75):
        x,y=s*u(.4,10.6),u(-5.76,5.76)
        if x*x+y*y<8 or abs(y)<.95 or abs(x)<1.2 or abs(abs(x)*.65-y)<1.34:
            continue
        for k in range(3):
            leaf((x,y,.02),(x+.16*(k-1),y+.07,.14+u(0,.16)),.045,.034,
                 pick(['aad048','77b741','b4d956']))
        if j%5==0:
            oval(x,y,.19,.095,.09,.085,'fff8ad',4)


# Spring fair. Curved garlands have little felt flags and honey-coloured lights.
group('Fair')
for side in [-1,1]:
    def canopy(t):
        return Vector((side*(1.63+4.49*t),6.41+.31*t,2.79-.58*sin(t*math.pi)))
    for i in range(10):
        p=canopy(i/10)
        q=canopy((i+1)/10)
        rod(p,q,.025,'975944',n=4)
        mid=(p+q)*.5
        if i%2:
            rod(mid,mid-Vector((0,0,.104)),.021,beam,n=4)
            oval(mid.x,mid.y,mid.z-.15,.092,.088,.106,'ffd972',5,glow=True)
        else:
            k=len(verts)
            for v,m in [(.14,0),(.86,0),(.5,-.36)]:
                verts.append(p+(q-p)*v+Vector((0,0,m)))
                colors.append(rgb(['ff80a1','29b2ba','ffbf49','f28867','64d3ac'][i//2],1.22))
            face((k,k+1,k+2),False)
            face((k+2,k+1,k),False)
    rod(canopy(0),Vector((side*1.63,6.41,.03)),.063,'ba7645',n=6)
    oval(*canopy(0),.124,.124,.119,'ffca4b',6)
    for x,y,h in [(2.9,8.59,4.7),(5.7,8.4,3.4),(10.1,5.49,4.2)]:
        for j in range(6):
            a = j*2.411
            v = .26*cos(a)
            z = .73 + .17*sin(a)
            depth = math.sqrt(max(.011,.12-v*v-(z-.79)**2))
            oval(side*(x+h*v),y-h*depth,z*h,h*.036,h*.036,h*.037,
                 ['fe8069','ffb937','ff998e'][j%3],5)
    for j in range(12):
        x=side*(1.36+.74*j)
        y=-5.95+.028*x*x+.082*abs(x)
        for i in range(2):
            offset = .09*i
            oval(x+offset,y+offset,.115,.079,.067,.081,
                 pick(['f88c90','fff2bc','ffaf45']),4)

# A tiny allotment, with bright carrot tops and pegged corners.
x,y=-7.23,-3.22
box(x,y,.193,1.67,1.12,.238,'915748')
for side in [-1,1]:
    box(x,y+side*.55,.22,1.8,.121,.346,'cd7950')
    box(x+side*.84,y,.22,.126,1.19,.346,'eda269')
    for sign in [-1,1]:
        rod((x+side*.83,y+sign*.551,0),(x+side*.83,y+sign*.551,.46),.072,wood,n=5)
for i in range(6):
    xx=x+.525*(i%3-1)
    yy=y+(.2 if i<3 else -.224)
    oval(xx,yy,.389,.181,.181,.239,'ff8534',7)
    for a in [-1,0,1]:
        leaf((xx,yy,.582),(xx+.217*a,yy+.017*a,.942-.079*abs(a)),.104,.083,'6ad253')

# Maple keeps jars of amber honey next to a miniature skep.
x,y=7.48,-3.35
box(x,y,.266,1.78,.925,.448,'b66740')
box(x,y,.511,1.903,.957,.119,'ffc16b')
for j in range(5):
    z=.583+j*.18
    r=.448-j*j*.014
    lathe((x+.28,y,z),[(0,r*.85,.57),(.039,r,.97),(.173,r*.98,1.06),(.222,r*.84,1)],'ffb939',12)
rod((x+.28,y-.433,.81),(x+.28,y-.468,.81),.14,beam,n=8)
for i in range(2):
    xx=x-.48
    yy=y+.24-.46*i
    lathe((xx,yy,.566),[(0,.153,.77),(.051,.219,1),(.269,.218,1.05),(.31,.164,1)],'ef8530',9)
    rod((xx,yy,.856),(xx,yy,.926),.201,'fff3c2',n=9)
    rod((xx,yy,.926),(xx,yy,.954),.146,'d76338',n=9)
    if i==1:
        oval(xx,yy-.217,.709,.073,.018,.072,'ffdf69',6)

# A line of very small mushrooms and white daisies at the bend in the lanes.
for x,y in [(-8.1,-1.76),(-2.84,2.91),(8.89,-1.49),(2.53,-5.42),(-2.72,-5.38)]:
    for j in range(2):
        xx=x+.37*j
        zz=.28+.132*j
        rod((xx,y,.034),(xx,y,zz),.073,'ffebcc',.05,n=6)
        lathe((xx,y,zz),[(0,.238,.59),(.043,.241,.8),(.161,.159,1.22),(.2,.046,1.28)],'f76460',9)
        oval(xx-.067,y-.158,zz+.124,.053,.045,.045,'fff7cf',5)
        oval(xx+.106,y-.084,zz+.153,.044,.044,.036,'fff7cf',5)
    flower(x-.29,y-.12,.181,.186,'ffefb4')


def bake_light():
    """Offline short-range occlusion, warm lamp spill and cool aerial perspective."""
    surface = bpy.data.meshes.new('Occlusion')
    surface.from_pydata(verts, [], faces)
    surface.update()
    tree = BVHTree.FromPolygons(verts, faces)
    samples = [Vector((cos(i * 2.39996) * math.sqrt(1 - h*h),
                       sin(i * 2.39996) * math.sqrt(1 - h*h), h))
               for i in range(14) for h in [(i + .5) / 7 - 1]]
    emitters = {idx for f, lit in zip(faces, glowing) if lit for idx in f}
    for i, vertex in enumerate(surface.vertices):
        if i in emitters or (0.015 <= vertex.co.z < 0.13):
            continue
        p, normal = vertex.co, vertex.normal
        # Start just beyond the surface. Only geometry on the outside can occlude.
        origin = p + .018 * normal
        hits, count = 0, 0
        for sample in samples:
            if normal.dot(sample) <= .12:
                continue
            count += 1
            dist = tree.ray_cast(origin, sample, .84)[3]
            if dist is not None:
                hits += 1 - dist / .84
        shade = hits / max(1, count)
        haze = min(.56, max(0, (p.y - 10.54) * .11))
        spill = 0
        for lamp, reach in lamps:
            vec = lamp - p
            if vec.length_squared < reach ** 2:
                spill += (1 - vec.length / reach)**2 * (.4 + .6 * max(0, normal.dot(vec.normalized())))
        color = colors[i]
        result = []
        for c, dim, warm, mist in zip(color, (.78, .73, .46), (.69, .275, .037), (.091, .29, .54)):
            base = c * (1 - shade * dim) + spill * warm
            result.append(min(1, base * (1 - haze) + mist * haze))
        colors[i] = tuple(result) + (1,)
    bpy.data.meshes.remove(surface)


bake_light()
materials = []
for glow in (False, True):
    mat = bpy.data.materials.new('HoneyLight' if glow else 'Paint')
    mat.use_nodes = True
    mat.use_backface_culling = True
    shader = mat.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Roughness'].default_value = .91
    paint = mat.node_tree.nodes.new('ShaderNodeVertexColor')
    paint.layer_name = 'Paint'
    mat.node_tree.links.new(paint.outputs['Color'], shader.inputs['Base Color'])
    if glow:
        shader.inputs['Emission Color'].default_value = rgb('ffac31')
        shader.inputs['Emission Strength'].default_value = .91
    materials.append(mat)
triangles = 0
for name, selection in batches.items():
    ids = sorted({j for i in selection for j in faces[i]})
    index = {j: k for k, j in enumerate(ids)}
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([verts[i] - pivots.get(name, Vector()) for i in ids], [], [[index[j] for j in faces[i]] for i in selection])
    mesh.update()
    col = mesh.color_attributes.new(name='Paint', type='FLOAT_COLOR', domain='POINT')
    for item, idx in zip(col.data, ids):
        item.color = colors[idx]
    for mat in materials:
        mesh.materials.append(mat)
    for polygon, i in zip(mesh.polygons, selection):
        polygon.material_index = glowing[i]
        polygon.use_smooth = smooth[i]
    obj = bpy.data.objects.new(name, mesh)
    obj.location = pivots.get(name, Vector())
    bpy.context.collection.objects.link(obj)
    mesh.calc_loop_triangles()
    triangles += len(mesh.loop_triangles)
    print(name, 'triangles:', len(mesh.loop_triangles))
print('Total village triangles:', triangles)
assert triangles < 64000, 'Check mobile scene budget'
bpy.ops.export_scene.gltf(filepath=str(out), export_format='GLB', export_yup=True,
                          export_cameras=False, export_lights=False)
