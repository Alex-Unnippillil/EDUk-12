"""Bake a shared dollhouse shell and six sets of furnishings. Blender 4.3.
blender -b -t 3 --factory-startup --python-exit-code 1 -P game/festival/art/build_rooms.py
Author in world space with Y up, +Z toward the player. Single vertex-painted
mesh per layer. Indirect shadow and lamplight are baked at the vertices.
"""
import sys
from pathlib import Path
from math import cos, sin, tau, pi
from random import Random
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import bpy
OUT=Path(__file__).resolve().parent
sys.path.insert(0,str(OUT.parents[1]/'village/art'))
from build_friends import Piece, parts, xyz

WOOD='b65d37'
LIGHT='ffb45f'
DARK='603543'
MILK='fff1ce'
PAL=['278cc0','df5b94','ed723e','39aa81','7051ab','ce494a']
PALE=['94e6ee','ffb5d3','ffce70','9de8a0','c4a9ff','ffc063']
BERRY='ee4d6f'
LEAF='19946c'
TEAL='159a98'
HONEY='ffb326'
BLUE='24476e'
GOLD='ffde5b'
CANDY=['fa6377','ffa438','55c49c','52bbd5','9052ad','ffe78d']
rng=Random(198)
side=(-1,1)


def start(label):
    global scene,lamps,ball
    bpy.ops.wm.read_factory_settings(use_empty=True)
    parts.clear()
    scene=Piece(label,(0,0,0))
    ball=scene.ball
    lamps=[]


def box(x,y,z,w,h,d,c,bevel=.04,a=0):
    r=min(w*.24,h*.24,d*.24,bevel)
    loops=[]
    for height,border,level in [(-h/2,r,.58),(-h/2+r,0,.79),(h/2-r,0,.98),(h/2,r,1.09)]:
        l=w/2-border
        f=d/2-border
        k=min(.5*r,l*.3,f*.3)
        loop=[]
        for u,v in [(l-k,f),(l,f-k),(l,-f+k),(l-k,-f),(-l+k,-f),(-l,-f+k),(-l,f-k),(-l+k,f)]:
            loop.append(Vector((x+cos(a)*u-sin(a)*v,y+height,z+sin(a)*u+cos(a)*v)))
        loops.append((loop,c,level))
    scene.loft(loops)


def rod(start,end,r,c,n=8):
    scene.tube([start,end],[r,r],c,n)


def disk(x,y,z,r,h,c,n=16,ratio=1):
    scene.loft([([Vector((x+r*s*cos(tau*i/n),y+t*h,z+ratio*r*s*sin(tau*i/n))) for i in range(n)],c,m)
                for t,s,m in [(-.5,.92,.62),(-.34,1,.82),(.32,1,1),(.5,.91,1.14)]])


def hoop(x,y,z,r,b,c,n=24):
    scene.tube([(x+r*cos(tau*j/n),y+r*sin(tau*j/n),z) for j in range(n+1)],[b]*(n+1),c,7)


def plant(x,y,z,s=1,flower=True):
    disk(x,y+.25*s,z,.39*s,.5*s,'db663f',10)
    disk(x,y+.5*s,z,.46*s,.13*s,'ffe0a1',10)
    disk(x,y+.57*s,z,.38*s,.04*s,'723f3e',10)
    for i in range(7):
        a=i*2.39
        ball((x+s*.31*sin(a),y+s*(.87+.144*cos(i)),z+.151*s*cos(a)),(.2*s,.454*s,.12*s),
             ['0b8869','77c948','24a781'][i%3],8,5,(.42*cos(a),0,-.78*sin(a)))
    if flower:
        for i in range(5):
            a=i*tau/5
            ball((x+.175*s*cos(a),y+s*(1.29+.175*sin(a)),z+.056*s),(.142*s,.142*s,.092*s),BERRY,8,5)
        ball((x,y+s*1.29,z+.16*s),.123*s,GOLD,9,5)


def light(x,y,z):
    disk(x,y-.28,z,.32,.115,DARK,10)
    disk(x,y+.28,z,.32,.14,WOOD,10)
    ball((x,y,z),(.328,.32,.328),'ffdd80',10,6,light=1.8)
    for s in side:
        rod((x+s*.19,y-.26,z+.217),(x+s*.19,y+.26,z+.217),.024,'c46527',6)
    lamps.append(xyz((x,y,z)))


