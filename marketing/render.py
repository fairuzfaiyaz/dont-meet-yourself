"""Renders launch art from the game's real rooms, with Blender's Python package.
   lune run tools/export v3        (from the repo root, writes preview/scene.json)
   python marketing/render.py store|hotel|icon_you|icon_copy WIDTH HEIGHT SAMPLES OUT.png
"""
import bpy, json, math, os, random, sys
from mathutils import Matrix, Vector, Euler
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
FONT = os.environ.get("ART_FONT", "/tmp/fonts/Anton-Regular.ttf")
shot, W, H, SAMPLES, OUT = sys.argv[1], *map(int, sys.argv[2:5]), os.path.abspath(sys.argv[5])
S = json.load(open(os.path.join(HERE, "../preview/scene.json")))
random.seed(4)

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
# Roblox is y-up; Blender is z-up.
SWAP = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
def P(x, y, z): return Vector((x, -z, y))
def M(c): return SWAP @ Matrix(((c[3], c[4], c[5], c[0]), (c[6], c[7], c[8], c[1]), (c[9], c[10], c[11], c[2]), (0, 0, 0, 1)))
def lin(c): return tuple(((v / 255) / 12.92 if v / 255 <= .04045 else ((v / 255 + .055) / 1.055) ** 2.4) for v in c)

mats = {}
def mat(c, rough=.6, metal=0, glow=0, alpha=1, bevel=.05, image=None):
    key = (tuple(c), rough, metal, glow, alpha, bevel, image)
    if key in mats: return mats[key]
    m = bpy.data.materials.new("m"); m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    b = n["Principled BSDF"]; col = (*lin(c), 1)
    b.inputs["Base Color"].default_value = col
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    b.inputs["Alpha"].default_value = alpha
    if glow:
        b.inputs["Emission Color"].default_value = col
        b.inputs["Emission Strength"].default_value = glow
    if bevel and not glow:
        bv = n.new("ShaderNodeBevel"); bv.samples = 4; bv.inputs["Radius"].default_value = bevel
        l.new(bv.outputs[0], b.inputs["Normal"])
    if image:
        t = n.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(image)
        l.new(t.outputs[0], b.inputs["Base Color"])
        if glow: l.new(t.outputs[0], b.inputs["Emission Color"])
    mats[key] = m
    return m

def mesh(kind):
    if kind == "Block": bpy.ops.mesh.primitive_cube_add(size=1)
    elif kind == "Cylinder": bpy.ops.mesh.primitive_cylinder_add(radius=.5, depth=1, vertices=40, rotation=(0, math.pi / 2, 0))
    else: bpy.ops.mesh.primitive_uv_sphere_add(radius=.5, segments=40, ring_count=24)
    bpy.ops.object.transform_apply(rotation=True)
    o = bpy.context.object; me = o.data
    if kind != "Block":
        for p in me.polygons: p.use_smooth = kind == "Ball" or len(p.vertices) == 4
    bpy.data.objects.remove(o)
    return me
base = {k: mesh(k) for k in ("Block", "Cylinder", "Ball")}
cache = {}
def put(kind, mt, mw):
    k = (kind, mt.name)
    if k not in cache:
        cache[k] = base[kind].copy(); cache[k].materials.append(mt)
    o = bpy.data.objects.new("p", cache[k]); sc.collection.objects.link(o); o.matrix_world = mw
    return o

