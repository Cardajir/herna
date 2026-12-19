#!/usr/bin/env python3
"""Generates every non-character model of Farm Rush with Sculta: goods, crops, machines,
counters, buildings, nature and props for the three businesses.

Z is up, fronts face -Y (Godot turns -Y into +Z). Units are metres.

    python3 gen_world.py [out_dir]        RENDER=1 also writes an iso preview per model
"""
import os, subprocess, sys

OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "world")
SCULTA = os.environ.get("SCULTA", "node /opt/sculta/node_modules/sculta-3d/bin/sculta.mjs")
M = {}


def model(fn):
    M[fn.__name__] = fn
    return fn


def m(name, rgb, r=0.7, met=0.0, em=None):
    s = '| mat("%s", color=(%.3f, %.3f, %.3f), roughness=%.2f, metallic=%.2f' % (name, *rgb, r, met)
    if em:
        s += ", emissive=(%.3f, %.3f, %.3f), emissive_strength=%.1f" % (*em[0], em[1])
    return s + ")"


WOOD = (0.72, 0.5, 0.3)
WOOD_D = (0.52, 0.33, 0.18)
LEAF = (0.36, 0.65, 0.25)
LEAF_D = (0.25, 0.5, 0.18)


def crate_lines(prefix="crate"):
    # an open wooden crate 0.7 x 0.5 x 0.32 with slats
    return [
        f"{prefix} = box(0.7, 0.5, 0.3, z0=0) | bevel(vertical, 0.02) | shell(0.035, open_top=true) {m('crate_wood', WOOD, 0.85)}",
        f"{prefix}_slats = [box(0.72, 0.52, 0.04, at=(0, 0, z)) | shell(0.012, open_top=false) for z in [0.08, 0.22]] {m('crate_slat', WOOD_D, 0.85)}",
    ]


# ------------------------------------------------------------------ farm goods
@model
def crate_tomato():
    L = crate_lines()
    L.append(f"tomatoes = [sphere(0.085, segs=14, rings=10, at=(-0.24 + (i % 4) * 0.16 + (i // 4 % 2) * 0.05, -0.13 + (i // 4) * 0.13, 0.27 + rand(i, 3) * 0.04)) | scale(1, 1, 0.85) for i in range(12)] {m('tomato', (0.88, 0.16, 0.12), 0.35)}")
    L.append(f"stems = [cyl(0.03, 0.02, segs=6, at=(-0.24 + (i % 4) * 0.16 + (i // 4 % 2) * 0.05, -0.13 + (i // 4) * 0.13, 0.335 + rand(i, 3) * 0.04)) for i in range(12)] {m('stem', LEAF_D, 0.6)}")
    return L


@model
def crate_carrot():
    L = crate_lines()
    L.append(f"carrots = [cone(0.045, 0.008, 0.34) | rot(90, 0, 0) | rot(0, 0, -10 + rand(i, 2) * 20) | move(-0.25 + (i % 6) * 0.1, 0.02, 0.28 + (i // 6) * 0.05) for i in range(12)] {m('carrot', (0.98, 0.5, 0.12), 0.5)}")
    L.append(f"carrot_tops = [cone(0.05, 0.0, 0.14) | rot(-80, 0, 0) | move(-0.25 + (i % 6) * 0.1, 0.2, 0.3 + (i // 6) * 0.05) for i in range(12)] {m('carrot_top', LEAF, 0.6)}")
    return L


@model
def crate_potato():
    L = crate_lines()
    L.append(f"potatoes = [sphere(0.08, segs=12, rings=8) | scale(1.25, 1, 0.8) | rot(0, 0, rand(i, 5) * 180) | move(-0.23 + (i % 4) * 0.155, -0.12 + (i // 4) * 0.12, 0.27 + rand(i, 1) * 0.04) for i in range(12)] {m('potato', (0.78, 0.6, 0.38), 0.9)}")
    return L


@model
def plant_tomato():
    return [
        f"stake = cyl(0.018, 0.75, segs=8, z0=0) {m('stake', WOOD_D, 0.8)}",
        f"vine = [sphere(0.13, segs=12, rings=8) | scale(1, 1, 0.8) | move(rand(i, 1) * 0.12 - 0.06, rand(i, 2) * 0.12 - 0.06, 0.2 + i * 0.16) for i in range(4)] {m('leaf', LEAF, 0.7)}",
        f"fruit = [sphere(0.055, segs=12, rings=8, at=(0.09 * cos(i * 2.1), 0.09 * sin(i * 2.1) - 0.04, 0.18 + i * 0.12)) for i in range(5)] {m('tomato', (0.9, 0.18, 0.12), 0.35)}",
    ]


@model
def plant_carrot():
    return [
        f"tops = [box(0.05, 0.012, 0.32) | rot(0, 0, i * 36) | rot(12 * cos(i * 1.3), 12 * sin(i * 1.3), 0) | move(0, 0, 0.18) for i in range(7)] {m('carrot_top', LEAF, 0.6)}",
        f"fronds = [sphere(0.045, segs=8, rings=6) | scale(1, 0.4, 1) | rot(0, 0, i * 36) | move(0.05 * cos(i * 0.9), 0.05 * sin(i * 0.9), 0.34) for i in range(7)] {m('carrot_top', LEAF, 0.6)}",
        f"shoulder = cone(0.05, 0.04, 0.05, z0=0) {m('carrot', (0.98, 0.5, 0.12), 0.5)}",
    ]


@model
def plant_potato():
    return [f"bush = [sphere(0.12, segs=12, rings=8) | scale(1, 1, 0.75) | move(0.1 * cos(i * 2.4), 0.1 * sin(i * 2.4), 0.12 + rand(i, 1) * 0.08) for i in range(5)] {m('leaf', LEAF_D, 0.7)}",
            f"flowers = [sphere(0.03, segs=8, rings=6, at=(0.12 * cos(i * 2.1 + 1), 0.12 * sin(i * 2.1 + 1), 0.28)) for i in range(3)] {m('flower', (0.95, 0.92, 0.98), 0.6)}"]


# ------------------------------------------------------------------ deli goods
@model
def crate_cheese():
    L = crate_lines()
    L.append(f"wheels = [cyl(0.15, 0.1, segs=24, at=(x, y, 0.24)) | bevel(top_rim, 0.02) for (x, y) in [(-0.17, -0.1), (0.17, -0.1), (-0.17, 0.11), (0.17, 0.11)]] {m('cheese', (0.98, 0.78, 0.3), 0.55)}")
    L.append(f"wedge = extrude2d([(0, 0), (0.18, -0.07), (0.18, 0.07)], 0.29, 0.39) | move(-0.08, 0, 0) {m('cheese_cut', (1.0, 0.88, 0.45), 0.6)}")
    return L


@model
def crate_ham():
    L = crate_lines()
    L.append(f"hams = [revolve([(0.0, 0.0), (0.09, 0.03), (0.12, 0.14), (0.09, 0.26), (0.03, 0.32), (0.0, 0.32)], segs=18) | rot(90, 0, 90) | move(-0.16, y, 0.36) for y in [-0.1, 0.12]] {m('ham', (0.82, 0.42, 0.36), 0.5)}")
    L.append(f"bones = [cyl(0.02, 0.1, segs=8, axis=x, at=(0.22, y, 0.36)) for y in [-0.1, 0.12]] {m('bone', (0.96, 0.93, 0.85), 0.5)}")
    return L


@model
def crate_steak():
    return [
        f"tray = box(0.7, 0.5, 0.06, z0=0) | bevel(vertical, 0.05) | shell(0.015, open_top=true) {m('tray', (0.92, 0.92, 0.94), 0.4)}",
        f"paper = box(0.62, 0.42, 0.01, z0=0.016) {m('paper', (0.95, 0.9, 0.8), 0.9)}",
        f"steaks = [cyl(0.14, 0.045, segs=20, at=(x, y, 0.03)) | scale(1.25, 0.85, 1) for (x, y) in [(-0.17, -0.09), (0.17, -0.09), (0.0, 0.11)]] {m('steak', (0.72, 0.18, 0.18), 0.45)}",
        f"fat = [torus(0.13, 0.012, segs=20, rings=6, at=(x, y, 0.06)) | scale(1.25, 0.85, 1) for (x, y) in [(-0.17, -0.09), (0.17, -0.09), (0.0, 0.11)]] {m('fat', (0.98, 0.92, 0.85), 0.6)}",
    ]


# ------------------------------------------------------------------ diner goods
@model
def plate_burger():
    return [
        f"plate = cyl(0.3, 0.03, segs=32, z0=0) | bevel(top_rim, 0.01) {m('plate', (0.97, 0.97, 0.95), 0.25)}",
        f"bun_low = cyl(0.17, 0.05, segs=24, z0=0.03) | bevel(all, 0.02) {m('bun', (0.9, 0.62, 0.3), 0.6)}",
        f"patty = cyl(0.18, 0.05, segs=24, z0=0.08) | bevel(all, 0.015) {m('patty', (0.42, 0.24, 0.14), 0.7)}",
        f"cheese = box(0.3, 0.3, 0.012, z0=0.13) | rot(0, 0, 45) {m('cheese', (1.0, 0.8, 0.2), 0.5)}",
        f"lettuce = cyl(0.19, 0.02, segs=10, z0=0.142) {m('lettuce', (0.45, 0.8, 0.3), 0.6)}",
        f"bun_top = sphere(0.18, segs=24, rings=12) | scale(1, 1, 0.6) | intersect(box(0.5, 0.5, 0.2, z0=0)) | move(0, 0, 0.16) {m('bun', (0.9, 0.62, 0.3), 0.6)} | smooth(60)",
        f"seeds = [sphere(0.012, segs=6, rings=4, at=(0.1 * cos(i * 1.3), 0.1 * sin(i * 1.3), 0.255 - 0.0 * i)) | scale(1.6, 1, 0.6) for i in range(6)] {m('seed', (1.0, 0.95, 0.8), 0.6)}",
        f"fries = [box(0.025, 0.025, 0.14) | rot(70, 0, i * 25) | move(0.18 + rand(i, 1) * 0.06, -0.1 + i * 0.04, 0.07) for i in range(6)] {m('fries', (1.0, 0.82, 0.35), 0.6)}",
    ]


@model
def bowl_stew():
    return [
        f"plate = cyl(0.3, 0.025, segs=32, z0=0) {m('plate', (0.97, 0.97, 0.95), 0.25)}",
        f"bowl = revolve([(0.0, 0.025), (0.12, 0.025), (0.2, 0.08), (0.24, 0.2), (0.0, 0.2)], segs=32) | shell(0.02, open_top=true) {m('bowl', (0.85, 0.35, 0.25), 0.4)}",
        f"stew = cyl(0.215, 0.02, segs=32, z0=0.16) {m('stew', (0.6, 0.3, 0.12), 0.5)}",
        f"chunks = [sphere(0.03, segs=8, rings=6, at=(0.12 * cos(i * 1.7), 0.12 * sin(i * 1.7), 0.18)) for i in range(5)] {m('carrot', (0.98, 0.55, 0.15), 0.5)}",
        f"herbs = [sphere(0.015, segs=6, rings=4, at=(0.08 * cos(i * 2.3 + 1), 0.08 * sin(i * 2.3 + 1), 0.185)) for i in range(5)] {m('herb', (0.3, 0.6, 0.2), 0.6)}",
    ]


