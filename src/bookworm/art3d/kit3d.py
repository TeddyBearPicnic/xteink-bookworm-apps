"""Bookworm in three dimensions: small tools around Blender (pip install bpy OpenEXR numpy pillow scipy). A unit is 100
pixels at the pet's distance. The camera looks straight ahead and is shifted, so upright things stay upright."""
import bpy, bmesh, math, os, tempfile, numpy as np
from mathutils import Vector, Matrix
from PIL import Image
CAM_H, CAM_D, HOR = 3.6, 9.0, 32           # height of the eye, its distance from the pet, the horizon's line on the screen
WALL = 3.5
S = bpy.context.scene
TMP = tempfile.mkdtemp()


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    global S; S = bpy.context.scene
    S.render.engine = 'CYCLES'; c = S.cycles; c.device = 'CPU'; c.samples = 40; c.use_denoising = True; c.max_bounces = 5; c.use_adaptive_sampling = True
    c.pixel_filter_type = 'BOX' if hasattr(c, 'pixel_filter_type') else None
    S.render.threads_mode = 'AUTO'; S.render.use_persistent_data = False
    v = bpy.context.view_layer; v.use_pass_z = True; v.use_pass_normal = True; v.use_pass_object_index = True
    f = S.render.image_settings
    try: f.media_type = 'MULTI_LAYER_IMAGE'
    except Exception: pass
    f.file_format = 'OPEN_EXR_MULTILAYER'; f.color_depth = '32'
    _mats.clear()


_mats = {}
def mat(g, rough=.65, spec=.25, emit=0, tex=None, bump=None, alpha=1, trans=0):
    key = (g, rough, spec, emit, tex, bump, alpha, trans)
    if key in _mats: return _mats[key]
    m = bpy.data.materials.new('m'); m.use_nodes = True; n = m.node_tree.nodes; l = m.node_tree.links; b = n.get('Principled BSDF')
    if b is None: n.clear(); b = n.new('ShaderNodeBsdfPrincipled'); o = n.new('ShaderNodeOutputMaterial'); l.new(b.outputs[0], o.inputs[0])
    b.inputs['Base Color'].default_value = (g, g, g, 1); b.inputs['Roughness'].default_value = rough; b.inputs['Specular IOR Level'].default_value = spec
    if emit: b.inputs['Emission Color'].default_value = (g, g, g, 1); b.inputs['Emission Strength'].default_value = emit
    if trans: b.inputs['Transmission Weight'].default_value = trans; b.inputs['IOR'].default_value = 1.1
    if tex:
        t = n.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(tex); t.image.colorspace_settings.name = 'Non-Color'; l.new(t.outputs[0], b.inputs['Base Color'])
    if bump:
        t = n.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(bump); t.image.colorspace_settings.name = 'Non-Color'
        q = n.new('ShaderNodeBump'); q.inputs['Strength'].default_value = .9; q.inputs['Distance'].default_value = .05; l.new(t.outputs[0], q.inputs['Height']); l.new(q.outputs[0], b.inputs['Normal'])
    _mats[key] = m; return m
def tex(a, name):
    p = f'{TMP}/{name}.png'; Image.fromarray((np.clip(a, 0, 1)*255).astype(np.uint8)).convert('RGB').save(p); return p


GROUP, XF = [], [Matrix.Identity(4)]        # what was made since begin(), and the place where new things go
_idx = [1]
def begin(): GROUP.clear()
def clear():
    for o in GROUP: bpy.data.objects.remove(o, do_unlink=True)
    GROUP.clear()
class at:
    """with at(x, y, z, scale, turn about z, tilt sideways, tilt towards you): things inside are placed there"""
    def __init__(s, x=0, y=0, z=0, k=1, rz=0, ry=0, rx=0):
        s.m = Matrix.Translation((x, y, z)) @ Matrix.Rotation(rz, 4, 'Z') @ Matrix.Rotation(ry, 4, 'Y') @ Matrix.Rotation(rx, 4, 'X') @ (Matrix.Scale(k, 4) if not isinstance(k, tuple) else Matrix.Diagonal((*k, 1)))
    def __enter__(s): XF.append(XF[-1] @ s.m)
    def __exit__(s, *a): XF.pop()
