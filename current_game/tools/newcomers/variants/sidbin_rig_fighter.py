
# COPY of variants/arts_bro_robe_rig_fighter.py for sidbin: the "robe" block makes his long coat below the belt hinged panels (newcomers/sidbin/coat.gd).
# "robe": the hanging robe below the belt becomes hinged two-bone panels (Skirt00a/b...) that
# newcomers/arts_bro/robe.gd swings clear of the legs and lays on the floor, and gets a lining.
# blender -b -P arts_bro_robe_rig_fighter.py -- <spec.json> <source dir> <out.glb>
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
RB=spec.get('robe')
if RB:
    import math
    N_=RB['count'];rc=RB.get('centre',[0,0])
    def ring_(zr,r_):return [conv((rc[0]+math.cos(2*math.pi*i/N_)*r_[0],rc[1]+math.sin(2*math.pi*i/N_)*r_[1],zr)) for i in range(N_)]
    A0,A1,A2=ring_(RB['top'],RB['r_top']),ring_(RB['mid'],RB['r_mid']),ring_(RB['hem'],RB['r_hem'])
    for i in range(N_):
        n='Skirt%02d'%i;J[n+'a']=A0[i];J[n+'b']=A1[i];J[n+'tip']=A2[i];chain.append((n+'a','Hips',n+'b'));chain.append((n+'b',n+'a',n+'tip'))
arm=bpy.data.objects.new('Armature',bpy.data.armatures.new('Armature'));bpy.context.scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active=arm;bpy.ops.object.mode_set(mode='EDIT')
P='mixamorig_'
for n,par,tail in chain:
    b=arm.data.edit_bones.new(P+n);b.head=J[n];b.tail=J[tail]
    if par:b.parent=arm.data.edit_bones[P+par]