@model
def plate_dinner():
    return [
        f"plate = cyl(0.32, 0.03, segs=32, z0=0) | bevel(top_rim, 0.01) {m('plate', (0.97, 0.97, 0.95), 0.25)}",
        f"steak = cyl(0.14, 0.05, segs=20, at=(-0.07, 0, 0.055)) | scale(1.3, 0.9, 1) {m('steak', (0.5, 0.25, 0.14), 0.6)}",
        f"grill = [box(0.02, 0.22, 0.008, at=(-0.07 + x, 0, 0.082)) for x in [-0.08, 0.0, 0.08]] {m('grill_mark', (0.2, 0.1, 0.06), 0.7)}",
        f"mash = sphere(0.1, segs=16, rings=10) | scale(1, 1, 0.6) | move(0.16, 0.08, 0.04) {m('mash', (0.98, 0.93, 0.75), 0.7)}",
        f"peas = [sphere(0.022, segs=8, rings=6, at=(0.15 + 0.05 * cos(i * 1.4), -0.12 + 0.05 * sin(i * 1.4), 0.05)) for i in range(7)] {m('peas', (0.4, 0.75, 0.25), 0.5)}",
    ]


# ------------------------------------------------------------------ machines
@model
def fridge():
    return [
        f"body = box(1.4, 0.8, 2.1, z0=0) | bevel(vertical, 0.08, segs=2) {m('fridge', (0.93, 0.95, 0.97), 0.35, 0.2)}",
        f"glass = box(1.2, 0.05, 1.6, at=(0, -0.4, 1.2)) {m('fridge_glass', (0.6, 0.82, 0.92), 0.1, 0.3)}",
        f"shelves = [box(1.16, 0.04, 0.03, at=(0, -0.43, z)) for z in [0.75, 1.15, 1.55]] {m('chrome', (0.8, 0.82, 0.85), 0.2, 0.9)}",
        f"cheeses = [cyl(0.1, 0.07, segs=16, axis=y, at=(-0.4 + i * 0.27, -0.45, z)) for (i, z) in [(0, 0.85), (1, 0.85), (2, 0.85), (3, 0.85), (0, 1.25), (2, 1.25), (1, 1.65), (3, 1.65)]] {m('cheese', (0.98, 0.78, 0.3), 0.55)}",
        f"handle = cyl(0.025, 1.0, segs=8, at=(0.55, -0.45, 1.2)) {m('chrome', (0.8, 0.82, 0.85), 0.2, 0.9)}",
        f"sign = box(1.2, 0.06, 0.25, at=(0, -0.38, 2.22)) | bevel(vertical, 0.05) {m('sign_blue', (0.2, 0.5, 0.85), 0.4, 0.0, ((0.2, 0.5, 0.9), 0.6))}",
    ]


@model
def smoker():
    return [
        f"barrel = cyl(0.42, 1.3, segs=28, axis=x, at=(0, 0, 0.95)) {m('smoker', (0.18, 0.18, 0.2), 0.45, 0.6)}",
        f"legs = [cyl(0.04, 0.7, segs=8, at=(x, y, 0.35)) for (x, y) in [(-0.5, -0.25), (0.5, -0.25), (-0.5, 0.25), (0.5, 0.25)]] {m('iron', (0.15, 0.15, 0.16), 0.5, 0.7)}",
        f"chimney = cyl(0.08, 0.9, segs=12, at=(0.5, 0.1, 1.7)) {m('smoker', (0.18, 0.18, 0.2), 0.45, 0.6)}",
        f"fire = box(0.5, 0.4, 0.35, at=(-0.55, 0, 0.55)) | bevel(vertical, 0.04) {m('firebox', (0.25, 0.2, 0.18), 0.6, 0.4)}",
        f"glow = box(0.3, 0.05, 0.15, at=(-0.55, -0.21, 0.55)) {m('ember', (1.0, 0.45, 0.1), 0.6, 0.0, ((1.0, 0.4, 0.1), 3.0))}",
        f"handle = arc_tube(center=(0, -0.5, 1.0), rx=0.2, rz=0.1, start=-90, end=90, r=0.02) | rot(0, 0, 90) | move(0, 0, 0) {m('wood_handle', WOOD, 0.7)}",
    ]


@model
def butcher_block():
    return [
        f"block = box(1.3, 0.8, 0.85, z0=0) | bevel(vertical, 0.05) {m('block', (0.78, 0.55, 0.32), 0.8)}",
        f"top = box(1.36, 0.86, 0.16, z0=0.85) | bevel(all, 0.03) {m('block_top', (0.88, 0.68, 0.45), 0.7)}",
        f"cleaver = box(0.28, 0.02, 0.14, at=(0.25, -0.1, 1.08)) | rot(0, 0, 20) {m('steel', (0.82, 0.84, 0.88), 0.2, 0.9)}",
        f"cleaver_h = cyl(0.025, 0.18, segs=8, axis=x, at=(0.47, -0.02, 1.06)) {m('wood_handle', WOOD_D, 0.7)}",
        f"meat = cyl(0.17, 0.06, segs=18, at=(-0.25, 0.05, 1.04)) | scale(1.3, 0.9, 1) {m('steak', (0.72, 0.18, 0.18), 0.45)}",
        f"hooks = [cyl(0.012, 0.25, segs=6, at=(x, 0.38, 1.8)) for x in [-0.4, 0.0, 0.4]] + [box(1.3, 0.04, 0.04, at=(0, 0.38, 1.93))] {m('steel', (0.82, 0.84, 0.88), 0.2, 0.9)}",
        f"rail_posts = [box(0.05, 0.05, 1.1, at=(x, 0.38, 1.4)) for x in [-0.62, 0.62]] {m('steel', (0.82, 0.84, 0.88), 0.2, 0.9)}",
        f"hung = [revolve([(0.0, 0.0), (0.08, 0.03), (0.1, 0.12), (0.07, 0.22), (0.0, 0.25)], segs=14) | move(x, 0.38, 1.42) for x in [-0.4, 0.0, 0.4]] {m('ham', (0.82, 0.42, 0.36), 0.5)}",
    ]


@model
def griddle():
    return [
        f"base = box(1.4, 0.8, 0.9, z0=0) | bevel(vertical, 0.04) {m('steel', (0.75, 0.77, 0.8), 0.3, 0.8)}",
        f"plate = box(1.3, 0.7, 0.05, z0=0.9) {m('griddle', (0.15, 0.15, 0.16), 0.4, 0.6)}",
        f"patties = [cyl(0.09, 0.04, segs=16, at=(x, y, 0.97)) for (x, y) in [(-0.4, -0.1), (-0.1, 0.12), (0.2, -0.12), (0.45, 0.1)]] {m('patty', (0.42, 0.24, 0.14), 0.7)}",
        f"knobs = [cyl(0.035, 0.04, segs=12, axis=y, at=(x, -0.42, 0.7)) for x in [-0.45, -0.15, 0.15, 0.45]] {m('knob', (0.15, 0.15, 0.15), 0.4)}",
        f"hood = box(1.5, 0.7, 0.35, at=(0, 0.1, 2.1)) | bevel(vertical, 0.05) {m('steel', (0.75, 0.77, 0.8), 0.3, 0.8)}",
        f"hood_posts = [box(0.05, 0.05, 1.0, at=(x, 0.4, 1.45)) for x in [-0.7, 0.7]] {m('steel', (0.75, 0.77, 0.8), 0.3, 0.8)}",
    ]


@model
def stove_pot():
    return [
        f"base = box(1.2, 0.8, 0.9, z0=0) | bevel(vertical, 0.04) {m('stove', (0.85, 0.25, 0.2), 0.4, 0.2)}",
        f"top = box(1.2, 0.8, 0.04, z0=0.9) {m('steel', (0.75, 0.77, 0.8), 0.3, 0.8)}",
        f"oven_door = box(0.9, 0.04, 0.45, at=(0, -0.41, 0.45)) | bevel(vertical, 0.02) {m('glass_dark', (0.12, 0.12, 0.14), 0.2, 0.3)}",
        f"pot = cyl(0.32, 0.4, segs=28, z0=0.94) | shell(0.025, open_top=true) {m('pot', (0.78, 0.8, 0.83), 0.25, 0.9)}",
        f"stew = cyl(0.3, 0.03, segs=28, z0=1.28) {m('stew', (0.6, 0.3, 0.12), 0.5)}",
        f"pot_handles = [box(0.1, 0.05, 0.04, at=(x, 0, 1.3)) for x in [-0.36, 0.36]] {m('pot', (0.78, 0.8, 0.83), 0.25, 0.9)}",
        f"ladle = cyl(0.015, 0.6, segs=6, at=(0.1, 0.05, 1.45)) | rot(15, 0, 0) {m('pot', (0.78, 0.8, 0.83), 0.25, 0.9)}",
    ]


@model
def oven():
    return [
        f"body = box(1.3, 0.85, 1.5, z0=0) | bevel(vertical, 0.08, segs=2) {m('oven_brick', (0.75, 0.35, 0.25), 0.8)}",
        f"dome = sphere(0.65, segs=28, rings=14) | intersect(box(2, 2, 0.7, z0=0)) | scale(1, 0.65, 0.9) | move(0, 0, 1.5) {m('oven_brick', (0.75, 0.35, 0.25), 0.8)} | smooth(50)",
        f"mouth = box(0.6, 0.1, 0.45, at=(0, -0.42, 1.05)) | bevel(vertical, 0.08) {m('oven_dark', (0.1, 0.07, 0.06), 0.9)}",
        f"fire = box(0.45, 0.05, 0.15, at=(0, -0.45, 0.9)) {m('ember', (1.0, 0.45, 0.1), 0.6, 0.0, ((1.0, 0.45, 0.1), 3.0))}",
        f"chimney = cyl(0.11, 0.5, segs=12, at=(0.25, 0.1, 2.2)) {m('steel', (0.4, 0.4, 0.42), 0.4, 0.6)}",
    ]


# ------------------------------------------------------------------ counters
def counter_common(body, top, extra):
    return [f"counter = box(3.0, 1.1, 1.0, z0=0) | bevel(vertical, 0.06) {body}", f"top = box(3.2, 1.3, 0.08, z0=1.0) | bevel(vertical, 0.05) {top}"] + extra


@model
def stall_farm():
    return counter_common(m('stall_wood', (0.72, 0.47, 0.27), 0.75), m('stall_top', (0.86, 0.66, 0.42), 0.6), [
        f"planks = [box(3.02, 0.04, 0.05, at=(0, -0.56, 0.25 + i * 0.25)) for i in range(3)] {m('stall_plank', (0.55, 0.34, 0.19), 0.8)}",
        f"posts = [cyl(0.07, 2.5, segs=12, at=(x, 0.55, 1.33)) for x in [-1.5, 1.5]] {m('stall_post', (0.6, 0.38, 0.22), 0.7)}",
        f"awning_red = [box(0.4, 1.0, 0.06) | rot(18, 0, 0) | move(-1.4 + i * 0.8, 0.95, 2.5) for i in range(4)] {m('awning_red', (0.88, 0.22, 0.2), 0.55)}",
        f"awning_white = [box(0.4, 1.0, 0.06) | rot(18, 0, 0) | move(-1.0 + i * 0.8, 0.95, 2.5) for i in range(4)] {m('awning_white', (0.98, 0.95, 0.9), 0.55)}",
        f"baskets = [cyl(0.16, 0.14, segs=16, at=(x, -0.2, 1.08)) | shell(0.02, open_top=true) for x in [-1.3, 1.3]] {m('basket', (0.8, 0.62, 0.35), 0.9)}",
        f"apples = [sphere(0.05, segs=10, rings=8, at=(-1.3 + 2.6 * (i // 3) + 0.05 * cos(i * 2.1), -0.2 + 0.05 * sin(i * 2.1), 1.2)) for i in range(6)] {m('apple', (0.85, 0.2, 0.15), 0.4)}",
    ])


