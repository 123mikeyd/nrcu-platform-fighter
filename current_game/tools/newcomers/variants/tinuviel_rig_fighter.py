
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
# GOWN RING (Tinuviel): the skirt of a one-piece gown as hinged two-bone panels (Skirt00a/b...) for
# newcomers/skirt.gd. The gown is part of the body shell, so the skirt is "this piece, below `top`, minus the hands".
import math
GR=spec.get('gown_ring');gown_v=None
C=np.array([v.co for v in ob.data.vertices]);nv0=len(C)
_p=list(range(nv0))
def _f(a):
    while _p[a]!=a:_p[a]=_p[_p[a]];a=_p[a]
    return a
for e in ob.data.edges:_p[_f(e.vertices[0])]=_f(e.vertices[1])
_r=np.array([_f(i) for i in range(nv0)]);comp=np.bincount(_r,minlength=nv0)[_r]
if GR:
    zr_=C[:,2]/k+lo;xr_=C[:,0]/k
    piece=_r==_r[int(np.argmin(np.linalg.norm(C-np.array(conv(GR['seed'])),axis=1)))]
    gmask=piece&(zr_<GR['top']+.03)&((zr_<GR['armz'])|(abs(xr_)<GR['absx']))
    gown_v=set(np.where(gmask)[0].tolist());P0=C[gmask];NP=GR['count']
    def level(zr):
        z=(zr-lo)*k;band=P0[abs(P0[:,2]-z)<.028*k];c=np.array([(band[:,0].min()+band[:,0].max())/2,(band[:,1].min()+band[:,1].max())/2]);out=[]
        for i in range(NP):
            t=2*math.pi*i/NP;d=np.array([math.cos(t),math.sin(t)]);q=band[:,:2]-c;ang=np.arccos(np.clip((q@d)/np.maximum(np.linalg.norm(q,axis=1),1e-6),-1,1));near_=np.argsort(ang)[:4]
            r_=np.linalg.norm(q[near_],axis=1).mean();out.append(Vector((c[0]+d[0]*r_,c[1]+d[1]*r_,z)))
        return out,c
    (A0,c0_),(A1,c1_),(A2,c2_)=level(GR['top']),level(GR['mid']),level(GR['hem'])
    for i in range(NP):
        n='Skirt%02d'%i
        J[n+'a']=A0[i];J[n+'b']=A1[i];J[n+'tip']=A2[i];chain.append((n+'a','Hips',n+'b'));chain.append((n+'b',n+'a',n+'tip'))
    print('GOWN verts',len(gown_v),'centres',c0_,c1_,c2_)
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
# 'comp' filter (vertex count range of the connected piece), rules 'gown' and 'drape'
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
if GR:
    zt,zm,zh=(GR['top']-lo)*k,(GR['mid']-lo)*k,(GR['hem']-lo)*k;sk_cols=[ix[n] for n in names if n.startswith('Skirt')]
    leg_cols=[ix[s+n] for s in('Left','Right') for n in('UpLeg','Leg','Foot','ToeBase')]
    keep=[ix[n] for n in('Hips','Spine','Spine1')]
    for i in range(len(W)):
        if i not in gown_v:
            W[i,sk_cols]=0
            if piece[i]:W[i,leg_cols]=0     # the bodice never follows a thigh
            if W[i].sum()<1e-4:W[i]=near(co[i])*~ban[i];W[i,sk_cols]=0
            continue
        q=co[i];heat=np.zeros(W.shape[1]);heat[keep]=W[i,keep]
        if heat.sum()<1e-4:heat[ix['Hips']]=1
        heat/=heat.sum()
        u_=float(np.clip((zt-q[2])/(zt-zm),0,1));v_=float(np.clip((zm-q[2])/(zm-zh),0,1))
        cc=c0_+(c1_-c0_)*u_+(c2_-c1_)*v_
        f=(math.atan2(q[1]-cc[1],q[0]-cc[0])/(2*math.pi)*NP)%NP;a_=int(f)%NP;uu=f-int(f);b_=(a_+1)%NP
        low=float(np.clip((zm+.03*k-q[2])/(.06*k),0,1));low=low*low*(3-2*low)
        tt=float(np.clip((zt+.015*k-q[2])/(.05*k),0,1));tt=tt*tt*(3-2*tt)
        pan=np.zeros(W.shape[1])
        for c_,w in((a_,1-uu),(b_,uu)):
            pan[ix['Skirt%02da'%c_]]+=w*(1-low);pan[ix['Skirt%02db'%c_]]+=w*low
        W[i]=heat*(1-tt)+pan*tt
    for s in('Left','Right'):pass
    print('GOWN RING',len(gown_v),'verts',NP,'panels')
