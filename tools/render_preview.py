"""Render the Firefly Ferry still using Blender 4.3 and the shipped models.

From the repository root, run
    blender --background --factory-startup --python-exit-code 1 --python tools/render_preview.py

The still uses the in-game perspective, with still-frame lighting, new poses and
a Cycles approximation of the real-time lake shader. No external assets needed.
Pass -- and a scene name (for example letter-grove) after
export_gallery.gd to render additional scenes from captured gameplay meshes.
"""
from math import radians, sqrt, tau, cos, sin
from pathlib import Path
from random import Random
import sys
import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
MODELS = ROOT / "game" / "models"
IMAGE = ROOT / "docs" / "firefly-ferry.jpg"
IMAGE.parent.mkdir(parents=True, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.device = 'CPU'
scene.cycles.samples = 48
scene.cycles.max_bounces = 3
scene.cycles.diffuse_bounces = 0
scene.cycles.glossy_bounces = 1
scene.cycles.sample_clamp_indirect = 2.0
scene.cycles.use_denoising = False
scene.render.resolution_x, scene.render.resolution_y = 1440, 810
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = 'JPEG'
scene.render.image_settings.quality = 96
scene.render.image_settings.color_mode = 'RGB'
scene.render.filepath = str(IMAGE)
scene.view_settings.view_transform = 'Khronos PBR Neutral'
scene.view_settings.exposure = -0.1

def rgb(h):
    def linear(i):
        v = i / 255.0
        return v / 12.92 if v <= 0.04045 else ((v + 0.055)/1.055)**2.4
    return tuple(linear(i) for i in bytes.fromhex(h)) + (1.,)

def mat(name, hex, emission=0.0, roughness=0.46):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    p = m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value = rgb(hex)
    p.inputs['Roughness'].default_value = roughness
    p.inputs['Emission Color'].default_value = rgb(hex)
    p.inputs['Emission Strength'].default_value = emission
    return m

def light_and_camera():
    scene.world = bpy.data.worlds.new('Sky')
    scene.world.use_nodes = True
    world = scene.world.node_tree.nodes.get('Background')
    world.inputs['Color'].default_value = (0.61,0.79,1.0,1)
    world.inputs['Strength'].default_value = 0.82
    scene.world.cycles.sampling_method = "NONE"
    bpy.ops.object.light_add(type='SUN', location=(-7,-5,10))
    key = bpy.context.object
    key.data.energy = 2.75
    key.data.angle = radians(13)
    key.data.color = (1.0,0.83,0.625)
    key.rotation_euler = Vector((7,5,-10)).to_track_quat('-Z','Y').to_euler()
    bpy.ops.object.camera_add(location=(0,-17.320508,10.7))
    camera = bpy.context.object
    camera.rotation_euler = (Vector((0,0,.93)) - camera.location).to_track_quat('-Z','Y').to_euler()
    camera.data.sensor_fit = 'VERTICAL'
    camera.data.angle_y = radians(28)
    camera.data.dof.use_dof = True
    camera.data.dof.focus_distance = 18.35
    camera.data.dof.aperture_fstop = .43
    scene.camera = camera

def water():
    bpy.ops.mesh.primitive_plane_add(size=120)
    lake = bpy.context.object
    lake.name = 'Lagoon'
    material = mat('Deep to shallow', '038782', roughness=0.115)
    lake.data.materials.append(material)
    node = material.node_tree.nodes.new
    link = material.node_tree.links.new
    surface = material.node_tree.nodes.get('Principled BSDF')
    surface.inputs['IOR'].default_value = 1.35
    position = node('ShaderNodeNewGeometry').outputs['Position']
    coords = node('ShaderNodeSeparateXYZ')
    link(position,coords.inputs[0])
    span = node('ShaderNodeMapRange')
    link(coords.outputs[1],span.inputs['Value'])
    span.inputs['From Min'].default_value = -6
    span.inputs['From Max'].default_value = 7
    ramp = node('ShaderNodeValToRGB')
    link(span.outputs['Result'],ramp.inputs[0])
    ramp.color_ramp.elements[0].color = rgb('03355b')
    ramp.color_ramp.elements[1].color = rgb('24b9bd')
    ramp.color_ramp.elements.new(.37).color = rgb('037d93')
    ramp.color_ramp.elements.new(.72).color = rgb('12a8ae')
    link(ramp.outputs[0],surface.inputs['Base Color'])
    stretch = node('ShaderNodeVectorMath')
    stretch.operation = 'MULTIPLY'
    link(position, stretch.inputs[0])
    stretch.inputs[1].default_value = (.76,3.7,1)
    waves = node('ShaderNodeTexNoise')
    waves.inputs['Scale'].default_value = 1.5
    waves.inputs['Detail'].default_value = 1.6
    link(stretch.outputs[0],waves.inputs['Vector'])
    normal = node('ShaderNodeBump')
    normal.inputs['Strength'].default_value = .37
    normal.inputs['Distance'].default_value = .095
    link(waves.outputs['Fac'],normal.inputs['Height'])
    link(normal.outputs['Normal'],surface.inputs['Normal'])
    # Tiny flattened water glints. Deliberately sparser near the interaction area.
    glint = [mat('Ripple', '54c6cd', .07), mat('Foam', 'a8ede2', .24)]
    random = Random(891)
    verts, faces, indices = [], [], []
    for i in range(125):
        x, y = random.uniform(-10,10), random.uniform(-6.8,9.5)
        if y < -1 and abs(x) < 6 and random.random() < .55:
            continue
        w, h = random.uniform(.037,.178), random.uniform(.008,.027)
        n = len(verts)
        verts.extend((x+w*cos(tau*j/8), y+h*sin(tau*j/8),.004) for j in range(8))
        faces.append(tuple(range(n,n+8)))
        indices.append(int(random.random() < .22))
    # Small broken highlights below the shore lanterns. Account for perspective
    # when projecting the reflections onto the level surface.
    glint += [mat('Amber reflection', 'FDBA4F', .42), mat('Warm breeze', '96A472', .08)]
    for lamp_x, bank_y in [(-7.16, 7.74),(-5.8, 7.58),(-4.36, 7.44),
                           (0, 7.38),(2.55, 7.49),(7.2, 6.6)]:
        for i in range(27):
            d = random.random()
            y = bank_y - 2.9 * d
            x = lamp_x * (17.32 + y) / 25.6 + random.gauss(0, .084 + d * .16)
            w = random.uniform(.024,.174) * (1 - .43 * d)
            h = random.uniform(.009,.044) * (1 - .68 * d)
            n = len(verts)
            verts.extend((x + w * cos(tau*j/8), y + h * sin(tau*j/8), .007) for j in range(8))
            faces.append(tuple(range(n,n+8)))
            indices.append(2 if random.random() > d**.5 else 3)
    mesh = bpy.data.meshes.new('Glints')
    mesh.from_pydata(verts, [], faces)
    for m in glint:
        mesh.materials.append(m)
    for face, idx in zip(mesh.polygons,indices):
        face.material_index = idx
    obj = bpy.data.objects.new('Ripple glints', mesh)
    scene.collection.objects.link(obj)

def ports():
    cream, dark, gold = mat('Ivory rim','fff5c8',.19), mat('Ink','09243b'), mat('Occupied','ffbd24',.80)
    for offset, slots in [(-3.36,3),(3.36,2)]:
        for i in range(slots):
            x = (i - (slots-1) / 2) * .59
            y = -(0.84 * sqrt(1 - (abs(x) / 2.64)**4) + .018)
            for r,dy,material in [(.205,0,cream),(.168,-.023,dark),(.124,-.045,gold)]:
                if i and material == gold:
                    continue
                bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=r, depth=.044, location=(offset+x, -3.7+y+dy,.38),rotation=(radians(90),0,0))
                obj = bpy.context.object
                obj.data.materials.append(material)
                bevel = obj.modifiers.new("Round lip", 'BEVEL')
                bevel.width = .009
                bevel.segments = 2