# --- the real room -----------------------------------------------------------
ox = 200 if shot == "hotel" else 0
near = lambda x, z: abs(x - ox) < 60 and abs(z) < 45
GLOW = 2.2
if not shot.startswith("icon"):
    for p in S["parts"]:
        if not near(p["cf"][0], p["cf"][2]): continue
        neon = p["m"] == "Neon"
        rough = {"Metal": .35, "Glass": .1, "SmoothPlastic": .42, "Wood": .5}.get(p["m"], .8)
        mt = mat(p["c"], rough, .5 if p["m"] == "Metal" else 0, GLOW if neon else 0, 1 - p["t"], .04)
        put(p["k"], mt, M(p["cf"]) @ Matrix.Diagonal((*p["s"], 1)))
    AX = {"Front": (0, 0, -1), "Back": (0, 0, 1), "Left": (-1, 0, 0), "Right": (1, 0, 0), "Top": (0, 1, 0), "Bottom": (0, -1, 0)}
    for i, t in enumerate(S["texts"]):
        if not near(t["cf"][0], t["cf"][2]): continue
        side = t["face"] in ("Front", "Back")
        w, h, d = (t["s"][0] if side else t["s"][2]), t["s"][1], (t["s"][2] if side else t["s"][0])
        cw = int(min(1024, w * 100)); ch = max(8, int(cw * h / w))
        im = Image.new("RGB", (cw, ch), tuple(t["bg"])); dr = ImageDraw.Draw(im, "RGBA")
        for q in (t["items"] or []):
            X, Y, qw, qh = q["x"] * cw, q["y"] * ch, q["w"] * cw, q["h"] * ch
            if q["bt"] < 1 and qw > 1 and qh > 1:
                dr.rounded_rectangle((X, Y, X + qw, Y + qh), min(qw, qh) * min(.5, q["round"]), (*q["bg"], int(255 * (1 - q["bt"]))))
            if q.get("text"):
                fs = max(6, int(qh * .8))
                while fs > 6:
                    f = ImageFont.truetype(FONT, fs); lines = []
                    for para in q["text"].split("\n"):
                        cur = ""
                        for word in para.split(" "):
                            nxt = (cur + " " + word).strip()
                            if f.getlength(nxt) > qw and cur: lines.append(cur); cur = word
                            else: cur = nxt
                        lines.append(cur)
                    if len(lines) * fs * 1.2 <= qh and all(f.getlength(a) <= qw for a in lines): break
                    fs = int(fs * .93)
                for j, a in enumerate(lines):
                    dr.text((X + qw / 2, Y + qh / 2 + (j - (len(lines) - 1) / 2) * fs * 1.2), a, font=f, fill=tuple(q["tc"]), anchor="mm")
        path = f"/tmp/tex_{os.getpid()}_{i}.png"; im.save(path)
        n = Vector(AX[t["face"]]); right = Vector((0, 1, 0)).cross(n) if abs(n.y) < .5 else Vector((1, 0, 0))
        up = n.cross(right)
        L = Matrix((right, up, n)).transposed().to_4x4(); L.translation = n * (d / 2 + .02)
        me = bpy.data.meshes.new("t")
        me.from_pydata([(-w / 2, -h / 2, 0), (w / 2, -h / 2, 0), (w / 2, h / 2, 0), (-w / 2, h / 2, 0)], [], [(0, 1, 2, 3)])
        uv = me.uv_layers.new()
        for k, c in enumerate(((0, 0), (1, 0), (1, 1), (0, 1))): uv.data[k].uv = c
        me.materials.append(mat((255, 255, 255), .6, 0, 1.6 if t["glow"] else 0, 1, 0, path))
        o = bpy.data.objects.new("t", me); sc.collection.objects.link(o); o.matrix_world = M(t["cf"]) @ L

def light(kind, at, to, color, power, size=.3, angle=60, blend=.5):
    d = bpy.data.lights.new("l", kind); d.color = lin(color); d.energy = power
    if kind == "AREA": d.size = size
    else: d.shadow_soft_size = size
    if kind == "SPOT": d.spot_size = math.radians(angle); d.spot_blend = blend
    o = bpy.data.objects.new("l", d); sc.collection.objects.link(o); o.location = at
    if to is not None: o.rotation_euler = (Vector(to) - Vector(at)).to_track_quat("-Z", "Y").to_euler()
    return o

def room_lights(gain):
    AX = {"Front": (0, 0, -1), "Back": (0, 0, 1), "Left": (-1, 0, 0), "Right": (1, 0, 0), "Top": (0, 1, 0), "Bottom": (0, -1, 0)}
    for q in S["lights"]:
        if not near(q["p"][0], q["p"][2]): continue
        at = P(*q["p"]); e = q["b"] * q["r"] * gain
        if q["k"] == "SpotLight":
            to = at + (M(q["cf"]).to_3x3() @ Vector(AX[q["f"]])); light("SPOT", at, to, q["c"], e * 2, .5, min(170, q["a"]))
        else: light("POINT", at + Vector((0, 0, -.4)), None, q["c"], e, .4)

# --- characters --------------------------------------------------------------
def rbox(name, size, at, mt, parent, r=.12):
    me = bpy.data.meshes.new(name); o = bpy.data.objects.new(name, me); sc.collection.objects.link(o)
    x, y, z = (s / 2 for s in size)
    me.from_pydata([(a * x, b * y, c * z) for a in (-1, 1) for b in (-1, 1) for c in (-1, 1)], [],
                   [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)])
    b = o.modifiers.new("b", "BEVEL"); b.width = r; b.segments = 6
    for p in me.polygons: p.use_smooth = True
    o.modifiers.new("n", "WEIGHTED_NORMAL")
    me.materials.append(mt); o.parent = parent; o.location = at
    return o
