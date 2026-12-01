#!/usr/bin/env python3
"""Bake the licensed SKP_GAMES hazmat source into one skinned actor.
Run from the checkout root with Blender 4.3+:
  blender -b --python tools/rig_researcher_ppe.py -- /path/to/scene.glb backrooms/models/researcher_ppe.glb
The input is the official Sketchfab GLB download. The artist model and maps
are preserved (texture cap 1024), with an authored armature, animations,
and a separate small wrist-held inspection flashlight. See CREDITS-PPE.md.
"""
from pathlib import Path
from hashlib import sha256
from math import cos, sin, pi
import sys
import bpy
import numpy as np
from mathutils import Quaternion, Vector

source, target = map(Path, sys.argv[sys.argv.index("--") + 1:])
digest=sha256(source.read_bytes()).hexdigest()
SOURCE_SHA="4c9dd3d0698524dab6d1a271a18fcf11a6746b324082c348bfc98cf468d7f4bf"
if digest!=SOURCE_SHA: raise ValueError(f"Unverified Sketchfab source: {digest}")
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=str(source.resolve()))
shell=next(o for o in bpy.context.scene.objects if o.type=="MESH")
shell.name="SKP_GAMES_ResearcherSuit"
world=shell.matrix_world.copy()
for vertex in shell.data.vertices:
    p=world@vertex.co
    vertex.co=(-p.x,-p.y,p.z)
shell.parent=None
shell.location=(0,0,0);shell.rotation_euler=(0,0,0);shell.scale=(1,1,1)
for obj in list(bpy.context.scene.objects):
    if obj is not shell: bpy.data.objects.remove(obj,do_unlink=True)
bpy.context.view_layer.objects.active=shell
for face in shell.data.polygons:face.use_smooth=True
for image in bpy.data.images:
    if max(image.size)>1024:
        shrink=1024/max(image.size)
        image.scale(max(1,round(image.size[0]*shrink)),max(1,round(image.size[1]*shrink)))
        image.pack()

mesh=shell.data
rig_data=bpy.data.armatures.new("PPE joints")
rig=bpy.data.objects.new("FieldResearchSkeleton",rig_data)
bpy.context.collection.objects.link(rig)
shell.select_set(False)
rig.select_set(True)
bpy.context.view_layer.objects.active=rig
bpy.ops.object.mode_set(mode="EDIT")
bones=[]

def bone(n,p,h,t,r):
    b=rig_data.edit_bones.new(n)
    b.head,b.tail=h,t
    if p: b.parent=rig_data.edit_bones[p]
    b.use_deform=n!="Root"
    bones.append((n,np.array(h),np.array(t),r))
    return n

bone("Root","",(0,0,0),(0,0,.24),.03)
bone("Pelvis","Root",(0,.024,.955),(0,.015,1.116),.202)
bone("Spine","Pelvis",(0,.015,1.116),(0,.003,1.341),.188)
bone("Chest","Spine",(0,.003,1.341),(0,.003,1.542),.222)
bone("Neck","Chest",(0,.003,1.542),(0,.013,1.660),.10)
bone("Head","Neck",(0,.013,1.660),(0,.033,1.862),.128)
for sign,side in [(-1,"L"),(1,"R")]:
    a=(sign*.09,.010,1.525)
    shoulder=(sign*.239,.007,1.48)
    elbow=(sign*.314,.027,1.212)
    wrist=(sign*.320,.133,.966)
    palm=(sign*.320,.160,.874)
    hip=(sign*.117,.019,.937)
    knee=(sign*.158,.042,.565)
    ankle=(sign*.176,.012,.124)
    toe=(sign*.183,.157,.051)
    clav=bone("Clavicle."+side,"Chest",a,shoulder,.092)
    upper=bone("UpperArm."+side,clav,shoulder,elbow,.089)
    fore=bone("Forearm."+side,upper,elbow,wrist,.069)
    bone("Hand."+side,fore,wrist,palm,.051)
    thigh=bone("Thigh."+side,"Pelvis",hip,knee,.106)
    shin=bone("Shin."+side,thigh,knee,ankle,.084)
    bone("Foot."+side,shin,ankle,toe,.071)
bpy.ops.object.mode_set(mode="OBJECT")

shell.parent=rig
modifier=shell.modifiers.new("Researcher skin","ARMATURE")
modifier.object=rig
modifier.use_deform_preserve_volume=True
verts=np.empty(len(mesh.vertices)*3,np.float32)
mesh.vertices.foreach_get("co",verts)
verts=verts.reshape(-1,3)
x,y,z=verts.T
score=[]
groups=[]
def ramp(lo,hi,value):
    t=np.clip((value-lo)/(hi-lo),0.,1.)
    return t*t*(3.-2.*t)

