"""Rebuild the lake diorama and floating flower beds with Blender 4.3 or newer.

    blender --background --factory-startup --python tools/make_shore.py

Blender Z is up. The lake sits at Z=0. All geometry is original and generated
here. Gradients and contact shading are baked into vertex colours, so the
runtime needs no textures or shadow maps. Habitat moves the two lily meshes.
"""
import math
import random
from pathlib import Path

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

rng = random.Random(573)
u, pick = rng.uniform, rng.choice
cos, sin, tau = math.cos, math.sin, math.tau
bpy.ops.wm.read_factory_settings(use_empty=True)
out = Path(__file__).resolve().parents[1] / 'game/models/shore.glb'
out.parent.mkdir(parents=True, exist_ok=True)
verts, faces, colors, glowing, smooth = [], [], [], [], []
batches = {'Shore': []}
batch = 'Shore'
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
    face(tuple(reversed(range(offset, offset + n))), False, glow)
    face(tuple(range(len(verts) - n, len(verts))), False, glow)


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


# Distant, cool silhouettes create depth beyond the warm front bank.
for y, z, h, color in [(18, -1.8, 3.7, '78adc9'), (15, -1.3, 2.25, '519aba'),
                        (13.4, -.8, 1.42, '388a9a')]:
    for i in range(-5, 6):
        oval(i * 3.2, y + u(-.2, .2), z, 3.7, 1.85, h * u(.76, 1.13), color)
oval(0, 13.26, -.52, 4.72, 1.42, 1.21, '428c9d', 12)
for i in range(-18, 19):
    x = i * .78 + u(-.25, .25)
    h = u(1.15, 2.9) + .1 * abs(x)
    lathe((x, u(12.4, 14.5), -.2), [(0, .68, .6), (h * .46, .31, .88),
          (h * .4, .48, .93), (h, .012, 1.36)], pick(['357793', '36778c', '427eba']), 6)

wood, beam, light = '864a3a', '543347', 'ffd95b'


def cottage(x, y, size, roof, cap):
    def pos(a, b, z):
        return (x + a * size, y + b * size, .42 + z * size)

    def pole(a, b, r, c, n=8, **kw):
        rod(pos(*a), pos(*b), r * size, c, n=n, **kw)

    for z, r, c in [(0, 1.035, beam), (.11, 1.087, wood)]:
        pole((0, 0, z), (0, 0, z + .15), r, c, 16)
    lathe(pos(0, 0, .05), [(0, 1, .46), (.36, 1.08, .89), (1, 1, 1),
          (1.55, .91, .56)], 'fbc87b', 16, (size,) * 3)
    # Two round portholes, recessed wood rims and golden cross panes.
    for sign in [-1, 1]:
        def point(radius, z=.89, tangent=0):
            return (sign * .69 * radius + .724 * tangent,
                    -.724 * radius + sign * .69 * tangent, z)
        pole(point(.88), point(1.055), .359, beam, 12)
        pole(point(1.05), point(1.103), .314, 'bd6137', 12)
        pole(point(1.099), point(1.122), .26, light, 12, glow=True)
        pole(point(1.13, .62), point(1.13, 1.16), .022, wood, 5)
        pole(point(1.13, tangent=-.27), point(1.13, tangent=.27), .022, wood, 5)
    for radius, yy, c in [(.365, -1.05, beam), (.295, -1.095, 'ad5431')]:
        lathe(pos(0, yy, .07), [(0, radius, .53), (.72, radius, 1),
              (.92, radius * .8, 1), (1, .08, 1)], c, 12, (size, size * .29, size))
    pole((0, -1.16, .78), (0, -1.19, .78), .115, light, 10, glow=True)
    pole((.16, -1.16, .43), (.16, -1.21, .43), .045, 'ffac41', 6)
    pole((0, 0, 1.38), (0, 0, 1.52), 1.25, beam, 18)
    for z, r, c in [(1.42, 1.37, roof), (1.88, 1.015, cap)]:
        lathe(pos(0, 0, z), [(0, r * .76, .45), (.05, r, .65),
              (.18, r * .97, 1), (.51, r * .62, 1.16), (.75, r * .12, 1.34)],
              c, 18, (size,) * 3, lobes=.074)
    # Two courses of scale-like shingles with projecting tips.
    for j, (r, z, c) in enumerate([(1.415, 1.42, roof), (1.057, 1.88, cap)]):
        for k in range(14):
            a = tau * (k + .5 * j) / 14
            leaf(pos(.13*cos(a), .13*sin(a), z + .746),
                 pos(r*cos(a), r*sin(a), z + .016),
                 r * size * .21, size * .142, c, .38)
    # Copper lintel, plank grooves, timber window sills.
    for s in [-1, 1]:
        pole((s * .093, -1.179, .165), (s * .093, -1.179, .642), .011, beam, 4)
        pole((s * .548, -.966, .55), (s * .952, -.566, .55), .046, wood, 5)
        lamps.append((Vector(pos(s * .86, -.92, .875)), size * .97))
    pole((0, -1.163, .76), (0, -1.177, .76), .155, beam, 10)
    pole((0, 0, 2.51), (.082, 0, 2.79), .102, wood)
    pole((.082, 0, 2.77), (.35, 0, 2.88), .085, wood)
    oval(*pos(.39, 0, 2.77), .21 * size, .16 * size, .09 * size, 'abd748')
    for i in range(3):
        oval(*pos(0, -1.23 - .24 * i, .093 - i * .06),
             .51 * size, .32 * size, .09 * size, 'dda46c')


