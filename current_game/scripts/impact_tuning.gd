extends RefCounted
## Session-local workshop drafts. Gameplay taps must check the scene opt-in.
const BASE={"scale":1.0,"forward":0.0,"up":0.0,"kind":"normal"}
static var _moves: Dictionary={}

## Every tuned Doge move ships as a leading sweet spot plus a trailing sour spot.
const REGIONS={"mega":["tip","arm"],"basic":["tip","arm"],"torpedo":["tip","body"],"up_basic":["tip","leg"],"side_basic":["tip","leg"]}
static func defaults(move:String)->Array:
 if not REGIONS.has(move):return [BASE.duplicate()]
 var tip=BASE.duplicate();tip.region=REGIONS[move][0];tip.kind="sweet"
 var arm=BASE.duplicate();arm.region=REGIONS[move][1];arm.kind="sour"
 return [tip,arm]
static func get_zones(move:String)->Array:
 return _moves.get(move,defaults(move)).duplicate(true)

static func set_zones(move:String,zones:Array)->void:
 if not move in ["basic","torpedo","mega"]:return
 var clean=[]
 for z in zones:
  if not z is Dictionary:continue
  var scale_value=float(z.get("scale",1.0));var f=float(z.get("forward",0));var u=float(z.get("up",0))
  if not is_finite(scale_value) or scale_value<=0 or not is_finite(f) or not is_finite(u):continue
  clean.append({"scale":scale_value,"forward":f,"up":u,"kind":z.kind if z.get("kind","") in ["sweet","sour"] else "normal"})
  clean.back().region=z.get("region","all")
 _moves[move]=clean if not clean.is_empty() else defaults(move)

static func get_scale(move:String)->float:return get_zones(move)[0].scale
static func set_scale(move:String,value:float)->void:
 var zones=get_zones(move);zones[0].scale=value;set_zones(move,zones)

const OBS=preload("res://scripts/combat_lab_observer.gd")
const POWER={"sweet":1.5,"normal":1.0,"sour":0.5}

## Publish ALL active shapes before resolving any hit, including later-ranked zones.
## Resolution order: sweet > normal > sour, then original zone and source-region order.
static func samples(actor,move:String,direction:float,source:Array)->Array:
 # Ordinary matches always use the shipped defaults; drafts apply only inside the workshop scene.
 var result=[];var zones=get_zones(move) if Engine.get_meta("impact_workshop",false) else defaults(move)
 for rank in ["sweet","normal","sour"]:
  for i in zones.size():
   var z=zones[i]
   if z.kind!=rank:continue
   var offset=Vector3(direction*z.forward,z.up,0)
   for base in source:
    var wanted=z.get("region","all")
    if wanted!="all" and base.has("region") and wanted!=base.region:continue
    var r=base.duplicate();r.move=move;r.zone_index=i;r.zone_kind=rank;r.power=POWER[rank];r.radius=base.radius*z.scale
    if r.has("center"):
     r.kind="origin_sphere";r.center=base.center+offset
    else:
     r.kind="capsule";var mid=(base.a+base.b)*.5
     r.a=(base.a if z.scale==1.0 else mid+(base.a-mid)*z.scale)+offset
     r.b=(base.b if z.scale==1.0 else mid+(base.b-mid)*z.scale)+offset
    result.append(r);OBS.publish(actor,r.duplicate())
 return result

static func torpedo_power(samples_:Array,point:Vector3)->float:
 for r in samples_:
  if r.center.distance_to(point)<r.radius:return r.power
 return 0.0

## First enabled receiving capsule touched by a strike capsule: [shape, strike point, receiver-axis point] or [].
static func touches(target,a:Vector3,b:Vector3,radius:float)->Array:
 for shape in target.get_hurtbox_shapes():
  if not shape is CollisionShape3D or shape.disabled or not shape.shape is CapsuleShape3D:continue
  var cap:CapsuleShape3D=shape.shape;var xf:Transform3D=shape.global_transform
  var half=maxf(0,cap.height*.5-cap.radius)
  var c=xf*Vector3(0,-half,0);var d=xf*Vector3(0,half,0)
  var body=cap.radius*maxf(xf.basis.x.length(),xf.basis.z.length())
  var pair=closest(a,b,c,d)
  if pair[0].distance_to(pair[1])<=radius+body:return [shape,pair[0],pair[1]]
 return []

## Engine segment-segment distance is unreliable when either segment is nearly a point.
static func closest(a:Vector3,b:Vector3,c:Vector3,d:Vector3)->Array:
 if c.distance_to(d)<.002:
  var m:Vector3=(c+d)*.5
  return [_on(m,a,b),m]
 if a.distance_to(b)<.002:
  var n:Vector3=(a+b)*.5
  return [n,_on(n,c,d)]
 return Geometry3D.get_closest_points_between_segments(a,b,c,d)
static func _on(p:Vector3,a:Vector3,b:Vector3)->Vector3:
 var ab:Vector3=b-a;var l:float=ab.length_squared()
 return a if l<.0000001 else a+ab*clampf((p-a).dot(ab)/l,0,1)
