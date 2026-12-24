"""Six articulated residents for the lantern parade. Run with Blender 4.3.
blender -b -t 3 --factory-startup --python-exit-code 1 -P game/festival/art/build_cast.py
"""
from pathlib import Path
import sys
from math import sin, cos, tau
import bpy

OUT=Path(__file__).resolve().parent
sys.path.insert(0,str(OUT.parents[1]/'village/art'))
from build_friends import Piece, parts, face, INK, COCOA, IVORY, GOLD, BLUSH

FUR=['ad623d','fff5e4','ef753a','85d963','a773d6','ff9a34']
FABRIC=['236da4','d9417b','198d8c','219770','6241ac','e94a3d']
SKY='49c5dd'
BROWN='793e34'
MILK='fff1c6'
PINK='f678a8'
NAVY='2d4969'
DIRS=[(-1,'L'),(1,'R')]


def bloom(head,x,y,z,n=5):
    for j in range(n):
        a=j*tau/n
        head.ball((x+.117*cos(a),y+.117*sin(a),z),(.093,.093,.065),PINK,9,6)
    head.ball((x,y,z+.065),.094,GOLD,10,6)


def ring(part,x,y,z,r,w,colour):
    points=[(x+r*cos(tau*i/24),y+r*sin(tau*i/24),z) for i in range(25)]
    part.tube(points,[w]*len(points),colour,6)


def dress(k,head,body):
    body.ball((0,.526,.021),(.586,.45,.52),FABRIC[k],17,10,pear=.19)
    body.ball((0,.332,.014),(.616,.132,.514),[SKY,'ff8ba3',IVORY,'aad44d','eac1ff','ffaf58'][k],18,6)
    body.ball((0,.886,.038),(.555,.125,.49),MILK,18,6)
    for s,l in DIRS:
        body.ball((s*.13,.799,.466),(.165,.13,.069), [IVORY,SKY,'ef5462',GOLD,GOLD,'43d4cf'][k],10,6,(0,s*.23,-s*.45))
    body.ball((0,.766,.534),(.084,.082,.051), 'ff5262' if k in [0,3,4] else GOLD,10,6)
    if k==0:
        body.tube([(-.45,.88,.266),(-.2,.66,.56),(.23,.464,.566),(.482,.434,.29)],[.07]*4,BROWN,7)
        body.ball((.384,.39,.41),(.258,.179,.111),'ffad44',12,6,(0,.45,0))
        body.ball((.41,.375,.513),.052,'f65346',8,5)
        head.ball((0,2.03,.06),(.54,.19,.426),NAVY,18,8,(0,0,.06))
        head.ball((-.05,2.172,.044),(.545,.156,.433),SKY,16,8,(0,0,.09))
        head.ball((0,2.035,.39),(.413,.052,.228),'27618e',14,6)
        head.ball((0,2.16,.473),(.105,.092,.031),GOLD,10,6)
    if k==1:
        for s,l in DIRS:
            head.ball((.373+s*.155,2.008,.32),(.188,.151,.104),'ff4c88',12,8,(0,0,s*.36))
            head.ball((.38+s*.187,2.04,.413),(.064,.064,.036),PINK,9,6)
        head.ball((.38,1.985,.424),.122,'fec249',10,6)
        for i in range(2):
            body.ball((0,.59-.16*i,.552),.057,MILK,9,5)
    if k==2:
        for i in range(5):
            head.ball((.17*(i-2),2.335-.044*abs(i-2),.104),(.229,.216,.316),IVORY,12,8)
        head.ball((0,2.139,.115),(.497,.16,.378),'ffeac4',14,7)
        head.ball((0,2.171,.452),(.071,.074,.044),GOLD,9,6)
        body.ball((0,.482,.4),(.417,.3,.163),IVORY,14,8)
        body.ball((0,.45,.566),(.208,.126,.029),'ffad52',12,6,pear=-.33)
    if k==3:
        head.ball((0,1.979,.034),(.657,.127,.52),'319974',14,6,(0,0,-.125))
        bloom(head,-.38,2.1,.35)
        for i in range(4):
            body.ball((-.332+i*.215,.478,.538-.026*abs(i-1.5)),.049,'9bea8d',7,5)
    if k==4:
        for s,l in DIRS:
            ring(head,s*.291,1.5,.7,.244,.019,'f7a83c')
        head.tube([(-.059,1.56,.705),(0,1.59,.714),(.059,1.56,.705)],[.018]*3,GOLD)
        for j in range(3):
            head.ball((.127*(j-1),2.061+.047*(1-j%2),.11),(.116,.183,.149),'cf9cfa',10,6,(0,0,.4*(1-j)))
        for i in range(3):
            body.ball(((i-1)*.167,.479+.043*(i%2),.519),(.099,.112,.052),'d6a9ee',10,6)
    if k==5:
        for j in range(3):
            head.ball((.155*(j-1),1.946,.401),(.046,.179-.039*abs(j-1),.049),BROWN,10,6,(-.59,0,.167*(1-j)))
        head.ball((0,2.023,.006),(.61,.096,.417),'22a297',18,8,(0,0,.05))
        head.ball((0,2,.403),(.092,.089,.06),GOLD,10,6)
        for j in range(2):
            body.ball((0,.584-j*.16,.552),(.16,.042,.035),GOLD,9,5)