for side in [-1, 1]:
    for i in range(5):
        x = side * (3.95 + 2.65 * i)
        oval(x, 10.33, -.31, 2.55, 2.73, .91, '70b349', 11)
        oval(x, 10.65, -.54, 2.68, 2.95, .85, '645669', 10)
    for i in range(11):
        x = side * (2.68 + 1.04 * i + u(-.4, .4))
        pine(x, u(10.6, 12.1), .24, u(2, 4.9), pick(['1d645f', '206579', '2e8b83']))
    for i in range(21):
        x = side * (2.11 + i * .49)
        rock(x, 7.95 + u(-.15, .18), 0, u(.26, .5))
        if min(abs(abs(x) - v) for v in [4.3, 7.25]) > .65:
            oval(x, 8.29, .29, .49, .46, u(.24, .51),
                 pick(['518936', '91c440', '38934e', '85ad34']))
    for i in range(8):
        x, y = side * pick([u(2.8, 3.39), u(5.25, 5.91), u(8.9, 10)]), u(7.85, 8.27)
        z = u(.62, 1.045)
        rod((x, y, .28), (x, y, z), .02, '789536', n=4)
        flower(x, y, z, .134, pick(['ffaade', 'ffda73', 'ffe9b6', 'b697ff']))

cottage(-7.2, 9.25, .925, 'b92c44', 'fc7541')
cottage(-4.33, 9.77, .715, '7544ac', 'bd72cb')
cottage(7.27, 9.28, .865, 'cb4735', 'ff952e')
# The bakery's terracotta chimney anchors the drifting wisps.
lathe((-3.79, 9.72, 1.70), [(0, .13, .59), (.55, .119, 1),
      (.56, .164, .84), (.65, .164, 1.13)], '9c5662', 7)
rod((-3.79, 9.72, 2.35), (-3.79, 9.72, 2.36), .102, beam, n=7)
pine(4.21, 9.74, .3, 3.28, '188075')
pine(5, 10, .3, 2.02, '307258')

# Short lantern dock on the eastern shore, plus shaded ground under the eaves.
for i in range(6):
    y = 7.91 - .264 * i
    rod((6.61, y, .27), (7.89, y, .27), .158, ['d69057', 'c47844'][i % 2], n=8)
for x in [6.63, 7.88]:
    rod((x, 6.62, -.25), (x, 6.62, .64), .105, wood, n=8)
    rod((x, 6.62, .62), (x, 6.62, .68), .118, 'e99f6e', n=8)
for x, y, size in [(-7.2, 9.25, .925), (-4.33, 9.77, .715), (7.27, 9.28, .865)]:
    oval(x, y, .552, 1.35 * size, 1.23 * size, .078, '537536', 12)
for x, y, size in [(-5.79, 8.35, 1), (6.62, 6.62, .87), (2.55, 8.32, .81)]:
    z = .55 + size * .87
    lamps.append((Vector((x, y - .14, z + .10)), 1.4))
    rod((x, y, .28), (x, y, z), .053, beam)
    rod((x, y, z - .11), (x, y, z), .157, wood)
    lathe((x, y, z), [(0, .112, .9), (.16, .166, 1), (.29, .11, 1.2)], light, 7, glow=True)
    lathe((x, y, z + .29), [(0, .184, .7), (.095, .106, 1), (.153, .047, 1.1)], beam)
