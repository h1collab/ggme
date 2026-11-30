"""Build the original one-piece Skinstealer GLB from the signed-field mesh.
Invoked by tools/sculpt_skinstealer.py, not by Godot or the Android build.
"""
import math
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Quaternion, Vector

volume_file, export, *preview = sys.argv[sys.argv.index("--") + 1:]
output = Path(export)
data = np.load(volume_file, allow_pickle=False)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
volume = bpy.data.meshes.new("Skin — manifold field sculpture")
volume.from_pydata(data["verts"].tolist(), [], data["faces"].tolist())
volume.update()
skin = bpy.data.objects.new("SkinstealerSurface", volume)
bpy.context.collection.objects.link(skin)
skin.select_set(True)
bpy.context.view_layer.objects.active = skin

# The isosurface is substantially denser than the skinned runtime mesh.
dec = skin.modifiers.new("Mobile surface budget", "DECIMATE")
dec.ratio = min(1., 14700 / len(volume.polygons))
bpy.ops.object.modifier_apply(modifier=dec.name)
mesh = skin.data
for p in mesh.polygons:
    p.use_smooth = True
print(f"Runtime sculpt: {len(mesh.vertices):,} verts, {len(mesh.polygons):,} triangles")

# Rig the continuous deforming body, including bones in individual fingers.
armature = bpy.data.armatures.new("Skinstealer anatomy")
rig = bpy.data.objects.new("SkinstealerRig", armature)
bpy.context.collection.objects.link(rig)
skin.select_set(False)
rig.select_set(True)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
bones = []
for row in data["bones"]:
    name, parent = row[:2]
    p, q = [np.array([float(k) for k in row[i:i+3]]) for i in (2, 5)]
    bone = armature.edit_bones.new(name)
    bone.head, bone.tail = p, q
    if parent:
        bone.parent = armature.edit_bones[parent]
    bone.use_connect = False
    bone.use_deform = name != "Root"
    bones.append((name, p, q, float(row[8])))
bpy.ops.object.mode_set(mode="OBJECT")

skin.parent = rig
modifier = skin.modifiers.new("Weighted anatomy", "ARMATURE")
modifier.object = rig
modifier.use_deform_preserve_volume = True
verts = np.empty(len(mesh.vertices)*3, dtype=np.float32)
mesh.vertices.foreach_get("co", verts)
verts = verts.reshape(-1, 3)
x, y, z = verts.T
scores = []
groups = []

for name, p, q, radius in bones:
    if name == "Root":
        continue
    d = q - p
    t = np.clip(np.sum((verts - p) * d, axis=1) / np.dot(d, d), 0, 1)
    dist = np.linalg.norm(verts - (p + t[:, None] * d), axis=1)
    # Falloff scales with the anatomical region's radius but hands/fingers
    # are separated by the actual skin volumes, not auto-weighted to a palm.
    scaled = dist / (radius * .45 + .039)
    score = np.exp(-1.48 * scaled ** 2)
    if name.startswith(("Finger", "Thumb")):
        score *= 1.65
    if name in ("Pelvis", "Spine", "Chest", "Neck", "Head"):
        score *= np.where(abs(x) > .38, .001, 1.)
    else:
        sign = -1 if name.endswith(".L") else 1
        score *= np.where(x * sign < -.012, .0001, 1.)
        if name.startswith(("Clavicle", "UpperArm", "Forearm", "Hand", "Finger", "Thumb")):
            score *= np.where((abs(x) < .224) & (z < 1.82), .001, 1.)
    scores.append(score)
    groups.append(skin.vertex_groups.new(name=name))
weights = np.asarray(scores).T
idx = np.argsort(weights, axis=1)[:, -4:]
top = np.take_along_axis(weights, idx, axis=1)
top /= top.sum(axis=1, keepdims=True)
for vertex, (row, values) in enumerate(zip(idx, top)):
    for i, value in zip(row, values):
        if value > .00001:
            groups[i].add([vertex], float(value), "REPLACE")

# Paint physically subdued, non-emissive tissue variation in rest space.
paint = mesh.color_attributes.new(name="Pallor", type="FLOAT_COLOR", domain="POINT")
rgba = np.ones((len(verts), 4), dtype=np.float32)
wave = (.44*np.sin(21*x+12*y-16*z)*np.sin(24*z-8*x) +
        .35*np.sin(12*z+14*y+5*np.sin(18*x)) +
        .21*np.sin(48*x-25*y+46*z)*np.cos(26*z))
