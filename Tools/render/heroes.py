import bpy, math, sys, os
from mathutils import Vector

OUT = sys.argv[sys.argv.index("--") + 1]
os.makedirs(OUT, exist_ok=True)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    try:
        s.render.engine = "CYCLES"
    except TypeError as e:
        print(e)
    s.cycles.samples = 96
    s.cycles.use_denoising = True
    try:
        s.cycles.device = "CPU"
    except Exception:
        pass
    s.view_settings.view_transform = "AgX"
    s.view_settings.look = "AgX - High Contrast" if "AgX - High Contrast" in [i.identifier for i in s.view_settings.bl_rna.properties["look"].enum_items] else "None"
    w = bpy.data.worlds.new("W")
    w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (0.004, 0.006, 0.006, 1)
    bg.inputs[1].default_value = 1
    s.world = w
    return s


def metal(name, color, rough):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Metallic"].default_value = 1
    b.inputs["Roughness"].default_value = rough
    return m


def rubber(name, color, rough=0.55):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Roughness"].default_value = rough
    return m


def cyl(r, depth, loc, rot=(0, math.pi / 2, 0), verts=64, mat=None, bevel=0.0, name="c"):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=depth, location=loc, rotation=rot)
    o = bpy.context.object
    o.name = name
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
    if bevel:
        mod = o.modifiers.new("b", "BEVEL")
        mod.width = bevel
        mod.segments = 4
        mod.limit_method = "ANGLE"
    bpy.ops.object.shade_smooth()
    if mat:
        o.data.materials.append(mat)
    return o


def dumbbell(loc=(0, 0, 0), rot_z=0.0, scale=1.0):
    chrome = metal("chrome", (0.9, 0.9, 0.9), 0.12)
    black = rubber("black", (0.015, 0.016, 0.017), 0.35)
    parts = []
    parts.append(cyl(0.032, 0.30, (0, 0, 0), mat=chrome, name="handle"))
    # Rändelung angedeutet: feine Ringe
    for i in range(-6, 7):
        parts.append(cyl(0.0335, 0.006, (i * 0.018, 0, 0), mat=chrome, verts=48, name="knurl"))
    for side in (-1, 1):
        parts.append(cyl(0.045, 0.03, (side * 0.165, 0, 0), mat=chrome, bevel=0.004, name="collar"))
        parts.append(cyl(0.125, 0.11, (side * 0.235, 0, 0), verts=6, mat=black, bevel=0.012, name="head"))
        parts.append(cyl(0.05, 0.012, (side * 0.293, 0, 0), mat=chrome, bevel=0.003, name="cap"))
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    o = bpy.context.object
    o.name = "Dumbbell"
    o.location = loc
    o.rotation_euler = (0, 0, rot_z)
    o.scale = (scale, scale, scale)
    return o


def plate(loc, rot, r=0.23, t=0.045):
    black = rubber("plate", (0.012, 0.013, 0.013), 0.4)
    chrome = metal("hub", (0.85, 0.85, 0.85), 0.15)
    p = cyl(r, t, (0, 0, 0), rot=(0, 0, 0), mat=black, bevel=0.01, name="plate")
    h = cyl(0.06, t + 0.006, (0, 0, 0), rot=(0, 0, 0), mat=chrome, bevel=0.003, name="hub")
    p.select_set(True); h.select_set(True)
    bpy.context.view_layer.objects.active = p
    bpy.ops.object.join()
    o = bpy.context.object
    o.location = loc
    o.rotation_euler = rot
    return o


def floor():
    bpy.ops.mesh.primitive_plane_add(size=20, location=(0, 0, 0))
    f = bpy.context.object
    f.data.materials.append(rubber("floor", (0.004, 0.005, 0.005), 0.62))


def area(name, loc, target, power, size, color=(1, 1, 1)):
    d = bpy.data.lights.new(name, "AREA")
    d.energy = power
    d.size = size
    d.color = color
    o = bpy.data.objects.new(name, d)
    bpy.context.collection.objects.link(o)
    o.location = loc
    direction = Vector(target) - Vector(loc)
    o.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()


def camera(loc, target, lens=50, shift_x=0.0):
    c = bpy.data.cameras.new("Cam")
    c.lens = lens
    c.shift_x = shift_x
    c.dof.use_dof = True
    c.dof.aperture_fstop = 2.8
    o = bpy.data.objects.new("Cam", c)
    bpy.context.collection.objects.link(o)
    o.location = loc
    o.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    c.dof.focus_distance = (Vector(target) - Vector(loc)).length
    bpy.context.scene.camera = o


def render(name, w, h):
    s = bpy.context.scene
    s.render.resolution_x = w
    s.render.resolution_y = h
    s.render.image_settings.file_format = "JPEG"
    s.render.image_settings.quality = 86
    s.render.filepath = os.path.join(OUT, name + ".jpg")
    bpy.ops.render.render(write_still=True)
    print("WROTE", s.render.filepath)


# 1) Hantel-Hero (Trainingstag)
reset()
floor()
db = dumbbell(loc=(0, 0, 0.125 * 0.866), rot_z=math.radians(-22))
area("key", (-1.2, -0.6, 1.4), (0, 0, 0.1), 91, 1.2)
area("rim", (0.9, 1.3, 0.7), (0, 0, 0.1), 147, 0.5)
area("rim2", (-0.8, 1.4, 0.5), (0, 0, 0.1), 56, 0.4, (0.75, 1.0, 0.88))
camera((0.15, -1.05, 0.38), (0.0, 0, 0.09), lens=55)
render("hero_dumbbell", 1290, 760)

# 2) Home-Karte: Hantel steil von oben, Scheiben dahinter
reset()
floor()
dumbbell(loc=(0.02, 0.0, 0.125 * 0.866), rot_z=math.radians(70))
plate((0.18, 0.32, 0.23), (math.radians(80), 0, math.radians(-10)))
plate((-0.15, 0.42, 0.23), (math.radians(78), 0, math.radians(15)))
area("key", (0.9, -0.5, 1.1), (0, 0.1, 0.1), 84, 0.9)
area("rim", (-0.8, 1.1, 0.8), (0, 0.1, 0.1), 133, 0.5)
camera((0.35, -0.85, 0.55), (0.03, 0.08, 0.12), lens=45)
render("card_today", 720, 900)

# 3) Progress-Hero: Scheibenstapel mit Hantel, flach und breit
reset()
floor()
for i in range(4):
    plate((0.25, 0.05, 0.0225 + i * 0.047), (0, 0, math.radians(i * 9)), r=0.23 - i * 0.03)
dumbbell(loc=(-0.28, -0.05, 0.125 * 0.866), rot_z=math.radians(15))
area("key", (-1.0, -0.8, 1.3), (0, 0, 0.1), 84, 1.0)
area("rim", (0.8, 1.2, 0.6), (0, 0, 0.1), 147, 0.6)
area("rim2", (-1.2, 1.0, 0.4), (0, 0, 0.1), 49, 0.4, (0.75, 1.0, 0.88))
camera((-0.05, -1.75, 0.62), (0, 0, 0.1), lens=42)
render("hero_progress", 1290, 640)
