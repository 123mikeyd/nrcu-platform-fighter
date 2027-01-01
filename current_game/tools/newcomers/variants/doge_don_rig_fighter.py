# COPY of variants/sudonightwing_rig_fighter.py (the gottz tool plus comp / rigid / mirror) for doge_man and don_piedro.
# blender -b --factory-startup --python-exit-code 1 -P doge_don_rig_fighter.py -- <spec.json> <source dir> <out.glb>
# Builds a Mixamo-named skeleton from measured landmarks, skins the mesh and exports a GLB.
#
# ADDED here. Other versions of the tool silently ignore these keys and give a worse rig:
#   "yaw": degrees        turn the source about the vertical axis first (don_piedro is modelled facing +x: -90)
#   "height_at": raw z    "height" is measured from the floor to this raw height instead of the top of the mesh
#   "fill_holes": N       close open holes of up to N edges with flat patches, each coloured like the darkest point of its rim
#   "normal_map": true    use <source dir>/normal.png as the normal map
#   extra bones           {"heat": false} keeps a helper bone out of the automatic weights; rules place it
#   filters               "hue" "sat" "val" (colour under the vertex), "piece" ([min,max] vertices in the connected piece),
#                         "ball" [cx,cy,cz,rx,ry,rz]: inside that ellipsoid (a round head sitting between shoulder pads),
#                         "flood" {"seed":[x,y,z],"z":[a,b],...}: only what is joined to the seed inside that box (an arm
#                         from its hand); "outside": [floods]: everything except those; "not": {filters}: everything
#                         except that selection (white has no hue of its own, so "not blue" is {"not": {"hue":..,"sat":..}})
#   "sides": true         the rule is written for the left side and repeated mirrored for the right
#   rules                 "only"   keep just the listed bones
#                         "ramp"   blend along an axis: two "bones", or the weights already there toward one "bone"
#                         "pieces" every loose piece in the selection moves as one solid
#                         "ease"   cloth beside a stiff part ("source": a selection) takes the part's weights at the seam and
#                                  returns to its own over "reach" raw units of surface
#   forbid / only are remembered: smoothing and the nearest-bone fallback cannot put a forbidden bone back
#                         ("smooth" with "free": true lifts the forbids inside its selection: use it across an armpit)
#   "audit": {"arm": flood, "z": raw armpit height}   print how many vertices carry arm weights off the arms or body weights on them
#   "jaw": {...}          cut the mouth line open, add a dark inside and weight the lower jaw to the extra bone "Jaw"
#                         (line: the mouth line as raw points from the left corner to the front centre; box: the muzzle;
#                          chin: a point on the lower jaw; hinge: where the inside ends; fade: raw length over which the jaw takes hold)
import bpy,sys,json,os,math,heapq
import numpy as np
import bmesh
from mathutils import Vector,Matrix
from mathutils.kdtree import KDTree
spec=json.load(open(sys.argv[-3]));src=sys.argv[-2];out=sys.argv[-1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=os.path.join(src,'model.fbx'))
ms=[o for o in bpy.data.objects if o.type=='MESH']
bpy.ops.object.select_all(action='DESELECT')
for o in ms:o.select_set(True)
bpy.context.view_layer.objects.active=ms[0]
if len(ms)>1:bpy.ops.object.join()
ob=ms[0]
mw=ob.matrix_world.copy();ob.parent=None;ob.data.transform(mw);ob.matrix_world.identity()
if spec.get('yaw'):ob.data.transform(Matrix.Rotation(math.radians(spec['yaw']),4,'Z'));print('YAW',spec['yaw'])
S=spec['height'];lo=min(v.co.z for v in ob.data.vertices);hi=max(v.co.z for v in ob.data.vertices)
raw=hi-lo;k=S/(spec.get('height_at',hi)-lo)
print('SOURCE triangles',sum(len(p.vertices)-2 for p in ob.data.polygons),'verts',len(ob.data.vertices),'raw height',round(raw,4),'scale',round(k,5))
bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.remove_doubles(threshold=raw*1e-5);bpy.ops.object.mode_set(mode='OBJECT')
im=bpy.data.images.load(os.path.join(src,'albedo.png'));iw,ih=im.size;px=np.empty(iw*ih*4,np.float32);im.pixels.foreach_get(px);px=px.reshape(ih,iw,4)
tex=lambda u:px[int(u[1]%1*(ih-1)),int(u[0]%1*(iw-1)),:3]
me=ob.data
# ---------------- mesh repairs, in raw model units ----------------
if spec.get('fill_holes') or spec.get('jaw'):
    bm=bmesh.new();bm.from_mesh(me);uvl=bm.loops.layers.uv.active;tag=bm.verts.layers.int.new('jawtag');twin=bm.verts.layers.int.new('jawtwin')
    if spec.get('fill_holes'):
        be=[e for e in bm.edges if e.is_boundary];old=set(bm.faces)
        bmesh.ops.holes_fill(bm,edges=be,sides=int(spec['fill_holes']))
        new=[f for f in bm.faces if f not in old]
        new=bmesh.ops.triangulate(bm,faces=new)['faces'] if new else [];newset=set(new)
        for f in new:   # each patch triangle takes one flat colour: the darkest texel on its own rim (holes sit in creases)
            uv_=None;best=9.0
            for l in f.loops:
                for ol in l.vert.link_loops:
                    if ol.face not in newset:
                        c_=float(tex(ol[uvl].uv).mean())
                        if c_<best:best=c_;uv_=ol[uvl].uv.copy()
            for l in f.loops:l[uvl].uv=uv_ if uv_ is not None else (0,0)
            f.smooth=True
        print('FILL_HOLES open edges',len(be),'->',sum(1 for e in bm.edges if e.is_boundary),'new triangles',len(new))
    JW=spec.get('jaw')
    if JW:
        bm.verts.ensure_lookup_table()
        box=JW['box']   # [[x0,x1],[y0,y1],[z0,z1]]: the muzzle; nothing outside it is touched
        inbox=lambda v:all(box[a][0]<=v.co[a]<=box[a][1] for a in range(3))
        near_=lambda p:min((v for v in bm.verts if inbox(v)),key=lambda v:(v.co-Vector(p)).length)
        def elum(e):
            l=e.link_loops[0];a=l[uvl].uv;b=l.link_loop_next[uvl].uv
            return float(np.mean([tex(a.lerp(b,t)).mean() for t in(.1,.3,.5,.7,.9)]))
        def walk(a,b):     # the darkest connected line of edges from a to b: the painted mouth line
            dist={a:0.0};prev={};h=[(0.0,a.index,a)]
            while h:
                d,_,v=heapq.heappop(h)
                if v is b:break
                if d>dist[v]:continue
                for e in v.link_edges:
                    w=e.other_vert(v)
                    if not inbox(w):continue
                    c=d+e.calc_length()*(.03+elum(e)**2)
                    if c<dist.get(w,1e9):dist[w]=c;prev[w]=(v,e);heapq.heappush(h,(c,w.index,w))
            es=[];v=b
            while v is not a:v,e=prev[v];es.append(e)
            return es[::-1]
        if 'line' in JW:   # the mouth line, left corner to front centre, as raw points; mirrored for the right half
            half=[near_(p) for p in JW['line']];seq=half+[w for w in [near_((-v.co.x,v.co.y,v.co.z)) for v in half][::-1] if w is not half[-1]]
            edges=[]
            for a,b in zip(seq,seq[1:]):
                e=bm.edges.get((a,b))
                if e is None:
                    bmesh.ops.connect_verts(bm,verts=[a,b]);e=bm.edges.get((a,b))   # the line crosses a face: add the diagonal
                edges+=[e] if e is not None else walk(a,b)
            cl,cr=seq[0],seq[-1]
        else:
            cl=near_(JW['corner']);cr=near_((-JW['corner'][0],JW['corner'][1],JW['corner'][2]));fr=near_(JW['front'])
            edges=walk(cl,fr)+walk(fr,cr)
        line=[cl.co.copy()];v=cl
        for e in edges:v=e.other_vert(v);line.append(v.co.copy())
        print('JAW mouth line',len(line),'points:',' '.join('(%.4f,%.4f,%.4f)'%tuple(p) for p in line))
        bmesh.ops.split_edges(bm,edges=edges)
        bm.verts.ensure_lookup_table();bm.verts.index_update()
        ylim=min(cl.co.y,cr.co.y)-1e-5
        seed=near_(JW['chin']);low={seed};todo=[seed]
        while todo:
            for e in todo.pop().link_edges:
                for w in e.verts:
                    if w not in low and inbox(w) and w.co.y<ylim:low.add(w);todo.append(w)
        for v in low:v[tag]=4
        def at(p,want_low):
            c=[v for v in bm.verts if (v.co-p).length<1e-7 and ((v in low)==want_low)]
            if len(c)!=1:raise RuntimeError('JAW: mouth line did not split cleanly at %s (%d candidates)'%(tuple(p),len(c)))
            return c[0]
        ups=[at(p,False) for p in line[1:-1]];lows=[at(p,True) for p in line[1:-1]]
        # the darkest painted spot near the mouth colours the inside
        dark=min((l for f in bm.faces for l in f.loops if inbox(l.vert)),key=lambda l:tex(l[uvl].uv).mean())[uvl].uv.copy()
        hinge=Vector(JW['hinge']);inset=JW.get('inset',.6)
        def nv(p,t,tw=-1):
            v=bm.verts.new(p);v[tag]=t;v[twin]=tw;return v
        U=[nv(line[0],1)]+[nv(p,1) for p in line[1:-1]]+[nv(line[-1],1)]
        L=[U[0]]+[nv(p,2,q.index) for p,q in zip(line[1:-1],lows)]+[U[-1]]
        B=[U[0]]+[nv(Vector((p.x*inset,hinge.y,hinge.z)),3) for p in line[1:-1]]+[U[-1]]
        made=0
        for rim,up in((U,-1),(L,1)):
            for i in range(len(line)-1):
                vs=[]
                for v in(rim[i],rim[i+1],B[i+1],B[i]):
                    if v not in vs:vs.append(v)
                if len(vs)<3:continue
                f=bm.faces.new(vs);f.normal_update()
                if f.normal.z*up<0:f.normal_flip()
                f.smooth=True;made+=1
                for l in f.loops:l[uvl].uv=dark
        print('JAW lower-jaw verts',len(low),'lip pairs',len(lows),'inside faces',made,'dark texel',tuple(round(x,3) for x in dark),'rgb',tex(dark).round(3))
    bm.to_mesh(me);bm.free()
