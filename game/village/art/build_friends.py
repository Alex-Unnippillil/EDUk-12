"""Build Poppy, Maple and Sunny with Blender 4.3.2.

blender --background --factory-startup --python-exit-code 1 --python game/village/art/build_friends.py

Coordinates below are Godot XYZ with +Z forward. Rigid pieces share baked
vertex paint and form ten articulated pieces per friend. Shells on the
cheeks, eyes and snouts are deliberately curved, not camera-facing cards.
"""
from pathlib import Path
from math import cos, sin, pi, tau, sqrt
import bpy
from mathutils import Euler, Vector

OUT = Path(__file__).resolve().parent
MILK = 'fff3de'
IVORY = 'fff9ee'
COCOA = '422038'
INK = '251935'
BLUSH = 'ff9193'
GOLD = 'ffb431'
PINK = 'ec4773'
SEA = '1bacca'
HONEY = 'ff8230'
parts = {}


def xyz(p):
    return Vector((p[0], -p[2], p[1]))


def linear(code, lighting):
    return tuple(min(1, lighting*((int(code[i:i+2],16)/255+.055)/1.055)**2.4)
                 for i in (0,2,4)) + (1,)


class Piece:
    def __init__(self, name, centre, parent=''):
        self.name = name
        self.centre = Vector(centre)
        self.parent = parent
        self.points, self.colors, self.faces = [], [], []
        parts[name] = self

    def loft(self, loops):
        layers = []
        for coords, code, level in loops:
            layer = []
            for p in coords:
                layer.append(len(self.points))
                self.points.append(xyz(p-self.centre))
                self.colors.append(linear(code,level))
            layers.append(layer)
        for a,b in zip(layers,layers[1:]):
            for j in range(max(len(a),len(b))):
                corners = [a[j%len(a)],a[(j+1)%len(a)],b[(j+1)%len(b)],b[j%len(b)]]
                self.faces.append(tuple(dict.fromkeys(corners)))
        for ring in [layers[0],layers[-1]]:
            if len(ring)>2:
                self.faces.append(tuple(ring))

    def ball(self, centre, radius, code, n=12, m=8, turn=(0,0,0), pear=0, light=1):
        loops = []
        if isinstance(radius,(int,float)):
            radius = (radius,)*3
        matrix = Euler(turn,'XYZ').to_matrix()
        for i in range(m+1):
            t = i/m
            a = pi*(t-.5)
            y = sin(a)
            r = cos(a)*(1-pear*y)
            coords = []
            for k in range(1 if i in [0,m] else n):
                b = k*tau/n
                u = Vector((r*cos(b)*radius[0], y*radius[1], r*sin(b)*radius[2]))
                coords.append(Vector(centre) + matrix @ u)
            loops.append((coords, code, light*(.68+.42*t)))
        self.loft(loops)

    def tube(self, points, radii, code, n=8):
        points = list(map(Vector,points))
        loops = []
        for j,p in enumerate(points):
            tangent = (points[min(j+1,len(points)-1)]-points[max(j-1,0)]).normalized()
            front = Vector((0,0,1))
            if abs(tangent.dot(front))>.95:
                front = Vector((0,1,0))
            side = front.cross(tangent).normalized()
            up = tangent.cross(side).normalized()
            loop = [p + radii[j]*(cos(k*tau/n)*side+sin(k*tau/n)*up) for k in range(n)]
            loops.append((loop,code,.97))
        self.loft(loops)

    def finish(self,material):
        # Winding is fixed on individual shells before they are exported.
        import bmesh
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata(self.points,[],self.faces)
        mesh.update()
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
        bm.to_mesh(mesh)
        bm.free()
        col = mesh.color_attributes.new(name='Paint',type='FLOAT_COLOR',domain='POINT')
        for c,value in zip(col.data,self.colors):
            c.color = value
        mesh.materials.append(material)
        for f in mesh.polygons:
            f.use_smooth = True
        self.obj = bpy.data.objects.new(self.name,mesh)
        bpy.context.collection.objects.link(self.obj)
        if self.parent:
            parent = parts[self.parent]
            self.obj.parent = parent.obj
            self.obj.location = xyz(self.centre-parent.centre)
        else:
            self.obj.location = xyz(self.centre)
        mesh.calc_loop_triangles()
        return len(mesh.loop_triangles)