bpy.ops.object.mode_set(mode='OBJECT')
bpy.ops.object.select_all(action='DESELECT');ob.select_set(True);arm.select_set(True);bpy.context.view_layer.objects.active=arm
bpy.ops.object.parent_set(type='ARMATURE_NAME' if 'cloak' in spec else 'ARMATURE_AUTO') # cloak rigs do not use heat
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
# ---- ADDED for cloaked bodies: weights come from landmarks and mesh connectivity instead of bone heat ----
def cloak(c):
    global W
    p=np.stack([x,y,z],1);n=len(p);ax=abs(x);left=x>=0;q=np.stack([ax,y,z],1)
    E=np.array([e.vertices for e in ob.data.edges]);R=lambda n_:np.array(spec['joints'][n_],float)
    nb=[[] for _ in range(n)]
    for i,j in E:nb[i].append(j);nb[j].append(i)
    def flood(seed,ok):
        s=set(np.where(seed&ok)[0]);st=list(s)
        while st:
            for j in nb[st.pop()]:
                if ok[j] and j not in s:s.add(j);st.append(j)
        m=np.zeros(n,bool);m[list(s)]=True;return m
    comp=-np.ones(n,int);k_=0
    for i in range(n):
        if comp[i]<0:
            o=np.zeros(n,bool);o[i]=True;comp[flood(o,np.ones(n,bool))]=k_;k_+=1
    size=np.bincount(comp)
    Sh,El,Wr,Ti=R('L_Arm'),R('L_ForeArm'),R('L_Hand'),R('L_HandTip');Up,Kn,An,To,Tt=R('L_UpLeg'),R('L_Leg'),R('L_Foot'),R('L_ToeBase'),R('L_ToeTip')
    U=lambda v:v/np.linalg.norm(v)
    def seg(a,b):
        d=b-a;t=np.clip((q-a)@d/(d@d),0,1);return np.linalg.norm(q-(a+t[:,None]*d),axis=1)
    # limb tubes: grown along mesh edges from the hand and the boot, kept inside a radius of the bone
    da=np.minimum(np.minimum(seg(Sh,El),seg(El,Wr)),seg(Wr,Ti));along=(q-Sh)@U(El-Sh)
    far=(q-El)@U(Wr-El)>0
    armv=flood(far&(ax>El[0])&(da<.09),(da<c['arm_r'])&(along>c['arm_from']))
    lx=np.interp(-z,[-Up[2],-Kn[2],-An[2]],[Up[0],Kn[0],An[0]]);ly=np.interp(-z,[-Up[2],-Kn[2],-An[2]],[Up[1],Kn[1],An[1]])
    el=((ax-lx)/c['leg_r'][0])**2+((y-ly)/c['leg_r'][1])**2<1
    legv=flood((z<-.47)|(el&(z<-.27)&(z>-.33)), # trouser legs may be a separate shell from the boots
        ((z<c['boot_top'])|el)&(z<c['leg_top']))
    cx,cy,rx,ry,ct=c['pelvis'];core=(((x-cx)/rx)**2+((y-cy)/ry)**2<1)&(z<ct)&(z>=c['leg_top']-.03)&~legv
    names_={n_:i for i,n_ in enumerate(names)};O=np.zeros((n,len(names)))
    side=lambda b:np.where(left,names_['Left'+b],names_['Right'+b]);ids=np.arange(n)
    # spine column by height
    col=['Hips','Spine','Spine1','Spine2','Neck'];jz=[R(b)[2] for b in col]+[R('Head')[2]]
    mid=[(jz[i]+jz[i+1])/2 for i in range(5)]
    base=np.stack([np.interp(z,mid,np.eye(5)[i]) for i in range(5)],1)
    for i,b in enumerate(col):O[:,names_[b]]=base[:,i]
    if 'back_z' in c: # hanging back cloth leaves the bending spine early and settles on the hips
        m=(y>c['back_z'][2])&~armv&~legv&~core;t=ss(c['back_z'][0],c['back_z'][1],z)*m
        O*=(1-t)[:,None];O[:,names_['Hips']]+=t
    # shoulders and everything draped over the upper arm; cloth hanging below or behind lets go of the arm
    sw=ss(.02,.09,ax)*ss(.19,.25,z)*.6*(1-ss(.30,.34,z));O*=(1-sw)[:,None];O[ids,side('Shoulder')]+=sw
    up=U(np.cross(U(El-Sh),[0,1,0]));up=up if up[2]>0 else -up;h=(q-Sh)@up
    aw=ss(*c['shoulder'],along);tube=armv
    aw=np.where(tube,aw,aw*(1-ss(*c['drape_r'],da))*ss(*c['under'],h))
    fo=ss(-c['elbow'],c['elbow'],(q-El)@U(U(Wr-El)+U(El-Sh)));ha=ss(-.014,.014,(q-Wr)@U(Ti-Wr))
    fo=np.where(tube,fo,0);ha=np.where(tube,ha,0)
    O*=(1-aw)[:,None];O[ids,side('Arm')]+=aw*(1-fo);O[ids,side('ForeArm')]+=aw*fo*(1-ha);O[ids,side('Hand')]+=aw*fo*ha
    # legs and trousers
    hip=ss(c['hip'][1],c['hip'][0],z);kn=ss(Kn[2]+c['knee'],Kn[2]-c['knee'],z);an=ss(An[2]+.022,An[2]-.022,z)
    toe=ss(-.015,.015,(q-To)@U(Tt-To))*an
    def legs(m,t,kn_,an_,toe_,sp):
        O[m]*=(1-t)[m][:,None]
        for s_,g in(('Left',sp),('Right',1-sp)):
            for b,w in(('UpLeg',1-kn_),('Leg',kn_*(1-an_)),('Foot',kn_*an_*(1-toe_)),('ToeBase',kn_*an_*toe_)):O[m,names_[s_+b]]+=(t*g*w)[m]
    zero=np.zeros(n);legs(legv,hip,kn,an,toe,left*1.);legs(core,hip,zero,zero,zero,ss(-.02,.02,x))
    # hanging cloth: front follows the thigh, back mostly stays; below the knee it partly follows the shin
    hang=~legv&~core&~armv&(z<c['hem'][0]);f=c['front']+(c['back']-c['front'])*ss(*c['fb'],y)
    legs(hang,ss(c['hem'][0],c['hem'][1],z)*f*(1-aw),ss(Kn[2]+.07,Kn[2]-.12,z)*c.get('shin',.6),zero,zero,ss(-c['split'],c['split'],x))
    # head: everything above the line, except a standing collar
    big=comp==np.argmax(size)
    if c.get('collar'):hd=(~big&(z>c['head'])&np.isin(comp,np.where([p[comp==i,2].min()>c['head']-.01 for i in range(k_)])[0]))|flood(big&(z>c['collar'])&(ax<.045),big&(z>c['head']))
    else:hd=z>c['head']
    O[hd]=0;O[hd,names_['Head']]=1
    pin=hd.copy()
    for _ in range(c.get('smooth',4)):
        acc=np.zeros_like(O);deg=np.zeros(n);np.add.at(acc,E[:,0],O[E[:,1]]);np.add.at(acc,E[:,1],O[E[:,0]]);np.add.at(deg,E.ravel(),1)
        N=.5*O+.5*acc/np.maximum(deg,1)[:,None];N[pin]=O[pin];O=N
    global robev
    robev=np.zeros(n,bool)
    if RB:
        # hanging cloth below the belt leaves the legs and hangs from the panels instead
        cloth=~legv&~core&~armv&(z<RB['top']+RB.get('seam',.012)+.005)&(ax<RB.get('reach',.2))
        rad=np.hypot((x-rc[0])/RB['r_mid'][0],(y-rc[1])/RB['r_mid'][1])
        share=ss(RB['top']+RB.get('seam',.012),RB['top']-RB.get('seam',.012),z)*ss(*RB.get('inner',[.45,.75]),rad)*cloth
        low=ss(RB['mid']+RB.get('hinge',.03),RB['mid']-RB.get('hinge',.03),z)
        f=(np.arctan2((y-rc[1])/RB['r_mid'][1],(x-rc[0])/RB['r_mid'][0])/(2*np.pi)*N_)%N_;a_=f.astype(int)%N_;u=f-np.floor(f);b_=(a_+1)%N_
        O*=(1-share)[:,None]
        for c_,w in((a_,1-u),(b_,u)):
            np.add.at(O,(ids,np.array([names_['Skirt%02da'%q] for q in c_])),share*w*(1-low))
            np.add.at(O,(ids,np.array([names_['Skirt%02db'%q] for q in c_])),share*w*low)
        robev=share>.02
        for _ in range(RB.get('smooth',2)):
            acc=np.zeros_like(O);deg=np.zeros(n);np.add.at(acc,E[:,0],O[E[:,1]]);np.add.at(acc,E[:,1],O[E[:,0]]);np.add.at(deg,E.ravel(),1)
            N=.5*O+.5*acc/np.maximum(deg,1)[:,None];N[~robev]=O[~robev];O=N
        print('ROBE',int(robev.sum()),'verts on',N_,'panels')
    # small loose parts (pouches, buckles, straps) move as one solid piece with the body under them
    solid=np.zeros(n,bool);keep=c.get('soft',[])
    for i in range(k_):
        m=comp==i
        if size[i]>c.get('solid_max',90) or any((p[m].mean(0)>=np.array(b[:3])).all() and (p[m].mean(0)<=np.array(b[3:])).all() for b in keep):continue
        solid|=m
    ref=np.where(~solid&(armv|legv|core|hd|big))[0]
    for i in np.unique(comp[solid]):
        m=comp==i;d=np.linalg.norm(p[ref][:,None]-p[m][None],axis=2).min(1);w=O[ref[np.argsort(d)[:6]]].mean(0);O[m]=w
    W=O;print('CLOTH parts',k_,'arm',armv.sum(),'leg',legv.sum(),'pelvis',core.sum(),'hang',hang.sum(),'head',hd.sum(),'solid',solid.sum())
    np.savez(os.path.splitext(out)[0]+'.labels.npz',l=armv*1+legv*2+core*3) if os.environ.get('RIG_LABELS') else None
