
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
S=spec['height'];lo=min(v.co.z for v in ob.data.vertices);hi=max(v.co.z for v in ob.data.vertices)
raw=hi-lo;k=S/raw
bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.remove_doubles(threshold=raw*1e-5);bpy.ops.object.mode_set(mode='OBJECT')
conv=lambda p:Vector((p[0]*k,p[1]*k,(p[2]-lo)*k))
for v in ob.data.vertices:v.co=conv(v.co)
J={}
for n,p in spec['joints'].items():
    if n.startswith('L_'):
        J['Left'+n[2:]]=conv(p);J['Right'+n[2:]]=conv((-p[0],p[1],p[2]))
    else:J[n]=conv(p)
for n,p in spec.get('override',{}).items():J[n]=conv(p)
chain=[('Hips',None,'Spine'),('Spine','Hips','Spine1'),('Spine1','Spine','Spine2'),('Spine2','Spine1','Neck'),('Neck','Spine2','Head'),('Head','Neck','HeadTop')]
for s in('Left','Right'):
    chain+=[(s+'Shoulder','Spine2',s+'Arm'),(s+'Arm',s+'Shoulder',s+'ForeArm'),(s+'ForeArm',s+'Arm',s+'Hand'),(s+'Hand',s+'ForeArm',s+'HandTip'),
            (s+'UpLeg','Hips',s+'Leg'),(s+'Leg',s+'UpLeg',s+'Foot'),(s+'Foot',s+'Leg',s+'ToeBase'),(s+'ToeBase',s+'Foot',s+'ToeTip')]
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
z=co[:,2]/k+lo;x=co[:,0]/k;y=co[:,1]/k
ss=lambda a,b,v:(lambda t:t*t*(3-2*t))(np.clip((v-a)/(b-a),0,1))
# LOCAL COPY ADDITIONS: 'comp' filter (vertex count range of the connected piece), rules 'gown' and 'drape'
_p=list(range(len(co)))
def _f(a):
    while _p[a]!=a:_p[a]=_p[_p[a]];a=_p[a]
    return a
for e in ob.data.edges:_p[_f(e.vertices[0])]=_f(e.vertices[1])
_r=np.array([_f(i) for i in range(len(co))]);comp=np.bincount(_r,minlength=len(co))[_r]
ban=np.zeros(W.shape,bool)
for r in spec.get('rules',[]):
    m=np.ones(len(co),bool)
    if 'z' in r:m&=(z>=r['z'][0])&(z<=r['z'][1])
    if 'x' in r:m&=(x>=r['x'][0])&(x<=r['x'][1])
    if 'absx' in r:m&=(abs(x)>=r['absx'][0])&(abs(x)<=r['absx'][1])
    if 'y' in r:m&=(y>=r['y'][0])&(y<=r['y'][1])
    if 'lum' in r:m&=(lum>=r['lum'][0])&(lum<=r['lum'][1])
    if 'comp' in r:m&=(comp>=r['comp'][0])&(comp<=r['comp'][1])
    if r['do']=='gown':
        # long gown: heat weights at the waist fade into own-side thigh, then partly shin
        t=ss(r.get('top',r['z'][1]),r['full'],z);far=np.clip((abs(y-r['legy'])-.05)/.15,0,1);sp=r['split']+r['widen']*far;side=ss(-sp,sp,x);kn=ss(r['knee'][0],r['knee'][1],z)*r['shin']*(1-.6*far);hp=r['hips']*far
        G=np.zeros_like(W);G[:,ix['LeftUpLeg']]=side*(1-kn);G[:,ix['LeftLeg']]=side*kn;G[:,ix['RightUpLeg']]=(1-side)*(1-kn);G[:,ix['RightLeg']]=(1-side)*kn
        G*=(1-hp)[:,None];G[:,ix['Hips']]=hp
        H=W/np.maximum(W.sum(1,keepdims=True),1e-9);W[m]=(H*(1-t)[:,None]+G*t[:,None])[m]
    elif r['do']=='drape':
        # hair lying on the chest: hair and cloth at the same x,z share weights; light hair fades to Head higher up
        H=W/np.maximum(W.sum(1,keepdims=True),1e-9);src_=np.where(m&(lum<.3))[0];N=W.copy()
        for i in np.where(m)[0]:
            d=(x[src_]-x[i])**2+(z[src_]-z[i])**2;g=np.exp(-d/(2*r['radius']**2))+1e-12;v=(H[src_]*g[:,None]).sum(0)/g.sum()
            h=float(ss(r['head'][0],r['head'][1],z[i])) if lum[i]>.3 else 0.
            v=v*(1-h);v[ix['Head']]+=h;N[i]=v
        W=N
    elif r['do']=='bone':
        W[m]=0;W[m,ix[r['bone']]]=1
    elif r['do']=='skirt':
        t=ss(r['z'][1],r['z'][0],z)*r.get('follow',.6);side=ss(-.045,.045,x)
        W[m]=0;W[m,ix['Hips']]=(1-t)[m];W[m,ix['LeftUpLeg']]=(t*side)[m];W[m,ix['RightUpLeg']]=(t*(1-side))[m]
    elif r['do']=='forbid':
        for b in r['bones']:W[m,ix[b]]=0;ban[m,ix[b]]=True
    print('RULE',r['do'],int(m.sum()))