mottle = np.clip(wave + .2*np.sin(73*z+20*x), -1., 1.)
face = np.clip((z-2.055)/.15, 0., 1.)
shoulder = np.exp(-((z-1.87)/.21)**2)*np.clip((y+.18)*4., 0, 1)
wet = np.clip(.29 + mottle*.47 + shoulder*.35, .015, .94)
scar = np.sin(39*z+12*y+2*np.sin(21*x))
scar = np.maximum(scar, 0)**11 * np.clip(.58+mottle,0,1)
base = np.array([.050,.038,.032])
high = np.array([.420,.365,.284])
rgba[:,:3] = base + wet[:,None]*(high-base)
rgba[:,:3] += face[:,None] * np.array([.144,.114,.074])
rgba[:,:3] -= scar[:,None] * np.array([.016,.012,.008])
for sign in (-1,1):
    ex = .031 + sign*.063
    eye = np.exp(-((x-ex)/.045)**2-((z-(2.278+sign*.009))/.032)**2)
    eye *= np.clip((y-.188)/.025,0,1)*np.clip((.308-y)/.061,0,1)
    rgba[:,:3] *= 1.0 - .93*eye[:,None]
    crease = np.exp(-((x-(ex+sign*.024))/.035)**2-((z-2.216)/.062)**2)
    rgba[:,:3] *= 1.0 - .21*crease[:,None]*np.clip((y-.16)/.08,0,1)[:,None]
mouth = np.exp(-((x-.024)/.058)**2-((z-(2.164+(x-.024)*.055))/.011)**2)
rgba[:,:3] *= 1.0-.80*mouth[:,None]*np.clip((y-.213)/.050,0,1)[:,None]
rgba[:,:3] = np.clip(rgba[:,:3], .014, .8)
paint.data.foreach_set("color", rgba.ravel())

# Skin microtexture repeats subtly; broad color and detail are authored on the
# rest mesh. Cylindrical UVs are unwrapped per face around the seam.
uv = mesh.uv_layers.new(name="SkinMicroUV")
for polygon in mesh.polygons:
    coords = verts[list(polygon.vertices)]
    angle = np.arctan2(coords[:,1], coords[:,0])/(2*np.pi)
    if np.ptp(angle) > .5:
        angle = np.where(angle < 0, angle+1., angle)
    for i, index in enumerate(polygon.loop_indices):
        uv.data[index].uv = (angle[i]*2, coords[i, 2]*2.6)
uv.active_render = True

mat = bpy.data.materials.new("Pallor · weathered tissue")
mat.use_nodes = True
mat.use_backface_culling = True
mat.diffuse_color = (.29,.228,.179,1)
nodes = mat.node_tree.nodes
socket = nodes.get("Principled BSDF")
socket.inputs["Roughness"].default_value = .68
socket.inputs["IOR"].default_value = 1.38
socket.inputs["Metallic"].default_value = 0.
surface = nodes.new("ShaderNodeVertexColor")
surface.layer_name = paint.name
mat.node_tree.links.new(surface.outputs["Color"], socket.inputs["Base Color"])
side = 256
xx, yy = np.meshgrid(np.arange(side)/side, np.arange(side)/side)
noise = np.random.default_rng(18734).normal(0.,1.,(side,side))
soft = (np.roll(noise,1,0)+np.roll(noise,-1,0)+np.roll(noise,1,1)+np.roll(noise,-1,1)+2*noise)/6
shape = .48*soft
# Two small, broken patch scales: pores rather than perfectly parallel bands.
mask = .5+.5*np.sin(2*np.pi*(5*xx-3*yy))*np.cos(2*np.pi*(2*xx+7*yy))
shape += mask*.22*np.sin(2*np.pi*(17*xx+33*yy)+2.8*np.sin(2*np.pi*(3*xx-4*yy)))
shape += (1.-mask)*.23*np.sin(2*np.pi*(29*xx-36*yy)+2.5*np.cos(2*np.pi*(xx+5*yy)))
normal = np.stack((-.44*(np.roll(shape,-1,1)-np.roll(shape,1,1)),
                   -.44*(np.roll(shape,-1,0)-np.roll(shape,1,0)),
                   np.ones((side,side))),axis=2)
normal /= np.linalg.norm(normal,axis=2)[:,:,None]
pixels = np.ones((side,side,4),dtype=np.float32)
pixels[:,:,:3] = normal*.5+.5
image = bpy.data.images.new("PallorMicroNormal", width=side, height=side, alpha=False)
image.colorspace_settings.name = "Non-Color"
image.pixels.foreach_set(pixels.ravel())
image.pack()
material_texture = nodes.new("ShaderNodeTexImage")
material_texture.image = image
normal_map = nodes.new("ShaderNodeNormalMap")
normal_map.inputs["Strength"].default_value = .36
normal_map.uv_map = uv.name
mat.node_tree.links.new(material_texture.outputs["Color"], normal_map.inputs["Color"])
mat.node_tree.links.new(normal_map.outputs["Normal"], socket.inputs["Normal"])
skin.data.materials.append(mat)

