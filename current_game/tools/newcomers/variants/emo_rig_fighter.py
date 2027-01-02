# COPY of gottz_rig_fighter.py for emo (a capsule body with hands welded into its pockets). Needs "arms" and "capsule" in the JSON.
# Differences: arms are cut free of the pockets and capped, and weights are written from bands and centre lines, not bone heat.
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
# ADDED "arms": the hands are modelled as half shells welded into the pockets. Faces belonging to each arm are found
# from its centre line (near it and facing away from it) plus the dark glove; the weld is split and both holes are capped.
import bmesh
im=bpy.data.images.load(os.path.join(src,'albedo.png'));iw,ih=im.size;px=np.empty(iw*ih*4,np.float32);im.pixels.foreach_get(px);px=px.reshape(ih,iw,4)
bm=bmesh.new();bm.from_mesh(ob.data);ul=bm.loops.layers.uv.active;tag=bm.verts.layers.int.new('arm');bm.normal_update()
def fcol(f):
    u=sum((l[ul].uv for l in f.loops),f.loops[0][ul].uv*0)/len(f.loops);return px[int(u[1]%1*(ih-1)),int(u[0]%1*(iw-1)),:3]
def along(p,L):
    # nearest point on a polyline: distance, arc length, point
    best=None;s0=0
    for a,b in zip(L,L[1:]):
        d=b-a;t=max(0,min(1,(p-a).dot(d)/d.length_squared));q=a+d*t;r=(p-q).length
        if best is None or r<best[0]:best=(r,s0+t*d.length,q)
        s0+=d.length
    return best
ARM={}
for num,side in((1,'Left'),(2,'Right')):
    L=[J[side+n] for n in('Arm','ForeArm','Hand','HandTip')];ARM[num]=L;q=spec['arms'];near_=set();glove=set()
    for f in bm.faces:
        c=f.calc_center_median();r,s_,p=along(c,L)
        if fcol(f).max()<.27 and r<q['glove_radius']*k and s_>q['glove_from']*k:glove.add(f)
        elif r<q['radius']*k and f.normal.dot(c-p)>0 and s_>.001*k and s_<q['wrist_to']*k:near_.add(f)
    pool=near_|glove;st=list(glove);S_=set(glove)
    while st:
        f=st.pop()
        for e in f.edges:
            for h in e.link_faces:
                if h in pool and h not in S_:S_.add(h);st.append(h)
    rim=[e for e in bm.edges if len(e.link_faces)>=2 and 0<len(S_.intersection(e.link_faces))<len(e.link_faces)]
    cut=[e for e in rim if along((e.verts[0].co+e.verts[1].co)/2,L)[1]>q['cut_from']*k]
    print('CUT',side,'arm faces',len(S_),'glove',len(glove),'rim',len(rim),'split',len(cut))
    ss_=[along((e.verts[0].co+e.verts[1].co)/2,L)[1]/k for e in rim];print('CUT rim arc lengths',sorted(round(v,3) for v in ss_))
    dark=min(glove,key=lambda f:fcol(f).max());uvd=dark.loops[0][ul].uv.copy();uvd=sum((l[ul].uv for l in dark.loops),uvd*0)/len(dark.loops)
    other=[f for e in cut for f in e.link_faces if f not in S_];bl=[f for f in bm.faces if fcol(f)[2]>1.3*fcol(f)[0] and f.calc_center_median().z<J['Spine2'].z];md=np.median([fcol(f) for f in bl],axis=0);blue=min(bl,key=lambda f:abs(fcol(f)-md*q['pocket_shade']).sum());uvb=sum((l[ul].uv for l in blue.loops),uvd*0)/len(blue.loops)
    before={e for e in bm.edges if e.is_boundary};bmesh.ops.split_edges(bm,edges=cut)
    for f in S_:
        for v in f.verts:v[tag]=num
    new={e for e in bm.edges if e.is_boundary}-before
    halves=[(w_,u_,{e for e in new if (e.link_faces[0] in S_)==w_}) for w_,u_ in((True,uvd),(False,uvb))]
    for want,uv_,left in halves:
        while left:
            e0=left.pop();loop=[e0.verts[0],e0.verts[1]]
            while loop[-1]!=loop[0]:
                nx=next((e for e in loop[-1].link_edges if e in left),None)
                if nx is None:break
                left.discard(nx);loop.append(nx.other_vert(loop[-1]))
            closed=loop[-1]==loop[0];print('CUT',side,'hand' if want else 'pocket','hole',len(loop)-1,'closed',closed)
            if closed:loop=loop[:-1]
            if len(loop)<3:continue
            mid=sum((v.co for v in loop),Vector())/len(loop)
            ctr=sum((v.co for f in glove for v in f.verts),Vector())/sum(len(f.verts) for f in glove);inn=(mid-ctr).normalized()*(q['palm'] if want else q['pocket_depth'])*k
            # dome: an inner ring at 60% size, then a centre point, both pushed towards the body
            ring=[bm.verts.new(mid+(v.co-mid)*.6+inn*.75) for v in loop];c_=bm.verts.new(mid+inn);n=len(loop)
            for v in ring+[c_]:v[tag]=num if want else 0
            for i in range(n if closed else n-1):
                j=(i+1)%n;v,n_=loop[i],loop[j];ed=bm.edges.get((v,n_));fl=[l for l in ed.link_faces[0].loops if l.edge==ed][0];flip=fl.vert==v
                for vs in((n_,v,ring[i],ring[j]),(ring[j],ring[i],c_)):
                    f=bm.faces.new(vs if flip else vs[::-1])
                    for l in f.loops:l[ul].uv=uv_
