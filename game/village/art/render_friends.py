"""Lantern Cove loading illustration, using the playable meshes.

From the repository root:
blender --background --factory-startup --python-exit-code 1 --python game/village/art/render_friends.py -- build/cover4.jpg

Add --draft after the output filename for a fast layout check. No external
textures are required. The lower quarter is reserved for the loading message.
"""
from math import radians, sin, cos, pi, tau
from pathlib import Path
from random import Random
import sys
import bpy
from mathutils import Vector, Matrix

ART = Path(__file__).resolve().parent
args = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
target = Path(args[0]) if args else ART.parents[2] / 'build/cover4.jpg'
target.parent.mkdir(exist_ok=True, parents=True)
draft = '--draft' in args

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.device = 'CPU'
scene.cycles.samples = 5 if draft else 42
scene.cycles.max_bounces = 2
scene.cycles.diffuse_bounces = 0
scene.cycles.glossy_bounces = 1
scene.cycles.sample_clamp_indirect = 2.0
scene.cycles.use_denoising = False
scene.render.resolution_x = 1920
scene.render.resolution_y = 1080
scene.render.resolution_percentage = 50 if draft else 100
scene.render.image_settings.file_format = 'JPEG'
scene.render.image_settings.quality = 94
scene.render.filepath = str(target.resolve())
scene.view_settings.view_transform = 'Khronos PBR Neutral'
scene.view_settings.exposure = -.08
scene.world = bpy.data.worlds.new('Milk blue')
scene.world.use_nodes = True
background = scene.world.node_tree.nodes['Background']
background.inputs['Color'].default_value = (.69,.82,1.,1)
background.inputs['Strength'].default_value = .56
scene.world.cycles.sampling_method = 'NONE'


def sun(direction, tint, energy, size):
    bpy.ops.object.light_add(type='SUN')
    source = bpy.context.object
    source.data.energy = energy
    source.data.angle = radians(size)
    source.data.color = tint
    source.rotation_euler = Vector(direction).to_track_quat('-Z','Y').to_euler()


sun((5,7,-9),(1.,.865,.715),2.55,17)
sun((-3,-5,-3),(1.,.715,.413),3.25,12)