if 'cloak' in spec:cloak(spec['cloak'])
for r in spec.get('rules',[]):
    m=np.ones(len(co),bool)
    if 'z' in r:m&=(z>=r['z'][0])&(z<=r['z'][1])
    if 'x' in r:m&=(x>=r['x'][0])&(x<=r['x'][1])
    if 'absx' in r:m&=(abs(x)>=r['absx'][0])&(abs(x)<=r['absx'][1])
    if 'y' in r:m&=(y>=r['y'][0])&(y<=r['y'][1])
    if 'lum' in r:m&=(lum>=r['lum'][0])&(lum<=r['lum'][1])
    if r['do']=='bone':
        W[m]=0;W[m,ix[r['bone']]]=1
    elif r['do']=='skirt':
        t=ss(r['z'][1],r['z'][0],z)*r.get('follow',.6);side=ss(-.045,.045,x)
        W[m]=0;W[m,ix['Hips']]=(1-t)[m];W[m,ix['LeftUpLeg']]=(t*side)[m];W[m,ix['RightUpLeg']]=(t*(1-side))[m]
    elif r['do']=='forbid':
        for b in r['bones']:W[m,ix[b]]=0
    print('RULE',r['do'],int(m.sum()))
for i in np.where(W.sum(1)<1e-4)[0]:W[i]=near(co[i])
o4=np.argsort(-W,1)[:,4:];np.put_along_axis(W,o4,0,1);W/=W.sum(1,keepdims=True)
ob.vertex_groups.clear();gs=[ob.vertex_groups.new(name=P+n) for n in names]
for i in range(len(W)):
    for j in np.nonzero(W[i]>.002)[0]:gs[j].add([i],float(W[i,j]),'REPLACE')