@model
def counter_deli():
    return counter_common(m('deli_body', (0.2, 0.45, 0.35), 0.5), m('marble', (0.96, 0.95, 0.93), 0.25), [
        f"trim = box(3.02, 1.12, 0.08, z0=0.05) {m('deli_trim', (0.85, 0.75, 0.45), 0.3, 0.7)}",
        f"panels = [box(0.8, 0.03, 0.6, at=(-1.0 + i * 1.0, -0.56, 0.5)) | bevel(vertical, 0.03) for i in range(3)] {m('deli_panel', (0.16, 0.38, 0.3), 0.5)}",
        f"case_glass = box(1.0, 0.04, 0.35, at=(0.9, 0.35, 1.25)) | rot(-25, 0, 0) {m('glass', (0.75, 0.9, 0.95), 0.05, 0.2)}",
        f"scale_base = box(0.35, 0.3, 0.08, at=(-1.15, 0.25, 1.12)) | bevel(vertical, 0.04) {m('chrome', (0.82, 0.84, 0.88), 0.2, 0.9)}",
        f"scale_dial = cyl(0.12, 0.04, segs=20, axis=y, at=(-1.15, 0.4, 1.3)) {m('dial', (0.98, 0.95, 0.85), 0.4)}",
        f"canopy = box(3.3, 1.2, 0.08) | rot(15, 0, 0) | move(0, 1.35, 2.55) {m('canopy_green', (0.2, 0.5, 0.38), 0.6)}",
        f"canopy_posts = [cyl(0.05, 2.5, segs=12, at=(x, 0.85, 1.3)) for x in [-1.5, 1.5]] {m('iron', (0.15, 0.15, 0.16), 0.4, 0.7)}",
        f"sign = box(1.6, 0.08, 0.35, at=(0, 1.9, 2.75)) | rot(15, 0, 0) {m('sign_cream', (0.98, 0.93, 0.8), 0.6)}",
    ])


@model
def counter_diner():
    return counter_common(m('diner_red', (0.85, 0.18, 0.18), 0.35, 0.1), m('diner_top', (0.95, 0.95, 0.96), 0.2), [
        f"chrome_band = box(3.02, 1.12, 0.1, z0=0.82) {m('chrome', (0.85, 0.87, 0.9), 0.15, 0.95)}",
        f"chrome_base = box(3.04, 1.14, 0.1, z0=0.0) {m('chrome', (0.85, 0.87, 0.9), 0.15, 0.95)}",
        f"stools = [cyl(0.2, 0.08, segs=20, at=(x, 1.0, 0.72)) for x in [-1.0, 0.0, 1.0]] {m('diner_red', (0.85, 0.18, 0.18), 0.35, 0.1)}",
        f"stool_legs = [cyl(0.035, 0.7, segs=10, at=(x, 1.0, 0.35)) for x in [-1.0, 0.0, 1.0]] {m('chrome', (0.85, 0.87, 0.9), 0.15, 0.95)}",
        f"napkins = box(0.15, 0.1, 0.16, at=(-1.2, 0.3, 1.16)) | bevel(vertical, 0.02) {m('chrome', (0.85, 0.87, 0.9), 0.15, 0.95)}",
        f"ketchup = cyl(0.04, 0.16, segs=12, at=(-1.0, 0.3, 1.16)) {m('ketchup', (0.85, 0.1, 0.1), 0.3)}",
        f"mustard = cyl(0.04, 0.16, segs=12, at=(-0.9, 0.3, 1.16)) {m('mustard', (1.0, 0.82, 0.1), 0.3)}",
        f"menu_board = box(2.6, 0.08, 0.6, at=(0, -0.5, 2.4)) | bevel(vertical, 0.04) {m('board', (0.12, 0.12, 0.14), 0.6, 0.0, ((0.2, 0.2, 0.22), 0.3))}",
        f"menu_posts = [box(0.06, 0.06, 1.4, at=(x, -0.5, 1.75)) for x in [-1.2, 1.2]] {m('chrome', (0.85, 0.87, 0.9), 0.15, 0.95)}",
        f"neon = [torus(0.12, 0.02, segs=20, rings=6) | rot(90, 0, 0) | move(-0.9 + i * 0.6, -0.56, 2.4) for i in range(4)] {m('neon_pink', (1.0, 0.4, 0.7), 0.3, 0.0, ((1.0, 0.3, 0.7), 3.0))}",
    ])


# ------------------------------------------------------------------ fences
@model
def fence_farm():
    return [f"posts = [box(0.16, 0.16, 0.95, z0=0, at=(x, 0, 0)) | bevel(vertical, 0.03) for x in [-0.7, 0.7]] {m('fence_post', (0.62, 0.4, 0.23), 0.8)}",
            f"rails = [box(1.5, 0.08, 0.13, at=(0, 0, z)) for z in [0.38, 0.72]] {m('fence_rail', (0.74, 0.5, 0.3), 0.8)}"]


@model
def fence_deli():
    return [f"planter = box(1.4, 0.45, 0.45, z0=0) | bevel(vertical, 0.04) {m('planter', (0.3, 0.32, 0.35), 0.6)}",
            f"soil = box(1.3, 0.35, 0.03, z0=0.43) {m('soil', (0.3, 0.2, 0.12), 0.9)}",
            f"hedge = [sphere(0.24, segs=14, rings=10) | scale(1, 0.8, 0.9) | move(-0.45 + i * 0.45, 0, 0.6) for i in range(3)] {m('hedge', (0.3, 0.55, 0.25), 0.8)}",
            f"flowers = [sphere(0.05, segs=8, rings=6, at=(-0.55 + i * 0.22, -0.15 + 0.1 * (i % 2), 0.78)) for i in range(6)] {m('flower_red', (0.9, 0.25, 0.3), 0.6)}"]


@model
def fence_diner():
    return [f"posts = [cyl(0.05, 1.0, segs=12, z0=0, at=(x, 0, 0)) for x in [-0.7, 0.7]] {m('chrome', (0.85, 0.87, 0.9), 0.15, 0.95)}",
            f"rail_red = box(1.45, 0.07, 0.14, at=(0, 0, 0.85)) | bevel(vertical, 0.03) {m('diner_red', (0.85, 0.18, 0.18), 0.35, 0.1)}",
            f"rail_white = box(1.45, 0.06, 0.1, at=(0, 0, 0.45)) {m('diner_white', (0.96, 0.96, 0.96), 0.4)}"]


# ------------------------------------------------------------------ nature
@model
def tree_round():
    return [f"trunk = cone(0.22, 0.14, 2.0, z0=0) {m('bark', (0.45, 0.3, 0.18), 0.9)}",
            f"canopy = [icosphere(r, subdiv=2) | move(x, y, z) for (r, x, y, z) in [(1.0, 0, 0, 2.6), (0.75, 0.6, 0.2, 2.2), (0.7, -0.55, -0.15, 2.3), (0.65, 0.1, -0.5, 3.1), (0.6, -0.2, 0.45, 3.2)]] {m('canopy', (0.33, 0.62, 0.25), 0.8)} | smooth(70)"]


@model
def tree_pine():
    return [f"trunk = cyl(0.14, 0.8, segs=10, z0=0) {m('bark', (0.42, 0.28, 0.16), 0.9)}",
            f"cones = [cone(r, 0.0, 1.3, z0=z) for (r, z) in [(1.0, 0.6), (0.8, 1.3), (0.6, 2.0), (0.4, 2.6)]] {m('pine', (0.18, 0.45, 0.25), 0.8)}"]


@model
def tree_palm():
    return [f"trunk = [cyl(0.15 - i * 0.008, 0.45, segs=10, at=(i * 0.05, 0, 0.22 + i * 0.43)) for i in range(8)] {m('palm_bark', (0.62, 0.45, 0.28), 0.9)}",
            f"fronds = [box(1.6, 0.36, 0.04) | deform(\"bend\", axis=x, angle=60) | move(0.8, 0, 0) | rot(0, 18, i * 60) | move(0.4, 0, 3.55) for i in range(6)] {m('palm_leaf', (0.28, 0.62, 0.22), 0.7)}",
            f"coconuts = [sphere(0.11, segs=10, rings=8, at=(0.4 + 0.12 * cos(i * 2.1), 0.12 * sin(i * 2.1), 3.4)) for i in range(3)] {m('coconut', (0.45, 0.3, 0.15), 0.8)}"]


@model
def bush():
    return [f"bush = [icosphere(r, subdiv=2) | move(x, y, z) for (r, x, y, z) in [(0.55, 0, 0, 0.4), (0.42, 0.45, 0.1, 0.3), (0.4, -0.4, -0.1, 0.3)]] {m('bush', (0.3, 0.58, 0.22), 0.8)} | smooth(70)",
            f"berries = [sphere(0.05, segs=8, rings=6, at=(0.4 * cos(i * 1.3), -0.42 + 0.1 * sin(i * 2.0), 0.35 + 0.15 * sin(i))) for i in range(6)] {m('berry', (0.9, 0.2, 0.25), 0.4)}"]


@model
def rock():
    return [f"rock = icosphere(0.5, subdiv=1) | scale(1.3, 1, 0.7) | move(0, 0, 0.2) {m('rock', (0.6, 0.6, 0.58), 0.9)}",
            f"rock2 = icosphere(0.3, subdiv=1) | scale(1.2, 1, 0.8) | move(0.55, 0.25, 0.12) {m('rock', (0.6, 0.6, 0.58), 0.9)}"]


@model
def flowers():
    return [f"stems = [cyl(0.012, 0.35, segs=6, at=(0.25 * cos(i * 1.9), 0.25 * sin(i * 1.9), 0.175)) for i in range(7)] {m('stem', LEAF_D, 0.7)}",
            f"petals = [sphere(0.07, segs=10, rings=6) | scale(1, 1, 0.5) | move(0.25 * cos(i * 1.9), 0.25 * sin(i * 1.9), 0.37) for i in range(7)] {m('petal', (0.98, 0.75, 0.2), 0.6)}",
            f"petals2 = [sphere(0.06, segs=10, rings=6) | scale(1, 1, 0.5) | move(0.18 * cos(i * 2.5 + 1), 0.18 * sin(i * 2.5 + 1), 0.3) for i in range(4)] {m('petal2', (0.95, 0.4, 0.6), 0.6)}"]