conv=lambda p:Vector((p[0]*k,p[1]*k,(p[2]-lo)*k))
for v in me.vertices:v.co=conv(v.co)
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
# optional extra bones: {"name","parent","head","tail"}; parents first. "sides": true makes Left<name> and Right<name>.
noheat=[]
for e in spec.get('extra',[]):
    for sd in(('Left','Right') if e.get('sides') else ('',)):
        n=sd+e['name'];par=e['parent'].replace('Left',sd) if sd else e['parent'];f=-1 if sd=='Right' else 1
        J[n]=conv((e['head'][0]*f,e['head'][1],e['head'][2]));J[n+'__tip']=conv((e['tail'][0]*f,e['tail'][1],e['tail'][2]));chain.append((n,par,n+'__tip'))
        if not e.get('heat',True):noheat.append(n)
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
W=np.zeros((len(me.vertices),len(names)))
for v in me.vertices:
    for g in v.groups:
        n=ob.vertex_groups[g.group].name[len(P):]
        if n in ix:W[v.index,ix[n]]=g.weight
bare=int((W.sum(1)<1e-4).sum());print('HEAT_UNWEIGHTED',bare,'of',len(W))
F=np.zeros(W.shape,bool)      # bones a vertex may never carry
for n in noheat:W[:,ix[n]]=0;F[:,ix[n]]=True
co=np.array([v.co for v in me.vertices])
A=np.array([J[c[0]] for c in chain]);T=np.array([J[c[2]] for c in chain])
def near(p,ban):
    d=T-A;t=np.clip(((p-A)*d).sum(1)/(d*d).sum(1),0,1);r=np.linalg.norm(p-(A+d*t[:,None]),axis=1);w=1/(r+.01)**5;w[ban]=0;return w/w.sum()
