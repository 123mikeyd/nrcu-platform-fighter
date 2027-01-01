# COPY of variants/adolan_coffeeblender_rig_fighter.py for coffeeblender. One addition, no effect when absent:
#  "mirror":true  the source mesh is mirrored left-right before anything else (joints, centre and rules are then
#                 given for the mirrored mesh). CoffeeBlender: puts the spout on the side that leads and the handle behind.
# COPY of tools/newcomers/rig_fighter.py for adolan and coffeeblender. Optional additions, no effect when absent:
#  "center":[x,y] raw body midline moved to the origin; L_ joints, absx and skirt mirror about it
#  "parents":{bone:parent} re-parents a standard bone; rule filter "part" = loose-part index, largest first
#  "cut":[[limb bones],body bone] separates a limb fused to a rigid body and caps both holes
#  rule "blend": bone -> bone2 rising over the z values in "ramp"

# blender -b -P rig_fighter.py -- <spec.json> <source dir> <out.glb>
# Builds a Mixamo-named skeleton from measured landmarks, skins the mesh and exports a GLB.
import bpy,sys,json,os
import numpy as np
from mathutils import Vector
spec=json.load(open(sys.argv[-3]));src=sys.argv[-2];out=sys.argv[-1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=os.path.join(src,'model.fbx'))
ms=[o for o in bpy.data.objects if o.type=='MESH']
bpy.ops.object.select_all(action='DESELECT')
for o in ms:o.select_set(True)
bpy.context.view_layer.objects.active=ms[0]
if len(ms)>1:bpy.ops.object.join()
ob=ms[0];ob.parent=None if ob.parent is None else ob.parent
mw=ob.matrix_world.copy();ob.parent=None;ob.data.transform(mw);ob.matrix_world.identity()
if spec.get('mirror'):
    from mathutils import Matrix
    ob.data.transform(Matrix.Diagonal((-1,1,1,1)));ob.data.flip_normals();ob.data.update();print('MIRRORED')
S=spec['height'];lo=min(v.co.z for v in ob.data.vertices);hi=max(v.co.z for v in ob.data.vertices)
raw=hi-lo;k=S/raw
bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.remove_doubles(threshold=raw*1e-5);bpy.ops.object.mode_set(mode='OBJECT')
cx,cy=spec.get('center',[0,0])
conv=lambda p:Vector(((p[0]-cx)*k,(p[1]-cy)*k,(p[2]-lo)*k))
for v in ob.data.vertices:v.co=conv(v.co)
J={}
for n,p in spec['joints'].items():
    if n.startswith('L_'):
        J['Left'+n[2:]]=conv(p);J['Right'+n[2:]]=conv((2*cx-p[0],p[1],p[2]))
    else:J[n]=conv(p)
for n,p in spec.get('override',{}).items():J[n]=conv(p)
chain=[('Hips',None,'Spine'),('Spine','Hips','Spine1'),('Spine1','Spine','Spine2'),('Spine2','Spine1','Neck'),('Neck','Spine2','Head'),('Head','Neck','HeadTop')]
for s in('Left','Right'):
    chain+=[(s+'Shoulder','Spine2',s+'Arm'),(s+'Arm',s+'Shoulder',s+'ForeArm'),(s+'ForeArm',s+'Arm',s+'Hand'),(s+'Hand',s+'ForeArm',s+'HandTip'),
            (s+'UpLeg','Hips',s+'Leg'),(s+'Leg',s+'UpLeg',s+'Foot'),(s+'Foot',s+'Leg',s+'ToeBase'),(s+'ToeBase',s+'Foot',s+'ToeTip')]
chain=[(n,spec.get('parents',{}).get(n,p),t) for n,p,t in chain]
# optional extra bones: wings, tentacles, tails, held props. {"name","parent","head","tail"}; parents first
for e in spec.get('extra',[]):
    J[e['name']]=conv(e['head']);J[e['name']+'__tip']=conv(e['tail']);chain.append((e['name'],e['parent'],e['name']+'__tip'))
arm=bpy.data.objects.new('Armature',bpy.data.armatures.new('Armature'));bpy.context.scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active=arm;bpy.ops.object.mode_set(mode='EDIT')
P='mixamorig_'
for n,par,tail in chain:
    b=arm.data.edit_bones.new(P+n);b.head=J[n];b.tail=J[tail]
    if par:b.parent=arm.data.edit_bones[P+par]