bm.normal_update();bm.to_mesh(ob.data);bm.free()
armtag=np.zeros(len(ob.data.vertices),int);ob.data.attributes['arm'].data.foreach_get('value',armtag);ob.data.attributes.remove(ob.data.attributes['arm'])
arm=bpy.data.objects.new('Armature',bpy.data.armatures.new('Armature'));bpy.context.scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active=arm;bpy.ops.object.mode_set(mode='EDIT')
P='mixamorig_'
for n,par,tail in chain:
    b=arm.data.edit_bones.new(P+n);b.head=J[n];b.tail=J[tail]
    if par:b.parent=arm.data.edit_bones[P+par]
bpy.ops.object.mode_set(mode='OBJECT')
# ADDED "capsule": weights are written directly instead of solved by heat. The body is a stack of soft bands along z,
# each arm follows its own centre line, each leg fades in under the belly.
names=[c[0] for c in chain];ix={n:i for i,n in enumerate(names)}
ob.parent=arm;ob.modifiers.new('Armature','ARMATURE').object=arm
co=np.array([v.co for v in ob.data.vertices]);W=np.zeros((len(co),len(names)))
ss=lambda a,b,v:(lambda t:t*t*(3-2*t))(np.clip((v-a)/(b-a),0,1))
z=co[:,2]/k+lo;x=co[:,0]/k;y=co[:,1]/k;q=spec['capsule']
rest_=np.ones(len(co));fr=ss(q['front'][0],q['front'][1],y);h0=q['head_front'][0]*(1-fr)+q['head_back'][0]*fr;h1=q['head_front'][1]*(1-fr)+q['head_back'][1]*fr
hd=(lambda t:t*t*(3-2*t))(np.clip((z-h0)/(h1-h0),0,1))
W[:,ix['Head']]=hd;rest_-=hd
for b,(a_,b_) in q['bands']:w_=ss(a_,b_,z)*rest_;W[:,ix[b]]=w_;rest_=rest_-w_
W[:,ix['Hips']]=rest_
for side,g_ in q['legs'].items():
    m=(x>=g_['x'][0])&(x<=g_['x'][1])&(y>=g_['y'][0])&(y<=g_['y'][1])
    up=ss(g_['hip'][0],g_['hip'][1],z)*m;kn=ss(g_['knee'][0],g_['knee'][1],z);an=ss(g_['ankle'][0],g_['ankle'][1],z)
    W*=(1-up)[:,None];W[:,ix[side+'UpLeg']]+=up*(1-kn);W[:,ix[side+'Leg']]+=up*kn*(1-an);W[:,ix[side+'Foot']]+=up*kn*an
for num,side in((1,'Left'),(2,'Right')):
    L=ARM[num];l1=(L[1]-L[0]).length/k;l2=l1+(L[2]-L[1]).length/k;q_=spec['arms']
    for i in np.where(armtag==num)[0]:
        s_=along(Vector(co[i]),L)[1]/k
        a_=float(ss(q_['shoulder'][0],q_['shoulder'][1],s_));e_=float(ss(l1-q_['elbow'],l1+q_['elbow'],s_));w_=float(ss(l2-q_['wrist'],l2+q_['wrist'],s_))
        W[i]*=1-a_;W[i,ix[side+'Arm']]+=a_*(1-e_);W[i,ix[side+'ForeArm']]+=a_*e_*(1-w_);W[i,ix[side+'Hand']]+=a_*e_*w_
print('HEAT not used; min weight sum',W.sum(1).min().round(4))
A=np.array([J[c[0]] for c in chain]);T=np.array([J[c[2]] for c in chain])
def near(p):
    d=T-A;t=np.clip(((p-A)*d).sum(1)/(d*d).sum(1),0,1);r=np.linalg.norm(p-(A+d*t[:,None]),axis=1);w=1/(r+.01)**5;return w/w.sum()
# colour under each vertex, for rules that separate hair or cloth from skin
lum=np.zeros(len(co));cnt=np.zeros(len(co));uv=ob.data.uv_layers.active.data
for l in ob.data.loops:
    u=uv[l.index].uv;c=px[int(u[1]%1*(ih-1)),int(u[0]%1*(iw-1)),:3];lum[l.vertex_index]+=c.mean();cnt[l.vertex_index]+=1