def fallback():
    for i in np.where(W.sum(1)<1e-4)[0]:W[i]=near(co[i],F[i])
fallback()
# colour under each vertex, for rules that separate cloth, fur and armour
rgb=np.zeros((len(co),3));cnt=np.zeros(len(co));uv=me.uv_layers.active.data
for l in me.loops:
    rgb[l.vertex_index]+=tex(uv[l.index].uv);cnt[l.vertex_index]+=1
rgb/=np.maximum(cnt,1)[:,None];lum=rgb.mean(1)
mx=rgb.max(1);mn=rgb.min(1);val=mx;sat=np.where(mx>1e-6,(mx-mn)/np.maximum(mx,1e-6),0);dl=np.maximum(mx-mn,1e-6)
hue=np.where(mx==rgb[:,0],((rgb[:,1]-rgb[:,2])/dl)%6,np.where(mx==rgb[:,1],(rgb[:,2]-rgb[:,0])/dl+2,(rgb[:,0]-rgb[:,1])/dl+4))/6
z=co[:,2]/k+lo;x=co[:,0]/k;y=co[:,1]/k
ss=lambda a,b,v:(lambda t:t*t*(3-2*t))(np.clip((v-a)/(b-a),0,1))
ED=np.array([e.vertices[:] for e in me.edges])
_p=list(range(len(co)))
def _f(a):
    while _p[a]!=a:_p[a]=_p[_p[a]];a=_p[a]
    return a