bpy.ops.object.mode_set(mode='OBJECT')
bpy.ops.object.select_all(action='DESELECT');ob.select_set(True);arm.select_set(True);bpy.context.view_layer.objects.active=arm
bpy.ops.object.parent_set(type='ARMATURE_AUTO')
names=[c[0] for c in chain];ix={n:i for i,n in enumerate(names)}
W=np.zeros((len(ob.data.vertices),len(names)))
for v in ob.data.vertices:
    for g in v.groups:
        n=ob.vertex_groups[g.group].name[len(P):]
        if n in ix:W[v.index,ix[n]]=g.weight
bare=int((W.sum(1)<1e-4).sum());print('HEAT_UNWEIGHTED',bare,'of',len(W))
co=np.array([v.co for v in ob.data.vertices])
A=np.array([J[c[0]] for c in chain]);T=np.array([J[c[2]] for c in chain])
def near(p):
    d=T-A;t=np.clip(((p-A)*d).sum(1)/(d*d).sum(1),0,1);r=np.linalg.norm(p-(A+d*t[:,None]),axis=1);w=1/(r+.01)**5;return w/w.sum()
for i in np.where(W.sum(1)<1e-4)[0]:W[i]=near(co[i])
# colour under each vertex, for rules that separate hair or cloth from skin
im=bpy.data.images.load(os.path.join(src,'albedo.png'));iw,ih=im.size;px=np.empty(iw*ih*4,np.float32);im.pixels.foreach_get(px);px=px.reshape(ih,iw,4)
lum=np.zeros(len(co));cnt=np.zeros(len(co));uv=ob.data.uv_layers.active.data
for l in ob.data.loops:
    u=uv[l.index].uv;c=px[int(u[1]%1*(ih-1)),int(u[0]%1*(iw-1)),:3];lum[l.vertex_index]+=c.mean();cnt[l.vertex_index]+=1
lum/=np.maximum(cnt,1)
z=co[:,2]/k+lo;x=co[:,0]/k+cx;y=co[:,1]/k+cy
root=list(range(len(co)))
def find(a):
    while root[a]!=a:root[a]=root[root[a]];a=root[a]
    return a
for e in ob.data.edges:root[find(e.vertices[0])]=find(e.vertices[1])
own=np.array([find(i) for i in range(len(co))]);u,n=np.unique(own,return_counts=True)
part=np.zeros(len(co),int)
for i,j in enumerate(np.argsort(-n,kind='stable')):part[own==u[j]]=i
print('PARTS',sorted(n.tolist(),reverse=True))
ss=lambda a,b,v:(lambda t:t*t*(3-2*t))(np.clip((v-a)/(b-a),0,1))
for r in spec.get('rules',[]):
    m=np.ones(len(co),bool)
    if 'z' in r:m&=(z>=r['z'][0])&(z<=r['z'][1])
    if 'x' in r:m&=(x>=r['x'][0])&(x<=r['x'][1])
    if 'absx' in r:m&=(abs(x-cx)>=r['absx'][0])&(abs(x-cx)<=r['absx'][1])
    if 'y' in r:m&=(y>=r['y'][0])&(y<=r['y'][1])
    if 'lum' in r:m&=(lum>=r['lum'][0])&(lum<=r['lum'][1])
    if 'part' in r:m&=np.isin(part,r['part'])
    if r['do']=='bone':
        W[m]=0;W[m,ix[r['bone']]]=1
    elif r['do']=='skirt':
        t=ss(r['z'][1],r['z'][0],z)*r.get('follow',.6);side=ss(-.045,.045,x-cx)
        W[m]=0;W[m,ix['Hips']]=(1-t)[m];W[m,ix['LeftUpLeg']]=(t*side)[m];W[m,ix['RightUpLeg']]=(t*(1-side))[m]
    elif r['do']=='blend':
        t=ss(r['ramp'][0],r['ramp'][1],z);W[m]=0;W[m,ix[r['bone']]]=(1-t)[m];W[m,ix[r['bone2']]]=t[m]
    elif r['do']=='forbid':
        for b in r['bones']:W[m,ix[b]]=0
    print('RULE',r['do'],int(m.sum()))