for bone in rig.pose.bones:
    bone.rotation_mode = "QUATERNION"
rig.animation_data_create()

axes = [Vector((1,0,0)),Vector((0,1,0)),Vector((0,0,1))]
transform = {bone.name: bone.bone.matrix_local.to_quaternion().inverted()
             for bone in rig.pose.bones}

def rot(bone, pitch=0., roll=0., yaw=0.):
    local = transform[bone]
    rig.pose.bones[bone].rotation_quaternion = (
        Quaternion(local @ axes[2], yaw) @ Quaternion(local @ axes[1], roll)
        @ Quaternion(local @ axes[0], pitch))

def joint_rest_in_pose(bone):
    parent = bone.parent
    return (parent.matrix.to_quaternion() @ parent.bone.matrix_local.to_quaternion().inverted()
            @ bone.bone.matrix_local.to_quaternion())

def aim_bone(name, direction):
    bone = rig.pose.bones[name]
    base = joint_rest_in_pose(bone)
    step = (base @ axes[1]).rotation_difference(direction.normalized())
    bone.rotation_quaternion = base.inverted() @ step @ base

def place_legs(q, side, sign, idle, run):
    thigh = rig.pose.bones["Thigh."+side]
    shin = rig.pose.bones["Shin."+side]
    foot = rig.pose.bones["Foot."+side]
    hip = thigh.head.copy()
    rest_ankle = foot.bone.head_local.copy()
    phase = (q/(2*math.pi))%1.
    stance = .43 if run else .58
    stride = .475 if run else .382
    if idle:
        fore = .014*math.cos(q)
        lift = 0.
        foot_pitch = 0.
    elif phase < stance:
        f = phase/stance
        fore = (1-2*f)*stride
        lift = 0.
        foot_pitch = .05*math.cos(math.pi*f) + .035*math.sin(math.pi*f)
    else:
        f = (phase-stance)/(1-stance)
        fore = (-1+2*(f*f*(3-2*f)))*stride
        lift = (.19 if run else .092)*math.sin(math.pi*f)**2
        foot_pitch = .10*math.cos(math.pi*f) + .29*math.sin(math.pi*f)
    ankle = rest_ankle + Vector((sign*.012,fore,lift))
    reach = ankle-hip
    ray = reach.normalized()
    distance = min(reach.length,thigh.bone.length+shin.bone.length-.006)
    ankle = hip+ray*distance
    bend = Vector((sign*.09,1.,.0))
    bend = (bend-ray*bend.dot(ray)).normalized()
    distance_to_knee = (thigh.bone.length**2-shin.bone.length**2+distance**2)/(2*distance)
    side_offset = math.sqrt(max(0.,thigh.bone.length**2-distance_to_knee**2))
    knee = hip+ray*distance_to_knee+bend*side_offset
    aim_bone(thigh.name,knee-hip)
    bpy.context.view_layer.update()
    aim_bone(shin.name,ankle-knee)
    bpy.context.view_layer.update()
    base = joint_rest_in_pose(foot)
    target = Quaternion(axes[0],foot_pitch) @ foot.bone.matrix_local.to_quaternion()
    foot.rotation_quaternion = base.inverted() @ target