def ball(size, at, mt, parent, rot=(0, 0, 0)):
    me = base["Ball"].copy(); me.materials.append(mt)
    o = bpy.data.objects.new("b", me); sc.collection.objects.link(o)
    o.parent = parent; o.scale = size; o.location = at; o.rotation_euler = rot
    return o
def curve(pts, width, mt, parent):
    c = bpy.data.curves.new("c", "CURVE"); c.dimensions = "3D"; c.bevel_depth = width; c.bevel_resolution = 6; c.use_fill_caps = True
    s = c.splines.new("BEZIER"); s.bezier_points.add(len(pts) - 1)
    for p, q in zip(s.bezier_points, pts): p.co = q; p.handle_left_type = p.handle_right_type = "AUTO"
    c.materials.append(mt); o = bpy.data.objects.new("c", c); sc.collection.objects.link(o); o.parent = parent
    return o
def empty(at, parent=None, rot=(0, 0, 0)):
    o = bpy.data.objects.new("e", None); sc.collection.objects.link(o); o.location = at; o.parent = parent
    o.rotation_euler = [math.radians(a) for a in rot]; return o

SHIRT, PANTS, SKIN, CAP, HAIR = (28, 186, 170), (44, 48, 92), (240, 186, 140), (255, 196, 40), (78, 44, 30)
def person(at, yaw, copy=False, larm=(0, 0, 0), rarm=(0, 0, 0), lleg=0, rleg=0, head=(0, 0, 0), lean=0, look=(0, 0), prop=None, hand='r', eye=9):
    """A blocky night-shift worker facing -Y. A copy is the same person, darkened, with burning eyes."""
    k = lambda c: tuple(int(v * .55) for v in c) if copy else c
    m = lambda c, r=.45: mat(k(c), r, bevel=0)
    root = empty(at, None, (0, 0, yaw)); hip = empty((0, 0, 2), root, (lean, 0, 0))
    rbox("torso", (2, 1, 2), (0, 0, 1), m(SHIRT), hip)
    rbox("belt", (2.03, 1.03, .22), (0, 0, .13), m((30, 28, 40)), hip, .05)
    rbox("collar", (1.0, 1.06, .2), (0, 0, 1.92), m((240, 240, 240)), hip, .06)
    rbox("tag", (.56, .06, .3), (.5, -.52, 1.4), m((250, 250, 250)), hip, .03)
    rbox("tagline", (.4, .05, .06), (.5, -.55, 1.42), m((220, 50, 60)), hip, .01)
    for sx, rot, arm in ((-1, larm, "l"), (1, rarm, "r")):
        j = empty((sx * 1.5, 0, 1.75), hip, rot)
        rbox("sleeve", (.98, .98, 1.0), (0, 0, -.25), m(SHIRT), j)
        rbox("arm", (.9, .9, 1.3), (0, 0, -1.05), m(SKIN), j)
        if prop and arm == hand: prop(j)
    for sx, a in ((-1, lleg), (1, rleg)):
        j = empty((sx * .5, 0, 2), root, (a, 0, 0))
        rbox("leg", (.97, .97, 1.8), (0, 0, -.9), m(PANTS), j)
        rbox("shoe", (1.0, 1.12, .4), (0, -.07, -1.8), m((235, 235, 240)), j)
    h = empty((0, 0, 2.02), hip, head)
    rbox("head", (1.5, 1.4, 1.4), (0, 0, .72), m(SKIN), h, .3)
    rbox("hair", (1.58, 1.0, .75), (0, .26, .95), m(HAIR, .7), h, .22)
    rbox("fringe", (1.5, .3, .2), (0, -.6, 1.25), m(HAIR, .7), h, .09)
    rbox("cap", (1.66, 1.56, .55), (0, .02, 1.52), m(CAP), h, .24)
    rbox("brim", (1.5, .95, .12), (0, -1.0, 1.36), m(CAP), h, .055)
    rbox("patch", (.62, .06, .32), (0, -.77, 1.58), m((210, 40, 60)), h, .03)
    f = -.705
    if copy:
        red = mat((255, 6, 8), glow=eye, bevel=0)
        for sx in (-1, 1): ball((.34, .1, .38), (sx * .34, f, .82), red, h)
        dark = mat((6, 3, 8), .9, bevel=0)
        curve([(-.36, f - .01, .44), (-.18, f - .02, .33), (0, f - .02, .3), (.18, f - .02, .33), (.36, f - .01, .44)], .045, dark, h)
        s = light("SPOT", root.matrix_world.translation, None, (255, 40, 40), 0, .1, 62, .35); s.parent = h; s.location = (0, -1.7, .8); s.rotation_euler = (math.radians(-80), 0, 0)
        return root, h, s
    white, blk = mat((255, 255, 255), .15, bevel=0), mat((20, 14, 24), .1, bevel=0)
    for sx in (-1, 1):
        ball((.46, .12, .52), (sx * .35, f, .82), white, h)
        ball((.2, .08, .24), (sx * .35 + look[0], f - .05, .82 + look[1]), blk, h)
        ball((.07, .05, .07), (sx * .35 + look[0] + .05, f - .09, .88 + look[1]), mat((255, 255, 255), glow=1.5, bevel=0), h)
        curve([(sx * .58, f - .02, 1.12), (sx * .36, f - .04, 1.19), (sx * .14, f - .03, 1.22)], .045, m(HAIR), h)
    ball((.42, .1, .34), (0, f, .34), mat((70, 14, 24), .5, bevel=0), h)
    ball((.3, .06, .1), (0, f - .035, .45), white, h)
    return root, h, None