for side in [-1, 1]:
    for j in range(16):
        x, y = side * u(2.8, 10.9), u(9.2, 10.76)
        for k in range(2):
            oval(x + u(-.27, .27), y + u(-.17, .17), .5, .42, .47, u(.28, .59),
                 pick(['419953', '367a46', '81b847', '68a738']), 6)

# Arched footbridge with rounded handrails and peg caps.
def height(x):
    return 1.05 - .119 * x * x


for j in range(19):
    x = (j - 9) * .25
    rod((x, 8.15, height(x)), (x, 9.34, height(x)), .145,
        pick(['cf8250', 'c37846', 'd68d53']), n=8)
for y in [8.19, 9.28]:
    for j in range(-4, 5):
        x = j * .56
        z = height(x)
        rod((x, y, z - .21), (x, y, z + .6), .077, wood)
        oval(x, y, z + .6, .108, .107, .087, 'f9ad4a', 5)
        if j < 4:
            for dz, r, c in [(-.14, .117, beam), (.46, .057, wood)]:
                rod((x, y, z + dz), (x + .56, y, height(x + .56) + dz), r, c)

# Tiny faceted lanterns on a drooping garland across the front rail.
for j in range(-4, 4):
    a = j * .56
    mid = (a + .28, 8.073, height(a + .28) + .296)
    for x in (a, a + .56):
        rod((x, 8.113, height(x) + .434), mid, .015, '7a4133', n=4)
    lathe(mid, [(-.099, .016, .55), (-.02, .059, 1.16), (.04, .025, 1)],
          'ffce4d', 5, glow=True)
    lamps.append((Vector(mid), .48))
# A carved golden emblem links the bridge to the lanterns.
rod((0, 8.12, .95), (0, 7.957, .95), .203, 'a75532', n=10)
rod((0, 8.01, .95), (0, 7.939, .95), .157, 'ffc746', n=10)
rod((0, 7.95, .95), (0, 7.935, .95), .117, beam, n=10)
rod((0, 7.94, .95), (0, 7.919, .95), .097, light, n=4, glow=True)

# Edges taper towards the camera to follow the frustum.
for side in [-1, 1]:
    for j in range(10):
        y = 7.48 - .52 * j
        x = side * (10.43 + y * .19)
        oval(x, y, -.3, 2.35, 1.73, .97, '458347')
        rock(x - side * 2.11, y, .068, u(.47, .78))
        oval(x - side * 1.81, y, .53, .72, .77, u(.35, .69), '6ba538')
    for j in range(3):
        x, y = side * (10.2 + j * .38), 4.8 + j * .74
        rod((x, y, .31), (x + side * .44, y, 3.46), .67, '61405a', .41, n=9)
        rod((x, y, 1.91), (x - side * 1.24, y, 3.87), .34, '6a4954', .17)
        for k in range(4):
            oval(x + u(-.43, .91) * side, y + u(-1, 1), u(3.58, 4.95),
                 1.71, 1.47, 1.31, pick(['309258', '138070', '64ab37', '21745e']))
    for x, y in [(8.58, 2.1), (9.07, 5.76), (7.78, -.53), (7.61, -4.55)]:
        for i in range(5):
            a, b, z = side * (x + u(-.24, .24)), y + u(-.3, .3), u(.67, 1.31)
            rod((a, b, -.1), (a - side * .24, b, z), .032, '9cb446', n=4)
            rod((a - side * .24, b, z), (a - side * .29, b, z + .29), .076, 'c56c37')
            rod((a, b, -.1), (a + u(-.42, .42), b, z * .93), .112, '83c045', .01, 5)
    for x, y, r in [(8.62, 1.47, .67), (8.83, 1.44, .94), (7.94, -.34, .73),
                     (7.79, -1.01, .6), (7.87, -3.95, .81), (7.69, -4.44, .71)]:
        rock(side * (x + (.32 if side > 0 else .12)), y, .19, r)
        if -.5 <= y <= 1.6:
            oval(side * (x + .41), y, .55, .55, .52, .37, '7ca33a')
    batch = 'LiliesWest' if side < 0 else 'LiliesEast'
    batches[batch] = []
    for i, (x, y, r) in enumerate([(6.21, -5.61, .44), (6.96, -5.46, .41),
                                   (5.69, -5.9, .235), (6.68, -6.14, .52),
                                   (7.65, -2.8, .43), (7.49, -.96, .28),
                                   (8.59, 3.36, .44)]):
        lathe((side * x, y, .061), [(-.071, r * .91, .52), (0, r, 1),
              (.021, r * .84, 1.11), (.011, r * .15, .64)], '3ca575', 12)
        if i in [0, 4, 6]:
            flower(side * x, y, .094, r * .82, 'ff82b8' if side < 0 else 'ffc0de')


        for j in range(6):
            a = tau * j / 6
            leaf((side * x, y, .085),
                 (side * x + r * .93 * cos(a), y + r * .93 * sin(a), .091),
                 .093 * r, .008, '6fb56d', .16)
        if i in [0, 4]:
            for j in range(5):
                a = tau * (j + .5) / 5
                leaf((side * x, y, .13),
                     (side * x + .86 * r * cos(a), y + .86 * r * sin(a), .25),
                     .23 * r, .02, 'ffbfdb', .41)
    batch = 'Shore'