@model
def cactus():
    return [f"cactus = cyl(0.2, 1.6, segs=12, z0=0) | add(sphere(0.2, segs=12, rings=8, at=(0, 0, 1.6))) {m('cactus', (0.3, 0.58, 0.32), 0.7)}",
            f"arms = [cyl(0.12, 0.5, segs=10, at=(x, 0, z)) | add(sphere(0.12, segs=10, rings=6, at=(x, 0, z + 0.25))) for (x, z) in [(0.4, 1.0), (-0.38, 1.25)]] {m('cactus', (0.3, 0.58, 0.32), 0.7)}",
            f"joins = [box(0.4, 0.2, 0.18, at=(x * 0.5, 0, z - 0.2)) | bevel(all, 0.06) for (x, z) in [(0.4, 1.0), (-0.38, 1.25)]] {m('cactus', (0.3, 0.58, 0.32), 0.7)}",
            f"flower = sphere(0.08, segs=10, rings=6, at=(0, 0, 1.8)) {m('cactus_flower', (0.98, 0.4, 0.55), 0.5)}"]


# ------------------------------------------------------------------ farm buildings and props
@model
def barn():
    return [
        "_wall = box(6, 4.4, 3.2, z0=0)",
        "_gable = extrude2d([(-3.0, 3.2), (3.0, 3.2), (0, 5.0)], -2.2, 2.2) | rot(90, 0, 0)",
        f"barn = _wall | add(_gable) {m('barn_red', (0.78, 0.2, 0.17), 0.8)}",
        f"door = box(2.2, 0.2, 2.4, at=(0, -2.25, 1.2)) {m('barn_door', (0.62, 0.16, 0.14), 0.7)}",
        f"trim = [box(0.16, 0.14, 3.0) | rot(0, 42, 0) | move(0, -2.38, 1.2), box(0.16, 0.14, 3.0) | rot(0, -42, 0) | move(0, -2.38, 1.2), box(2.4, 0.16, 0.16, at=(0, -2.38, 2.45)), box(0.16, 0.16, 2.4, at=(-1.15, -2.38, 1.2)), box(0.16, 0.16, 2.4, at=(1.15, -2.38, 1.2)), box(6.1, 0.16, 0.16, at=(0, -2.3, 3.2))] {m('barn_trim', (0.98, 0.95, 0.88), 0.6)}",
        f"roof = [box(3.8, 4.9, 0.18) | rot(0, -31, 0) | move(-1.55, 0, 4.15), box(3.8, 4.9, 0.18) | rot(0, 31, 0) | move(1.55, 0, 4.15)] {m('barn_roof', (0.36, 0.3, 0.32), 0.6)}",
        f"loft = box(1.0, 0.16, 0.8, at=(0, -2.28, 3.9)) {m('barn_loft', (0.15, 0.12, 0.12), 0.9)}",
        f"hay_peek = box(0.8, 0.1, 0.4, at=(0, -2.3, 3.7)) {m('hay', (0.93, 0.76, 0.34), 0.95)}",
    ]


@model
def silo():
    return [f"silo = cyl(1.0, 4.5, segs=28, z0=0) {m('silo_metal', (0.78, 0.8, 0.84), 0.35, 0.6)}",
            f"dome = sphere(1.05, segs=28, rings=14) | intersect(box(3, 3, 1.2, z0=0)) | move(0, 0, 4.5) {m('silo_dome', (0.88, 0.25, 0.2), 0.5)} | smooth(60)",
            f"rings = [torus(1.02, 0.04, segs=28, rings=6, at=(0, 0, z)) for z in [1.0, 2.2, 3.4]] {m('silo_ring', (0.5, 0.52, 0.56), 0.3, 0.7)}",
            f"ladder = [box(0.04, 0.04, 4.4, at=(x, -1.08, 2.2)) for x in [-0.18, 0.18]] + [box(0.36, 0.03, 0.03, at=(0, -1.08, 0.3 + i * 0.35)) for i in range(12)] {m('silo_ring', (0.5, 0.52, 0.56), 0.3, 0.7)}"]


@model
def windmill():
    return [f"tower = cone(1.1, 0.7, 4.2, z0=0, segs=8) {m('mill_white', (0.96, 0.93, 0.86), 0.7)}",
            f"cap = cone(0.85, 0.0, 1.1, z0=4.2, segs=8) {m('mill_roof', (0.55, 0.28, 0.2), 0.6)}",
            f"door = box(0.6, 0.1, 1.0, at=(0, -1.05, 0.5)) {m('mill_door', (0.45, 0.3, 0.18), 0.7)}",
            f"hub = cyl(0.18, 0.3, segs=12, axis=y, at=(0, -0.9, 3.9)) {m('mill_hub', (0.3, 0.25, 0.2), 0.6)}",
            f"blades = [box(0.42, 0.05, 2.0) | move(0, 0, 1.15) | rot(0, i * 90 + 20, 0) | move(0, -1.02, 3.9) for i in range(4)] {m('mill_blade', (0.92, 0.88, 0.78), 0.7)}",
            f"blade_frames = [box(0.06, 0.07, 2.1) | move(0, 0, 1.05) | rot(0, i * 90 + 20, 0) | move(0, -1.06, 3.9) for i in range(4)] {m('mill_frame', (0.45, 0.3, 0.18), 0.7)}"]


@model
def tractor():
    return [f"body = box(1.6, 0.9, 0.7, z0=0.55) | bevel(all, 0.1, segs=2) {m('tractor_green', (0.25, 0.6, 0.25), 0.4, 0.2)}",
            f"hoodx = box(1.0, 0.75, 0.55, z0=0.75) | bevel(all, 0.1, segs=2) | move(-0.6, 0, 0) {m('tractor_green', (0.25, 0.6, 0.25), 0.4, 0.2)}",
            f"cab = box(0.9, 0.95, 0.9, z0=1.2) | bevel(vertical, 0.06) | move(0.3, 0, 0) | shell(0.05, open_top=false) {m('tractor_yellow', (0.98, 0.8, 0.2), 0.4, 0.1)}",
            f"roof = box(1.05, 1.1, 0.08, z0=2.1) | bevel(vertical, 0.05) | move(0.3, 0, 0) {m('tractor_yellow', (0.98, 0.8, 0.2), 0.4, 0.1)}",
            f"wheels_big = [cyl(0.55, 0.3, segs=24, axis=y, at=(0.45, w, 0.55)) for w in [-0.6, 0.6]] {m('tyre', (0.12, 0.12, 0.13), 0.9)}",
            f"wheels_small = [cyl(0.32, 0.22, segs=20, axis=y, at=(-0.85, w, 0.32)) for w in [-0.5, 0.5]] {m('tyre', (0.12, 0.12, 0.13), 0.9)}",
            f"hubs = [cyl(0.25, 0.32, segs=16, axis=y, at=(0.45, w, 0.55)) for w in [-0.6, 0.6]] + [cyl(0.15, 0.24, segs=12, axis=y, at=(-0.85, w, 0.32)) for w in [-0.5, 0.5]] {m('tractor_yellow', (0.98, 0.8, 0.2), 0.4, 0.1)}",
            f"pipe = cyl(0.05, 0.6, segs=10, at=(-0.75, 0.2, 1.5)) {m('iron', (0.15, 0.15, 0.16), 0.4, 0.7)}"]


@model
def scarecrow():
    return [f"pole = cyl(0.04, 2.0, segs=8, z0=0) | add(box(1.2, 0.05, 0.05, at=(0, 0, 1.4))) {m('stake', WOOD_D, 0.8)}",
            f"shirt = box(0.55, 0.25, 0.6, at=(0, 0, 1.25)) | bevel(vertical, 0.08) {m('plaid', (0.75, 0.25, 0.2), 0.8)}",
            f"sleeves = [box(0.4, 0.2, 0.18, at=(x, 0, 1.4)) for x in [-0.42, 0.42]] {m('plaid', (0.75, 0.25, 0.2), 0.8)}",
            f"straw = [cone(0.06, 0.0, 0.2) | rot(0, a, 0) | move(x, 0, 1.4) for (x, a) in [(-0.65, -90), (0.65, 90)]] + [cone(0.12, 0.0, 0.25) | rot(180, 0, 0) | move(0, 0, 0.95)] {m('hay', (0.93, 0.76, 0.34), 0.95)}",
            f"head = sphere(0.2, segs=16, rings=10, at=(0, 0, 1.75)) {m('sack', (0.85, 0.75, 0.55), 0.9)}",
            f"hat = cyl(0.32, 0.03, segs=20, z0=1.88) | add(cone(0.16, 0.1, 0.22, z0=1.88)) {m('straw', (0.93, 0.8, 0.45), 0.9)}",
            f"face = [sphere(0.025, segs=8, rings=6, at=(x, -0.19, 1.78)) for x in [-0.06, 0.06]] {m('eye', (0.07, 0.06, 0.08), 0.2)}"]


@model
def hay():
    return [f"hay = box(1.3, 0.8, 0.75, z0=0) | bevel(all, 0.08, segs=2) {m('hay', (0.93, 0.76, 0.34), 0.95)}",
            f"hay_band = [box(0.06, 0.84, 0.79, at=(x, 0, 0.375)) for x in [-0.35, 0.35]] {m('hay_band', (0.6, 0.42, 0.2), 0.8)}"]


@model
def pumpkins():
    return [f"pumpkins = [sphere(r, segs=16, rings=10) | scale(1.2, 1.2, 0.85) | move(x, y, r * 0.8) for (r, x, y) in [(0.3, 0, 0), (0.22, 0.5, 0.2), (0.18, -0.4, 0.25)]] {m('pumpkin', (0.95, 0.5, 0.12), 0.6)}",
            f"stems = [cyl(0.03, 0.1, segs=6, at=(x, y, z)) for (x, y, z) in [(0, 0, 0.5), (0.5, 0.2, 0.37), (-0.4, 0.25, 0.3)]] {m('stem', LEAF_D, 0.7)}"]


# ------------------------------------------------------------------ deli street
@model
def townhouse():
    return [f"house = box(4.0, 3.0, 5.5, z0=0) {m('brick', (0.72, 0.36, 0.28), 0.85)}",
            f"cornice = box(4.2, 3.2, 0.3, z0=5.5) {m('stone', (0.9, 0.86, 0.78), 0.7)}",
            f"roof = extrude2d([(-2.1, 5.8), (2.1, 5.8), (0, 7.0)], -1.6, 1.6) | rot(90, 0, 0) {m('slate', (0.3, 0.32, 0.38), 0.6)}",
            f"shop_front = box(3.6, 0.1, 2.2, at=(0, -1.52, 1.25)) {m('shop_glass', (0.55, 0.75, 0.85), 0.1, 0.3)}",
            f"shop_frame = [box(3.7, 0.16, 0.12, at=(0, -1.55, z)) for z in [0.12, 2.38]] + [box(0.12, 0.16, 2.3, at=(x, -1.55, 1.25)) for x in [-1.8, 0, 1.8]] {m('frame_green', (0.18, 0.4, 0.32), 0.5)}",
            f"awning = box(3.8, 0.9, 0.06) | rot(-25, 0, 0) | move(0, -1.9, 2.7) {m('awning_stripe', (0.92, 0.85, 0.7), 0.6)}",
            f"awning_stripes = [box(0.3, 0.92, 0.065) | rot(-25, 0, 0) | move(-1.6 + i * 0.64, -1.9, 2.71) for i in range(6)] {m('awning_green', (0.2, 0.5, 0.38), 0.6)}",
            f"windows = [box(0.8, 0.1, 1.1, at=(x, -1.52, z)) for (x, z) in [(-1.1, 3.6), (1.1, 3.6), (-1.1, 4.9), (1.1, 4.9)]] {m('window', (0.4, 0.6, 0.75), 0.1, 0.3, ((1.0, 0.85, 0.55), 0.4))}",
            f"sills = [box(1.0, 0.25, 0.08, at=(x, -1.6, z)) for (x, z) in [(-1.1, 3.0), (1.1, 3.0), (-1.1, 4.3), (1.1, 4.3)]] {m('stone', (0.9, 0.86, 0.78), 0.7)}",
            f"flower_boxes = [box(0.9, 0.25, 0.2, at=(x, -1.65, 3.12)) | add([sphere(0.09, segs=8, rings=6, at=(x - 0.3 + i * 0.2, -1.7, 3.28)) for i in range(4)]) for x in [-1.1, 1.1]] {m('geranium', (0.88, 0.22, 0.28), 0.6)}"]