def action(name, frames, mode):
    act = bpy.data.actions.new(name)
    rig.animation_data.action = act
    for f in range(0, frames+1, 2):
        ph = 2*math.pi*f/frames
        breath = math.sin(ph)
        run = mode == "run"
        idle = mode == "idle"
        living = .0 if idle else 1.
        lift = (-.118 if run else (-.04 if idle else -.094)) + (.035 if run else .012)*living*math.cos(2*ph)
        lean = -.16 if run else (-.080 if idle else -.105)
        sway = (.023 if run else .017)*living*math.sin(ph)
        for bone in rig.pose.bones:
            bone.rotation_quaternion = Quaternion()
            bone.location = (0,0,0)
        rot("Pelvis", (-.05 if run else -.025), .058*living*breath, .085*living*breath)
        rig.pose.bones["Pelvis"].location = transform["Pelvis"] @ Vector((sway,.0,lift))
        rot("Spine",lean*.64+.022*math.sin(ph+.6), -.048*living*breath, -.07*living*breath)
        rot("Chest",lean*.36+.015*math.sin(ph+.4), -.045*living*breath, -.13*living*breath)
        rot("Neck",.035+.039*math.sin(ph-.37), .045*math.sin(ph*.999), .04*math.sin(ph+.6))
        rot("Head",.055+.024*math.sin(2*ph-.7),-.062+.040*breath,
            (.1 if idle else .027)*math.sin(ph+.28))
        for side, shift in (("L",0.),("R",math.pi)):
            q=ph+shift
            t=math.sin(q)
            sign=-1 if side=="L" else 1
            bpy.context.view_layer.update()
            place_legs(q,side,sign,idle,run)
            reach=(-.45 if run else -.25)*living*math.cos(q)+(.14 if run else .045)
            rot("Clavicle."+side,.026*breath,sign*.027*math.sin(q-.26), .024*living*math.sin(q))
            rot("UpperArm."+side,reach,-sign*(.17 if run else .12) + .025*math.sin(q),
                .053*math.sin(q-.2)*living)
            rot("Forearm."+side,(.62 if run else .16)+.075*math.sin(q+.6))
            rot("Hand."+side,.075+.11*math.sin(q+.74),-.04*sign+.060*breath)
            for i in range(1,5):
                curl=.22+(.065 if run else .046)*math.sin(q-.4*i)+.025*i
                rot(f"Finger{i}.{side}",curl)
                rot(f"FingerTip{i}.{side}",curl*.79)
            rot("Thumb."+side,.11+.036*math.sin(q+.40))
            rot("ThumbTip."+side,.17)
        for bone in rig.pose.bones:
            bone.keyframe_insert(data_path="rotation_quaternion",frame=f,group=bone.name)
            if bone.name == "Pelvis":
                bone.keyframe_insert(data_path="location",frame=f,group=bone.name)
    rig.animation_data.action=None
    nla=rig.animation_data.nla_tracks.new()
    nla.name=name
    nla.strips.new(name,0,act)
    return nla

bpy.context.scene.render.fps=30
tracks=[action("Watch",80,"idle"),action("Patrol",34,"walk"),action("Pursuit",24,"run")]
for bone in rig.pose.bones:
    bone.rotation_quaternion=Quaternion()
    bone.location=(0,0,0)
bpy.ops.object.select_all(action="DESELECT")
skin.select_set(True)
rig.select_set(True)
bpy.context.view_layer.objects.active=rig
bpy.ops.export_scene.gltf(filepath=str(output), export_format="GLB", use_selection=True,
                         export_animations=True, export_animation_mode="NLA_TRACKS",
                         export_optimize_animation_size=True, export_force_sampling=True,
                         export_tangents=True, export_all_vertex_colors=True)
print(f"Exported {output.name}: {output.stat().st_size:,} bytes")

if preview:
    scene=bpy.context.scene
    scene.render.engine="CYCLES"
    scene.cycles.samples=18
    scene.cycles.use_denoising=False
    scene.render.resolution_x=1100
    scene.render.resolution_y=1000
    scene.render.resolution_percentage=100
    scene.world.color=(.047,.057,.060)
    scene.view_settings.view_transform="AgX"
    scene.render.image_settings.file_format="PNG"
    for track in tracks:
        track.mute=track.name!="Patrol"
    scene.frame_set(7)
    def aim(obj,p):
        obj.rotation_euler=(Vector(p)-obj.location).to_track_quat('-Z','Y').to_euler()
    def key(name,p,col,energy,size,look):
        lamp=bpy.data.lights.new(name,type="AREA")
        lamp.energy,lamp.color,lamp.shape,lamp.size=energy,col,"DISK",size
        light=bpy.data.objects.new(name,lamp)
        bpy.context.collection.objects.link(light)
        light.location=p
        aim(light,look)
    key("Cold ceiling",(-2.1,2.7,4.1),(.69,.82,1.),235,2.5,(0,0,1.3))
    key("Flashlight bounce",(2.5,3.,2.5),(1.,.86,.65),155,1.5,(0,0,1.4))
    key("Service light",(-1.0,-2.2,2.1),(.74,.91,.80),190,1.4,(0,0,1.2))
    bpy.ops.mesh.primitive_plane_add(size=200)
    floor=bpy.context.object
    floor.location.z=-.001
    fmat=bpy.data.materials.new("Concrete preview")
    fmat.diffuse_color=(.093,.103,.111,1.)
    floor.data.materials.append(fmat)
    bpy.ops.object.camera_add(location=(1.9,5.93,2.37))
    camera=bpy.context.object
    aim(camera,(0,.04,1.21))
    camera.data.type="ORTHO"
    camera.data.ortho_scale=2.90
    scene.camera=camera
    scene.render.filepath=preview[0]
    bpy.ops.render.render(write_still=True)
    camera.location=(.76,3.02,2.65)
    aim(camera,(.04,.055,2.16))
    camera.data.ortho_scale=.81
    scene.render.filepath=str(Path(preview[0]).with_stem(Path(preview[0]).stem+"-face"))
    bpy.ops.render.render(write_still=True)
