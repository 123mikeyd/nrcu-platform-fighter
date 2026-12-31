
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
# "ring": a skirt as hinged panels. Finds the mesh piece nearest `seed`, measures it at three heights
# and makes `count` two-bone chains (Skirt00a/b...) that newcomers/skirt.gd swings clear of the legs.
R=spec.get('ring');ringv=None
if R:
    import math
    nv=len(ob.data.vertices);C=np.array([v.co for v in ob.data.vertices]);nb=[[] for _ in range(nv)]
    for e in ob.data.edges:
        a,b=e.vertices;nb[a].append(b);nb[b].append(a)
    first=int(np.argmin(np.linalg.norm(C-np.array(conv(R['seed'])),axis=1)));ringv={first};todo=[first]
    while todo:
        for w in nb[todo.pop()]:
            if w not in ringv:ringv.add(w);todo.append(w)
    P0=C[sorted(ringv)];dark=None
    def level(zr):
        z=(zr-lo)*k;band=P0[abs(P0[:,2]-z)<.028*k];c=np.array([(band[:,0].min()+band[:,0].max())/2,(band[:,1].min()+band[:,1].max())/2]);out=[]
        for i in range(R['count']):
            t=2*math.pi*i/R['count'];d=np.array([math.cos(t),math.sin(t)]);q=band[:,:2]-c;ang=np.arccos(np.clip((q@d)/np.maximum(np.linalg.norm(q,axis=1),1e-6),-1,1));near_=np.argsort(ang)[:4]
            r_=np.linalg.norm(q[near_],axis=1).mean();out.append(Vector((c[0]+d[0]*r_,c[1]+d[1]*r_,z)))
        return out
    A0,A1,A2=level(R['top']),level(R['mid']),level(R['hem'])
    for i in range(R['count']):
        n='Skirt%02d'%i
        J[n+'a']=A0[i];J[n+'b']=A1[i];J[n+'tip']=A2[i];chain.append((n+'a','Hips',n+'b'));chain.append((n+'b',n+'a',n+'tip'))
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
if R:
    zt,zm=(R['top']-lo)*k,(R['mid']-lo)*k;cx=sum(p.x for p in A0)/len(A0);cy=sum(p.y for p in A0)/len(A0);N_=R['count']
    for i in sorted(ringv):
        q=co[i];W[i]=0
        if q[2]>=zt:W[i,ix['Hips']]=1;continue
        f=(math.atan2(q[1]-cy,q[0]-cx)/(2*math.pi)*N_)%N_;a=int(f)%N_;u=f-int(f);b=(a+1)%N_;low=float(np.clip((zm+.012*k-q[2])/(.024*k),0,1))
        for c_,w in((a,1-u),(b,u)):
            W[i,ix['Skirt%02da'%c_]]+=w*(1-low);W[i,ix['Skirt%02db'%c_]]+=w*low
    print('RING',len(ringv),'verts',N_,'panels')
o4=np.argsort(-W,1)[:,4:];np.put_along_axis(W,o4,0,1);W/=W.sum(1,keepdims=True)
ob.vertex_groups.clear();gs=[ob.vertex_groups.new(name=P+n) for n in names]
for i in range(len(W)):
    for j in np.nonzero(W[i]>.002)[0]:gs[j].add([i],float(W[i,j]),'REPLACE')