@model
def lamp():
    return [f"post = cyl(0.06, 3.0, segs=12, z0=0) | add(cyl(0.14, 0.3, segs=12, z0=0)) {m('iron', (0.12, 0.14, 0.13), 0.4, 0.7)}",
            f"head = cone(0.08, 0.22, 0.35, z0=3.0) | add(cone(0.24, 0.0, 0.18, z0=3.35)) {m('iron', (0.12, 0.14, 0.13), 0.4, 0.7)}",
            f"bulb = sphere(0.13, segs=12, rings=8, at=(0, 0, 3.2)) {m('lamp_glow', (1.0, 0.9, 0.6), 0.3, 0.0, ((1.0, 0.85, 0.5), 2.5))}"]


@model
def bench():
    return [f"seat = [box(1.6, 0.12, 0.05, at=(0, y, 0.45)) for y in [-0.15, 0.0, 0.15]] + [box(1.6, 0.05, 0.12, at=(0, 0.25, z)) for z in [0.65, 0.82]] {m('bench_wood', (0.7, 0.45, 0.25), 0.7)}",
            f"legs = [box(0.06, 0.5, 0.45, z0=0, at=(x, 0, 0)) | add(box(0.06, 0.06, 0.45, at=(x, 0.25, 0.68))) for x in [-0.7, 0.7]] {m('iron', (0.12, 0.14, 0.13), 0.4, 0.7)}"]


@model
def planter_tree():
    return [f"pot = cyl(0.45, 0.55, segs=20, z0=0) | bevel(top_rim, 0.04) {m('terracotta', (0.78, 0.42, 0.28), 0.8)}",
            f"trunk = cyl(0.06, 1.3, segs=8, z0=0.5) {m('bark', (0.45, 0.3, 0.18), 0.9)}",
            f"ball = icosphere(0.55, subdiv=2) | move(0, 0, 2.0) {m('canopy', (0.33, 0.6, 0.28), 0.8)} | smooth(70)"]


@model
def van():
    return [f"body = box(3.2, 1.6, 1.6, z0=0.4) | bevel(all, 0.2, segs=3) {m('van_cream', (0.96, 0.92, 0.8), 0.4, 0.1)}",
            f"stripe = box(3.22, 1.62, 0.25, z0=0.9) {m('van_green', (0.2, 0.5, 0.38), 0.4, 0.1)}",
            f"windshield = box(0.08, 1.4, 0.6, at=(-1.6, 0, 1.55)) {m('glass', (0.55, 0.75, 0.85), 0.1, 0.3)}",
            f"wheels = [cyl(0.36, 0.25, segs=20, axis=y, at=(x, w, 0.36)) for (x, w) in [(-1.0, -0.75), (1.0, -0.75), (-1.0, 0.75), (1.0, 0.75)]] {m('tyre', (0.12, 0.12, 0.13), 0.9)}",
            f"lights = [sphere(0.1, segs=10, rings=6, at=(-1.62, y, 0.8)) for y in [-0.55, 0.55]] {m('headlight', (1.0, 0.95, 0.8), 0.2, 0.0, ((1.0, 0.95, 0.8), 1.5))}"]


# ------------------------------------------------------------------ roadside diner
@model
def diner_building():
    return [f"body = box(8.0, 3.6, 3.2, z0=0) | bevel(vertical, 1.2, segs=4) {m('diner_steel', (0.85, 0.87, 0.9), 0.2, 0.85)}",
            f"stripe = box(8.06, 3.66, 0.5, z0=1.0) | bevel(vertical, 1.2, segs=4) {m('diner_red', (0.85, 0.18, 0.18), 0.35, 0.1)}",
            f"roof = box(8.3, 3.9, 0.25, z0=3.2) | bevel(vertical, 1.3, segs=4) {m('diner_white', (0.96, 0.96, 0.96), 0.4)}",
            f"windows = [box(1.1, 0.1, 1.0, at=(-3.0 + i * 1.5, -1.82, 2.2)) for i in range(5)] {m('window_warm', (0.6, 0.75, 0.85), 0.1, 0.3, ((1.0, 0.85, 0.55), 0.6))}",
            f"door = box(1.0, 0.1, 2.2, at=(3.0, -1.82, 1.1)) {m('glass', (0.55, 0.75, 0.85), 0.1, 0.3)}",
            f"sign_pole = cyl(0.12, 3.0, segs=12, at=(-3.2, -0.5, 4.6)) {m('chrome', (0.85, 0.87, 0.9), 0.15, 0.95)}",
            f"sign = box(3.2, 0.3, 1.2, at=(-3.2, -0.5, 6.4)) | bevel(vertical, 0.25, segs=3) {m('sign_teal', (0.2, 0.7, 0.75), 0.3, 0.0, ((0.2, 0.8, 0.85), 1.2))}",
            f"sign_border = box(3.4, 0.25, 1.4, at=(-3.2, -0.45, 6.4)) | bevel(vertical, 0.3, segs=3) {m('neon_pink', (1.0, 0.4, 0.7), 0.3, 0.0, ((1.0, 0.3, 0.7), 2.5))}",
            f"letters = text3d(\"DINER\", height=0.7, depth=0.1) | rot(90, 0, 0) | align(x, center, -3.2) | align(z, center, 6.4) | move(0, -0.7, 0) {m('neon_yellow', (1.0, 0.9, 0.4), 0.3, 0.0, ((1.0, 0.85, 0.3), 3.0))}"]


@model
def car():
    return [f"body = box(3.6, 1.6, 0.7, z0=0.35) | bevel(all, 0.25, segs=3) {m('car_teal', (0.3, 0.75, 0.75), 0.25, 0.3)}",
            f"cabin = box(1.8, 1.4, 0.6, z0=1.0) | bevel(all, 0.25, segs=3) | move(0.2, 0, 0) {m('car_white', (0.96, 0.96, 0.95), 0.3, 0.1)}",
            f"glass = [box(0.06, 1.2, 0.4, at=(x, 0, 1.3)) for x in [-0.72, 1.12]] {m('glass', (0.55, 0.75, 0.85), 0.1, 0.3)}",
            f"fins = [box(0.8, 0.08, 0.3, at=(1.5, y, 1.0)) | rot(0, -15, 0) for y in [-0.75, 0.75]] {m('car_teal', (0.3, 0.75, 0.75), 0.25, 0.3)}",
            f"chrome = box(3.7, 1.62, 0.12, z0=0.4) {m('chrome', (0.85, 0.87, 0.9), 0.15, 0.95)}",
            f"wheels = [cyl(0.36, 0.25, segs=20, axis=y, at=(x, w, 0.36)) for (x, w) in [(-1.1, -0.75), (-1.1, 0.75), (1.15, -0.75), (1.15, 0.75)]] {m('tyre', (0.12, 0.12, 0.13), 0.9)}",
            f"whitewalls = [cyl(0.2, 0.27, segs=16, axis=y, at=(x, w, 0.36)) for (x, w) in [(-1.1, -0.75), (-1.1, 0.75), (1.15, -0.75), (1.15, 0.75)]] {m('whitewall', (0.95, 0.95, 0.93), 0.4)}",
            f"lights = [sphere(0.11, segs=10, rings=6, at=(-1.82, y, 0.65)) for y in [-0.55, 0.55]] {m('headlight', (1.0, 0.95, 0.8), 0.2, 0.0, ((1.0, 0.95, 0.8), 1.5))}"]


@model
def parasol_table():
    return [f"table = cyl(0.5, 0.05, segs=24, z0=0.72) | add(cyl(0.05, 0.72, segs=10, z0=0)) | add(cyl(0.3, 0.04, segs=16, z0=0)) {m('diner_white', (0.96, 0.96, 0.96), 0.4)}",
            f"pole = cyl(0.03, 2.2, segs=8, z0=0.72) {m('chrome', (0.85, 0.87, 0.9), 0.15, 0.95)}",
            f"umbrella = cone(1.2, 0.05, 0.45, z0=2.5, segs=8) {m('parasol_red', (0.88, 0.22, 0.22), 0.6)}",
            f"umbrella_w = [cone(1.21, 0.05, 0.45, z0=2.5, segs=8) | intersect(box(0.6, 3, 1, z0=2.4) | rot(0, 0, i * 90 + 22.5))  for i in range(2)] {m('parasol_white', (0.98, 0.96, 0.92), 0.6)}",
            f"chairs = [box(0.4, 0.4, 0.05, at=(x, y, 0.45)) | add(box(0.4, 0.05, 0.4, at=(x, y + 0.2 * sg, 0.65))) | add([cyl(0.02, 0.45, segs=6, at=(x + dx, y + dy, 0.22)) for (dx, dy) in [(-0.16, -0.16), (0.16, -0.16), (-0.16, 0.16), (0.16, 0.16)]]) for (x, y, sg) in [(0, -0.8, -1), (0, 0.8, 1)]] {m('chair_teal', (0.3, 0.75, 0.75), 0.4, 0.2)}"]


@model
def road_sign():
    return [f"pole = cyl(0.06, 2.4, segs=10, z0=0) {m('iron', (0.5, 0.52, 0.55), 0.4, 0.7)}",
            f"shield = extrude2d([(-0.45, 0), (0.45, 0), (0.45, 0.55), (0.25, 0.75), (0.0, 0.7), (-0.25, 0.75), (-0.45, 0.55)], -0.03, 0.03) | rot(90, 0, 0) | move(0, -0.08, 2.2) {m('shield_white', (0.96, 0.96, 0.95), 0.4)}",
            f"shield_border = extrude2d([(-0.5, -0.05), (0.5, -0.05), (0.5, 0.58), (0.27, 0.8), (0.0, 0.75), (-0.27, 0.8), (-0.5, 0.58)], -0.02, 0.02) | rot(90, 0, 0) | move(0, -0.05, 2.2) {m('sign_black', (0.1, 0.1, 0.1), 0.4)}",
            f"num = text3d(\"66\", height=0.35, depth=0.04) | rot(90, 0, 0) | align(x, center, 0) | align(z, center, 2.52) | move(0, -0.12, 0) {m('sign_black', (0.1, 0.1, 0.1), 0.4)}"]


# ------------------------------------------------------------------ shared
@model
def bill():
    return [f"bill = box(0.62, 0.32, 0.05, z0=0) | bevel(vertical, 0.03) {m('bill_green', (0.36, 0.78, 0.33), 0.6)}",
            f"mark = cyl(0.09, 0.012, segs=20, at=(0, 0, 0.056)) {m('bill_dark', (0.18, 0.52, 0.22), 0.6)}"]