for a_,b_ in ED:_p[_f(a_)]=_f(b_)
_r=np.array([_f(i) for i in range(len(co))]);comp=np.bincount(_r,minlength=len(co))[_r]
print('PIECES',len(set(_r.tolist())),'largest',int(comp.max()))
NB=[[] for _ in range(len(co))]
for a_,b_ in ED:NB[a_].append(b_);NB[b_].append(a_)
def flood(f):   # the vertices joined to the seed without leaving the box: an arm from its hand, a leg from its foot
    box=np.ones(len(co),bool)
    for key,arr in(('x',x),('y',y),('z',z)):
        if key in f:box&=(arr>=f[key][0])&(arr<=f[key][1])
    seed=int(np.argmin(np.linalg.norm(np.c_[x,y,z]-np.array(f['seed']),axis=1)+(~box)*1e9))
    seen=np.zeros(len(co),bool);seen[seed]=True;todo=[seed]
    while todo:
        for w in NB[todo.pop()]:
            if box[w] and not seen[w]:seen[w]=True;todo.append(w)
    return seen
def mirror_flood(f):
    g=dict(f);g['seed']=[-f['seed'][0],f['seed'][1],f['seed'][2]]
    if 'x' in f:g['x']=[-f['x'][1],-f['x'][0]]
    return g
swap=lambda n:n.replace('Left','#').replace('Right','Left').replace('#','Right')
rules=[]
for r in spec.get('rules',[]):
    rules.append(r)
    if r.get('sides'):
        q=json.loads(json.dumps(r))
        if 'x' in q:q['x']=[-r['x'][1],-r['x'][0]]
        if 'bone' in q:q['bone']=swap(q['bone'])
        if 'bones' in q:q['bones']=[swap(b) for b in q['bones']]
        if 'mix' in q:q['mix']={swap(a_):b_ for a_,b_ in q['mix'].items()}
        if 'flood' in q:q['flood']=mirror_flood(q['flood'])
        if 'outside' in q:q['outside']=[mirror_flood(f) for f in q['outside']]
        rules.append(q)