def face(kind,head):
    eyes = Piece('Eyes',(0,1.495,.604),'Head')
    for side in [-1,1]:
        angle = side*.43
        turn = (.03,angle,0)
        def point(x,y,z):
            return (side*.291+x*cos(angle)+z*sin(angle),1.495+y,.592+z*cos(angle)-x*sin(angle))
        eyes.ball(point(0,0,0),(.143,.181,.076),INK,14,9,turn)
        eyes.ball(point(0,-.069,.042),(.092,.077,.032),'71404b',10,6,turn)
        eyes.ball(point(0,.012,.054),(.093,.118,.033),'271931',12,7,turn)
        eyes.ball(point(-.046,.076,.084),(.044,.047,.012),'ffffff',9,5,turn,light=1.75)
        eyes.ball(point(.043,-.059,.081),(.022,.021,.012),'ffeedb',8,4,turn,light=1.55)
        head.ball((side*.447,1.328,.489),(.144,.076,.041),BLUSH,12,6,(.21,side*.61,0),light=1.22)
        for k in range(2):
            head.ball((side*(.432+.052*k),1.347,.539-k*.04),(.015,.013,.008),
                      'ffdcc1',6,4,(0,.5*side,0),light=1.49)
        if kind!=0:
            head.ball((side*.309,1.742,.505),(.073,.027,.039),
                      ['c97866','753737','d97d2d'][kind],9,6,(-.38,angle,-side*.20))
    mouth = Piece('Smile',(0,1.267,.704),'Head')
    if kind<2:
        if kind==1:
            head.ball((0,1.34,.603),(.293,.224,.105),'ffda9f',16,9,(.22,0,0))
        else:
            for s in [-1,1]:
                head.ball((s*.088,1.33,.608),(.141,.115,.09),IVORY,12,7,(.22,0,0))
        head.ball((0,1.407,.708),(.085 if kind==1 else .066,.055,.047),
                  COCOA if kind==1 else 'fe7e85',12,7,pear=-.21)
        head.ball((-.025,1.426,.748),(.019,.009,.007),'ffe6d4',7,4,light=1.4)
        mouth.ball((0,1.275,.695),(.091,.09,.037),COCOA,12,7,(.2,0,0),pear=-.25)
        mouth.ball((0,1.236,.723),(.056,.036,.016),'fe7885',10,6,(.28,0,0))
        for s in [-1,1]:
            head.tube([(0,1.358,.712),(s*.043,1.334,.729),(s*.088,1.334,.721),
                       (s*.133,1.367,.698)],[.016,.016,.015,.008],COCOA,7)
    else:
        # A hinged beak opens independently of the upper bill.
        head.ball((0,1.351,.657),(.245,.096,.206),'ff9d23',16,8,(.04,0,0),pear=.15)
        for s in [-1,1]:
            head.ball((.069*s,1.435,.734),(.02,.011,.021),'cd5e27',7,4)
        mouth.ball((0,1.287,.684),(.202,.047,.161),'a63726',12,7)
        mouth.ball((0,1.243,.665),(.205,.072,.175),'f4781f',14,8)


def poppy(head,body):
    for s,label in [(-1,'L'),(1,'R')]:
        ear = Piece('Ear'+label,(s*.33,1.877,0),'Head')
        turn = (-.12,.13*s,-.27*s)
        ear.ball((s*.433,2.164,-.036),(.201,.478,.161),IVORY,12,9,turn,pear=.08)
        ear.ball((s*.449,2.176,.023),(.121,.366,.119),'ff9eae',12,8,turn)
        ear.ball((s*.471,2.25,.101),(.059,.209,.027),'ffc6c1',10,5,turn)
    for i in range(6):
        x,y = .144*cos(i*tau/6),.144*sin(i*tau/6)
        head.ball((-.49+x,1.889+y,.367-x*.08-y*.59),(.104,.098,.078),
                  ['fb6080','f84874'][i%2],9,6)
    head.ball((-.49,1.899,.461),.093,'ffca38',10,7)
    body.ball((0,.585,.01),(.575,.497,.493),'ff6a87',16,10,pear=.27)
    body.ball((0,.335,.01),(.60,.131,.499),'ffc0bc',18,6)
    body.ball((0,.394,0),(.617,.115,.513),'fa537a',18,6)
    for s in [-1,1]:
        body.ball((s*.117,.81,.444),(.145,.153,.053),MILK,10,6,(0,.23*s,-.5*s))
    body.ball((0,.742,.507),(.069,.069,.045),GOLD,9,6)
    body.ball((0,.51,-.466),.181,IVORY,10,6)