@model
def pad():
    return [f"pad = box(2.0, 2.0, 0.06, z0=0) | bevel(vertical, 0.35, segs=4) {m('pad_dark', (0.17, 0.2, 0.3), 0.5)}"]


@model
def sign_board():
    return [f"posts = [box(0.18, 0.18, 2.6, z0=0, at=(x, 0, 0)) for x in [-1.9, 1.9]] {m('sign_post', (0.55, 0.34, 0.19), 0.8)}",
            f"board = box(4.4, 0.16, 1.1, at=(0, 0, 2.05)) | bevel(vertical, 0.08) {m('sign_board', (0.98, 0.9, 0.66), 0.7)}"]


@model
def money_tray():
    return [f"tray = box(1.2, 0.9, 0.08, z0=0) | bevel(vertical, 0.1) | shell(0.02, open_top=true) {m('tray_wood', WOOD, 0.7)}"]

# ------------------------------------------------------------------ ground scatter and critters
@model
def grass_tuft():
    return [f"blades = [cone(0.03, 0.0, 0.2 + rand(i, 5) * 0.16, segs=3) | rot(rand(i, 7) * 30 - 15, rand(i, 9) * 30 - 15, 0) | move(0.09 * cos(i * 2.4), 0.09 * sin(i * 2.4), 0) for i in range(8)] {m('tuft', (0.3, 0.58, 0.2), 0.9)}",
            f"blades2 = [cone(0.026, 0.0, 0.14 + rand(i, 3) * 0.12, segs=3) | rot(rand(i, 4) * 30 - 15, rand(i, 6) * 30 - 15, 0) | move(0.13 * cos(i * 1.7 + 1), 0.13 * sin(i * 1.7 + 1), 0) for i in range(5)] {m('tuft_light', (0.47, 0.72, 0.28), 0.9)}"]


@model
def dry_tuft():
    return [f"blades = [cone(0.026, 0.0, 0.2 + rand(i, 5) * 0.16, segs=3) | rot(rand(i, 7) * 40 - 20, rand(i, 9) * 40 - 20, 0) | move(0.08 * cos(i * 2.4), 0.08 * sin(i * 2.4), 0) for i in range(9)] {m('dry', (0.72, 0.6, 0.32), 0.95)}"]


@model
def pebbles():
    return [f"stones = [icosphere(0.06 + rand(i, 2) * 0.05, subdiv=1) | scale(1.3, 1, 0.6) | move(0.18 * cos(i * 2.1), 0.18 * sin(i * 2.1), 0.03) for i in range(4)] {m('pebble', (0.62, 0.58, 0.54), 0.9)}"]


@model
def chicken():
    return [f"body = sphere(0.16, segs=16, rings=10, at=(0, 0, 0.24)) | scale(1, 1.25, 0.95) {m('feather', (0.97, 0.95, 0.9), 0.8)}",
            f"tail = cone(0.09, 0.0, 0.16) | rot(-120, 0, 0) | move(0, 0.2, 0.32) {m('feather', (0.97, 0.95, 0.9), 0.8)}",
            f"wings = [sphere(0.08, segs=10, rings=6) | scale(0.4, 1.4, 0.8) | move(x, 0.02, 0.25) for x in [-0.15, 0.15]] {m('wing', (0.9, 0.86, 0.8), 0.8)}",
            f"head = sphere(0.09, segs=12, rings=8, at=(0, -0.17, 0.42)) {m('feather', (0.97, 0.95, 0.9), 0.8)}",
            f"comb = [sphere(0.035, segs=8, rings=6, at=(0, -0.18 + i * 0.04, 0.52)) for i in range(3)] {m('comb', (0.9, 0.15, 0.15), 0.5)}",
            f"wattle = sphere(0.025, segs=8, rings=6, at=(0, -0.25, 0.37)) {m('comb', (0.9, 0.15, 0.15), 0.5)}",
            f"beak = cone(0.03, 0.0, 0.07) | rot(90, 0, 0) | move(0, -0.25, 0.42) {m('beak', (0.98, 0.7, 0.15), 0.5)}",
            f"eyes = [sphere(0.014, segs=6, rings=4, at=(x, -0.235, 0.45)) for x in [-0.04, 0.04]] {m('eye', (0.05, 0.05, 0.06), 0.2)}",
            f"legs = [cyl(0.015, 0.12, segs=6, at=(x, 0, 0.06)) for x in [-0.05, 0.05]] {m('beak', (0.98, 0.7, 0.15), 0.5)}"]


def bird(body, wing, neck):
    return [f"body = sphere(0.1, segs=14, rings=8, at=(0, 0.02, 0.13)) | scale(0.85, 1.4, 0.8) {m('bird_body', body, 0.8)}",
            f"wings = [sphere(0.06, segs=10, rings=6) | scale(0.35, 1.6, 0.6) | move(x, 0.05, 0.15) for x in [-0.075, 0.075]] {m('bird_wing', wing, 0.8)}",
            f"tail = box(0.08, 0.12, 0.02) | rot(20, 0, 0) | move(0, 0.2, 0.14) {m('bird_wing', wing, 0.8)}",
            f"head = sphere(0.06, segs=12, rings=8, at=(0, -0.11, 0.24)) {m('bird_head', neck, 0.6)}",
            f"beak = cone(0.018, 0.0, 0.05) | rot(90, 0, 0) | move(0, -0.18, 0.235) {m('bird_beak', (0.95, 0.75, 0.2), 0.5)}",
            f"eyes = [sphere(0.012, segs=6, rings=4, at=(x, -0.15, 0.26)) for x in [-0.03, 0.03]] {m('eye', (0.05, 0.05, 0.06), 0.2)}",
            f"legs = [cyl(0.01, 0.07, segs=6, at=(x, 0.02, 0.035)) for x in [-0.03, 0.03]] {m('bird_leg', (0.85, 0.4, 0.35), 0.6)}"]


@model
def pigeon():
    return bird((0.55, 0.57, 0.62), (0.45, 0.47, 0.52), (0.35, 0.45, 0.42))


@model
def gull():
    return bird((0.97, 0.97, 0.97), (0.62, 0.66, 0.72), (0.98, 0.98, 0.98))


@model
def guide_arrow():
    return [f"shaft = box(0.32, 0.12, 0.55, at=(0, 0, 0.75)) | bevel(vertical, 0.05) {m('arrow', (1.0, 0.82, 0.18), 0.35, 0.0, ((1.0, 0.7, 0.1), 0.6))}",
            f"tip = extrude2d([(-0.42, 0.5), (0.42, 0.5), (0, 0.0)], -0.07, 0.07) | rot(90, 0, 0) {m('arrow', (1.0, 0.82, 0.18), 0.35, 0.0, ((1.0, 0.7, 0.1), 0.6))}",
            f"rim = extrude2d([(-0.5, 0.56), (0.5, 0.56), (0, -0.07)], -0.05, 0.05) | rot(90, 0, 0) | move(0, 0.04, 0) {m('arrow_rim', (0.85, 0.35, 0.05), 0.5)}"]


# ------------------------------------------------------------------ zone buildings
@model
def chicken_coop():
    return [f"coop = box(1.8, 1.4, 1.1, z0=0.3) {m('coop_wood', (0.85, 0.62, 0.38), 0.85)}",
            f"legs = [box(0.12, 0.12, 0.3, z0=0, at=(x, w, 0)) for (x, w) in [(-0.8, -0.6), (0.8, -0.6), (-0.8, 0.6), (0.8, 0.6)]] {m('wood_d', WOOD_D, 0.85)}",
            f"roof = [box(1.2, 1.7, 0.1) | rot(0, -35, 0) | move(-0.48, 0, 1.75), box(1.2, 1.7, 0.1) | rot(0, 35, 0) | move(0.48, 0, 1.75)] {m('coop_roof', (0.82, 0.26, 0.2), 0.6)}",
            f"gable = extrude2d([(-0.9, 1.4), (0.9, 1.4), (0, 2.05)], -0.7, 0.7) | rot(90, 0, 0) {m('coop_wood', (0.85, 0.62, 0.38), 0.85)}",
            f"door = box(0.45, 0.06, 0.55, at=(0.3, -0.72, 0.65)) {m('coop_dark', (0.2, 0.13, 0.08), 0.9)}",
            f"window = box(0.35, 0.06, 0.3, at=(-0.45, -0.72, 0.95)) {m('coop_dark', (0.2, 0.13, 0.08), 0.9)}",
            f"trim = box(1.84, 1.44, 0.08, z0=1.36) {m('trim_white', (0.97, 0.95, 0.9), 0.7)}"]


@model
def well():
    return [f"ring = cyl(0.7, 0.75, segs=20, z0=0) | cut(cyl(0.55, 1.0, segs=20, z0=0.1)) {m('well_stone', (0.66, 0.64, 0.6), 0.9)}",
            f"water = cyl(0.56, 0.05, segs=20, z0=0.55) {m('water', (0.25, 0.55, 0.75), 0.1, 0.2)}",
            f"posts = [box(0.1, 0.1, 1.5, z0=0.6, at=(x, 0, 0)) for x in [-0.6, 0.6]] {m('wood_d', WOOD_D, 0.85)}",
            f"roof = [box(0.85, 1.3, 0.08) | rot(0, -35, 0) | move(-0.35, 0, 2.25), box(0.85, 1.3, 0.08) | rot(0, 35, 0) | move(0.35, 0, 2.25)] {m('coop_roof', (0.82, 0.26, 0.2), 0.6)}",
            f"axle = cyl(0.05, 1.3, segs=8, axis=x, at=(0, 0, 1.75)) {m('wood_d', WOOD_D, 0.85)}",
            f"bucket = cyl(0.13, 0.2, segs=12, z0=1.2) {m('bucket', (0.5, 0.52, 0.56), 0.4, 0.7)}"]


@model
def market_tent():
    return [f"table = box(2.2, 1.0, 0.08, z0=0.82) {m('wood', WOOD, 0.8)}",
            f"legs = [box(0.08, 0.08, 0.82, z0=0, at=(x, w, 0)) for (x, w) in [(-1.0, -0.4), (1.0, -0.4), (-1.0, 0.4), (1.0, 0.4)]] {m('wood_d', WOOD_D, 0.85)}",
            f"poles = [cyl(0.04, 2.4, segs=8, z0=0, at=(x, w, 0)) for (x, w) in [(-1.15, -0.6), (1.15, -0.6), (-1.15, 0.6), (1.15, 0.6)]] {m('iron', (0.15, 0.15, 0.16), 0.4, 0.7)}",
            f"canopy_a = [box(0.46, 1.5, 0.05) | rot(18, 0, 0) | move(-0.92 + i * 0.92, 0, 2.45) for i in range(3)] {m('tent_blue', (0.2, 0.45, 0.75), 0.6)}",
            f"canopy_b = [box(0.46, 1.5, 0.05) | rot(18, 0, 0) | move(-0.46 + i * 0.92, 0, 2.45) for i in range(2)] {m('tent_white', (0.97, 0.96, 0.92), 0.6)}",
            f"produce = [sphere(0.1, segs=10, rings=6, at=(-0.9 + (i % 8) * 0.25, -0.25 + (i // 8) * 0.25, 0.95)) for i in range(24)] {m('apple', (0.85, 0.2, 0.18), 0.4)}",
            f"produce2 = [sphere(0.09, segs=10, rings=6, at=(-0.78 + (i % 7) * 0.25, 0.32, 0.95)) for i in range(7)] {m('lemon', (0.98, 0.85, 0.2), 0.4)}"]