lum/=np.maximum(cnt,1)
ED=np.array([e.vertices[:] for e in ob.data.edges])
# ADDED: 'comp' filter = vertex count range of the connected piece (separate props such as headphones)
_p=list(range(len(co)))
def _f(a):
    while _p[a]!=a:_p[a]=_p[_p[a]];a=_p[a]
    return a
for a_,b_ in ED:_p[_f(a_)]=_f(b_)
_r=np.array([_f(i) for i in range(len(co))]);comp=np.bincount(_r,minlength=len(co))[_r]
for r in spec.get('rules',[]):
    m=np.ones(len(co),bool)
    if 'z' in r:m&=(z>=r['z'][0])&(z<=r['z'][1])
    if 'x' in r:m&=(x>=r['x'][0])&(x<=r['x'][1])
    if 'absx' in r:m&=(abs(x)>=r['absx'][0])&(abs(x)<=r['absx'][1])
    if 'y' in r:m&=(y>=r['y'][0])&(y<=r['y'][1])
    if 'lum' in r:m&=(lum>=r['lum'][0])&(lum<=r['lum'][1])
    if 'comp' in r:m&=(comp>=r['comp'][0])&(comp<=r['comp'][1])
    if r['do']=='bone':
        W[m]=0;W[m,ix[r['bone']]]=1
    elif r['do']=='skirt':
        t=ss(r['z'][1],r['z'][0],z)*r.get('follow',.6);side=ss(-.045,.045,x)
        W[m]=0;W[m,ix['Hips']]=(1-t)[m];W[m,ix['LeftUpLeg']]=(t*side)[m];W[m,ix['RightUpLeg']]=(t*(1-side))[m]
    elif r['do']=='forbid':
        for b in r['bones']:W[m,ix[b]]=0
    elif r['do']=='smooth':
        # CHANGED vs shared tool: relax weights along mesh edges so sleeve/torso and hem/thigh borders are gradients
        for _ in range(r.get('iters',4)):
            A_=np.zeros_like(W);c_=np.zeros(len(W));np.add.at(A_,ED[:,0],W[ED[:,1]]);np.add.at(A_,ED[:,1],W[ED[:,0]]);np.add.at(c_,ED.ravel(),1)
            W/=np.maximum(W.sum(1,keepdims=True),1e-9);A_/=np.maximum(A_.sum(1,keepdims=True),1e-9);W[m]=.5*W[m]+.5*A_[m]
    elif r['do']=='rigid':
        # ADDED: a hard prop: the whole selection shares one weight mix (given in 'mix'), so it can never deform
        W[m]=0
        for b,w_ in r['mix'].items():W[m,ix[b]]=w_
    elif r['do']=='mirror':
        # ADDED: average every vertex with its left/right twin, so both sides of a symmetric mesh deform the same
        from mathutils.kdtree import KDTree
        kd=KDTree(len(co));[kd.insert(c,i) for i,c in enumerate(co)];kd.balance()
        sw=[ix[n.replace('Left','#').replace('Right','Left').replace('#','Right')] for n in names];W/=np.maximum(W.sum(1,keepdims=True),1e-9);O_=W.copy();hit=0
        for i in np.where(m)[0]:
            _,j,d=kd.find((-co[i][0],co[i][1],co[i][2]))
            if d<.002*k:W[i]=.5*(O_[i]+O_[j][sw]);hit+=1
        print('RULE mirror twins',hit)
    print('RULE',r['do'],int(m.sum()))
for i in np.where(W.sum(1)<1e-4)[0]:W[i]=near(co[i])
o4=np.argsort(-W,1)[:,4:];np.put_along_axis(W,o4,0,1);W/=W.sum(1,keepdims=True)
ob.vertex_groups.clear();gs=[ob.vertex_groups.new(name=P+n) for n in names]
for i in range(len(W)):
    for j in np.nonzero(W[i]>.002)[0]:gs[j].add([i],float(W[i,j]),'REPLACE')
mat=bpy.data.materials.new('body');mat.use_nodes=True;nt=mat.node_tree;bs=nt.nodes['Principled BSDF'];bs.inputs['Roughness'].default_value=.85;bs.inputs['Metallic'].default_value=0
t=nt.nodes.new('ShaderNodeTexImage');t.image=im;nt.links.new(t.outputs[0],bs.inputs['Base Color'])
ob.data.materials.clear();ob.data.materials.append(mat);ob.name='Body'
for p in ob.data.polygons:p.use_smooth=True
bpy.ops.export_scene.gltf(filepath=out,export_format='GLB',export_image_format='JPEG',export_image_quality=92,export_animations=False,export_yup=True,export_skins=True)
print('RIGGED',len(co),'verts',len(names),'bones','height',S)