if RB and RB.get('lining',True):
    # the inside of the robe: a lifted hem must not show a hollow model
    import bmesh
    bm=bmesh.new();bm.from_mesh(ob.data);kind=bm.faces.layers.int.new('lining');bm.verts.ensure_lookup_table();bm.normal_update();uvl=bm.loops.layers.uv.active;dl=bm.verts.layers.deform.verify()
    lin=spec['cloak']['head'] if RB.get('line_all') else None
    fs=[f_ for f_ in bm.faces if (all(robev[v.index] for v in f_.verts) if lin is None else max(z[v.index] for v in f_.verts)<lin)]
    new={};t_=RB.get('thick',.002)*k
    for f_ in fs:
        for v in f_.verts:
            if v not in new:
                w_=bm.verts.new(v.co-v.normal*t_)
                for g,x_ in v[dl].items():w_[dl][g]=x_
                new[v]=w_
    for f_ in fs:
        g=bm.faces.new([new[v] for v in f_.verts][::-1]);g.smooth=True
        g[kind]=1
        for l,u_ in zip(g.loops,[l[uvl].uv.copy() for l in f_.loops][::-1]):l[uvl].uv=u_
    print('LINING',len(fs),'faces');bm.to_mesh(ob.data);bm.free()
bpy.ops.object.select_all(action='DESELECT');ob.select_set(True);bpy.context.view_layer.objects.active=ob
if spec.get('smooth_normals') and ob.data.has_custom_normals:bpy.ops.mesh.customdata_custom_splitnormals_clear();print('SMOOTH normals cleared')
if spec.get('smooth_normals'):
    for e in ob.data.edges:e.use_edge_sharp=False
mat=bpy.data.materials.new('body');mat.use_nodes=True;nt=mat.node_tree;bs=nt.nodes['Principled BSDF'];bs.inputs['Roughness'].default_value=.85;bs.inputs['Metallic'].default_value=0
t=nt.nodes.new('ShaderNodeTexImage');t.image=im;nt.links.new(t.outputs[0],bs.inputs['Base Color'])
ob.data.materials.clear();ob.data.materials.append(mat);ob.name='Body'
for p in ob.data.polygons:p.use_smooth=True
if RB and RB.get('lining',True):
    # the lining is its own dark cloth: lights that should be blocked by the robe do not pick it out
    m_=bpy.data.materials.new('robe_lining');m_.use_nodes=True;b_=m_.node_tree.nodes['Principled BSDF'];b_.inputs['Base Color'].default_value=tuple(RB.get('lining_colour',[.012,.011,.016]))+(1,);b_.inputs['Roughness'].default_value=1.0;b_.inputs['Metallic'].default_value=0
    ob.data.materials.append(m_)
    for p_,q in zip(ob.data.polygons,[a_.value for a_ in ob.data.attributes['lining'].data]):p_.material_index=q
bpy.ops.export_scene.gltf(filepath=out,export_format='GLB',export_image_format='JPEG',export_image_quality=92,export_animations=False,export_yup=True,export_skins=True)
print('RIGGED',len(co),'verts',len(names),'bones','height',S)