def maple(head,body):
    for s,label in [(-1,'L'),(1,'R')]:
        ear = Piece('Ear'+label,(s*.508,1.819,0),'Head')
        ear.ball((s*.571,1.958,.018),(.302,.308,.207),'af582f',13,8)
        ear.ball((s*.568,1.967,.129),(.188,.188,.12),'7e3429',12,7)
        ear.ball((s*.568,1.933,.177),(.137,.111,.088),'ffab73',10,6)
    # Slouchy beret with a folded leaf and a button.
    head.ball((.03,2.019,.087),(.477,.122,.422),'137979',16,7,(0,0,.15))
    head.ball((-.048,2.119,.055),(.521,.194,.478),'2fb591',18,8,(0,0,.17))
    head.ball((.008,2.306,.057),(.079,.071,.081),GOLD,8,6)
    head.ball((-.14,2.311,.083),(.153,.066,.081),'9dd749',9,6,(0,0,-.35))
    body.ball((0,.566,.323),(.39,.344,.191),'ffce88',14,8)
    body.ball((0,.916,.028),(.514,.126,.503),'188f92',16,6)
    body.ball((0,.886,.049),(.507,.126,.498),'36b89b',16,6,(0,0,-.11))
    body.ball((.265,.679,.476),(.127,.28,.061),'168f91',11,7,(.05,0,.43))
    body.ball((.252,.801,.51),(.151,.135,.066),'1bb99d',12,7)
    body.ball((.252,.801,.572),(.092,.092,.041),GOLD,6,6)


def sunny(head,body):
    # Tuft and cap ribbons use the same pivots as the ears on the other friends.
    for s,label in [(-1,'L'),(1,'R')]:
        ribbon = Piece('Ear'+label,(s*.297,1.985,.088),'Head')
        ribbon.ball((s*.416,2.045,.094),(.19,.075,.078),'f89432',10,6,(0,0,s*.37))
    head.ball((.101,2.031,.048),(.459,.113,.409),'1876b5',16,6,(0,0,-.18))
    head.ball((.124,2.141,.022),(.481,.165,.446),IVORY,16,7,(0,0,-.19))
    head.ball((.145,2.292,.047),(.089,.078,.084),'ef6850',10,6)
    head.ball((.109,2.112,.446),(.106,.092,.036),'217cb7',12,6)
    head.ball((.109,2.112,.476),(.063,.063,.033),GOLD,7,6)
    body.ball((0,.546,.326),(.409,.363,.182),'fff4b6',14,8)
    body.ball((0,.916,.028),(.523,.136,.511),'207cc3',16,7)
    for s in [-1,1]:
        body.ball((s*.153,.813,.438),(.184,.144,.077),'39bbe3',11,6,(0,.19*s,-.59*s))
    body.ball((0,.747,.516),(.092,.089,.057),'ef4a56',10,7)
    body.ball((.125,.61,-.424),(.247,.19,.276),'ffd046',10,8,(-.57,0,0))


def build(name,kind):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    parts.clear()
    fur = [IVORY,'c97c41','ffda45'][kind]
    body = Piece('Body',(0,.255,0))
    width = [.502,.612,.566][kind]
    body.ball((0,.614,0),(width,.593,.48) if kind else (.430,.536,.374),fur,16,9,pear=.14)
    head = Piece('Head',(0,1.43,.015),'Body')
    head.ball((0,1.474,0),([.745,.795,.734][kind],.638,.665),fur,22,14,pear=.114)
    face(kind,head)
    [poppy,maple,sunny][kind](head,body)
    for s,label in [(-1,'L'),(1,'R')]:
        hand = Piece('Hand'+label,(s*(width-.065),.825,.025),'Body')
        hand.ball((s*(width+.063),.646,.102),(.157,.321,.189),
                  fur,11,8,(.08,0,s*.42),pear=-.11 if kind==2 else .18)
        if kind<2:
            hand.ball((s*(width+.112),.536,.22),(.126,.161,.115),fur,10,6)
            hand.ball((s*(width+.112),.535,.316),(.068,.084,.031),
                      'f6a69f' if kind==0 else '915031',9,6)
        foot = Piece('Foot'+label,(s*.254,.203,.066))
        foot.ball((s*.248,.163,.125),(.215,.163,.287) if kind<2 else
                  (.226,.127,.318),fur if kind<2 else HONEY,12,7,(0,s*.19,0))
        for i in range(3):
            foot.ball((s*.287+.086*(i-1),.151,.338),(.067,.078,.105),
                      fur if kind<2 else 'ff9224',8,5)
    mat = bpy.data.materials.new('Velvet')
    mat.use_nodes=True
    mat.use_backface_culling=True
    shader = mat.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Roughness'].default_value=.81
    paint = mat.node_tree.nodes.new('ShaderNodeVertexColor')
    paint.layer_name='Paint'
    mat.node_tree.links.new(paint.outputs['Color'],shader.inputs['Base Color'])
    count = sum(p.finish(mat) for p in parts.values())
    print(name,count,'triangles')
    assert count<12000
    bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'.glb')),export_format='GLB',
                               export_yup=True,export_cameras=False,export_lights=False)


if __name__ == '__main__':
    for index,title in enumerate(['poppy','maple','sunny']):
        build(title,index)