kd=KDTree(len(co));[kd.insert(c,i) for i,c in enumerate(co)];kd.balance()
def select(r):
    m=np.ones(len(co),bool)
    if 'z' in r:m&=(z>=r['z'][0])&(z<=r['z'][1])
    if 'x' in r:m&=(x>=r['x'][0])&(x<=r['x'][1])
    if 'absx' in r:m&=(abs(x)>=r['absx'][0])&(abs(x)<=r['absx'][1])
    if 'y' in r:m&=(y>=r['y'][0])&(y<=r['y'][1])
    if 'lum' in r:m&=(lum>=r['lum'][0])&(lum<=r['lum'][1])
    if 'hue' in r:m&=(hue>=r['hue'][0])&(hue<=r['hue'][1])
    if 'sat' in r:m&=(sat>=r['sat'][0])&(sat<=r['sat'][1])
    if 'val' in r:m&=(val>=r['val'][0])&(val<=r['val'][1])
    for key in('comp','piece'):
        if key in r:m&=(comp>=r[key][0])&(comp<=r[key][1])
    if 'ball' in r:b_=r['ball'];m&=((x-b_[0])/b_[3])**2+((y-b_[1])/b_[4])**2+((z-b_[2])/b_[5])**2<=1
    if 'flood' in r:m&=flood(r['flood'])
    for f in r.get('outside',[]):m&=~flood(f)
    if 'not' in r:m&=~select(r['not'])
    return m
EL=np.linalg.norm(co[ED[:,0]]-co[ED[:,1]],axis=1)/k
NBL=[[] for _ in range(len(co))]
for (a_,b_),l_ in zip(ED,EL):NBL[a_].append((b_,l_));NBL[b_].append((a_,l_))
def spread(src,reach):   # distance over the surface from the nearest source vertex, and which one it is
    dist=np.full(len(co),1e9);who=np.full(len(co),-1);h=[]
    for i in np.where(src)[0]:dist[i]=0;who[i]=i;h.append((0.0,int(i)))
    heapq.heapify(h)
    while h:
        d,v=heapq.heappop(h)
        if d>dist[v] or d>reach:continue
        for w,l_ in NBL[v]:
            if d+l_<dist[w]:dist[w]=d+l_;who[w]=who[v];heapq.heappush(h,(d+l_,int(w)))
    return dist,who