def add(me, m, smooth=True, line=1):
    o = bpy.data.objects.new('o', me); S.collection.objects.link(o); me.materials.clear(); me.materials.append(m); o.matrix_world = XF[-1].copy()
    if smooth and hasattr(me, 'polygons'):
        for p in me.polygons: p.use_smooth = True
    _idx[0] = _idx[0] % 900 + 1; o.pass_index = _idx[0]*10 + line; GROUP.append(o); return o
def _bm(fn, m, smooth=True, line=1):
    b = bmesh.new(); fn(b); me = bpy.data.meshes.new('x'); b.to_mesh(me); b.free(); return add(me, m, smooth, line)
def ell(x, y, z, rx, ry, rz, m, tilt=0, line=1, seg=40):
    M4 = Matrix.Translation((x, y, z)) @ Matrix.Rotation(tilt, 4, 'Y') @ Matrix.Diagonal((rx, ry, rz, 1))
    return _bm(lambda b: bmesh.ops.create_uvsphere(b, u_segments=seg, v_segments=seg//2, radius=1, matrix=M4), m, True, line)
def ball(x, y, z, r, m, line=1): return ell(x, y, z, r, r, r, m, 0, line)
def cyl(p, q, r0, r1, m, line=1, seg=40, caps=True, bevel=0):
    p, q = Vector(p), Vector(q); d = q-p
    M4 = Matrix.Translation((p+q)/2) @ d.to_track_quat('Z', 'Y').to_matrix().to_4x4()
    o = _bm(lambda b: bmesh.ops.create_cone(b, cap_ends=caps, segments=seg, radius1=max(r0, 1e-4), radius2=max(r1, 1e-4), depth=d.length, matrix=M4), m, True, line)
    for f in o.data.polygons: f.use_smooth = len(f.vertices) <= 4
    if bevel: _bev(o, bevel)
    return o
def _bev(o, w, seg=3):
    q = o.modifiers.new('b', 'BEVEL'); q.width = w; q.segments = seg; q.limit_method = 'ANGLE'; q.angle_limit = .6
    for f in o.data.polygons: f.use_smooth = True
    w_ = o.modifiers.new('n', 'WEIGHTED_NORMAL'); w_.keep_sharp = False
def box(x0, y0, z0, x1, y1, z1, m, bevel=.02, line=1):
    M4 = Matrix.Translation(((x0+x1)/2, (y0+y1)/2, (z0+z1)/2)) @ Matrix.Diagonal((abs(x1-x0), abs(y1-y0), abs(z1-z0), 1))
    o = _bm(lambda b: bmesh.ops.create_cube(b, size=1, matrix=M4), m, False, line)
    if bevel: _bev(o, min(bevel, .45*min(abs(x1-x0), abs(y1-y0), abs(z1-z0))))
    return o
def tube(pts, r, m, line=1, closed=False, smooth=True, taper=None):
    c = bpy.data.curves.new('c', 'CURVE'); c.dimensions = '3D'; c.bevel_depth = r; c.bevel_resolution = 6; c.use_fill_caps = True; c.resolution_u = 16
    s = c.splines.new('NURBS' if smooth and len(pts) > 2 else 'POLY'); s.points.add(len(pts)-1)
    for i, p in enumerate(pts): s.points[i].co = (*p, 1); s.points[i].radius = taper[i] if taper else 1
    if smooth and len(pts) > 2: s.order_u = min(4, len(pts)); s.use_endpoint_u = not closed
    s.use_cyclic_u = closed
    return add(c, m, True, line)
def ring(x, y, z, R, r, m, line=1, sx=1, axis='Y'):
    n = 40; f = (lambda a: (x+sx*R*math.cos(a), y, z+R*math.sin(a))) if axis == 'Y' else (lambda a: (x+sx*R*math.cos(a), y+R*math.sin(a), z))
    return tube([f(i*2*math.pi/n) for i in range(n)], r, m, line, True, False)
def lathe(prof, m, line=1, seg=56, cx=0, cy=0, sy=1):
    """prof: (radius, height) from the bottom up"""
    def f(b):
        rows = [[b.verts.new((cx+r*math.cos(a), cy+sy*r*math.sin(a), z)) for a in (i*2*math.pi/seg for i in range(seg))] for r, z in ((max(r, 1e-4), z) for r, z in prof)]
        for u, v in zip(rows, rows[1:]):
            for i in range(seg): b.faces.new((u[i], u[(i+1) % seg], v[(i+1) % seg], v[i]))
    return _bm(f, m, True, line)
def slab(pts, y0, y1, m, bevel=.02, line=1):
    """a flat shape (x, z) with a thickness from y0 (front) to y1"""
    def f(b):
        a = [b.verts.new((x, y0, z)) for x, z in pts]; c = [b.verts.new((x, y1, z)) for x, z in pts]; n = len(pts)
        b.faces.new(a); b.faces.new(c[::-1])
        for i in range(n): b.faces.new((a[i], c[i], c[(i+1) % n], a[(i+1) % n]))
        bmesh.ops.recalc_face_normals(b, faces=b.faces)
    o = _bm(f, m, False, line)
    if bevel: _bev(o, bevel)
    return o
def grid(fn, nu, nv, m, line=1, thick=0):
    """a surface: fn(u, v) -> point, with u, v from 0 to 1 also as its picture coordinates"""
    vs = [fn(i/nu, j/nv) for j in range(nv+1) for i in range(nu+1)]
    fs = [(j*(nu+1)+i, j*(nu+1)+i+1, (j+1)*(nu+1)+i+1, (j+1)*(nu+1)+i) for j in range(nv) for i in range(nu)]
    me = bpy.data.meshes.new('g'); me.from_pydata(vs, [], fs); uv = me.uv_layers.new()
    for p in me.polygons:
        for li, vi in zip(p.loop_indices, p.vertices): uv.data[li].uv = ((vi % (nu+1))/nu, (vi//(nu+1))/nv)
    o = add(me, m, True, line)
    if thick: q = o.modifiers.new('s', 'SOLIDIFY'); q.thickness = thick; q.offset = 0
    return o
def heart(x, y, z, r, m, line=1, d=.35, ry=0):
    pts = []
    for i in range(28): a = i*2*math.pi/28; pts.append((x+r*1.05*math.sin(a)**3, z+r*(13*math.cos(a)-5*math.cos(2*a)-2*math.cos(3*a)-math.cos(4*a))/16))
    return slab(pts, y-r*d, y+r*d, m, r*.16, line)
def star(x, y, z, r, m, n=5, k=.45, d=.25, line=1):
    return slab([(x+math.sin(i*math.pi/n)*(r if i % 2 == 0 else r*k), z+math.cos(i*math.pi/n)*(r if i % 2 == 0 else r*k)) for i in range(2*n)], y-r*d, y+r*d, m, r*.08, line)
def text(t, x, y, z, size, m, d=.01):
    c = bpy.data.curves.new('t', 'FONT'); c.body = t; c.size = size; c.extrude = d; c.align_x = 'CENTER'; o = add(c, m, True, 0); o.matrix_world = XF[-1] @ Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.pi/2, 4, 'X'); return o
def lamp(x, y, z, size, power, to=(0, 0, .5)):
    d = bpy.data.lights.new('l', 'AREA'); d.size = size; d.energy = power; o = bpy.data.objects.new('l', d); S.collection.objects.link(o); o.location = (x, y, z)
    o.rotation_euler = (Vector(to)-Vector((x, y, z))).to_track_quat('-Z', 'Y').to_euler(); return o
def camera(w, h, hor=HOR, eye=CAM_H, dist=CAM_D):
    d = bpy.data.cameras.new('c'); o = bpy.data.objects.new('c', d); S.collection.objects.link(o); S.camera = o
    o.location = (0, -dist, eye); o.rotation_euler = (math.pi/2, 0, 0); d.sensor_fit = 'HORIZONTAL'; d.sensor_width = w/100; d.lens = dist; d.clip_end = 100
    d.shift_y = -(h/2-hor)/w; S.render.resolution_x, S.render.resolution_y = w*2, h*2; S.render.resolution_percentage = 100; return o
def world(v):
    w = bpy.data.worlds.new('w'); S.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (v, v, v, 1) if 'Background' in w.node_tree.nodes else None


def shoot(W, H, x=0, y=0, w=None, h=None, samples=None):
    """renders part of the picture; returns tones (0..1, screen size) and where the ink lines go"""
    import OpenEXR
    w, h = w or W, h or H; pad = 2
    x0, y0, x1, y1 = max(0, x-pad), max(0, y-pad), min(W, x+w+pad), min(H, y+h+pad)
    r = S.render; r.use_border = True; r.use_crop_to_border = True
    r.border_min_x, r.border_max_x, r.border_min_y, r.border_max_y = (x0*2+.3)/(2*W), (x1*2+.3)/(2*W) if x1 < W else 1, ((H-y1)*2+.3)/(2*H), ((H-y0)*2+.3)/(2*H) if y0 > 0 else 1
    if samples: S.cycles.samples = samples
    p = f'{TMP}/r.exr'; r.filepath = p; bpy.ops.render.render(write_still=True)
    ch = {}
    with OpenEXR.File(p, separate_channels=True) as f:
        for q in f.parts:
            for k, v in q.channels.items(): ch[k] = v.pixels
    get = lambda *e: next(v for k, v in ch.items() if any(k.endswith(z) for z in e))
    col = get('Combined.R', 'Combined.V').astype(float)
    if S.render.film_transparent: col = col+(1-get('Combined.A').astype(float))*1.3               # on white paper
    z = get('Depth.Z', 'Depth.V').astype(float); idx = get('Index.X', 'Index.V', 'IndexOB.X').astype(float)
    nor = np.stack([get(f'Normal.{a}') for a in 'XYZ'], -1).astype(float)
    assert col.shape == ((y1-y0)*2, (x1-x0)*2), (col.shape, y1-y0, x1-x0)
    # ink where one thing ends in front of another, and thinner where a surface turns sharply
    z = np.minimum(z, 60); on = np.round(idx) % 10 >= 1; e = np.zeros(z.shape)
    for dx, dy in ((1, 0), (0, 1), (1, 1), (1, -1)):
        def sh(a): return np.roll(a, (-dy, -dx), (0, 1))
        jump = np.abs(sh(z)-z); near = z < sh(z)
        a = (np.round(sh(idx)) != np.round(idx)) & (on | sh(on)) & (jump > .035)
        b = (jump > .30) & (on | sh(on))
        c = ((nor*sh(nor)).sum(-1) < .35) & (np.round(sh(idx)) == np.round(idx)) & on
        q = a | b; e = np.maximum(e, (q & near)*1.0); e = np.maximum(e, np.roll((q & ~near)*1.0, (dy, dx), (0, 1))); e = np.maximum(e, c*.5)
    cut = lambda a: a[: (y1-y0)*2, : (x1-x0)*2].reshape(y1-y0, 2, x1-x0, 2).mean((1, 3))[y-y0:y-y0+h, x-x0:x-x0+w]
    return cut(np.clip(col, 0, 4)), cut(e)


def grade(l, black=.19, white=.95, power=1.0):
    """light to the tones of paper: strong blacks, clean whites, and edges made a little harder than they are"""
    from scipy.ndimage import gaussian_filter
    t = np.clip(l, 0, 1.2)**.45; t = np.clip((t-black)/(white-black), 0, 1)**power
    t = t+.9*(t-gaussian_filter(t, 1.2))+.35*(t-gaussian_filter(t, 7)); t = np.clip(t, 0, 1); return t*t*(3-2*t)*.35+t*.65
def bits(t, e, ink=.42, keep=.88):
    """to black and white: the error of each dot goes to its neighbours, to and fro along the rows (after Atkinson and
    Floyd-Steinberg); lines stay whole"""
    h, w = t.shape; rng = np.random.default_rng(1); q = [[*r, 0, 0, 0] for r in (t+rng.uniform(-.035, .035, t.shape)).tolist()]+[[0]*(w+3), [0]*(w+3)]; line = (e >= ink).tolist(); out = np.zeros((h, w), np.uint8); T = t.tolist()
    for y in range(h):
        d = 1 if y % 2 == 0 else -1; row, r1 = q[y], q[y+1]; o = out[y]; ln = line[y]; tt = T[y]
        for x in (range(w) if d == 1 else range(w-1, -1, -1)):
            if ln[x]: continue
            v = row[x]; g = tt[x]
            if g <= .03: continue
            if g >= .975: o[x] = 1; continue
            b = v >= .5; o[x] = b; er = (v-b)*keep
            row[x+d] += er*.4375; r1[x-d] += er*.1875; r1[x] += er*.3125; r1[x+d] += er*.0625
    return Image.fromarray(out*255).convert('1', dither=0)
