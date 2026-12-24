"""Build the two lake ferries and the little lantern beetle.

From repository root: blender --background --factory-startup --python tools/make_cast.py
Dimensions are in world units. Blender -Y becomes the front (+Z) in Godot.
"""
from pathlib import Path
from math import sin, cos, pi, sqrt, radians
import bpy
import bmesh
from mathutils import Vector, Matrix

OUT = Path(__file__).resolve().parents[1] / "game" / "models"
OUT.mkdir(parents=True, exist_ok=True)
T = 2*pi
V = Vector
I = Matrix.Identity(3)
tilt = Matrix.Rotation(radians(-20), 3, 'X')
# In Blender front is -Y, so negative X rotation tips the face upward.


def rgb(s):
    channels = [int(s[n:n+2], 16)/255 for n in (0, 2, 4)]
    return tuple((v/12.92 if v <= .04045 else ((v+.055)/1.055)**2.4) for v in channels) + (1.,)


def finish(name, roughness, metallic=0, glow=None):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metallic
    if glow:
        shader.inputs["Emission Color"].default_value = rgb(glow[0])
        shader.inputs["Emission Strength"].default_value = glow[1]
    return mat


class Sculpt:
    """Accumulate rings, tubes and rounded forms directly into one mesh."""
    def __init__(self, name, frame=I, pivot=(0, 0, 0)):
        self.name = name
        self.frame = frame
        self.pivot = V(pivot)
        self.points, self.colours, self.faces, self.slots = [], [], [], []

    def loft(self, rings, material, closed=False, cap_start=True):
        if material not in self.slots:
            self.slots.append(material)
        idx = self.slots.index(material)
        layers = []
        for ring, col in rings:
            layers.append(list(range(len(self.points), len(self.points)+len(ring))))
            for pos in ring:
                self.points.append(self.frame @ (V(pos)-self.pivot))
                self.colours.append(rgb(col))
        for a, b in zip(layers, layers[1:]+(layers[:1] if closed else [])):
            for j in range(max(len(a),len(b))):
                corners = (a[j%len(a)], a[(j+1)%len(a)], b[(j+1)%len(b)], b[j%len(b)])
                self.faces.append((tuple(dict.fromkeys(corners)), idx))
        if not closed:
            for layer in ([layers[0], layers[-1]] if cap_start else [layers[-1]]):
                if len(layer)>2:
                    self.faces.append((layer, idx))

    def ball(self, center, radii, col, mat, n=10, m=6, rot=I, pear=0):
        rings = []
        for i in range(m+1):
            angle = pi*(i/m-.5)
            z, r = sin(angle), cos(angle)*(1-pear*sin(angle))
            coords = [(V(center)+rot @ V((radii[0]*r*cos(T*j/n), radii[1]*r*sin(T*j/n),
                                          radii[2]*z))) for j in range(1 if i in [0,m] else n)]
            rings.append((coords, col(i/m) if callable(col) else col))
        self.loft(rings, mat)

    def tube(self, pts, radii, col, mat, n=7):
        centers = [V(p) for p in pts]
        rings = []
        ref = V((0, 1, 0))
        for i, center in enumerate(centers):
            t = (centers[min(i+1, len(centers)-1)]-centers[max(0,i-1)]).normalized()
            if abs(t.dot(ref))>.965:
                ref = V((1, 0, 0))
            u = t.cross(ref).normalized()
            ref = u.cross(t)
            radius = radii[i] if isinstance(radii, list) else radii
            ring = [center + radius*(cos(T*j/n)*u+sin(T*j/n)*ref) for j in range(n)]
            rings.append((ring, col[i] if isinstance(col, list) else col))
        self.loft(rings, mat)

    def bake(self, parent=None):
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata(self.points, [], [face for face, _ in self.faces])
        for slot in self.slots:
            mesh.materials.append(slot)
        for p, (_, idx) in zip(mesh.polygons, self.faces):
            p.material_index = idx
            p.use_smooth = True
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
        bm.to_mesh(mesh)
        bm.free()
        colour = mesh.color_attributes.new(name="Pigment",type='BYTE_COLOR',domain='POINT')
        for c, value in zip(colour.data,self.colours):
            c.color = value
        mesh.color_attributes.active_color = colour
        mesh.update()
        obj = bpy.data.objects.new(self.name, mesh)
        obj.location = self.frame @ self.pivot
        bpy.context.collection.objects.link(obj)
        if parent:
            obj.parent = parent
            obj.location -= self._origin(parent)
        return obj

    @staticmethod
    def _origin(obj):
        # Local rig coordinates before applying the hover node's tilt.
        return obj.location + Sculpt._origin(obj.parent) if obj.parent else V((0,0,0))