for r in rules:
    m=select(r)
    if r['do']=='bone':
        W[m]=0;W[m,ix[r['bone']]]=1;F[m,ix[r['bone']]]=False
    elif r['do']=='skirt':
        t=ss(r['z'][1],r['z'][0],z)*r.get('follow',.6);side=ss(-.045,.045,x)
        W[m]=0;W[m,ix['Hips']]=(1-t)[m];W[m,ix['LeftUpLeg']]=(t*side)[m];W[m,ix['RightUpLeg']]=(t*(1-side))[m]
    elif r['do']=='forbid':
        for b in r['bones']:W[m,ix[b]]=0;F[m,ix[b]]=True
    elif r['do']=='only':
        keep=[ix[b] for b in r['bones']];drop=[i for i in range(len(names)) if i not in keep]
        for i in drop:W[m,i]=0;F[m,i]=True
    elif r['do']=='ramp':
        c_={'x':x,'y':y,'z':z,'absx':abs(x)}[r['axis']];t=(ss(r['from'],r['to'],c_)*r.get('max',1.0))[m]
        if 'bones' in r:
            a_,b_=[ix[b] for b in r['bones']];W[m]=0;W[m,a_]=1-t;W[m,b_]+=t;F[m,a_]=False;F[m,b_]=False
        else:
            b_=ix[r['bone']];W[m]/=np.maximum(W[m].sum(1,keepdims=True),1e-9);W[m]*=(1-t)[:,None];W[m,b_]+=t;F[m,b_]=False
    elif r['do']=='smooth':
        # relax weights along mesh edges so borders become gradients; forbidden bones stay out,
        # unless "free": then the selection forgets its forbids (an armpit, where arm and ribs must meet in a gradient)
        if r.get('free'):F[m]=False
        for _ in range(r.get('iters',4)):
            A_=np.zeros_like(W);np.add.at(A_,ED[:,0],W[ED[:,1]]);np.add.at(A_,ED[:,1],W[ED[:,0]])
            W/=np.maximum(W.sum(1,keepdims=True),1e-9);A_/=np.maximum(A_.sum(1,keepdims=True),1e-9);W[m]=.5*W[m]+.5*A_[m];W[F]=0
    elif r['do']=='ease':
        # a seam between a stiff part ("source") and cloth: the cloth starts with the stiff part's weights at the seam
        # and reaches its own over "reach" raw units of surface, so the pull is shared by the cloth, not one row of faces
        W/=np.maximum(W.sum(1,keepdims=True),1e-9);dist,who=spread(select(r['source']),r['reach']);hit=m&(dist<r['reach'])&(dist>0)
        t=ss(0,r['reach'],dist)[hit];W[hit]=W[hit]*t[:,None]+W[who[hit]]*(1-t)[:,None];F[hit]=False
        print('RULE ease verts',int(hit.sum()))
    elif r['do']=='rigid':
        # a hard part: the whole selection shares one weight mix, so it can never deform
        W[m]=0
        for b,w_ in r['mix'].items():W[m,ix[b]]=w_;F[m,ix[b]]=False
    elif r['do']=='pieces':
        # every loose piece in the selection becomes one solid: on "bone", or on whatever the body beside it follows
        big=comp==comp.max();hit=0
        for root in set(_r[m].tolist()):
            g=np.where(_r==root)[0]
            if 'bone' in r:W[g]=0;W[g,ix[r['bone']]]=1
            else:
                c_=co[g].mean(0);j=min((j for _,j,_d in kd.find_n(c_,400) if big[j]),key=lambda j:np.linalg.norm(co[j]-c_),default=None)
                if j is None:continue
                W[g]=W[j]
            F[g]=False;hit+=1
        print('RULE pieces solid',hit)
    elif r['do']=='mirror':
        # average every vertex with its left/right twin, so both sides of a symmetric mesh deform the same
        sw=[ix[swap(n)] for n in names];W/=np.maximum(W.sum(1,keepdims=True),1e-9);O_=W.copy();hit=0
        for i in np.where(m)[0]:
            _,j,d=kd.find((-co[i][0],co[i][1],co[i][2]))
            if d<.002*k:W[i]=.5*(O_[i]+O_[j][sw]);hit+=1
        print('RULE mirror twins',hit)
    print('RULE',r['do'],r.get('note',''),int(m.sum()))
fallback()
W/=W.sum(1,keepdims=True)
if spec.get('jaw'):
    JW=spec['jaw'];jt=np.array([a.value for a in me.attributes['jawtag'].data]);tw=np.array([a.value for a in me.attributes['jawtwin'].data])
    hd=ix['Head'];jw=ix['Jaw'];lowm=jt==4;yl=max(y[lowm].max(),-1e9)
    t=ss(yl,yl-JW.get('fade',.02),y)[lowm];W[lowm]*=(1-t)[:,None];W[lowm,jw]+=t
    for i in np.where((jt==1)|(jt==3))[0]:W[i]=0;W[i,hd]=1
    for i in np.where(jt==2)[0]:W[i]=W[tw[i]]
    print('JAW weighted',int(lowm.sum()),'skin verts, full weight on',int((W[:,jw]>.99).sum()))
for n in('jawtag','jawtwin'):
    if n in me.attributes:me.attributes.remove(me.attributes[n])