@model
def fountain():
    return [f"basin = cyl(1.6, 0.5, segs=32, z0=0) | cut(cyl(1.4, 0.6, segs=32, z0=0.15)) {m('stone_light', (0.85, 0.82, 0.76), 0.7)}",
            f"water = cyl(1.42, 0.05, segs=32, z0=0.38) {m('water', (0.3, 0.6, 0.8), 0.05, 0.3)}",
            f"pillar = cyl(0.22, 1.2, segs=16, z0=0.3) {m('stone_light', (0.85, 0.82, 0.76), 0.7)}",
            f"bowl = cone(0.25, 0.7, 0.3, z0=1.4, segs=24) | cut(cone(0.2, 0.62, 0.3, z0=1.48, segs=24)) {m('stone_light', (0.85, 0.82, 0.76), 0.7)}",
            f"bowl_water = cyl(0.6, 0.04, segs=24, z0=1.62) {m('water', (0.3, 0.6, 0.8), 0.05, 0.3)}",
            f"spout = cone(0.12, 0.02, 0.55, z0=1.6, segs=12) {m('spray', (0.75, 0.9, 1.0), 0.05, 0.0, ((0.6, 0.85, 1.0), 0.4))}"]


@model
def food_truck():
    return [f"body = box(3.6, 1.8, 2.0, z0=0.45) | bevel(all, 0.18, segs=3) {m('truck_teal', (0.25, 0.7, 0.72), 0.4, 0.1)}",
            f"cab = box(1.0, 1.8, 1.3, at=(-2.2, 0, 1.1)) | bevel(all, 0.18, segs=3) {m('truck_teal', (0.25, 0.7, 0.72), 0.4, 0.1)}",
            f"hatch = box(2.0, 0.08, 0.8, at=(0.2, -0.93, 1.6)) {m('window_warm', (0.6, 0.75, 0.85), 0.1, 0.3, ((1.0, 0.85, 0.55), 0.8))}",
            f"awning = box(2.3, 0.7, 0.06) | rot(-20, 0, 0) | move(0.2, -1.25, 2.15) {m('awning_yellow', (1.0, 0.8, 0.2), 0.5)}",
            f"counter = box(2.1, 0.3, 0.08, at=(0.2, -1.05, 1.2)) {m('chrome', (0.85, 0.87, 0.9), 0.15, 0.95)}",
            f"burger = [cyl(0.4, 0.12, segs=20, axis=y, at=(0.2, 0, 2.75 + z)) for z in [0.0]] + [sphere(0.42, segs=18, rings=10) | scale(1, 0.3, 0.6) | move(0.2, 0, 2.95)] {m('bun', (0.9, 0.6, 0.28), 0.6)}",
            f"patty = cyl(0.43, 0.1, segs=20, axis=y, at=(0.2, 0, 2.85)) {m('patty', (0.4, 0.22, 0.12), 0.8)}",
            f"wheels = [cyl(0.4, 0.3, segs=20, axis=y, at=(x, w, 0.4)) for (x, w) in [(-2.1, -0.85), (1.1, -0.85), (-2.1, 0.85), (1.1, 0.85)]] {m('tyre', (0.12, 0.12, 0.13), 0.9)}",
            f"windshield = box(0.08, 1.5, 0.55, at=(-2.72, 0, 1.4)) {m('glass', (0.55, 0.75, 0.85), 0.1, 0.3)}"]


@model
def billboard():
    return [f"posts = [box(0.2, 0.2, 3.0, z0=0, at=(x, 0, 0)) for x in [-1.6, 1.6]] {m('iron', (0.15, 0.15, 0.16), 0.4, 0.7)}",
            f"board = box(4.4, 0.2, 2.0, at=(0, 0, 3.6)) {m('board_white', (0.97, 0.95, 0.9), 0.6)}",
            f"frame = box(4.6, 0.24, 2.2, at=(0, 0.04, 3.6)) {m('diner_red', (0.85, 0.18, 0.18), 0.35, 0.1)}",
            f"burger = cyl(0.55, 0.3, segs=24, axis=y, at=(-0.9, -0.15, 3.6)) {m('bun', (0.9, 0.6, 0.28), 0.6)}",
            f"patty = cyl(0.6, 0.12, segs=24, axis=y, at=(-0.9, -0.2, 3.55)) {m('patty', (0.4, 0.22, 0.12), 0.8)}",
            f"stripes = [box(1.6, 0.06, 0.18, at=(0.95, -0.12, 3.1 + i * 0.4)) for i in range(3)] {m('ketchup', (0.85, 0.1, 0.1), 0.3)}",
            f"lights = [sphere(0.08, segs=8, rings=6, at=(-1.8 + i * 0.6, -0.25, 4.75)) for i in range(7)] {m('lamp_glow', (1.0, 0.9, 0.6), 0.3, 0.0, ((1.0, 0.85, 0.5), 2.5))}"]


@model
def gas_pump():
    return [f"base = box(1.6, 0.9, 0.2, z0=0) {m('concrete', (0.7, 0.7, 0.68), 0.9)}",
            f"pumps = [box(0.5, 0.4, 1.5, z0=0.2, at=(x, 0, 0)) | bevel(vertical, 0.08) for x in [-0.45, 0.45]] {m('pump_red', (0.88, 0.2, 0.18), 0.4)}",
            f"screens = [box(0.3, 0.05, 0.25, at=(x, -0.21, 1.4)) for x in [-0.45, 0.45]] {m('window_warm', (0.6, 0.75, 0.85), 0.1, 0.3, ((1.0, 0.85, 0.55), 0.8))}",
            f"caps = [sphere(0.18, segs=12, rings=8, at=(x, 0, 1.8)) for x in [-0.45, 0.45]] {m('diner_white', (0.96, 0.96, 0.96), 0.4)}"]

# ------------------------------------------------------------------ Block Puzzle
@model
def block_cube():
    # white so the game can tint it; the bevel catches the light on every edge
    return [f"cube = box(0.94, 0.94, 0.5, z0=0) | bevel(all, 0.12, segs=3) {m('block_white', (1.0, 1.0, 1.0), 0.35)}",
            f"gem = box(0.5, 0.5, 0.04, at=(0, 0, 0.51)) | bevel(vertical, 0.1, segs=3) {m('block_shine', (1.0, 1.0, 1.0), 0.15, 0.0, ((1.0, 1.0, 1.0), 0.15))}"]


@model
def block_board():
    return [f"base = box(8.9, 8.9, 0.4, z0=-0.4) | bevel(vertical, 0.45, segs=6) {m('board_navy', (0.13, 0.16, 0.32), 0.5)}",
            f"rim = box(8.9, 8.9, 0.1, z0=-0.02) | bevel(vertical, 0.45, segs=6) | cut(box(8.2, 8.2, 0.3, z0=-0.1) | bevel(vertical, 0.25, segs=4)) {m('board_rim', (0.24, 0.29, 0.55), 0.4)}",
            f"cells = [box(0.92, 0.92, 0.03, z0=-0.02, at=(-3.5 + (i % 8), -3.5 + (i // 8), 0)) | bevel(vertical, 0.12, segs=2) for i in range(64)] {m('board_cell', (0.19, 0.23, 0.44), 0.6)}"]

# ------------------------------------------------------------------ Water Sort
@model
def sort_tube():
    return [f"glass = cyl(0.42, 2.0, segs=32, z0=0) | bevel(bottom, 0.18, segs=4) | cut(cyl(0.36, 2.2, segs=32, z0=0.06) | bevel(bottom, 0.14, segs=4)) {m('glass', (0.85, 0.93, 1.0), 0.05)}",
            f"rim = cyl(0.45, 0.08, segs=32, z0=1.96) | cut(cyl(0.36, 0.3, segs=32, z0=1.9)) {m('rim', (0.95, 0.97, 1.0), 0.2)}"]


@model
def sort_rack():
    return [f"top = box(2.2, 1.4, 0.14, z0=0) | bevel(vertical, 0.25, segs=4) {m('rack_wood', (0.78, 0.55, 0.34), 0.6)}",
            f"lip = box(2.3, 1.5, 0.05, z0=-0.05) | bevel(vertical, 0.27, segs=4) {m('rack_dark', (0.55, 0.36, 0.22), 0.7)}"]

# ------------------------------------------------------------------ Memory
@model
def memory_card():
    return [f"face = box(1.3, 1.7, 0.06, z0=0.0) | bevel(vertical, 0.16, segs=4) {m('card_face', (1.0, 0.99, 0.96), 0.6)}",
            f"back = box(1.3, 1.7, 0.06, z0=-0.06) | bevel(vertical, 0.16, segs=4) {m('card_back', (0.88, 0.33, 0.56), 0.45)}",
            f"emblem = cyl(0.32, 0.02, segs=28, z0=-0.08) | cut(cyl(0.22, 0.05, segs=28, z0=-0.1)) {m('card_emblem', (1.0, 0.82, 0.9), 0.4)}",
            f"border = box(1.1, 1.5, 0.02, z0=-0.075) | bevel(vertical, 0.1, segs=3) | cut(box(1.0, 1.4, 0.05, z0=-0.09) | bevel(vertical, 0.08, segs=3)) {m('card_emblem', (1.0, 0.82, 0.9), 0.4)}"]

# ------------------------------------------------------------------ Mahjong
@model
def mahjong_tile():
    return [f"body = box(1.0, 1.3, 0.5, z0=0.2) | bevel(all, 0.1, segs=3) {m('tile_ivory', (0.99, 0.97, 0.9), 0.35)}",
            f"back = box(1.0, 1.3, 0.24, z0=0.0) | bevel(all, 0.1, segs=3) {m('tile_green', (0.13, 0.6, 0.45), 0.4)}"]


@model
def mahjong_tray():
    return [f"tray = box(5.6, 1.9, 0.25, z0=0) | bevel(vertical, 0.4, segs=5) {m('tray_wood', (0.55, 0.36, 0.22), 0.6)}",
            f"slots = [box(1.18, 1.5, 0.05, z0=0.23, at=(-2.07 + i * 1.38, 0, 0)) | bevel(vertical, 0.14, segs=3) for i in range(4)] {m('tray_slot', (0.38, 0.24, 0.14), 0.7)}"]

@model
def roof_arrow():
    # points to -X, the front of car.glb
    return [f"arrow = extrude2d([(-0.55, 0.0), (0.05, -0.45), (0.05, -0.18), (0.5, -0.18), (0.5, 0.18), (0.05, 0.18), (0.05, 0.45)], 0.0, 0.06) {m('arrow_ink', (0.11, 0.13, 0.19), 0.4)}"]