def ferry(name, paint):
    resin = finish('Lacquer', .35)
    gold = finish('Marigold brass', .28, .32)
    ash = finish('Honey ash', .55)
    boat = Sculpt(name.title())
    # Superellipse waterlines keep the broadside readable under the portholes.
    def lines(profile, material, closed=False, cap_start=True):
        rings = []
        for length, width, h, rise, c in profile:
            ring = []
            for j in range(36):
                x = sin(j*T/36)
                ring.append((length*x, width*cos(j*T/36)*sqrt(1+x*x), h+rise*x**8))
            rings.append((ring,c))
        boat.loft(rings,material,closed,cap_start)

    shade, deep, mid, light = paint
    # Keep the unexposed return of the lacquer behind the wood at the curved tips.
    lines([(1.92,.38,-.19,.03,shade), (2.28,.64,-.12,.06,deep),
           (2.50,.77,.075,.09,deep), (2.64,.84,.38,.12,mid),
           (2.647,.825,.395,.12,deep),(2.662,.843,.408,.12,light),
           (2.76,.85,.66,.165,light),(2.79,.83,.735,.18,mid),
           (2.69,.75,.735,.15,shade),(2.57,.728,.38,.12,shade),
           (2.43,.672,.215,.045,shade),(2.31,.585,.175,.03,shade)],resin)
    lines([(2.67,.726,.79,.17,'AC5526'),(2.55,.712,.54,.12,'9C3A15'),
           (2.45,.655,.315,.08,'D66425'),(2.28,.56,.216,.04,'A14B21')],ash,cap_start=False)
    lines([(2.445,.758,.04,.065,'BA6D27'),(2.47,.778,.052,.07,'F5A134'),
           (2.52,.79,.103,.077,'FFBE47'),(2.52,.773,.13,.09,'F9A322')],gold,True)
    lines([(2.764,.82,.654,.16,'99421D'),(2.797,.863,.666,.16,'C6661D'),
           (2.808,.878,.70,.16,'FB9D28'),(2.828,.878,.818,.16,'FBB83F'),
           (2.825,.864,.85,.16,'FFE27C'),(2.79,.839,.864,.16,'FFD469'),
           (2.695,.75,.864,.16,'FFBE47'),(2.665,.708,.83,.16,'F98F26'),
           (2.648,.707,.71,.145,'A45018'),(2.646,.728,.668,.135,'A7541B')],gold,True)
    for s in (-1,1):
        boat.tube([(s*x,0,z) for x,z in [(2.335,.003),(2.515,.156),(2.672,.415),
            (2.758,.714),(2.804,.88),(2.822,.975),(2.839,1.04),(2.817,1.123),
            (2.763,1.19),(2.688,1.224),(2.61,1.22),(2.55,1.18),(2.52,1.12),
            (2.524,1.077),(2.56,1.047),(2.595,1.05)]],
            [.056,.058,.06,.078,.097,.113,.112,.112,.11,.106,.102,.096,.086,.075,.052,.014],
            ['C4721A']*3+['FC9C24']*3+['FFB333']*4+['FFC351']*4+['FFDB79']*2,gold,10)
    # Round-over edge on the seats, plus brass fastenings on both gunwales.
    for x in (-1.48,0,1.48):
        rings=[]
        for z, w, length, col in [(.60,.153,.72,'A54418'),(.616,.176,.748,'BE5C1F'),
                                    (.695,.176,.747,'F29F49'),(.717,.16,.737,'FFBD66'),
                                    (.72,.141,.726,'FFBF69')]:
            ring = [(x+sx*(w-.038+.038*cos(a)), sy*(length-.038+.038*sin(a)), z)
                    for sx,sy in ((1,1),(-1,1),(-1,-1),(1,-1))
                    for a in ([0, pi/4, pi/2] if sx==sy else [pi/2, pi/4, 0])]
            rings.append((ring,col))
        boat.loft(rings,ash)
        for s in (-1,1):
            boat.ball((x, s*.875*sqrt(1-(x/2.82)**4), .759),(.043,.034,.043),'FFE997',gold,8,4)
            boat.ball((x,s*.61,.723),(.029,.029,.012),'BB6226',ash,6,3)
    boat.bake()


