"""Hero-Bilder mit MPFB2-Figur (MPFB 2.0.18, Assets CC0, Ausgabe frei nutzbar). Braucht die MPFB-Erweiterung in Blender. Aufruf:
blender -b -P humans.py -- <out_dir> [preview]
"""
import bpy, importlib, math, os, sys
from mathutils import Vector, Euler

args = sys.argv[sys.argv.index("--") + 1:]
OUT = args[0]
PREVIEW = "preview" in args
os.makedirs(OUT, exist_ok=True)
HS = importlib.import_module("bl_ext.user_default.mpfb.services.humanservice").HumanService
TS = importlib.import_module("bl_ext.user_default.mpfb.services.targetservice").TargetService


def scene_setup():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    try:
        s.render.engine = "CYCLES"
    except TypeError as e:
        print(e)
    s.cycles.samples = 24 if PREVIEW else 160
    s.cycles.use_denoising = True
    s.view_settings.view_transform = "AgX"
    looks = [i.identifier for i in s.view_settings.bl_rna.properties["look"].enum_items]
    if "AgX - High Contrast" in looks:
        s.view_settings.look = "AgX - High Contrast"
    s.view_settings.exposure = -0.7
    w = bpy.data.worlds.new("W")
    w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (0.002, 0.003, 0.003, 1)
    s.world = w
    return s


def statue_material():
    m = bpy.data.materials.new("Statue")
    m.use_nodes = True
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (0.1, 0.1, 0.098, 1)
    b.inputs["Roughness"].default_value = 0.38
    for key in ("Subsurface Weight", "Subsurface"):
        if key in b.inputs:
            b.inputs[key].default_value = 0.08
            break
    # feine Steinstruktur
    noise = nt.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 220
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.06
    nt.links.new(noise.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


def athlete():
    macro = TS.get_default_macro_info_dict()
    macro.update({"gender": 1.0, "muscle": 1.0, "weight": 0.58, "proportions": 1.0, "age": 0.45, "height": 0.6})
    body = HS.create_human(macro_detail_dict=macro)
    shapes = {"torso-muscle-pectoral-incr": 0.9, "torso-muscle-dorsi-incr": 1.0, "torso-vshape-incr": 1.0}
    for side in "lr":
        shapes.update({f"{side}-upperarm-muscle-incr": 0.9, f"{side}-upperarm-shoulder-muscle-incr": 1.0,
                       f"{side}-lowerarm-muscle-incr": 0.7})
    for name, value in shapes.items():
        TS.load_target(body, TS.target_full_path(name), weight=value)
    rig = HS.add_builtin_rig(body, "default")
    sub = body.modifiers.new("Smooth", "SUBSURF")
    sub.levels = 1
    sub.render_levels = 2
    mat = statue_material()
    body.data.materials.clear()
    body.data.materials.append(mat)
    for p in body.data.polygons:
        p.use_smooth = True
        p.material_index = 0
    return body, rig


def pose(rig, rotations):
    for name, (x, y, z) in rotations.items():
        pb = rig.pose.bones[name]
        pb.rotation_mode = "XYZ"
        pb.rotation_euler = Euler((math.radians(x), math.radians(y), math.radians(z)), "XYZ")
    bpy.context.view_layer.update()


def area(name, loc, target, power, size, color=(1, 1, 1)):
    d = bpy.data.lights.new(name, "AREA")
    d.energy, d.size, d.color = power, size, color
    o = bpy.data.objects.new(name, d)
    bpy.context.collection.objects.link(o)
    o.location = loc
    o.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()


def camera(loc, target, lens):
    c = bpy.data.cameras.new("Cam")
    c.lens = lens
    o = bpy.data.objects.new("Cam", c)
    bpy.context.collection.objects.link(o)
    o.location = loc
    o.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = o


def render(name, w, h):
    s = bpy.context.scene
    f = 0.4 if PREVIEW else 1.0
    s.render.resolution_x, s.render.resolution_y = int(w * f), int(h * f)
    s.render.image_settings.file_format = "JPEG"
    s.render.image_settings.quality = 86
    s.render.filepath = os.path.join(OUT, name + ".jpg")
    bpy.ops.render.render(write_still=True)
    print("WROTE", s.render.filepath)


ARMS_DOWN = {"upperarm01.L": (0, 0, 0), "upperarm01.R": (0, 0, 0)}

# 1) Statue / Athlet für die Home-Karte (Brustbild, Dreiviertel)
scene_setup()
body, rig = athlete()
pose(rig, {"upperarm01.L": (0, 0, -32), "upperarm01.R": (0, 0, 32),
           "head": (-10, -34, 0), "neck01": (0, -12, 0)})
area("key", (1.3, -0.5, 2.2), (0, 0, 1.4), 45, 0.3)
area("rim", (-1.0, 0.9, 1.8), (0, 0, 1.4), 160, 0.2)
area("rim2", (1.0, 1.0, 1.5), (0, 0, 1.4), 90, 0.25, (0.8, 1.0, 0.9))
camera((0.85, -1.5, 1.58), (0.02, 0, 1.43), 85)
render("card_today", 720, 900)

if "card" in args:
    sys.exit(0)

# 2) Rücken für Progress (von hinten, leicht von oben)
scene_setup()
body, rig = athlete()
pose(rig, {"upperarm01.L": (0, 0, -22), "upperarm01.R": (0, 0, 22), "head": (12, 0, 0)})
area("key", (-1.3, 0.9, 2.3), (0, 0, 1.3), 90, 0.35)
area("rim", (1.3, 0.2, 1.7), (0, 0, 1.3), 120, 0.2)
area("top", (0.2, 0.5, 2.7), (0, 0, 1.3), 70, 0.5)
camera((0.12, 2.0, 1.6), (0, 0, 1.42), 55)
render("hero_progress", 1290, 640)