# Keep the coat hips out of the hanging sleeve at their nearest points;
# use broad, continuous anatomical envelopes and then relax over topology.
ax=np.abs(x)
shoulder_start=.255-.064*ramp(1.233,1.477,z)
arm_region=(.00001+ramp(shoulder_start,shoulder_start+.062,ax))*(.004+ramp(-.158,-.074,y))
near_boot=ramp(.12,.22,z)
central=1.-ramp(.218,.302,ax)
for n,h,t,r in bones:
    if n=='Root':continue
    q=t-h
    p=np.clip(np.sum((verts-h)*q,axis=1)/np.dot(q,q),0,1)
    dist=np.linalg.norm(verts-(h+p[:,None]*q),axis=1)
    v=np.exp(-1.43*(dist/(r*.42+.041))**2)
    if n=="Head":
        v*=.0004+1.65*ramp(1.527,1.671,z)
    elif n in ["Pelvis","Spine","Chest","Neck"]:
        v*=.002+central
        if n=="Pelvis": v*=.006+.99*ramp(.835,.96,z)
        if n in ["Chest","Neck"]:
            v*=1.001-ramp(1.598,1.69,z)
    else:
        s=-1 if n.endswith(".L") else 1
        v*=.000001+ramp(-.038,.033,x*s)
        if n.startswith(("Clavicle","UpperArm","Forearm","Hand")):
            v*=arm_region
        if n.startswith("Hand"):
            v*=.00005+ramp(.804,.861,z)
        elif n.startswith(("Shin","Foot","Thigh")):
            v*=1.00001-ramp(.228,.289,ax)*ramp(.777,.925,z)
        if n.startswith("Foot"):
            v*=1.+10.*(1.-near_boot)
    score.append(v)
    groups.append(shell.vertex_groups.new(name=n))
score=np.asarray(score).T
score/=score.sum(axis=1,keepdims=True)
# Merge identical positions in the weight graph across UV seams. The source
# faces and UV islands themselves are not merged or redrawn.
seam=np.round(verts*100000.).astype(np.int32)
_,inverse=np.unique(seam,axis=0,return_inverse=True)
vertex_count=int(inverse.max())+1
edge=np.unique(np.sort(inverse[np.asarray([list(e.vertices) for e in mesh.edges])],axis=1),axis=0)
edge=edge[edge[:,0]!=edge[:,1]]
left=np.concatenate((edge[:,0],edge[:,1]))
right=np.concatenate((edge[:,1],edge[:,0]))
matrix=np.zeros((vertex_count,score.shape[1]),np.float64)
np.add.at(matrix,inverse,score)
matrix/=np.bincount(inverse,minlength=vertex_count)[:,None]
degree=np.maximum(np.bincount(left,minlength=vertex_count),1)
for _ in range(7):
    mean=np.zeros_like(matrix)
    np.add.at(mean,left,matrix[right])
    mean/=degree[:,None]
    matrix=np.where((degree>0)[:,None],matrix*.52+mean*.48,matrix)
score=matrix[inverse]
top=np.argsort(score,axis=1)[:,-4:]
normalized=np.take_along_axis(score,top,axis=1)
normalized/=normalized.sum(axis=1,keepdims=True)
for vi,(row,weights) in enumerate(zip(top,normalized)):
    for i,w in zip(row,weights):
        if w>.00001: groups[i].add([vi],float(w),"REPLACE")

# A small practical torch acquired for the tape. Parent via the actual skin
# so the beam socket can move with the fingers in the game.
def material(name,color,rough,metal,glow=0.):
    m=bpy.data.materials.new(name)
    m.use_nodes=True;m.diffuse_color=(*color,1)
    p=m.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value=(*color,1)
    p.inputs["Roughness"].default_value=rough
    p.inputs["Metallic"].default_value=metal
    if glow:
        p.inputs["Emission Color"].default_value=(*color,1)
        p.inputs["Emission Strength"].default_value=glow
    return m

steel=material("Inspection torch · worn aluminum",(.105,.108,.096),.47,.72)
rubber=material("Inspection torch · ribbed rubber",(.019,.022,.021),.78,.0)
lamp=material("Inspection torch · warm clear lens",(.48,.44,.28),.25,.12,.43)
items=[]
def cylinder(n,a,b,r1,r2,m):
    a,b=Vector(a),Vector(b)
    bpy.ops.mesh.primitive_cone_add(vertices=18, radius1=r1, radius2=r2, depth=(b-a).length, location=(a+b)*.5)
    o=bpy.context.object;o.name=n
    o.rotation_euler=(b-a).to_track_quat("Z","Y").to_euler()
    o.data.materials.append(m)
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    for p in o.data.polygons:p.use_smooth=len(p.vertices)<10
    o.vertex_groups.new(name="Hand.R").add(list(range(len(o.data.vertices))),1.,"REPLACE")
    items.append(o)
cylinder("Inspection lamp body",(.304,.055,.883),(.302,.202,.869),.020,.024,steel)
cylinder("Rubber hand grip",(.304,.089,.88),(.303,.151,.874),.021,.021,rubber)
for i in range(5):
    u=.087+i*.012
    cylinder("Grip rib",(.304,u,.881-(u-.087)*.096),(.304,u+.0028,.881-(u-.0898)*.096),.022,.022,steel)