def tape(j):
    rbox("tape", (1.9, 1.2, .36), (0, .1, -1.9), mat((24, 22, 30), .3, bevel=0), j, .05)
    rbox("label", (1.45, .55, .05), (0, .2, -2.09), mat((235, 60, 70), .5, bevel=0), j, .02)
    rbox("stripe", (1.45, .1, .05), (0, .02, -2.1), mat((250, 240, 225), .5, bevel=0), j, .02)
    for sx in (-1, 1): rbox("reel", (.3, .3, .05), (sx * .45, -.28, -2.09), mat((220, 220, 230), .4, bevel=0), j, .02)
def torch(j):
    t = empty((0, 0, -1.75), j, (172, 0, 0))
    rbox("torch", (.42, .42, 1.5), (0, 0, .2), mat((40, 40, 48), .3, .6, bevel=0), t, .12)
    rbox("bulb", (.6, .6, .35), (0, 0, 1.0), mat((255, 240, 200), glow=14, bevel=0), t, .12)
    s = light("SPOT", (0, 0, 0), None, (255, 236, 200), TORCH, .1, 40, .5); s.parent = t; s.location = (0, 0, 1.3); s.rotation_euler = (math.pi, 0, 0)
TORCH = 9000

cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
def camera(at, to, fov, focus=None, fstop=2.0, roll=0):
    cam.location = at
    cam.rotation_euler = ((Vector(to) - Vector(at)).to_track_quat("-Z", "Y").to_matrix() @ Matrix.Rotation(math.radians(roll), 3, "Z")).to_euler()
    cam.data.angle = math.radians(fov)
    if focus is not None:
        cam.data.dof.use_dof = True; cam.data.dof.focus_distance = (Vector(focus) - Vector(at)).length; cam.data.dof.aperture_fstop = fstop
world = bpy.data.worlds.new("w"); sc.world = world; world.use_nodes = True
bg = world.node_tree.nodes["Background"]
def haze(color, strength, density, tint=(200, 190, 255)):
    bg.inputs[0].default_value = (*lin(color), 1); bg.inputs[1].default_value = strength
    if density:
        # A box of fog, because fog in the whole world would swallow the lights.
        n = bpy.data.materials.new("fog"); n.use_nodes = True; nt = n.node_tree; nt.nodes.clear()
        v = nt.nodes.new("ShaderNodeVolumeScatter"); v.inputs["Density"].default_value = density; v.inputs["Anisotropy"].default_value = .35
        v.inputs["Color"].default_value = (*lin(tint), 1)
        o = nt.nodes.new("ShaderNodeOutputMaterial"); nt.links.new(v.outputs[0], o.inputs["Volume"])
        put("Block", n, Matrix.Translation((ox, 0, 6)) @ Matrix.Diagonal((84, 64, 20, 1)))

exec(open(os.path.join(HERE, "shots.py")).read())

sc.render.engine = "CYCLES"; cy = sc.cycles
cy.device = "CPU"; cy.samples = SAMPLES; cy.use_adaptive_sampling = True; cy.adaptive_threshold = .02
cy.use_denoising = True; cy.denoiser = "OPENIMAGEDENOISE"
cy.max_bounces = 5; cy.diffuse_bounces = 3; cy.volume_bounces = 0; cy.sample_clamp_indirect = 4; cy.sample_clamp_direct = 30
sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = W, H, 100
sc.view_settings.view_transform = "AgX"; sc.view_settings.look = "AgX - Medium High Contrast"
sc.render.image_settings.file_format = "PNG"; sc.render.filepath = OUT
bpy.ops.render.render(write_still=True)