def bug():
    fur = finish('Velvet',.58,0,('FFB049',.061))
    eye = finish('Obsidian',.21)
    light = finish('Glow',.31,0,('FFE34C',.69))
    white = finish('Twinkle',.35,0,('FFF9ED',.52))
    silk = finish('Opal',.26,.07,('A7EEFF',.18))
    # Animate each part with the native Godot node transform. All pivots are
    # expressed in the same pre-tilt space so eyes blink along the face plane.
    hover = bpy.data.objects.new("Hover",None)
    bpy.context.collection.objects.link(hover)
    hover.rotation_euler = tilt.to_euler()
    body = Sculpt("Pip")
    face = Sculpt("Face",pivot=(0,0,.035))
    eyes = Sculpt("Eyes",pivot=(0,-.31,.158))
    pupils = Sculpt("Pupils",pivot=(0,-.346,.16))
    mouth = Sculpt("Smile",pivot=(0,-.337,.078))
    tail = Sculpt("Ribbon",pivot=(-.223,-.15,-.101))
    body.ball((0,.02,-.208),(.297,.241,.248),
           lambda u: 'E0770B' if u<.25 else 'FF9A12',fur,14,8,I,.15)
    body.ball((0,-.102,-.243),(.247,.172,.219),
           lambda u: 'FF9F02' if u<.22 or u>.78 else 'FFE540',light,14,8,I,-.05)
    face.ball((0,-.008,.157),(.374,.284,.275),
           lambda u: 'E98012' if u<.13 else 'FFC54D' if u<.71 else 'EE830D',fur,20,11,I,.105)
    face.ball((0,-.158,.126),(.333,.181,.218),
           lambda u: 'FFB327' if u<.25 else 'FFE991',fur,18,10,I,.1)

    # Folded, striped scarf with a polished amber pin and two windblown tails.
    neck = []
    for h,rx,ry,col in [(-.155,.26,.234,'092A62'),(-.147,.303,.261,'114B97'),
                        (-.126,.309,.269,'246AB8'),(-.112,.314,.273,'6AF1EA'),
                        (-.093,.318,.268,'64EAE2'),(-.076,.32,.26,'2695D8'),
                        (-.049,.305,.252,'236DC1'),(-.04,.27,.217,'0D4387')]:
        neck.append(([(rx*cos(T*i/18),ry*sin(T*i/18),h+.022*cos(T*i/18)) for i in range(18)],col))
    body.loft(neck,fur)
    body.ball((-.229,-.196,-.123),(.081,.069,.071),'1465BB',fur,9,6)
    body.ball((-.229,-.251,-.121),(.043,.027,.045),'FFD264',fur,9,5)
    for k in (0,1):
        rings=[]
        for u,col in [(0,'094497'),(.28,'235AAC'),(.60,'168BD6'),(.75,'39BDE2'),
                      (.78,'B8FBF4'),(.86,'B8FBF4'),(.88,'1699DB'),(1,'10578E')]:
            x=-.24-u*(.288-.079*k)
            y=-.16+u*(.22-.122*k)
            z=-.117-.025*sin(u*T)+u*(-.031-.115*k)
            rings.append(([(x,y+.016*cos(i*T/6),z+(.041+.009*u)*sin(i*T/6))
                             for i in range(6)],col))
        tail.loft(rings,fur)
    for s in (-1,1):
        # Separate catchlights live on the moving pupil. A flattened eye row
        # becomes a thin eyelid silhouette at full blink.
        eyes.ball((s*.161,-.306,.158),(.101,.063,.109),
                  lambda u: 'FFCC67' if u<.49 else '8F4224',fur,12,7)
        pupils.ball((s*.161,-.325,.16),(.090,.064,.101),
                    lambda u:'A45642' if u<.36 else '20152A',eye,14,9)
        pupils.ball((s*.161-.025,-.38,.193),(.029,.016,.029),'FFFFFF',white,8,5)
        pupils.ball((s*.161+.029,-.381,.143),(.014,.010,.014),'FFF4CF',white,6,3)
        face.ball((s*.23,-.292,.059),(.064,.023,.035),'FF7991',fur,10,6,
                  Matrix.Rotation(s*.5,3,'Z'))
        for i in (0,1):
            face.ball((s*(.224+i*.024),-.313+i*.012,.067+i*.004),
                      (.008,.006,.008),'FFF3D8',fur,6,3)
        face.tube([(s*x,0,z) for x,z in [(.092,.371),(.12,.456),(.161,.519),(.208,.55),
            (.25,.55),(.288,.525)]],[.02,.018,.016,.015,.015,.018],'70312B',fur,7)
        face.ball((s*.299,0,.513),(.060,.054,.060),'FFB929',light,9,6)
        face.ball((s*.299-.014,-.048,.532),(.016,.009,.015),'FFF9DA',white,7,4)
        hand = Sculpt('HandL' if s<0 else 'HandR',pivot=(s*.255,-.086,-.151))
        hand.ball((s*.293,-.103,-.212),(.045,.052,.099),'94451D',fur,9,6,
                  Matrix.Rotation(s*-.49,3,'Y'))
        hand.ball((s*.31,-.137,-.265),(.054,.049,.057),'C56D37',fur,8,5)
        hand.bake(hover)
        body.ball((s*.184,-.12,-.392),(.05,.058,.077),'A75725',fur,8,5,
                  Matrix.Rotation(s*-.55,3,'Y'))
        body.ball((s*.057,-.011,-.454),(.039,.044,.054),'82331C',fur,7,4)
        wing = Sculpt('WingL' if s<0 else 'WingR',pivot=(s*.212,.10,-.085))
        for x,z,rx,rz,theta in [(.488,.075,.31,.18,.575),(.432,-.19,.22,.106,-.48)]:
            center = V((s*x,.116,z))
            rot = Matrix.Rotation(-s*theta,3,'Y')
            wing.ball(center, (rx,.055,rz),
                   lambda u: 'F6BBEA' if u<.23 else '86D4FC' if u<.55 else 'AFF8F6' if u<.80 else 'FFF2C6',
                   silk,13,7,rot)
            for d in (-1,1):
                pts=[]
                for i in range(6):
                    k=i/5
                    u=-.75+1.54*k
                    v=d*(.22*sin(k*pi)+.12*k)
                    pts.append(center+rot@V((s*rx*u,-.055*sqrt(1-u*u-v*v),rz*v)))
                wing.tube(pts,[.005,.006,.006,.005,.004,.001],'FFF9DB',silk,4)
            # Pearly spots follow the curved wing surface through each flap.
            for u,v,r in [(.66,.32,.021),(.46,.49,.014),(.72,-.33,.012)]:
                glow = center+rot@V((s*rx*u,-.054*sqrt(1-u*u-v*v),rz*v))
                wing.ball(glow,(r,.008,r),'FFF8E7',silk,6,4,rot)
        wing.bake(hover)
    mouth.tube([(.058*i/4,-.34,.065+.031*(i/4)**2) for i in range(-4,5)],
               [.006,.009,.010,.010,.010,.010,.010,.009,.006],'5D1425',fur,6)
    # A peach tongue appears inside the open smile when Pip cheers.
    grin = Sculpt('Grin',pivot=(0,-.345,.075))
    grin.ball((0,-.344,.074),(.057,.013,.033),'591E34',fur,14,8)
    grin.ball((0,-.355,.061),(.036,.006,.014),'FF8793',fur,12,6)
    body.bake(hover)
    tail.bake(hover)
    head = face.bake(hover)
    pupil_pivot = eyes.bake(head)
    pupils.bake(pupil_pivot)
    mouth.bake(head)
    grin.bake(head)


def export(name):
    objects = list(bpy.context.scene.objects)
    tris = sum(len(obj.data.loop_triangles) for obj in objects if obj.type=="MESH")
    print(name, 'triangles', tris, 'surfaces',sum(len(obj.data.materials) for obj in objects if obj.type=="MESH"))
    bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'.glb')),export_format='GLB',
        export_yup=True,export_texcoords=False,export_animations=False,export_vertex_color='ACTIVE',
        export_cameras=False,export_lights=False,export_extras=False)


if __name__ == '__main__':
    for name,paint in [('jade',('06454D','006369','009D91','19C7A8')),
                       ('coral',('82152A','C33221','F03E25','FF5C32')),('firefly',None)]:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        if paint:
            ferry(name,paint)
        else:
            bug()
        export(name)