bpy.ops.object.camera_add()
cam = bpy.context.object
scene.camera = cam
cam.location = Vector((0,-7.46,2.76))
aim = Vector((0,-.44,1.04))
cam.rotation_euler = (aim-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.sensor_fit = 'VERTICAL'
cam.data.angle_y = radians(34)
cam.data.dof.use_dof = True
cam.data.dof.focus_distance = 6.69
cam.data.dof.aperture_fstop = .34
cam.data.dof.aperture_blades = 9


def load(name):
    bpy.ops.import_scene.gltf(filepath=str(ART/(name+'.glb')))
    return {o.name.split('.')[0]:o for o in bpy.context.selected_objects}


load('village')


def pose(name,x,y,yaw,tilt,left,right):
    pieces = load(name)
    for o in pieces.values():
        if not o.parent:
            o.matrix_world = (Matrix.Translation((x,y,.119)) @
                              Matrix.Rotation(yaw,4,'Z') @ o.matrix_world)
    for o in pieces.values():
        o.rotation_mode='XYZ'
    pieces['Head'].rotation_euler = (radians(-9),tilt,.0)
    pieces['HandL'].rotation_euler = (.09,left,0)
    pieces['HandR'].rotation_euler = (.09,-right,0)
    if name=='poppy':
        pieces['EarL'].rotation_euler = (.18,-.23,0)
        pieces['EarR'].rotation_euler = (-.14,.05,0)
    elif name=='sunny':
        pieces['Smile'].rotation_euler.x = .14


pose('maple',-1.947,-.22,.274,.097,1.67,.09)
pose('poppy',0,-.53,.01,-.079,.54,.68)
pose('sunny',1.929,-.21,-.297,-.138,.06,1.43)

# Tinted ambient fill preserves the in-game vertex paint in shadow.
for material in bpy.data.materials:
    material.cycles.emission_sampling = 'NONE'
    tree = material.node_tree
    if not tree:
        continue
    for bsdf in list(tree.nodes):
        if bsdf.type != 'BSDF_PRINCIPLED':
            continue
        tint = tree.nodes.new('ShaderNodeMixRGB')
        tint.blend_type = 'MULTIPLY'
        tint.inputs[0].default_value = 1.
        tint.inputs[2].default_value = (.44,.467,.53,1) if 'Velvet' in material.name else (.293,.354,.438,1)
        base = bsdf.inputs['Base Color']
        if base.is_linked:
            tree.links.new(base.links[0].from_socket,tint.inputs[1])
        else:
            tint.inputs[1].default_value = base.default_value
        emission = bsdf.inputs['Emission Color']
        mix = tree.nodes.new('ShaderNodeMixRGB')
        mix.blend_type = 'ADD'
        mix.inputs[0].default_value = 1.
        mix.inputs[2].default_value = tuple(c*bsdf.inputs['Emission Strength'].default_value for c in emission.default_value)
        tree.links.new(tint.outputs[0],mix.inputs[1])
        tree.links.new(mix.outputs[0],emission)
        bsdf.inputs['Emission Strength'].default_value = 1.

# Garden flowers frame the edges. The central mosaic stays clear for the UI.
def paint(title,value,glow=.0):
    mat = bpy.data.materials.new(title)
    mat.use_nodes = True
    node = mat.node_tree.nodes.get('Principled BSDF')
    node.inputs['Base Color'].default_value = (*value,1)
    node.inputs['Emission Color'].default_value = (*value,1)
    node.inputs['Emission Strength'].default_value = glow
    node.inputs['Roughness'].default_value = .73
    mat.cycles.emission_sampling = 'NONE'
    return mat


def bud(p,scale,shade,rot=(0,0,0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=12,ring_count=8,location=p)
    obj=bpy.context.object
    obj.scale=scale
    obj.rotation_euler=rot
    obj.data.materials.append(shade)
    for f in obj.data.polygons:
        f.use_smooth=True


cream = paint('Cloud',(1.,.68,.48),.75)
rose = paint('Pink',(.96,.16,.26),.28)
coral = paint('Flame',(1.,.29,.13),.36)
amber = paint('Sun',(1.,.5,.074),1.25)
gold = paint('Mote',(1.,.73,.18),2.1)
greens = [paint('Leaf',v,.28) for v in [(.14,.58,.11),(.085,.35,.051),(.31,.69,.065)]]
rng=Random(993)
for side in [-1,1]:
    for order in range(24):
        a = order*2.4
        x = side*(2.58+rng.uniform(-.37,.74))
        y = -1.59+rng.uniform(-.5,.47)
        h = rng.uniform(.28,.69)
        bud((x,y,h*.46),(.16,.103,h*.74),rng.choice(greens),(0,.77*sin(a),a))
    for j,(x,y,h,r) in enumerate([(2.24,-1.92,.51,.12),(2.93,-1.24,.68,.134),
                                  (2.74,-1.82,.82,.153),(2.61,-1.29,.52,.101)]):
        tint = [cream,coral,rose,cream][(j+side)%4]
        for a in [tau*k/5 for k in range(5)]:
            bud((side*x+r*cos(a),y+r*.28*sin(a),h+r*sin(a)),(.81*r,.68*r,.87*r),tint)
        bud((side*x,y-.052,h),(.77*r,.69*r,.78*r),amber)
    for j in range(17):
        x = side*rng.uniform(2.2,5.3)
        y = rng.uniform(-.95,2.86)
        h = rng.uniform(.7,2.83)
        r = rng.uniform(.016,.042)
        if y>.22:
            bud((x,y,h),(r,r,r),gold)
    for x,y,h,w in [(3.16,-.29,1.83,.117),(2.94,-.11,2.1,.045),
                    (1.018,-1.11,2.47,.063),(3.31,-.55,.94,.057)]:
        centre=Vector((side*x,y,h+side*.072))
        verts = [centre]
        for j in range(8):
            a=tau*j/8
            length = w*(1.0 if j%2==0 else .31)
            verts.append(centre+Vector((length*cos(a),0,length*1.41*sin(a))))
        mesh=bpy.data.meshes.new('Star')
        mesh.from_pydata(verts,[],[(0,1+j,1+(j+1)%8) for j in range(8)])
        obj=bpy.data.objects.new('Spark',mesh)
        bpy.context.collection.objects.link(obj)
        obj.data.materials.append(gold)


bpy.ops.render.render(write_still=True)