# ------------------------------------------------------------------ Birdie
@model
def birdie():
    # faces -Y like every Sculta model; wings are pivoted at the shoulder for flapping
    return [f"body = sphere(0.5, segs=24, rings=16) | scale(1, 1.1, 0.95) {m('bird_yellow', (1.0, 0.8, 0.18), 0.45)}",
            f"belly = sphere(0.36, segs=20, rings=12, at=(0, -0.22, -0.12)) | scale(1, 0.8, 0.9) {m('bird_belly', (1.0, 0.95, 0.75), 0.5)}",
            f"eye_l = sphere(0.15, segs=14, rings=10, at=(-0.2, -0.38, 0.18)) {m('eye_white', (1.0, 1.0, 1.0), 0.3)}",
            f"eye_r = sphere(0.15, segs=14, rings=10, at=(0.2, -0.38, 0.18)) {m('eye_white', (1.0, 1.0, 1.0), 0.3)}",
            f"pupils = [sphere(0.07, segs=10, rings=8, at=(x, -0.5, 0.2)) for x in [-0.2, 0.2]] {m('pupil', (0.08, 0.08, 0.12), 0.2)}",
            f"beak = cone(0.16, 0.0, 0.32, segs=16) | rot(90, 0, 0) | move(0, -0.5, -0.02) {m('beak_orange', (1.0, 0.5, 0.12), 0.4)}",
            f"crest = [sphere(0.1, segs=10, rings=8, at=(0, -0.05 + i * 0.12, 0.52 - i * 0.04)) for i in range(3)] {m('bird_orange', (1.0, 0.45, 0.2), 0.45)}",
            f"tail = cone(0.18, 0.02, 0.35, segs=12) | rot(-110, 0, 0) | move(0, 0.5, 0.05) {m('bird_orange', (1.0, 0.45, 0.2), 0.45)}",
            f"wing_l = sphere(0.24, segs=14, rings=8) | scale(0.4, 1.2, 0.75) | move(-0.5, 0.05, 0.0) {m('bird_wing', (1.0, 0.68, 0.1), 0.45)} | pivot((-0.4, 0.05, 0.05))",
            f"wing_r = sphere(0.24, segs=14, rings=8) | scale(0.4, 1.2, 0.75) | move(0.5, 0.05, 0.0) {m('bird_wing', (1.0, 0.68, 0.1), 0.45)} | pivot((0.4, 0.05, 0.05))"]


@model
def pipe():
    return [f"tube = cyl(0.8, 10.0, segs=28, z0=0) {m('pipe_green', (0.3, 0.78, 0.3), 0.35)}",
            f"stripe = cyl(0.81, 10.0, segs=28, z0=0) | intersect(box(0.25, 2.0, 10.2, z0=-0.1, at=(-0.45, 0, 0))) {m('pipe_light', (0.55, 0.92, 0.5), 0.3)}",
            f"cap = cyl(0.98, 0.6, segs=28, z0=9.6) {m('pipe_dark', (0.22, 0.62, 0.24), 0.35)}"]


@model
def cloud():
    return [f"puffs = [sphere(r, segs=16, rings=10, at=(x, 0, z)) for (x, z, r) in [(-0.9, 0.3, 0.6), (0, 0.5, 0.85), (0.9, 0.35, 0.65), (0.4, 0.1, 0.5), (-0.4, 0.1, 0.5)]] {m('cloud_white', (1.0, 1.0, 1.0), 0.9)}"]

# ------------------------------------------------------------------ Crowd Run
@model
def runner():
    # one white material so the game can colour whole teams; faces -Y
    return [f"body = cyl(0.17, 0.42, segs=14, z0=0.28) | bevel(all, 0.12, segs=3) {m('runner', (1.0, 1.0, 1.0), 0.3)}",
            f"head = sphere(0.15, segs=14, rings=10, at=(0, 0, 0.86)) {m('runner', (1.0, 1.0, 1.0), 0.3)}",
            f"legs = [cyl(0.065, 0.3, segs=8, z0=0.0, at=(x, 0, 0)) for x in [-0.08, 0.08]] {m('runner', (1.0, 1.0, 1.0), 0.3)}"]


@model
def track_tile():
    return [f"deck = box(6.4, 10.0, 0.5, z0=-0.5) | bevel(vertical, 0.05) {m('deck', (0.82, 0.79, 0.75), 0.7)}",
            f"stripes = [box(6.4, 0.12, 0.02, z0=0.0, at=(0, y, 0)) for y in [-4.95, 4.95]] {m('deck_line', (0.84, 0.8, 0.75), 0.6)}",
            f"rails = [box(0.25, 10.0, 0.3, z0=0.0, at=(x, 0, 0)) for x in [-3.3, 3.3]] {m('rail_blue', (0.28, 0.55, 0.95), 0.35)}",
            f"skirt = box(6.9, 10.0, 0.6, z0=-1.1) {m('skirt', (0.2, 0.42, 0.8), 0.5)}"]


@model
def gate_frame():
    return [f"posts = [box(0.22, 0.22, 2.6, z0=0, at=(x, 0, 0)) | bevel(vertical, 0.06) for x in [-1.55, 1.55]] {m('gate_post', (0.96, 0.96, 0.98), 0.3)}",
            f"top = box(3.32, 0.22, 0.22, z0=2.5) | bevel(all, 0.06) {m('gate_post', (0.96, 0.96, 0.98), 0.3)}"]


@model
def stair_step():
    return [f"step = box(6.4, 1.2, 0.5, z0=0) | bevel(all, 0.08, segs=2) {m('step_white', (1.0, 1.0, 1.0), 0.4)}"]

# ------------------------------------------------------------------ Zombie Road
@model
def soldier():
    return [f"legs = [cyl(0.07, 0.32, segs=8, z0=0.0, at=(x, 0, 0)) for x in [-0.08, 0.08]] {m('uniform_dark', (0.25, 0.3, 0.2), 0.7)}",
            f"body = cyl(0.18, 0.42, segs=14, z0=0.3) | bevel(all, 0.1, segs=3) {m('uniform', (0.38, 0.47, 0.28), 0.7)}",
            f"vest = cyl(0.19, 0.22, segs=14, z0=0.45) {m('vest', (0.24, 0.29, 0.2), 0.6)}",
            f"head = sphere(0.14, segs=14, rings=10, at=(0, 0, 0.86)) {m('skin', (0.96, 0.76, 0.6), 0.6)}",
            f"helmet = sphere(0.165, segs=14, rings=10, at=(0, 0.01, 0.9)) | intersect(box(0.5, 0.5, 0.3, z0=0.9)) {m('helmet', (0.33, 0.42, 0.24), 0.5)}",
            f"gun = box(0.08, 0.5, 0.09, at=(0.13, -0.28, 0.6)) {m('gun', (0.12, 0.12, 0.14), 0.4, 0.5)}",
            f"arms = [box(0.08, 0.26, 0.08, at=(x, -0.14, 0.6)) for x in [-0.12, 0.16]] {m('uniform', (0.38, 0.47, 0.28), 0.7)}"]


@model
def zombie():
    return [f"leg_l = cyl(0.08, 0.36, segs=8, z0=0.0, at=(-0.09, 0, 0)) {m('zpants', (0.3, 0.27, 0.45), 0.8)} | pivot((-0.09, 0, 0.36))",
            f"leg_r = cyl(0.08, 0.36, segs=8, z0=0.0, at=(0.09, 0, 0)) {m('zpants', (0.3, 0.27, 0.45), 0.8)} | pivot((0.09, 0, 0.36))",
            f"body = cyl(0.2, 0.45, segs=14, z0=0.34) | bevel(all, 0.1, segs=3) | rot(-12, 0, 0) {m('zshirt', (0.62, 0.55, 0.42), 0.8)}",
            f"rips = [box(0.08, 0.02, 0.1, at=(x, -0.2, z)) for (x, z) in [(-0.08, 0.5), (0.06, 0.62), (0.1, 0.44)]] {m('zblood', (0.55, 0.12, 0.1), 0.6)}",
            f"head = sphere(0.16, segs=14, rings=10, at=(0, -0.06, 0.95)) {m('zskin', (0.5, 0.72, 0.38), 0.6)}",
            f"eyes = [sphere(0.035, segs=8, rings=6, at=(x, -0.2, 0.98)) for x in [-0.06, 0.06]] {m('zeye', (1.0, 0.25, 0.15), 0.3, 0.0, ((1.0, 0.2, 0.1), 2.0))}",
            f"arm_l = box(0.09, 0.42, 0.09, at=(-0.2, -0.22, 0.72)) {m('zskin', (0.5, 0.72, 0.38), 0.6)} | pivot((-0.2, 0, 0.72))",
            f"arm_r = box(0.09, 0.42, 0.09, at=(0.2, -0.22, 0.72)) {m('zskin', (0.5, 0.72, 0.38), 0.6)} | pivot((0.2, 0, 0.72))"]


@model
def tyre_wall():
    return [f"tyres = [torus(0.42, 0.18, segs=20, rings=10, at=(x, 0, 0.18 + l * 0.36)) for (x, l) in [(-1.0, 0), (0, 0), (1.0, 0), (-0.5, 1), (0.5, 1), (0, 2)]] {m('tyre', (0.12, 0.12, 0.13), 0.9)}",
            f"hubs = [cyl(0.24, 0.3, segs=14, z0=0.03 + l * 0.36, at=(x, 0, 0)) for (x, l) in [(-1.0, 0), (0, 0), (1.0, 0), (-0.5, 1), (0.5, 1), (0, 2)]] {m('hub', (0.85, 0.3, 0.15), 0.5)}"]


@model
def gun_crate():
    return [f"crate = box(0.9, 0.9, 0.6, z0=0) | bevel(all, 0.06, segs=2) {m('crate_olive', (0.45, 0.52, 0.3), 0.7)}",
            f"bands = [box(0.92, 0.1, 0.62, z0=-0.01, at=(0, y, 0)) for y in [-0.3, 0.3]] {m('crate_band', (0.3, 0.34, 0.2), 0.7)}",
            f"rifle = box(0.9, 0.12, 0.14, at=(0, 0, 0.68)) | add(box(0.2, 0.1, 0.25, at=(-0.15, 0, 0.56))) {m('gun', (0.12, 0.12, 0.14), 0.4, 0.5)}"]


@model
def road_tile():
    return [f"sand = box(16.0, 10.0, 0.3, z0=-0.32) {m('sand', (0.86, 0.72, 0.5), 0.95)}",
            f"road = box(6.6, 10.0, 0.04, z0=-0.03) {m('asphalt', (0.25, 0.25, 0.28), 0.9)}",
            f"edges = [box(0.12, 10.0, 0.02, z0=0.0, at=(x, 0, 0)) for x in [-3.1, 3.1]] {m('road_white', (0.95, 0.95, 0.92), 0.6)}",
            f"dashes = [box(0.14, 1.6, 0.02, z0=0.0, at=(0, y, 0)) for y in [-2.5, 2.5]] {m('road_yellow', (0.98, 0.78, 0.15), 0.5)}"]


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    only = os.environ.get("ONLY")
    bad = 0
    for name, fn in M.items():
        if only and only not in name:
            continue
        path = os.path.join(OUT, name + ".sculta")
        open(path, "w").write("# generated by gen_world.py\n" + "\n".join(fn()) + "\n")
        cmd = f"{SCULTA} eval --scene --out {os.path.join(OUT, name + '.glb')} {path}"
        if os.environ.get("RENDER"):
            cmd += f" --render {os.path.join(OUT, name + '.png')} --view iso --size 256"
        r = subprocess.run(cmd, shell=True, capture_output=True, text=True)
        first = (r.stdout + r.stderr).strip().splitlines()[:1]
        ok = r.returncode == 0 and first and first[0].startswith("OK")
        bad += 0 if ok else 1
        print(("ok   " if ok else "FAIL ") + name + ("" if ok else "\n   " + "\n   ".join((r.stdout + r.stderr).strip().splitlines()[-3:])))
    sys.exit(1 if bad else 0)