def export(filename):
    # Sample short occlusion rays around each vertex. Keep hard edges on planks.
    tree=BVHTree.FromPolygons(scene.points,scene.faces)
    directions=[Vector((cos(i*2.4),sin(i*2.4),.1+(i%4)*.4)).normalized() for i in range(10)]
    for idx,p in enumerate(scene.points):
        shade=0
        for ray in directions:
            hit=tree.ray_cast(p+.022*ray,ray,.58)[3]
            if hit is not None:
                shade+=.047*(1-hit/.58)
        gain=sum(max(0,1-(p-source).length/2.22)**2 for source in lamps)
        scene.colors[idx]=tuple(min(1,c*(1-shade*m)+gain*w)
          for c,m,w in zip(scene.colors[idx],(.81,.87,.74),(.7,.33,.05)))+(1,)
    mat=bpy.data.materials.new('Baked enamel')
    mat.use_nodes=True
    mat.use_backface_culling=True
    shader=mat.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Roughness'].default_value=.84
    vc=mat.node_tree.nodes.new('ShaderNodeVertexColor')
    vc.layer_name='Paint'
    mat.node_tree.links.new(vc.outputs['Color'],shader.inputs['Base Color'])
    triangles=scene.finish(mat)
    mesh=scene.obj.data
    for poly in mesh.polygons:
        if len(poly.vertices)>7:
            poly.use_smooth=False
    print(filename,triangles,'triangles')
    assert triangles<44000
    bpy.ops.export_scene.gltf(filepath=str(OUT/(filename+'.glb')),export_format='GLB',
                              export_yup=True,export_cameras=False,export_lights=False)


def shell():
    start('Woodland lodge')
    # A cutaway cottage. Warm edge bevels catch the key light, even on mobile.
    box(0,-.38,0,15.8,.6,10.5,DARK,.16)
    for row in range(14):
        z=(row-6.5)*.726
        split=2.97*sin(2.324*row)
        for s in side:
            x=(7.7*s+split)*.5
            box(x,-.092,z,7.7-split*s-.018,.19,.722,rng.choice(['e29761','eea66a','e99c64','f3b777']),.025)
            for j in side:
                disk(split+.119*s,.005,z+.133*j,.028,.012,'874331',6)
    # Walnut and cream wainscoting.
    for i in range(-14,15):
        box(i*.54,2.62,-5.11,.544,5.32,.27,'ffe6ad' if i%2 else 'ffebb9')
        box(i*.54,.76,-4.935,.516,1.49,.15,WOOD if i%2 else 'c17549')
    for y in [.14,1.49,4.96,5.32]:
        box(0,y,-4.845,15.8,.193,.35,WOOD if y<2 else DARK)
    for s in side:
        box(s*7.72,1.5,0,.31,3,10.3,'ffd392')
        for i in range(11):
            box(7.48*s,.694,(i-5)*.932,.25,1.37,.9,'bc6a45')
        box(7.59*s,1.43,0,.54,.158,10.3,LIGHT)
        box(7.64*s,3,0,.51,.191,10.3,WOOD)
        for j in [-4.79,-1.27,2.1,4.92]:
            h=5.42 if j<0 else 3.45
            box(7.59*s,h/2,j,.47,h,.43,DARK)
            box(7.59*s,h-.1,j,.629,.18,.65,LIGHT)
        for x in [2.68,6.94]:
            box(s*x,2.64,-4.76,.3,5.29,.41,'8e4936')
            box(s*x,1.55,-4.73,.427,.255,.514,LIGHT)
        # Sconces and turned oak brackets.
        for x in [2.69,6.83]:
            rod((s*x,3.81,-4.84),(s*x,3.81,-4.02),.082,DARK)
            rod((s*x,3.81,-4.05),(s*x,3.45,-4.05),.035,HONEY)
            light(s*x,3.177,-4.05)
        light(7.12*s,2,-1.18)
        plant(s*6.28,.02,2.51,1.43)
        plant(s*6.9,.02,-2.19,.97,False)
    # Window inset, a crescent moon, hill silhouettes and twinkling sky.
    for i,r,c in [(0,2.06,DARK),(1,1.94,LIGHT),(2,1.79,'306799')]:
        rod((0,2.92,-5.03+i*.126),(0,2.92,-4.908+i*.126),r,c,48)
    ball((.62,3.69,-4.62),(.415,.415,.055),GOLD,16,9,light=1.63)
    ball((.78,3.79,-4.56),(.345,.345,.047),'306799',16,8)
    for i in range(23):
        x=rng.uniform(-1.56,1.56)
        y=rng.uniform(2.45,4.46)
        if x*x+(y-2.92)**2<2.76 and (x-.69)**2+(y-3.77)**2>.28:
            ball((x,y,-4.6),rng.uniform(.023,.045),'ffecad',7,4,light=1.65)
    for x,y in [(-.887,2.016),(.838,2.199),(-.018,1.81)]:
        ball((x,y,-4.584),(.746,.493,.099),'3798a5',13,7)
    for x in [-1,0,1]:
        h=1.73 if x==0 else 1.433
        box(x,2.92,-4.422,.093,h*2,.111,'995040')
    box(0,2.786,-4.42,3.61,.108,.13,WOOD)
    hoop(0,2.92,-4.39,1.798,.135,WOOD,40)
    box(0,1.366,-4.142,4.316,.208,.962,LIGHT)
    for s in side:
        plant(s*1.71,1.49,-4,.604,False)
        # Window seat and tufted pillows
        box(.68*s,.433,-3.977,1.369,.8,1.15,WOOD)
        ball((s*.686,.828,-3.876),(.806,.192,.674),'fff1c2',16,8)
        ball((s*.866,1.19,-3.797),(.401,.334,.174),[BERRY,TEAL][int(s==1)],13,8,(.19,0,.208*s))
    # Low front trim and entry mat.
    for s in side:
        box(s*4.69,.03,5.047,6.26,.21,.34,WOOD)
    disk(0,.052,4.41,1.68,.093,'693848',38,.386)
    disk(0,.111,4.41,1.51,.04,LIGHT,38,.364)
    export('cottage')