# fallback respects forbid, so loose hair wisps can never land on an arm
for i in np.where(W.sum(1)<1e-4)[0]:W[i]=near(co[i])*~ban[i]
o4=np.argsort(-W,1)[:,4:];np.put_along_axis(W,o4,0,1);W/=W.sum(1,keepdims=True)
# LOCAL ADDITION 'rip': hair modelled as one skin with the sweater is cut loose along the weld line (positions unchanged)
if 'rip' in spec:
    import bmesh
    q=spec['rip'];weld=np.where((abs(x)<=q['absx'])&(y>=q['y'][0])&(y<=q['y'][1])&(z>=q['z'][0])&(z<=q['z'][1]))[0];ws=set(weld.tolist())
    H=W[:,ix['Head']]+sum(W[:,i] for n,i in ix.items() if n.startswith('Hair'))
    bm=bmesh.new();bm.from_mesh(ob.data);bm.verts.ensure_lookup_table();hf={i:[] for i in ws};bn={i:[] for i in ws};hn={i:[] for i in ws}
    for fc in bm.faces:
        o=[v.index for v in fc.verts if v.index not in ws]
        if not o or len(o)==len(fc.verts):continue
        hr=H[o].mean()>.5
        for v in fc.verts:
            if v.index in ws:
                (hn if hr else bn)[v.index]+=o
                if hr:hf[v.index].append(fc)
    add=[];cut=0
    for i in ws:
        if not hf[i] or not bn[i]:continue
        hw=W[i].copy() if H[i]>.5 else W[hn[i]].mean(0);W[i]=W[bn[i]].mean(0);cut+=1
        for fc in hf[i]:
            v=[v for v in fc.verts if v.index==i][0];nv=bmesh.utils.face_vert_separate(fc,v)
            if nv is not v:nv.index=len(W)+len(add);add.append(hw)
    if add:W=np.vstack([W,np.array(add)])
    bm.verts.sort(key=lambda v:v.index);bm.to_mesh(ob.data);bm.free()
    W/=W.sum(1,keepdims=True);o4=np.argsort(-W,1)[:,4:];np.put_along_axis(W,o4,0,1);W/=W.sum(1,keepdims=True)
    print('RULE rip',cut,'weld verts, added',len(add),'mesh',len(ob.data.vertices),'weights',len(W));assert len(ob.data.vertices)==len(W)
ob.vertex_groups.clear();gs=[ob.vertex_groups.new(name=P+n) for n in names]
for i in range(len(W)):
    for j in np.nonzero(W[i]>.002)[0]:gs[j].add([i],float(W[i,j]),'REPLACE')
mat=bpy.data.materials.new('body');mat.use_nodes=True;nt=mat.node_tree;bs=nt.nodes['Principled BSDF'];bs.inputs['Roughness'].default_value=.85;bs.inputs['Metallic'].default_value=0
t=nt.nodes.new('ShaderNodeTexImage');t.image=im;nt.links.new(t.outputs[0],bs.inputs['Base Color'])
ob.data.materials.clear();ob.data.materials.append(mat);ob.name='Body'
for p in ob.data.polygons:p.use_smooth=True
bpy.ops.export_scene.gltf(filepath=out,export_format='GLB',export_image_format='JPEG',export_image_quality=92,export_animations=False,export_yup=True,export_skins=True)
print('RIGGED',len(W),'verts',len(names),'bones','height',S)