o4=np.argsort(-W,1)[:,4:];np.put_along_axis(W,o4,0,1);W/=W.sum(1,keepdims=True)
ob.vertex_groups.clear();gs=[ob.vertex_groups.new(name=P+n) for n in names]
for i in range(len(W)):
    for j in np.nonzero(W[i]>.002)[0]:gs[j].add([i],float(W[i,j]),'REPLACE')
if GR:
    # Inside the gown: a lining with real thickness and a closed hem, a ceiling under the waist, and
    # star-night leggings from hip to below the knee (the source model has no legs above the shin).
    import bmesh
    bpy.context.view_layer.objects.active=ob
    bm=bmesh.new();bm.from_mesh(ob.data);bm.verts.ensure_lookup_table();bm.normal_update();uvl=bm.loops.layers.uv.active;dl=bm.verts.layers.deform.verify()
    kind=bm.faces.layers.int.new('part')
    lined=[f for f in bm.faces if all(v.index in gown_v for v in f.verts) and max(v.co.z for v in f.verts)<zt]
    ls=set(lined)
    # a plain night-blue point of the gown's own print, for everything added underneath
    best=None
    for f in lined:
        for l in f.loops:
            u=l[uvl].uv;cpx=px[int(u[1]%1*(ih-1)),int(u[0]%1*(iw-1)),:3]
            sc=abs(cpx[2]-GR.get('blue',.22))+abs(cpx[0]-.03)+abs(cpx[1]-.05)
            if best is None or sc<best[0]:best=(sc,u.copy(),cpx.copy())
    duv=best[1];print('GOWN plain uv',duv,'rgb',best[2])
    # Match the existing lower legs and feet to the midnight leggings. Keep the original silhouette.
    if GR.get('night_boots'):
        boots=[f for f in bm.faces if all(v.index not in gown_v and zr_[v.index] < GR['armz'] for v in f.verts)]
        for f in boots:
            for l in f.loops:l[uvl].uv=duv
        print('GOWN night boots',len(boots))
    t_=GR.get('thick',.004)*k
    cen=lambda z_:Vector((*(c0_+(c1_-c0_)*float(np.clip((zt-z_)/(zt-zm),0,1))+(c2_-c1_)*float(np.clip((zm-z_)/(zm-zh),0,1))),z_))
    flip=sum(1 for f in lined if (f.calc_center_median()-cen(f.calc_center_median().z)).dot(f.normal)<0)>len(lined)/2
    nrm={v:(-v.normal if flip else v.normal).copy() for f in lined for v in f.verts};inner={}
    for v,nn in nrm.items():
        w=bm.verts.new(v.co-nn*t_);inner[v]=w
        for g,x_ in v[dl].items():w[dl][g]=x_
    for f in lined:
        g=bm.faces.new([inner[v] for v in f.verts][::-1]);g.smooth=True;g[kind]=1
        for l,u in zip(g.loops,[l[uvl].uv.copy() for l in f.loops][::-1]):l[uvl].uv=u
    rim=[e for e in {e for f in lined for e in f.edges} if sum(1 for f in e.link_faces if f in ls)==1]
    hi_rim=[e for e in rim if min(v.co.z for v in e.verts)>zm];lo_rim=[e for e in rim if e not in set(hi_rim)]
    for e in lo_rim:
        l0=[l for l in e.link_loops if l.face in ls][0];a_,b_=l0.vert,l0.link_loop_next.vert
        g=bm.faces.new((b_,a_,inner[a_],inner[b_]));g[kind]=1
        for l in g.loops:l[uvl].uv=duv
    def grp(v,ws):
        for bone,w in ws.items():v[dl][ob.vertex_groups[P+bone].index]=w
    def paint(fs,sm=True):
        for f in fs:
            f[kind]=2;f.smooth=sm
            for l in f.loops:l[uvl].uv=duv
    # ceiling: closes the lining under the waist
    top_c=bm.verts.new(Vector((c0_[0],c0_[1],zt-.02*k)));grp(top_c,{'Hips':1});fs=[]
    for e in hi_rim:
        a_,b_=inner[e.verts[0]],inner[e.verts[1]]
        f=bm.faces.new((a_,b_,top_c))
        if f.normal.z>0:f.normal_flip()
        f.normal_update()
        if f.normal.z>0:f.normal_flip()
        fs.append(f)
    paint(fs)
    SEG=14
    def loft(rings,caps=(True,True)):
        rows=[]
        for c_,ra,rb,ws in rings:
            row=[]
            for q in range(SEG):
                t=2*math.pi*q/SEG;v=bm.verts.new(Vector(c_)+Vector((math.cos(t)*ra,math.sin(t)*rb,0)));grp(v,ws);row.append(v)
            rows.append(row)
        fs=[]
        for r0,r1 in zip(rows,rows[1:]):
            for q in range(SEG):fs.append(bm.faces.new((r0[q],r0[(q+1)%SEG],r1[(q+1)%SEG],r1[q])))
        if caps[0]:fs.append(bm.faces.new(rows[0][::-1]))
        if caps[1]:fs.append(bm.faces.new(rows[-1]))
        paint(fs);bmesh.ops.recalc_face_normals(bm,faces=fs)
    L=GR['legs']
    for side in('Left','Right'):
        h=J[side+'UpLeg'];kn=J[side+'Leg'];ft=J[side+'Foot'];rows=[]
        r0,r1,r2=L['hip']*k,L['knee']*k,L['shin']*k
        for q,(u_,rr) in enumerate(((-.10,.55),(-.04,.9),(.06,1.0),(.3,.94),(.6,.86),(.85,.80))):
            rows.append((h.lerp(kn,u_),r0*rr if u_<.06 else r0+(r1-r0)*u_,r0*rr if u_<.06 else r0+(r1-r0)*u_,{side+'UpLeg':1}))
        rows.append((kn,r1,r1,{side+'UpLeg':.5,side+'Leg':.5}))
        e_=L['below']
        rows.append((kn.lerp(ft,e_*.5),(r1+r2)/2,(r1+r2)/2,{side+'Leg':1}));rows.append((kn.lerp(ft,e_),r2,r2,{side+'Leg':1}));rows.append((kn.lerp(ft,e_+.03),r2*.8,r2*.8,{side+'Leg':1}))
        loft(rows)
    hc=(J['LeftUpLeg']+J['RightUpLeg'])/2;px_,py_=L['pelvis'][0]*k,L['pelvis'][1]*k
    loft([(hc+Vector((0,0,dz*k)),px_*s_,py_*s_,{'Hips':1}) for dz,s_ in((.075,.55),(.06,.85),(.03,1.0),(0,1.0),(-.03,.9),(-.055,.6),(-.07,.25))])
    print('GOWN lining',len(lined),'faces, hem',len(lo_rim),'ceiling',len(hi_rim));bm.to_mesh(ob.data);bm.free()
bpy.ops.object.select_all(action='DESELECT');ob.select_set(True);bpy.context.view_layer.objects.active=ob
if spec.get('smooth_normals'):
    if ob.data.has_custom_normals:bpy.ops.mesh.customdata_custom_splitnormals_clear();print('smooth normals')
    for e in ob.data.edges:e.use_edge_sharp=False
mat=bpy.data.materials.new('body');mat.use_nodes=True;nt=mat.node_tree;bs=nt.nodes['Principled BSDF'];bs.inputs['Roughness'].default_value=.85;bs.inputs['Metallic'].default_value=0
t=nt.nodes.new('ShaderNodeTexImage');t.image=im;nt.links.new(t.outputs[0],bs.inputs['Base Color'])
ob.data.materials.clear();ob.data.materials.append(mat);ob.name='Body'
for p in ob.data.polygons:p.use_smooth=True
bpy.ops.export_scene.gltf(filepath=out,export_format='GLB',export_image_format='JPEG',export_image_quality=92,export_animations=False,export_yup=True,export_skins=True)
print('RIGGED',len(co),'verts',len(names),'bones','height',S)