def asset(name, placement, pose=None):
    """Preserve the imported hierarchy and adjust only the actor's rig nodes."""
    old = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(MODELS / (name + '.glb')))
    pieces = set(bpy.data.objects) - old
    anchor = bpy.data.objects.new(name, None)
    scene.collection.objects.link(anchor)
    for obj in pieces:
        if obj.parent is None:
            obj.parent = anchor
    if pose:
        nodes = {obj.name.split(".")[0]: obj for obj in pieces}
        lean, glance, stroke, joy = pose
        for obj in pieces:
            obj.rotation_mode = 'XYZ'
        nodes['Hover'].rotation_euler.y = lean
        nodes['Face'].rotation_euler.y = .5 * lean
        nodes['Face'].rotation_euler.z = glance
        nodes['Pupils'].location.x += .05 * glance
        nodes['Ribbon'].rotation_euler.y = -.13 + stroke * .15
        nodes['Smile'].scale = (1 + .1 * joy, 1, 1 + .5 * joy)
        for suffix, sign in [('L',-1),('R',1)]:
            wing = nodes['Wing' + suffix]
            wing.rotation_euler = (.045 * stroke, -sign * (.06 + .16 * stroke), sign * (.22 + .18 * stroke))
            reach = 1.53 if sign > 0 else .63
            nodes['Hand' + suffix].rotation_euler = (-.26 * joy, -sign * reach * joy, 0)
    x, y, z, scale = placement
    anchor.location = (x,y,z)
    anchor.scale = (scale,scale,scale)


