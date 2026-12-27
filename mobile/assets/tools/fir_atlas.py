"""Adds two fir branches to the free cells 12 and 13 of the leaf atlas: small firs of Poly Haven's fir_sapling (CC0), rendered from
the side with Blender (bpy) and laid over each other. Needs `phget.py fir_sapling` in /tmp/ph. Usage: fir_atlas.py assets/textures/farm_leaves.png"""
import math, sys
import bpy
import numpy as np
from mathutils import Vector
from PIL import Image, ImageFilter
from scipy import ndimage

def render():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath='/tmp/ph/fir_sapling/fir_sapling.gltf')
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = 24; sc.cycles.use_denoising = False
    sc.render.film_transparent = True; sc.render.resolution_x = sc.render.resolution_y = 512; sc.view_settings.view_transform = 'Standard'
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (1, 1, 1, 1)
    s = bpy.data.objects.new('s', bpy.data.lights.new('s', 'SUN')); s.data.energy = 2.5; s.rotation_euler = (.9, .3, .5)
    c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); c.data.type = 'ORTHO'; c.rotation_euler = (math.pi / 2, 0, 0); sc.camera = c
    for o in (s, c): bpy.context.collection.objects.link(o)
    obs = [o for o in bpy.data.objects if o.type == 'MESH']; out = []
    for o in obs:
        for q in obs: q.hide_render = q != o
        P = [o.matrix_world @ Vector(b) for b in o.bound_box]; lo = [min(p[i] for p in P) for i in range(3)]; hi = [max(p[i] for p in P) for i in range(3)]
        c.data.ortho_scale = max(hi[0] - lo[0], hi[2] - lo[2]) * 1.02; c.location = ((lo[0] + hi[0]) / 2, lo[1] - 5, (lo[2] + hi[2]) / 2)
        sc.render.filepath = f'/tmp/{o.name}.png'; bpy.ops.render.render(write_still=True); im = Image.open(sc.render.filepath).convert('RGBA')
        out.append(im.crop(im.getchannel('A').getbbox()))
    return out

a, b, c = render()
at = Image.open(sys.argv[1]).convert('RGBA')
for cell, layers in ((12, (a, c, b)), (13, (b, c.transpose(Image.FLIP_LEFT_RIGHT), a.transpose(Image.FLIP_LEFT_RIGHT)))):
    o = Image.new('RGBA', (244, 248), (40, 60, 24, 0))
    for i, l in enumerate(layers):
        q = np.asarray(l.resize((244, 248), Image.LANCZOS)).astype(np.float32)
        q[..., :3] = 255 * (q[..., :3] / 255) ** .8 * (.7 + .22 * i) * np.array((.86, 1.04, .8), np.float32)
        o.alpha_composite(Image.fromarray(q.clip(0, 255).astype('uint8'), 'RGBA'))
    px = np.asarray(o); solid = px[..., 3] > 170
    idx = ndimage.distance_transform_edt(~solid, return_distances=False, return_indices=True)
    al = ndimage.maximum_filter(px[..., 3], 2); o = Image.fromarray(px[..., :3][idx[0], idx[1]]); o.putalpha(Image.fromarray(al))
    t = Image.new('RGBA', (256, 256), (40, 60, 24, 0)); t.paste(o, (6, 4)); at.paste(t, (cell % 4 * 256, cell // 4 * 256))
at.save(sys.argv[1])