# Keep the water clear. Layer grass, flowering reeds and dangling vines on the edges.
for side in [-1, 1]:
    for j in range(28):
        y = u(1.44, 7.57)
        x = side * (8.42 + .15 * y + u(-.19, .25))
        z = u(.45, .68)
        for k in range(6):
            a = tau * (k + .35 * j) / 6
            leaf((x, y, z), (x + .38 * cos(a), y + .37 * sin(a), z + u(.29, .69)),
                 u(.069, .13), .136, pick(['64aa62', '90c94a', '429356', 'b1cf55']))
        if j % 5 == 0:
            rod((x, y, z), (x, y, z+.68), .024, '47694a', n=4)
            for k in range(3):
                lathe((x, y, z + .44 + k * .125),
                      [(0, .061, .67), (.097, .128 - .012 * k, 1), (.174, .022, 1.23)],
                      ['ba6fc6', 'e991cb', 'ffb4d7'][k], 5)
    for j in range(4):
        x, y = (9.28 + u(-.58, .49)) * side, 4.23 + .77 * j
        z = 2.56 + u(-.44, .34)
        rod((x, y, z), (x + .06*side, y, 4.1), .024, '336337', n=4)
        for k in range(8):
            dx = (-1 if k % 2 else 1) * .36
            leaf((x, y, z + k * .17), (x + dx, y - .22, z + k * .17 - .26),
                 .155, .06, pick(['7ab748', '448f42', '4fac4b']))
        if j in [0, 2]:
            lathe((x, y, z), [(-.39, .065, .81), (-.21, .172, 1),
                  (-.068, .162, 1.12), (0, .044, 1.3)], light, 6, glow=True)
            rod((x, y, z - .038), (x, y, z + .032), .139, wood, n=6)
            lamps.append((Vector((x, y, z - .2)), 1.26))
    for j in range(31):
        x, y = side * u(2.45, 9.04), u(7.47, 8.12)
        if abs(abs(x) - 7.24) < .64 or abs(x + 4.33) < .52:
            continue
        z = u(.16, .32)
        for k in range(3):
            leaf((x, y, z), (x + (k-1) * .24, y - .17, z + u(.21, .55)), .079,
                 .062, pick(['99ba36', '62a948', 'b4d049', '7bbc2c']))
        if j % 3 == 0:
            flower(x, y, z + .26, .124, pick(['ffd64d', 'ffc2da', 'ffedc3']))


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
        if i in emitters:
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
    mesh.from_pydata([verts[i] for i in ids], [], [[index[j] for j in faces[i]] for i in selection])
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
    bpy.context.collection.objects.link(obj)
    mesh.calc_loop_triangles()
    triangles += len(mesh.loop_triangles)
    print(name, 'triangles:', len(mesh.loop_triangles))
print('Total shore triangles:', triangles)
assert triangles < 55000, 'Check mobile scene budget'
assert all(abs(p.x) >= (7 if p.y < 1 else 8) for p in verts if -5 <= p.y <= 6), 'Keep lake clear'
bpy.ops.export_scene.gltf(filepath=str(out), export_format='GLB', export_yup=True,
                          export_cameras=False, export_lights=False)