def fireflies():
    # Two seated, three waiting. One porthole per seat in the 3 + 2 round.
    for where, pose in [
        ((-2.20,-.45,1.53,1.25), (+.06, .12, .42,.2)),
        (( 0.00,-.45,1.62,1.25), (-.02,.00,-.4,1.0)),
        (( 2.20,-.45,1.52,1.25), (-.07,-.10,.72,.24)),
        ((-3.36,-3.7,1.36,.89), (-.05,.08,-.3,.18)),
        (( 3.36,-3.7,1.36,.89), (.045,-.10,.66,.72)),
    ]:
        asset("firefly", where, pose)


light_and_camera()
water()
if '--' in sys.argv:
    name = sys.argv[sys.argv.index('--') + 1]
    if name not in ('islands', 'pattern-pier', 'shape-studio', 'lily-trail', 'letter-grove', 'sound-safari'):
        raise ValueError('Unknown gallery scene')
    bpy.ops.import_scene.gltf(filepath=str(ROOT / "build" / "gallery" / (name + ".glb")))
    camera = next(obj for obj in bpy.context.selected_objects if obj.type == 'CAMERA')
    scene.camera = camera
    if name == 'lily-trail':
        camera.data.type = 'ORTHO'
        camera.data.ortho_scale = 10.3 * 16 / 9
    else:
        camera.data.sensor_fit = 'VERTICAL'
        camera.data.angle_y = radians(28)
    scene.render.resolution_x = 960
    scene.render.resolution_y = 540
    scene.cycles.samples = 24
    scene.render.filepath = str(ROOT / "docs" / (name + ".jpg"))
else:
    asset('shore', (0,0,0,1))
    asset('jade', (-3.36,-3.7,0,1))
    asset('coral', (3.36,-3.7,0,1))
    fireflies()
    ports()

for material in bpy.data.materials:
    material.cycles.emission_sampling = "NONE"
    # Match constant hemispherical mobile ambient while disabling noisy diffuse bounces.
    tree = material.node_tree
    if not tree:
        continue
    for bsdf in list(tree.nodes):
        if bsdf.type != 'BSDF_PRINCIPLED':
            continue
        ambient = tree.nodes.new('ShaderNodeMixRGB')
        ambient.blend_type = 'MULTIPLY'
        ambient.inputs[0].default_value = 1.
        ambient.inputs[2].default_value = (.30,.376,.51,1.)
        base = bsdf.inputs['Base Color']
        if base.is_linked:
            tree.links.new(base.links[0].from_socket,ambient.inputs[1])
        else:
            ambient.inputs[1].default_value = base.default_value
        old = bsdf.inputs['Emission Color']
        mix = tree.nodes.new('ShaderNodeMixRGB')
        mix.blend_type = 'ADD'
        mix.inputs[0].default_value = 1.0
        tree.links.new(ambient.outputs[0],mix.inputs[1])
        mix.inputs[2].default_value = tuple(c*bsdf.inputs['Emission Strength'].default_value for c in old.default_value)
        tree.links.new(mix.outputs[0],old)
        bsdf.inputs['Emission Strength'].default_value = 1
bpy.ops.render.render(write_still=True)