def build(k,name):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    parts.clear()
    fur=FUR[k]
    body=Piece('Body',(0,.255,0))
    body.ball((0,.652,.015),(.54,.552,.451),fur,16,9)
    head=Piece('Head',(0,1.43,.015),'Body')
    head.ball((0,1.474,0),(.787,.625,.66),fur,22,14,pear=.114)
    if k in [0,2,3,4]:
        for s,l in DIRS:
            if k==4:
                head.ball((s*.306,1.496,.419),(.414,.381,.188),MILK,16,10,(0,s*.34,0))
            elif k==3:
                head.ball((s*.35,1.757,.076),(.392,.385,.384),fur,14,9)
            elif k==2:
                head.ball((s*.356,1.279,.363),(.409,.234,.16),IVORY,14,8,(.21,s*.52,.25*s))
            else:
                head.ball((s*.174,1.343,.565),(.228,.171,.098),'ffd287',14,7,(.24,s*.37,0))
    face(2 if k==4 else (1 if k in [0,2,5] else 0),head)
    for s,l in DIRS:
        ear=Piece('Ear'+l,(s*.493,1.832,.005),'Head')
        if k in [1,2,4]:
            x=.595*s
            ear.ball((x,1.987,0),(.248,.351,.234), 'e88d49' if k==1 and s==1 else fur,
                     13,9,(0,0,-s*.429),pear=.55)
            ear.ball((x,1.997,.108),(.169,.243,.148),'ff93a5' if k!=4 else 'f8bcf0',
                     12,7,(0,0,-s*.45),pear=.55)
        elif k==3:
            ear.ball((s*.628,1.759,.36),(.096,.074,.055),'a9f175',9,6)
        else:
            ear.ball((s*.614,1.86,0),(.247,.25,.187),BROWN,13,8)
            ear.ball((s*.61,1.855,.12),(.154,.149,.115),'ffae83',12,7)
        if k in [0,1,5]:
            for j in range(2):
                head.tube([(s*.442,1.344-.074*j,.528),(s*.614,1.35-.083*j,.486),
                           (s*.839,1.414-.174*j,.395)],[.016,.014,.006],BROWN,5)
        if k==5:
            for j in range(2):
                head.ball((s*.641,1.629-j*.166,.363),(.151,.044,.061),BROWN,10,6,(0,s*.82,j*.43*s))
        if k==1 and s==-1:
            head.ball((-.4,1.815,.22),(.273,.248,.255),'eb934d',12,8,(0,.1,.42))
        hand=Piece('Hand'+l,(s*.489,.824,.023),'Body')
        hand.ball((s*.639,.66,.12),(.182,.327,.216),fur,12,8,(.1,0,.415*s))
        hand.ball((s*.689,.506,.225),(.146,.151,.142),IVORY if k in [1,2,4] else fur,11,7)
        hand.ball((s*.687,.5,.345),(.071,.071,.039),BLUSH if k in [1,2,5] else FABRIC[k],9,5)
        foot=Piece('Foot'+l,(s*.254,.203,.066))
        foot.ball((s*.257,.161,.136),(.238,.163,.294),HONEY if k==4 else fur,12,7)
        for j in range(3):
            foot.ball((s*.259+.095*(j-1),.16,.364),(.074,.076,.106),HONEY if k==4 else MILK,8,5)
    if k in [0,1,2,5]:
        tail=Piece('Tail',(.22,.41,-.314),'Body')
        path=[(.22,.41,-.314),(.616,.415,-.532),(.918,.618,-.494),(1.03,.99,-.404),(1.0,1.246,-.37)]
        r=[.14,.218,.294,.253,.033] if k==2 else [.079,.106,.109,.108,.081]
        tail.tube(path,r,fur,11)
        tail.ball((1.003,1.112,-.39),(.208,.269,.208) if k==2 else .124,IVORY if k!=0 else BROWN,10,7,pear=.36)
        if k in [1,5]:
            for j in range(2):
                tail.ball((.9+.092*j,.623+.207*j,-.481+.054*j),(.126,.067,.126),BROWN,10,5,(0,0,-.42))
    dress(k,head,body)
    mat=bpy.data.materials.new('Velvet')
    mat.use_nodes=True
    mat.use_backface_culling=True
    node=mat.node_tree.nodes.get('Principled BSDF')
    node.inputs['Roughness'].default_value=.79
    vc=mat.node_tree.nodes.new('ShaderNodeVertexColor')
    vc.layer_name='Paint'
    mat.node_tree.links.new(vc.outputs['Color'],node.inputs['Base Color'])
    tris=sum(p.finish(mat) for p in parts.values())
    print(name,tris,'triangles')
    assert tris<13000
    bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'.glb')),export_format='GLB',
                               export_yup=True,export_cameras=False,export_lights=False)


HONEY='ff9f33'
for k,name in enumerate(['ollie','mittens','rusty','fern','luna','tavi']):
    build(k,name)
