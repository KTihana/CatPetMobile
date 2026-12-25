"""Runs inside Blender:  blender -b --factory-startup --python tools/blender/blender_export.py -- a.npz b.npz
Turns the arrays into real meshes: UV unwrap, face normals from a smooth proxy, vertex paint, armature, shape keys, .glb.
Cat space (x ahead, y left, z up) becomes Blender space (front = -Y), which glTF turns into +Z forward."""
import bpy, sys, numpy as np, os
def B(p): return np.stack([p[..., 1], -p[..., 0], p[..., 2]], -1)
def oct_(n):
    n = n / np.abs(n).sum(1, keepdims=True); o = n[:, :2].copy(); m = n[:, 2] < 0
    o[m] = (1 - np.abs(n[m][:, [1, 0]])) * np.where(n[m][:, :2] >= 0, 1, -1); return o
def clean():
    bpy.ops.wm.read_factory_settings(use_empty=True)
def uv_layer(me, name, xy):
    l = me.uv_layers.new(name=name, do_init=False); l.data.foreach_set('uv', xy.astype('f4').ravel())
def run(path):
    clean(); d = np.load(path, allow_pickle=False); name = os.path.basename(path)[:-4]; skin = 'names' in d.files
    T = (lambda p: np.stack([p[..., 0], -p[..., 2], p[..., 1]], -1)) if 'space' in d.files else B
    P, N = T(d['P']), T(d['N']); Q = d['Q']; me = bpy.data.meshes.new(name); fc = [tuple(q) if q[2] != q[3] else tuple(q[:3]) for q in Q.tolist()]; me.from_pydata(P.tolist(), [], fc); me.update()
    ob = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(ob); bpy.context.view_layer.objects.active = ob; ob.select_set(True)
    me.shade_smooth()
    if 'uv' in d.files: uv_layer(me, 'UVMap', d['uv'])
    else:
        bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=1.25, island_margin=.004, area_weight=.4, margin_method='SCALED'); bpy.ops.object.mode_set(mode='OBJECT')
    li = np.empty(len(me.loops), 'i4'); me.loops.foreach_get('vertex_index', li)
    # custom normals: exact field normals everywhere, the face taken from a smooth egg
    me.normals_split_custom_set_from_vertices(N.tolist())
    if 'proxy' in d.files:
        H, R = d['proxy']; bpy.ops.mesh.primitive_uv_sphere_add(segments=64, ring_count=40, location=B(H)); cage = bpy.context.object; cage.scale = (R[1] * 1.02, R[0] * 1.02, R[2] * 1.02)
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True); cage.data.shade_smooth()
        g = ob.vertex_groups.new(name='face')
        for i in np.nonzero(d['face'] > .01)[0]: g.add([int(i)], float(d['face'][i]), 'REPLACE')
        bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True); bpy.context.view_layer.objects.active = ob
        m = ob.modifiers.new('face', 'DATA_TRANSFER'); m.object = cage; m.use_loop_data = True; m.data_types_loops = {'CUSTOM_NORMAL'}; m.loop_mapping = 'NEAREST_POLYNOR'; m.vertex_group = 'face'; m.mix_mode = 'REPLACE'
        bpy.ops.object.modifier_apply(modifier='face'); bpy.data.objects.remove(cage); ob.vertex_groups.remove(ob.vertex_groups['face']); me = ob.data
    c = me.color_attributes.new('Paint', 'FLOAT_COLOR', 'CORNER'); col = np.stack([d['ao'], d['line'], d['rim'], np.ones(len(P))], 1)[li]; c.data.foreach_set('color', col.astype('f4').ravel())
    me.color_attributes.active_color = c; me.color_attributes.render_color_index = 0
    n = N; g = np.stack([n[:, 0], n[:, 2], -n[:, 1]], 1); o = oct_(g)[li] * .5 + .5; o[:, 1] = 1 - o[:, 1]; uv_layer(me, 'Outline', o)     # game-space smooth normals for the ink line
    if 'head' in d.files:
        h = d['head'][li]; uv_layer(me, 'Head1', np.stack([h[:, 0], 1 - h[:, 1]], 1)); uv_layer(me, 'Head2', np.stack([h[:, 2], 1 - h[:, 3]], 1))
    uv = np.empty(len(li) * 2, 'f4'); me.uv_layers[0].data.foreach_get('uv', uv); np.savez_compressed(path[:-4] + '.uv.npz', uv=uv.reshape(-1, 2), li=li)
    if skin:
        for i, k in enumerate(d['key_names'].tolist() if 'key_names' in d.files else []):
            if i == 0: ob.shape_key_add(name='Basis')
            s = ob.shape_key_add(name=k); s.data.foreach_set('co', (P + B(d['keys'][i])).astype('f4').ravel())
        ar = bpy.data.armatures.new('Rig'); ro = bpy.data.objects.new('Rig', ar); bpy.context.collection.objects.link(ro); bpy.context.view_layer.objects.active = ro; bpy.ops.object.mode_set(mode='EDIT'); eb = {}
        for nm, pa, a, b in zip(d['names'].tolist(), d['parents'].tolist(), B(d['bh']), B(d['bt'])):
            e = ar.edit_bones.new(nm); e.head = a; e.tail = b; e.parent = eb.get(pa); e.use_deform = True; eb[nm] = e
        bpy.ops.object.mode_set(mode='OBJECT')
        gs = [ob.vertex_groups.new(name=n) for n in d['names'].tolist()]
        for v_, (bi, bw) in enumerate(zip(d['bi'].tolist(), d['bw'].tolist())):
            for b, w in zip(bi, bw):
                if w > 0: gs[b].add([v_], w, 'REPLACE')
        ob.parent = ro; m = ob.modifiers.new('Rig', 'ARMATURE'); m.object = ro
    out = os.path.join('assets', 'models', name + '.glb')
    bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', export_apply=not skin, export_normals=True, export_yup=True, export_materials='NONE', export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True, export_animations=False, export_skins=skin, export_morph=skin, export_morph_normal=False, export_def_bones=False, export_all_influences=False, export_influence_nb=4)
    print('EXPORTED', out, os.path.getsize(out) // 1024, 'KB', len(P), 'verts')
for p in sys.argv[sys.argv.index('--') + 1:]: run(p)