if R:
    # Inside of the skirt, and shorts beneath it: a lifted skirt must not show a hollow model.
    import bmesh
    bpy.context.view_layer.objects.active=ob
    bm=bmesh.new();bm.from_mesh(ob.data);bm.verts.ensure_lookup_table();bm.normal_update();uvl=bm.loops.layers.uv.active;dl=bm.verts.layers.deform.verify()
    skirt=[f for f in bm.faces if all(v.index in ringv for v in f.verts)]
    hem=[f for f in skirt if max(v.co.z for v in f.verts)<(R['top']-lo)*k];duv=hem[0].loops[0][uvl].uv.copy()
    gi={n:ob.vertex_groups[P+n].index for n in('Hips','LeftUpLeg','RightUpLeg')}
    def copyfaces(fs,off,flip,uv_):
        new={}
        for f in fs:
            for v in f.verts:
                if v not in new:
                    w=bm.verts.new(v.co+v.normal*off)
                    for g,x in v[dl].items():w[dl][g]=x
                    new[v]=w
        for f in fs:
            vs=[new[v] for v in f.verts];g=bm.faces.new(vs[::-1] if flip else vs);g.smooth=True
            src_=[l[uvl].uv.copy() for l in f.loops]
            for l,u in zip(g.loops,src_[::-1] if flip else src_):l[uvl].uv=u if uv_ is None else uv_
    # Real cloth thickness: outer face out, lining in, and a closed hem.
    t_=R.get('thick',.0025)*k
    rim=[e for e in {e for f in skirt for e in f.edges} if sum(1 for f in e.link_faces if f in set(skirt))==1 and max(v.co.z for v in e.verts)<(R['mid']-lo)*k]
    nrm={v:v.normal.copy() for f in skirt for v in f.verts};inner={}
    for v,nn in nrm.items():
        w=bm.verts.new(v.co-nn*t_*.6);inner[v]=w
        for g,x in v[dl].items():w[dl][g]=x
    for v,nn in nrm.items():v.co+=nn*t_*.4
    for f in skirt:
        g=bm.faces.new([inner[v] for v in f.verts][::-1]);g.smooth=True
        for l,u in zip(g.loops,[l[uvl].uv.copy() for l in f.loops][::-1]):l[uvl].uv=u
    for e in rim:
        l0=[l for l in e.link_loops if l.face in set(skirt)][0];a,b=l0.vert,l0.link_loop_next.vert
        g=bm.faces.new((b,a,inner[a],inner[b]))
        for l in g.loops:l[uvl].uv=duv
    # Mecha hips. Rigid parts only: pelvis on Hips, ball joints and thigh shells on the leg bones.
    kind=bm.faces.layers.int.new('mecha');M=R['mecha'];cut=(M['cut']-lo)*k;SEG=20
    def grp(v,bone):v[dl][ob.vertex_groups[P+bone].index]=1
    def done(f,kd,sm=False):
        f[kind]=kd;f.smooth=sm
        for l in f.loops:l[uvl].uv=duv
    def loft(rings,bone,kd,axis='z',caps=(True,True),sm=False,power=1.0,arc=None):
        rows=[]
        for c,a,b in rings:
            row=[]
            for q in range(SEG):
                t=2*math.pi*q/SEG;x_,y_=math.cos(t),math.sin(t);x_=math.copysign(abs(x_)**power,x_);y_=math.copysign(abs(y_)**power,y_)
                o_=Vector((x_*a,y_*b,0)) if axis=='z' else Vector((0,x_*a,y_*b))
                v=bm.verts.new(Vector(c)+o_);grp(v,bone);row.append(v)
            rows.append(row)
        fs=[]
        for r0,r1 in zip(rows,rows[1:]):
            for q in range(SEG):
                if arc and q not in arc:continue
                fs.append(bm.faces.new((r0[q],r0[(q+1)%SEG],r1[(q+1)%SEG],r1[q])))
        if caps[0]:fs.append(bm.faces.new(rows[0][::-1]))
        if caps[1]:fs.append(bm.faces.new(rows[-1]))
        for f in fs:done(f,kd,sm)
        bmesh.ops.recalc_face_normals(bm,faces=fs)
    # remove the leg skin the shells replace
    for side in('Left','Right'):
        isl={int(np.argmin(np.linalg.norm(C-np.array(conv((M['leg'][0]*(1 if side=='Left' else -1),M['leg'][1],M['leg'][2]))),axis=1)))};todo=list(isl)
        while todo:
            for w in nb[todo.pop()]:
                if w not in isl:isl.add(w);todo.append(w)
        fs=[f for f in bm.faces if all(v.index in isl and v.index>=0 for v in f.verts)]
        L=C[sorted(isl)]
        def at(zr):
            z=(zr-lo)*k;q=L[abs(L[:,2]-z)<.022*k];return Vector(((q[:,0].min()+q[:,0].max())/2,(q[:,1].min()+q[:,1].max())/2,z)),(q[:,0].max()-q[:,0].min())/2,(q[:,1].max()-q[:,1].min())/2
        geom=fs+list({e for f in fs for e in f.edges})+list({v for f in fs for v in f.verts})
        bmesh.ops.bisect_plane(bm,geom=geom,dist=1e-6,plane_co=(0,0,cut+.012*k),plane_no=(0,0,1),clear_outer=True)
        leg=side+'UpLeg';h=J[leg];sx=1 if side=='Left' else -1;B_=M['ball']*k
        c0,a0,b0=at(M['cut']);c1,a1,b1=at((M['cut']+M['top'])/2);g_=.0028*k
        # ball joint
        ball=[(h+Vector((0,0,-B_*math.cos(math.pi*q/10))),max(1e-5,B_*math.sin(math.pi*q/10)),max(1e-5,B_*math.sin(math.pi*q/10))) for q in range(1,10)]
        loft(ball,leg,1,sm=True)
        for deg,wd,kd,gr in((38,7,2,1.05),(58,2.5,3,1.035)):
            ring_=[(h+Vector((0,0,B_*m2*math.sin(math.radians(deg+e_)))),B_*m2*math.cos(math.radians(deg+e_)),B_*m2*math.cos(math.radians(deg+e_))) for e_,m2 in((-wd,1.0),(-wd*.8,gr),(wd*.8,gr),(wd,1.0))]
            loft(ring_,leg,kd,caps=(False,False))
        zt=(M['top']-lo)*k;ct=Vector((h.x,h.y,zt));rt=B_*1.06
        mid_=c1.copy();mid_.z=(cut+zt)/2
        # thigh shell: dark sleeve, pale armour band, glowing seams
        loft([(ct,rt*.90,rt*.90),(ct-Vector((0,0,.004*k)),rt,rt),(mid_,max(a1,rt*.95)+g_,max(b1,rt*.95)+g_),(c0+Vector((0,0,.006*k)),a0+g_,b0+g_),(c0,a0+g_*.4,b0+g_*.4)],leg,1,caps=(False,True))
        for z_,dz,kd,gr in((.62,.0105,2,1.25),(.30,.0025,3,1.15)):
            zc=cut+(zt-cut)*z_;u=(zc-cut)/(mid_.z-cut);cc=c0.lerp(mid_,min(u,1)) if u<=1 else mid_.lerp(ct,u-1)
            ra=(a0+(max(a1,rt*.95)-a0)*min(u,1))+g_*gr;rb=(b0+(max(b1,rt*.95)-b0)*min(u,1))+g_*gr;d_=Vector((0,0,dz*k));cc.z=zc
            loft([(cc-d_,ra*.94,rb*.94),(cc-d_*.7,ra,rb),(cc+d_*.7,ra,rb),(cc+d_,ra*.94,rb*.94)],leg,kd,caps=(False,False))
        # hip disc on the outside
        ox=h.x+sx*B_*.80
        for r_,t0,t1,kd in((.030,0,.010,2),(.021,.010,.012,3),(.014,.012,.015,1)):
            loft([((ox+sx*t0*k,h.y,h.z),r_*k,r_*k),((ox+sx*t1*k,h.y,h.z),r_*k*.94,r_*k*.94)],leg,kd,axis='x',caps=(False,True))
    z_=lambda q:(q-lo)*k;hy=J['LeftUpLeg'].y;V_=lambda y,q:Vector((0,hy+y*k,z_(q)))
    # pelvis: waist collar, hull between the joints, flat keel
    loft([(V_(.002,.096),.060*k,.046*k),(V_(.002,.062),.066*k,.052*k),(V_(.002,.034),.070*k,.057*k),(V_(.002,.010),.052*k,.056*k),(V_(.002,-.018),.026*k,.050*k),(V_(.002,-.040),.016*k,.038*k),(V_(.002,-.052),.012*k,.022*k)],'Hips',1,power=.85)
    loft([(V_(.002,.060),.069*k,.055*k),(V_(.002,.056),.072*k,.058*k),(V_(.002,.040),.074*k,.061*k),(V_(.002,.036),.071*k,.058*k)],'Hips',2,caps=(False,False),power=.85)
    loft([(V_(.002,.050),.0745*k,.0605*k),(V_(.002,.046),.0752*k,.0615*k)],'Hips',3,caps=(False,False),power=.85)
    # front and back plates
    for sy in(-1,1):
        w0=[(.030,.030,.060),(.024,.004,.061),(.010,-.020,.055)]
        vs=[[bm.verts.new(V_(.002+sy*d_,q)+Vector((x_*k,0,0))) for x_ in(-w_,w_)] for w_,q,d_ in w0];bk=[[bm.verts.new(v.co-Vector((0,sy*.010*k,0))) for v in r_] for r_ in vs];fs=[]
        for v in [v for r_ in vs+bk for v in r_]:grp(v,'Hips')
        for q in range(2):
            fs.append(bm.faces.new((vs[q][0],vs[q][1],vs[q+1][1],vs[q+1][0])))
            for e_ in(0,1):fs.append(bm.faces.new((vs[q][e_],vs[q+1][e_],bk[q+1][e_],bk[q][e_])))
        fs+=[bm.faces.new((vs[0][0],vs[0][1],bk[0][1],bk[0][0])),bm.faces.new((vs[2][0],vs[2][1],bk[2][1],bk[2][0]))]
        for f in fs:done(f,2)
        cg=V_(.002,.0);
        bmesh.ops.recalc_face_normals(bm,faces=fs)
        for f in fs:
            m_=f.calc_center_median();ctr=Vector((0,hy+.002*k+sy*.050*k,z_(.006)))
            if (m_-ctr).dot(f.normal)<0:f.normal_flip()
    HPH=R.get('headphones')
    if HPH:
        # One white band and two quiet dark cups, fitted to the hair by ray casts. Replaces every loose
        # accessory piece that lies wholly above `above`.
        from mathutils.bvhtree import BVHTree
        small=set();seen_=set();gone=set();above=(HPH['above']-lo)*k
        for v0 in range(nv):
            if v0 in seen_ or C[v0][2]<(HPH['fit']-lo)*k:continue
            isl={v0};todo=[v0]
            while todo:
                for w in nb[todo.pop()]:
                    if w not in isl:isl.add(w);todo.append(w)
            seen_|=isl
            if C[sorted(isl)][:,2].min()>above:gone|=isl
            elif len(isl)<60:small|=isl
        gf=[f for f in bm.faces if any(0<=v.index<nv and v.index in gone and (v.co-Vector(C[v.index])).length<1e-4 for v in f.verts)]
        # tops of loose strands (some with scraps of the old hairband) that would cross the new band
        gf+=[f for f in bm.faces if f not in set(gf) and all(0<=v.index<nv and v.index in small for v in f.verts) and max(v.co.z for v in f.verts)>above+.03*k]
        bmesh.ops.delete(bm,geom=gf,context='FACES')
        zlim=(HPH['fit']-lo)*k;hf=[f for f in bm.faces if f[kind]==0 and min(v.co.z for v in f.verts)>zlim and not any(v.index in small for v in f.verts)]
        vm={};pts_=[];polys=[]
        for f in hf:
            for v in f.verts:
                if v not in vm:vm[v]=len(pts_);pts_.append(v.co.copy())
            polys.append([vm[v] for v in f.verts])
        tree=BVHTree.FromPolygons(pts_,polys)
        cz=(HPH['centre'][2]-lo)*k;cy_=HPH['centre'][1]*k;til=math.radians(HPH['tilt'])
        def fit(a_,off):
            # a_: 0 = her left ear, 90 = crown, 180 = right ear. off: along the band's width, metres
            t=math.radians(a_);fw=Vector((0,-math.cos(til),math.sin(til)));upv=Vector((0,math.sin(til),math.cos(til)))
            d=(Vector((math.cos(t),0,0))+upv*math.sin(t)).normalized();o=Vector((0,cy_,cz))+fw*off
            hit=tree.ray_cast(o+d*.6,-d);return (hit[0] if hit[0] else o+d*.15),d,fw
        N2=48;a0,a1=HPH['ends'];prof=[(-1,.15),(-.96,.72),(-.70,1.0),(-.34,1.12),(.34,1.12),(.70,1.0),(.96,.72),(1,.15)];rows=[]
        base=[]
        for q in range(N2+1):
            a_=a0+(a1-a0)*q/N2;w_=HPH['width']*k*.5*(.72+.28*math.sin(math.radians(a_))**1.5)
            r_=max((fit(a_,o_*w_)[0]-Vector((0,cy_,cz))).dot(fit(a_,0)[1]) for o_ in(-1,-.5,0,.5,1));base.append((a_,w_,r_))
        rs=[base[min(q,N2-q)][2] for q in range(N2+1)]   # her left side is the clean one; mirror it
        for _ in range(6):rs=[max(rs[q],(rs[max(q-1,0)]+rs[q]*2+rs[min(q+1,N2)])/4) for q in range(N2+1)]
        for (a_,w_,_r),r_ in zip(base,rs):
            _,d,fw=fit(a_,0);row=[]
            for o_,h_ in prof+[(1,-.6),(-1,-.6)]:
                v=bm.verts.new(Vector((0,cy_,cz))+fw*(o_*w_)+d*(r_+h_*HPH['thick']*k));grp(v,'Head');row.append(v)
            rows.append(row)
        fs=[];m_n=len(rows[0])
        for q in range(N2):
            for c_ in range(m_n):
                f=bm.faces.new((rows[q][c_],rows[q][(c_+1)%m_n],rows[q+1][(c_+1)%m_n],rows[q+1][c_]));mid_a=a0+(a1-a0)*(q+.5)/N2
                gloss=c_==4-1 or c_==4;on=any(x0<=mid_a<=x1 for x0,x1 in HPH['shine'])
                done(f,5 if (c_ in(2,3) and on) else 4,True);fs.append(f)
                for l in f.loops:
                    for q_ in(q,q+1):
                        if l.vert in rows[q_]:l[uvl].uv=(q_/N2,rows[q_].index(l.vert)/(m_n-1))
        for f in(bm.faces.new(rows[0]),bm.faces.new(rows[-1][::-1])):done(f,4);fs.append(f)
        bmesh.ops.recalc_face_normals(bm,faces=fs)
        # cups: flat dark ovals tucked against the hair at the band's ends
        for a_,sx in((a0,1),(a1,-1)):
            _,d,fw=fit(a_,0);r_=rs[0] if sx==1 else rs[-1]
            z0=(HPH['cup'][1]-lo)*k;y0=HPH['cup'][0]*k;hit=tree.ray_cast(Vector((sx*.6,y0,z0)),Vector((-sx,0,0)));x0=abs(hit[0].x) if hit[0] else .08*k
            for q in range(8):
                t=2*math.pi*q/8;h_=tree.ray_cast(Vector((sx*.6,y0+math.cos(t)*HPH['cup'][2]*k*.8,z0+math.sin(t)*HPH['cup'][3]*k*.8)),Vector((-sx,0,0)))
                if h_[0]:x0=max(x0,abs(h_[0].x)-.006*k)
            Y,Z,T=HPH['cup'][2]*k,HPH['cup'][3]*k,HPH['cup'][4]*k;at_x=lambda u:(sx*(x0+u*T),y0,z0)
            loft([(at_x(-1.2),Y*.9,Z*.9),(at_x(.35),Y,Z),(at_x(.8),Y*.93,Z*.93),(at_x(1),Y*.80,Z*.80)],'Head',6,axis='x',sm=True)
            loft([(at_x(1.0),Y*.62,Z*.62),(at_x(1.12),Y*.58,Z*.58)],'Head',7,axis='x',caps=(False,True))
        print('MECHA headphones: removed',len(gf),'faces')
    print('MECHA',sum(1 for f in bm.faces if f[kind]),'faces, rim',len(rim));bm.to_mesh(ob.data);bm.free()