for i in np.where(W.sum(1)<1e-4)[0]:W[i]=near(co[i])
o4=np.argsort(-W,1)[:,4:];np.put_along_axis(W,o4,0,1);W/=W.sum(1,keepdims=True)
ob.vertex_groups.clear();gs=[ob.vertex_groups.new(name=P+n) for n in names]
for i in range(len(W)):
    for j in np.nonzero(W[i]>.002)[0]:gs[j].add([i],float(W[i,j]),'REPLACE')
import bmesh
for limb,body in spec.get('cut',[]):
    bm=bmesh.new();bm.from_mesh(ob.data);dl=bm.verts.layers.deform.active;ul=bm.loops.layers.uv.active;bm.verts.ensure_lookup_table()
    li={ix[n] for n in limb};bi=ix[body];isl=lambda v:sum(w for g,w in v[dl].items() if g in li)>.5
    near_=[f for f in bm.faces if all(isl(v) or v[dl].get(bi,0)>.5 for v in f.verts)]
    A={f for f in near_ if sum(isl(v) for v in f.verts)*2>len(f.verts)};Bf=set(near_)-A
    cutE=[e for e in bm.edges if len(e.link_faces)==2 and len(A.intersection(e.link_faces))==1 and len(Bf.intersection(e.link_faces))==1]
    uvs=[(lum[l.vert.index],l[ul].uv.copy(),isl(l.vert)) for f in near_ for l in f.loops if l.vert.index<len(lum)]
    light=max((q for q in uvs if q[2]),key=lambda q:q[0])[1];dark=min((q for q in uvs if not q[2]),key=lambda q:q[0])[1]
    bmesh.ops.split_edges(bm,edges=cutE)
    for side,want,uv_ in((A,True,light),(Bf,False,dark)):
        vs={v for f in side for v in f.verts}
        ok=[(v.co.copy(),dict(v[dl].items())) for v in vs if isl(v)==want]
        for v in vs:
            if isl(v)!=want:
                w=min(ok,key=lambda q:(q[0]-v.co).length)[1];v[dl].clear()
                for g,x_ in w.items():v[dl][g]=x_
        for v in vs:
            keep={g:x_ for g,x_ in v[dl].items() if g in li} if want else {bi:1.0};tot=sum(keep.values());v[dl].clear()
            for g,x_ in keep.items():v[dl][g]=x_/tot
        rim=[e for e in bm.edges if e.is_boundary and e.link_faces[0] in side];left=set(rim)
        while left:
            e0=left.pop();loop=[e0.verts[0],e0.verts[1]]
            while loop[-1]!=loop[0]:
                nx=next((e for e in loop[-1].link_edges if e in left),None)
                if nx is None:break
                left.discard(nx);loop.append(nx.other_vert(loop[-1]))
            closed=loop[-1]==loop[0];print('CUT',limb[0],'limb' if want else 'body','rim',len(loop)-1,'closed',closed)
            if not closed:raise SystemExit('open cut rim')
            loop=loop[:-1];mid=sum((v.co for v in loop),Vector())/len(loop);c_=bm.verts.new(mid)
            w=min(((v.co-mid).length,i) for i,v in enumerate(loop))[1]
            for g,x_ in loop[w][dl].items():c_[dl][g]=x_
            for i,v in enumerate(loop):
                n_=loop[(i+1)%len(loop)];ed=bm.edges.get((v,n_));fl=[l for l in ed.link_faces[0].loops if l.edge==ed][0]
                f=bm.faces.new((n_,v,c_) if fl.vert==v else (v,n_,c_))
                for l in f.loops:l[ul].uv=uv_
    bm.to_mesh(ob.data);bm.free()
mat=bpy.data.materials.new('body');mat.use_nodes=True;nt=mat.node_tree;bs=nt.nodes['Principled BSDF'];bs.inputs['Roughness'].default_value=.85;bs.inputs['Metallic'].default_value=0
t=nt.nodes.new('ShaderNodeTexImage');t.image=im;nt.links.new(t.outputs[0],bs.inputs['Base Color'])
ob.data.materials.clear();ob.data.materials.append(mat);ob.name='Body'
for p in ob.data.polygons:p.use_smooth=True
bpy.ops.export_scene.gltf(filepath=out,export_format='GLB',export_image_format='JPEG',export_image_quality=92,export_animations=False,export_yup=True,export_skins=True)
print('RIGGED',len(ob.data.vertices),'verts',len(names),'bones','height',S)
