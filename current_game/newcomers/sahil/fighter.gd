extends "res://newcomers/kit_fighter.gd"
const PRISM := Color("bf79ff")
const DRIVE := Color("ff9a30")
var drive := false
var origin_at := Vector3.ZERO
var visor: MeshInstance3D
var cue: Label3D
var cue_time:=0.0

func _setup_poses() -> void:
	poses=preload("res://newcomers/sahil/poses.gd").new()
	poses.setup(self)
	visor=MeshInstance3D.new()
	# Match the lens curvature; a straight strip floats at the temples.
	var edge:=ImmediateMesh.new()
	edge.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for point in [Vector2(-.076,.129),Vector2(-.058,.148),Vector2(-.032,.16),Vector2(0,.163),Vector2(.032,.16),Vector2(.058,.148),Vector2(.076,.129)]:
		var width:=.007 if absf(point.x)<.07 else .002
		for y in [-width,width]: edge.surface_add_vertex(Vector3(point.x,1.661+y,point.y))
	edge.surface_end()
	visor.mesh=edge
	visor.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	skeleton.add_child(visor)
	cue=Label3D.new()
	cue.position=Vector3(0,2.08,0)
	cue.pixel_size=.0032
	cue.font_size=48
	cue.outline_size=14
	add_child(cue)
	_style(false)

func _style(on:bool) -> void:
	drive=on
	accent=DRIVE if drive else PRISM
	accent2=accent.lightened(.5)
	if visor:
		visor.material_override=FX.material(accent,false)
		cue.modulate=accent
		cue.text="DRIVE • F +25%" if drive else "PRISM • RANGE"
		cue.visible=false
		cue_time=0.0

func _kit_reset() -> void:
	_style(false)

func _kit_tick(_dt:float) -> void:
	cue_time=maxf(0,cue_time-_dt) if hitstun<=0 else 0.0
	cue.visible=cue_time>0

func _physics_process(dt:float) -> void:
	super(dt)
	fit_lens()

func fit_lens() -> void:
	if not visor: return
	var h:=skeleton.get_bone_global_pose(skeleton.find_bone(H+"Head")) * (poses.rest.Head as Transform3D).affine_inverse()
	visor.transform=h

func ground_speed_multiplier() -> float:
	return super() * (.85 if drive else 1.0)

func _on_move_started() -> void:
	if drive and not normal().is_empty(): move_power=1.25

func _strike_point(d:Dictionary) -> Vector3:
	if move_name=="HORIZON": return global_position+Vector3(move_heading*1.04,.42,0)
	return super(d)

func _show_strike(d:Dictionary, at:Vector3) -> void:
	var p:=at+Vector3(0,0,.31)
	var r:=float(d.radius)
	if move_name=="HORIZON":
		var low:=global_position+Vector3(0,.065,.3)
		fx.streak(bone_at("LeftHand"),low+Vector3(move_heading*1.04,0,0),.042,.15,accent)
		fx.streak(low,low+Vector3(move_heading*1.44,0,0),.084,.18,accent)
		fx.ring(at-Vector3.UP*.34,.1,.4,.19,accent,true)
		return
	if move_name=="BLACKOUT":
		fx.ring(p+Vector3.UP*.08,.17,r,.2,accent,true)
		return
	if move_name=="SKYLIGHT": fx.streak(Vector3(p.x,global_position.y+.72,p.z),p,.09,.18,accent)
	if move_name=="APERTURE" or not drive: fx.ring(p,r*.25,r,.17,accent)
	for side in [-1,1]:
		var v:=Vector3(move_heading,side*.45 if drive else 0.0,0)*r
		var q:Vector3=p+Vector3.UP*side*.071
		fx.streak(q-v,q+v,.058 if drive else .028,.16,accent)

func special(slot:String, _aim:Vector2) -> void:
	origin_at=global_position
	match slot:
		"neutral": begin_special("Ink Stroke",.47)
		"down": begin_special("Style Switch",.4)
		"side":
			begin_special("Samurai Draw",.52)
			SOUND.play(self,"dash",-10)
		"up":
			begin_special("Mecha Boost",.64)
			recovery_spent=true
			jumps_used=2
			velocity=Vector3(facing*(2.0 if drive else 4.0),11.5 if drive else 13.0,0)
			SOUND.play(self,"sound_wave",-10)
			fx.ring(global_position+Vector3.UP*.06,.2,1.16,.3,accent,true)

func _tick_special(_dt:float) -> void:
	facing=move_heading
	match move_name:
		"Style Switch":
			if move_clock>=.15 and move_beat<0:
				move_beat=0
				_style(not drive)
				cue.visible=true
				cue_time=1.0
				fx.ring(bone_at("Head")+Vector3(0,0,.19),.11,.66,.26,accent)
				fx.ring(global_position+Vector3.UP*.09,.16,1.12,.31,accent,true)
				SOUND.play(self,"quark_spark",-12)
		"Ink Stroke":
			if move_clock>=.15 and move_beat<0:
				move_beat=0
				var glyph:=Node3D.new()
				for i in 3:
					var line:=MeshInstance3D.new()
					line.mesh=fx.meshes.shard
					line.material_override=FX.material(accent2 if i==1 else accent)
					line.scale=Vector3(.63-.12*i,.054,.05)*(1.35 if drive else 1.0)
					line.rotation.z=move_heading*(.95 if drive else .48)
					line.position=Vector3((i-1)*.12,0,0)
					glyph.add_child(line)
				shoot(global_position+Vector3(.65*facing,1.18,0),kit.drive if drive else kit.ink,glyph)
				SOUND.play(self,"quark_spark",-10)
		"Samurai Draw":
			velocity.x=move_heading*(6.4 if drive else 12.0) if move_clock<.25 else 0.0
			if move_clock>=.12 and move_clock<.29:
				var start:=global_position+Vector3(.24*facing,.64,.0)
				var tip:=global_position+Vector3((1.1 if drive else 1.46)*facing,1.35,0)
				if move_beat<0:
					move_beat=0
					SOUND.play(self,"swing_heavy",-9)
					fx.streak(start,tip,.1,.19,accent2)
				fx.ribbon_point(start,tip,accent,.13)
				hit_capsule(start,tip,.4,14 if drive else 8,7 if drive else 4.8,.42,facing)
		"Mecha Boost":
			if move_clock<.28:
				for side in [-1,1]:
					var boot:=global_position+Vector3(.13*side,.19,.18)
					fx.streak(boot,boot-Vector3(.13*facing,minf(.84,global_position.y-origin_at.y+.1),0),.09,.1,accent)
				hit_capsule(origin_at+Vector3.UP*.6,global_position+Vector3.UP*1.33,1.02,12 if drive else 8,5,1.84,facing,true)