def book(x,y,z,c,a):
    box(x,y+.312,z,.174,.621,.43,c,a=a)
    for j in [0,.416]:
        box(x,y+.096+j,z+.224,.177,.039,.035,GOLD,a=a)


def parcel(x,y,z,c,s=.77):
    box(x,y+.342*s,z,s,s*.684,s*.762,c)
    box(x,y+.342*s,z,s*.173,s*.718,s*.781,MILK)
    box(x,y+.348*s,z,s*1.012,s*.133,s*.779,MILK)
    for d in side:
        ball((x+d*.123*s,y+.755*s,z),(.169*s,.093*s,.099*s),BERRY,8,6,(0,0,.35*d))


def pot(x,y,z,c,s=1):
    disk(x,y+.24*s,z,.277*s,.47*s,c,12)
    disk(x,y+.473*s,z,.282*s,.108*s,MILK,12)
    ball((x,y+.198*s,z+.253*s),(.138*s,.127*s,.052*s),GOLD,9,5)


def spool(x,y,z,c):
    for h in [.045,.532]:
        disk(x,y+h,z,.281,.085,WOOD,10)
    for j in range(4):
        disk(x,y+.121+j*.104,z,.224,.123,c,10)


def drum(x,y,z,c):
    disk(x,y+.385,z,.49,.754,c,12)
    for h in [.078,.71]:
        disk(x,y+h,z,.521,.096,HONEY,12)
    disk(x,y+.758,z,.466,.07,IVORY,12)
    for j in range(7):
        a=tau*j/7
        ball((x+.494*sin(a),y+.379,z+.494*cos(a)),.072,MILK,7,4)