cylinder("Lens collar",(.302,.175,.872),(.302,.209,.868),.029,.028,steel)
cylinder("Lens pane",(.302,.208,.868),(.302,.211,.866),.020,.020,lamp)

bpy.ops.object.select_all(action="DESELECT")
for o in items:o.select_set(True)
shell.select_set(True)
bpy.context.view_layer.objects.active=shell
bpy.ops.object.join()
axes=[Vector((1,0,0)),Vector((0,1,0)),Vector((0,0,1))]
rest={}
for bone in rig.pose.bones:
    bone.rotation_mode="QUATERNION"
    rest[bone.name]=bone.bone.matrix_local.to_quaternion().inverted()

def rot(name,pitch=0.,roll=0.,yaw=0.):
    b=rig.pose.bones[name]
    r=rest[name]
    b.rotation_quaternion=(Quaternion(r@axes[2],yaw) @ Quaternion(r@axes[1],roll) @ Quaternion(r@axes[0],pitch))

def animation(name,mode):
    rig.animation_data_create()
    action=bpy.data.actions.new(name)
    rig.animation_data.action=action
    count=48 if mode<=1 else 72
    for frame in range(0,count+1,2):
        t=frame/count;w=2*pi*t
        for b in rig.pose.bones:
            b.rotation_quaternion=Quaternion()
            b.location=(0,0,0)
        pace=mode<=1
        if pace:
            sway=sin(w)
            swing=cos(w)
            rot("Root",roll=.025*sway,yaw=.032*swing)
            rot("Spine",pitch=-.034+.016*cos(w*2),roll=-.026*sway,yaw=-.062*swing)
            rot("Chest",pitch=.070+.018*cos(w*2),yaw=.066*swing)
            rot("Neck",pitch=-.008,roll=.022*sway)
            rot("Head",pitch=-.038+.026*sin(w*2),yaw=.10*sin(w+.7) if mode==1 else .018*sway)
            r=rest["Pelvis"]
            rig.pose.bones["Pelvis"].location=r @ Vector((.016*sway,0,.020*cos(w*2)-.009))
        else:
            rot("Spine",pitch=.045+.025*sin(w),roll=.020*cos(w))
            rot("Chest",pitch=.045+.031*cos(w))
            rot("Head",pitch=-.06+.075*cos(w),roll=.037*sin(w),yaw=.29*sin(w*.98) if mode==3 else .15*cos(w))
        for sign,n in [(-1,"L"),(1,"R")]:
            u=w+(0 if sign==1 else pi)
            if pace:
                swing=cos(u)
                # Heel contacts lead with a flexed knee, then the plantar joint rebounds.
                knee=max(0.,sin(u))*1.12+.09+max(0.,-sin(u))*.12
                rot("Thigh."+n,pitch=.50*swing-.06,roll=-sign*.025,yaw=sign*.025)
                rot("Shin."+n,pitch=-knee)
                rot("Foot."+n,pitch=.18+swing*.15+knee*.47,yaw=sign*.012)
            else:
                rot("Thigh."+n,pitch=-.03,roll=sign*.025)
                rot("Shin."+n,pitch=-.06+.014*cos(w+sign*.26))
                rot("Foot."+n,pitch=.07)
            if sign==1 and mode in [1,3]:
                rot("UpperArm."+n,pitch=.58+.08*cos(w),roll=sign*.071,yaw=.07*sin(w))
                rot("Forearm."+n,pitch=.60+.11*sin(w),roll=.050*sin(w))
                rot("Hand."+n,pitch=-.31+.075*cos(w),yaw=.13*sin(w))
            else:
                rot("UpperArm."+n,pitch=-.28*cos(u) if pace else .049,roll=sign*.055,yaw=.046*sign)
                rot("Forearm."+n,pitch=.24+.11*sin(u) if pace else .24,roll=-sign*.066)
                rot("Hand."+n,pitch=-.075)
        for b in rig.pose.bones:
            b.keyframe_insert(data_path="rotation_quaternion",frame=frame,group=b.name)
            if b.name=="Pelvis": b.keyframe_insert(data_path="location",frame=frame,group=b.name)
    rig.animation_data.action=None
    track=rig.animation_data.nla_tracks.new()
    track.name=name
    track.strips.new(name,0,action)


bpy.context.scene.render.fps=30
for args in [("Walk",0),("WalkLamp",1),("Breathe",2),("Inspect",3)]: animation(*args)
bpy.context.scene.frame_set(0)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=str(target.resolve()), export_format="GLB",
    export_animations=True, export_animation_mode="NLA_TRACKS", export_frame_range=False,
    export_all_influences=False, export_yup=True, export_image_format="AUTO")
print("Researcher GLB:",target.stat().st_size,"bytes;", len(shell.data.polygons),
      "triangles; ",len(rig_data.bones),"bones", flush=True)