bpy.ops.object.select_all(action='DESELECT');ob.select_set(True);bpy.context.view_layer.objects.active=ob
if spec.get('smooth_normals') and ob.data.has_custom_normals:bpy.ops.mesh.customdata_custom_splitnormals_clear();print('RING smooth normals')
if spec.get('smooth_normals'):
    for e in ob.data.edges:e.use_edge_sharp=False
mat=bpy.data.materials.new('body');mat.use_nodes=True;nt=mat.node_tree;bs=nt.nodes['Principled BSDF'];bs.inputs['Roughness'].default_value=.85;bs.inputs['Metallic'].default_value=0
t=nt.nodes.new('ShaderNodeTexImage');t.image=im;nt.links.new(t.outputs[0],bs.inputs['Base Color'])
ob.data.materials.clear();ob.data.materials.append(mat);ob.name='Body'
for p in ob.data.polygons:p.use_smooth=True
if R:
    for nm,col,met,rough,glow in(('mecha_dark',(.035,.040,.055,1),.75,.38,0),('mecha_plate',(.42,.47,.55,1),.6,.32,0),('mecha_glow',(.05,.5,.6,1),0,.4,2.0),('band_white',(.52,.55,.61,1),.05,.2,0),('band_shine',(1,1,1,1),0,.1,1.6),('cup_dark',(.012,.011,.013,1),.1,.5,0),('cup_face',(.035,.034,.04,1),.3,.3,0)):
        m_=bpy.data.materials.new(nm);m_.use_nodes=True;b_=m_.node_tree.nodes['Principled BSDF'];b_.inputs['Base Color'].default_value=col;b_.inputs['Metallic'].default_value=met;b_.inputs['Roughness'].default_value=rough
        if glow:b_.inputs['Emission Color'].default_value=(.36,.95,1,1) if nm=='mecha_glow' else (1,1,1,1);b_.inputs['Emission Strength'].default_value=glow
        ob.data.materials.append(m_)
    at_=ob.data.attributes['mecha'].data;idx=[a.value for a in at_]
    for p_,q in zip(ob.data.polygons,idx):
        p_.material_index=q
        if q in(1,2,3):p_.use_smooth=(q==1)
        elif q:p_.use_smooth=q in(4,5,6)
bpy.ops.export_scene.gltf(filepath=out,export_format='GLB',export_image_format='JPEG',export_image_quality=92,export_animations=False,export_yup=True,export_skins=True)
print('RIGGED',len(co),'verts',len(names),'bones','height',S)