o4=np.argsort(-W,1)[:,4:];np.put_along_axis(W,o4,0,1);W/=W.sum(1,keepdims=True)
if spec.get('audit'):   # {"arm": flood, "z": armpit height}: count weights that would string skin between arm and body
    AU=spec['audit'];arms_=flood(AU['arm'])|flood(mirror_flood(AU['arm']));low_=z<AU['z']
    ab=[ix[s_+b_] for s_ in('Left','Right') for b_ in('ForeArm','Hand')];ua=[ix['LeftArm'],ix['RightArm']]
    body=[i for i,n in enumerate(names) if not any(t_ in n for t_ in('Arm','Hand','Shoulder','Pad'))]
    print('AUDIT forearm/hand weight off the arms: %d verts | upper-arm weight on trunk or legs below the armpit: %d verts | trunk or leg weight on the arms below the armpit: %d verts'%(
        int((W[~arms_][:,ab].sum(1)>.02).sum()),int((W[low_&~arms_][:,ua].sum(1)>.02).sum()),int((W[arms_][:,body].sum(1)>.02).sum())))
if os.environ.get('RIG_DUMP'):   # RIG_DUMP=file.npz: raw positions, colours, pieces, edges and final weights, for checking a spec from outside
    np.savez(os.environ['RIG_DUMP'],x=x,y=y,z=z,hue=hue,sat=sat,val=val,comp=comp,W=W,names=np.array(names),ED=ED)
if os.environ.get('RIG_DEBUG_AT'):   # RIG_DEBUG_AT="x,y,z" (raw units): what the tool decided for the vertices nearest that point
    q_=np.array([float(v) for v in os.environ['RIG_DEBUG_AT'].split(',')]);raw_=np.c_[x,y,z]
    for i in np.argsort(np.linalg.norm(raw_-q_,axis=1))[:int(os.environ.get('RIG_DEBUG_N','10'))]:
        print('DEBUG v%d raw (%.3f,%.3f,%.3f) hue %.2f sat %.2f val %.2f piece %d |'%(i,x[i],y[i],z[i],hue[i],sat[i],val[i],comp[i]),' '.join('%s:%.2f'%(names[j],W[i,j]) for j in np.argsort(-W[i]) if W[i,j]>.01),'| near',[int(w) for w in NB[i]])
ob.vertex_groups.clear();gs=[ob.vertex_groups.new(name=P+n) for n in names]
for i in range(len(W)):
    for j in np.nonzero(W[i]>.002)[0]:gs[j].add([i],float(W[i,j]),'REPLACE')
bpy.ops.object.select_all(action='DESELECT');ob.select_set(True);bpy.context.view_layer.objects.active=ob
if spec.get('smooth_normals') and me.has_custom_normals:bpy.ops.mesh.customdata_custom_splitnormals_clear();print('SMOOTH custom normals cleared')
if spec.get('smooth_normals'):
    for e in me.edges:e.use_edge_sharp=False
    print('SMOOTH sharp edges cleared')
mat=bpy.data.materials.new('body');mat.use_nodes=True;nt=mat.node_tree;bs=nt.nodes['Principled BSDF'];bs.inputs['Roughness'].default_value=.85;bs.inputs['Metallic'].default_value=0
t=nt.nodes.new('ShaderNodeTexImage');t.image=im;nt.links.new(t.outputs[0],bs.inputs['Base Color'])
if spec.get('normal_map'):
    nim=bpy.data.images.load(os.path.join(src,'normal.png'));nim.colorspace_settings.name='Non-Color'
    tn=nt.nodes.new('ShaderNodeTexImage');tn.image=nim;nm=nt.nodes.new('ShaderNodeNormalMap');nt.links.new(tn.outputs[0],nm.inputs['Color']);nt.links.new(nm.outputs[0],bs.inputs['Normal'])
    print('NORMAL MAP',nim.size[:])
me.materials.clear();me.materials.append(mat);ob.name='Body'
for p in me.polygons:p.use_smooth=True
bpy.ops.export_scene.gltf(filepath=out,export_format='GLB',export_image_format='JPEG',export_image_quality=92,export_animations=False,export_yup=True,export_skins=True,export_tangents=bool(spec.get('normal_map')))
print('RIGGED',len(co),'verts',sum(len(p.vertices)-2 for p in me.polygons),'triangles',len(names),'bones, extra:',names[22:],'height',S)