def theme(k):
    start('Workshop')
    col,pale=PAL[k],PALE[k]
    # Woven rug. Offset rings and embroidered petal motifs.
    for i,(c,r) in enumerate([(DARK,3.655),(pale,3.572),(col,3.412),(pale,3.17),(col,3.124)]):
        disk(0,.03+i*.018,.33,r,.021,c,48,.727)
    for i in range(18):
        a=i*tau/18
        ball((3.25*cos(a),.113,.33+2.353*sin(a)),(.091,.027,.079),MILK,7,4)
    for j in range(8):
        a=tau*j/8
        ball((.632*sin(a),.133,.33+.622*cos(a)),(.362,.021,.63),pale,10,5,(0,a,0))
    disk(0,.165,.34,.412,.039,GOLD,20)
    for s in side:
        # Pleated fabric and scalloped valance.
        for j in range(4):
            x=s*(1.88+j*.15)
            ball((x,3.79,-4.316),(.208,1.178,.175),pale if j%2 else col,12,8,(0,0,s*.124),-.18)
            ball((x,2.108,-4.316),(.19,.677,.161),col,10,7,(0,0,-.177*s),.29)
        ball((s*2.129,2.612,-4.291),(.46,.154,.325),GOLD,14,7)
        # Different main furnishings per workshop.
        x=s*4.95
        if k==2 and s==-1:
            box(x,1.375,-4,3.077,2.754,1.55,'df6748',.19)
            box(x,2.923,-4,3.26,.43,1.85,'ffdeac')
            box(x,3.865,-4.27,1.215,1.685,.897,WOOD)
            box(x,1.402,-3.184,2.298,1.83,.21,DARK,.216)
            box(x,1.36,-3.061,1.899,1.485,.084,'703137')
            for j in range(5):
                xx=x+.279*(j-2)
                ball((xx,.986,-2.99),(.217,.45+.178*sin(j),.097),'ff9532',9,6,(0,0,.165),.29,1.53)
                ball((xx,.834,-2.93),(.148,.294,.079),GOLD,9,6)
            lamps.append(xyz((x,1.09,-2.79)))
            for xx in [-1,1]:
                pot(x+xx,3.158,-3.86,BERRY)
        elif k==5 or k==0 and s==-1:
            # Stacked drums or a nautical life ring.
            box(x,2.8,-4.83,3.128,3.382,.29,pale)
            hoop(x,3,-4.45,1.09,.19,MILK if k==0 else GOLD)
            if k==0:
                for a in range(4):
                    ball((x+1.081*sin(a*pi/2),3+1.081*cos(a*pi/2),-4.44),(.283,.239,.218),BERRY,10,7)
                parcel(x,.022,-3.318,pale,1.1)
                parcel(x+.931,.023,-3.192,BERRY,.652)
            else:
                rod((x,3,-4.76),(x,3,-4.476),.97,col,30)
                for j in range(3):
                    ball((x+(j-1)*.44,3.42-.16*abs(j-1),-4.462),(.134,.166,.064),MILK,10,6)
                ball((x,2.795,-4.44),(.492,.355,.066),MILK,12,6)
                for j in side:
                    drum(x+j*.661,.018,-3.287,TEAL if j<0 else col)
                drum(x,.879,-3.81,GOLD)
        else:
            box(x,2.028,-4.734,2.948,3.989,.185,DARK)
            for j in side:
                box(x+j*1.476,2.034,-4.246,.162,4.01,1.227,WOOD)
            for row in range(5):
                base=.157+row*.951
                box(x,base,-4.152,3.022,.131,1.26,LIGHT)
                if row==4:
                    for j in side:
                        ball((x+j*.838,base+.209,-4.268),.155,col,8,5)
                    break
                b=base+.068
                if k==4 or row==0 and k in [1,2]:
                    for j in range(10):
                        book(x+(j-4.51)*.26,b,-3.87,CANDY[(row+j+s)%6],.08*sin(j))
                elif k==3:
                    for j in range(4):
                        plant(x+(j-1.5)*.66,b,-3.966,.484 if row%2 else .523,j%2==0)
                else:
                    for j in range(3 if k!=1 else 4):
                        xx=x+(j-1)*.877 if k!=1 else x+(j-1.5)*.647
                        c=CANDY[(j+row+s)%6]
                        if k==0:
                            parcel(xx,b,-3.99,c,.73)
                        elif k==1:
                            spool(xx,b,-3.96,c)
                        else:
                            pot(xx,b,-4,c,1.12)
        # Low side benches.
        box(6.013*s,.42,-.811,1.337,.817,2.136,WOOD)
        box(6.013*s,.865,-.811,1.52,.196,2.36,pale)
        for j in [-1,1]:
            xx,yy,zz=6.018*s,.968,-.854+j*.566
            if k==0:
                parcel(xx,yy,zz,col if j<0 else BERRY)
            elif k==1:
                spool(xx,yy,zz,col if j==1 else HONEY)
            elif k==2:
                pot(xx,yy,zz,col)
            elif k==3:
                plant(xx,yy,zz,.779)
            elif k==4:
                for h in range(3):
                    box(xx,yy+.079+h*.16,zz,.808,.154,.609,CANDY[h+1],a=h*.246)
            else:
                drum(xx,yy,zz,col)
    export(['post','sewing','bakery','garden','library','dance'][k])


IVORY='fff9df'
shell()
for k in range(6):
    theme(k)
