extends "res://newcomers/kit_fighter.gd"
# Always face up. Deal spends the card on release, not on hit; Stack skips one.
const INKS := [Color("086e95"),Color("c02b4d"),Color("42277e")]
var rank := 0
var preview: Node3D
var faces: Array[Node3D] = []
var spread: Array[Node3D] = []
var launch_at := Vector3.ZERO

func _setup_poses() -> void:
	poses = preload("res://newcomers/realtimeuk/poses.gd").new()
	poses.setup(self)
	accent2 = Color("ffcb55")
	preview = Node3D.new()
	add_child(preview)
	for i in 3:
		var face := card(i)
		preview.add_child(face)
		faces.append(face)
	for i in 9:
		var back := card(-1)
		add_child(back)
		spread.append(back)
		back.hide()
	refresh()

func panel(parent: Node3D, size: Vector2, color: Color, depth: float) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var plane := QuadMesh.new()
	plane.size = size
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	plane.material = mat
	part.mesh = plane
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	part.position.z = depth
	return part

func card(i: int) -> Node3D:
	var root := Node3D.new()
	var ink: Color = INKS[i] if i >= 0 else Color("1a3974")
	panel(root,Vector2(.237,.326),Color("131b39"),0)
	panel(root,Vector2(.222,.311),Color("fff4d2"),.003)
	panel(root,Vector2(.199,.287),ink,.006)
	if i < 0:
		panel(root,Vector2(.116,.116),accent2,.009).rotation.z = PI/4
		panel(root,Vector2(.069,.069),ink,.012).rotation.z = PI/4
	else:
		var label := Label3D.new()
		label.text = kit.cards[i].rank
		label.pixel_size = .0031
		label.font_size = 88
		label.outline_size = 0
		label.position.z = .012
		root.add_child(label)
	return root

func refresh() -> void:
	accent = INKS[rank].lightened(.45)
	for i in faces.size(): faces[i].visible = i == rank

func _kit_reset() -> void:
	rank = 0
	refresh()
	for x in spread: x.hide()

func _end_move() -> void:
	super()
	for x in spread: x.hide()

func lay(i: int, at: Vector3, angle: float, size := 1.0) -> void:
	var x := spread[i]
	x.show()
	x.global_position = at + Vector3.BACK * (.35 + i*.018)
	x.rotation.z = angle * facing
	x.scale = Vector3.ONE * size

# Follow the posed wrist in world space, so numbers never mirror on a turn.
func arrange(mv: String, t: float) -> void:
	if not preview: return
	preview.visible = hitstun <= 0 and stocks > 0 and not (ledge_grab and ledge_grab.active())
	var wrist := bone_at("RightHand")
	var axis := (wrist - bone_at("RightForeArm")).normalized()
	preview.scale = Vector3.ONE * .83
	preview.global_position = wrist + axis*.133 + Vector3(.025*facing,.042,.078)
	var head := bone_at("Head")
	var beside := 1.0-smoothstep(.10,.29,absf(preview.global_position.x-head.x))
	var below := 1.0-smoothstep(.0,.21,preview.global_position.y-head.y)
	preview.global_position.y -= maxf(0,preview.global_position.y-head.y+.25)*beside*below
	preview.rotation.z = facing * (-.17 + .08*sin(frame_clock*3))
	if mv == "Stack the Deck": preview.rotation.z += TAU*smoothstep(.04,.31,t)
	for x in spread: x.hide()
	var pos := global_position
	var dir := Vector3.RIGHT * facing
	var d: Dictionary = kit.normals.get(mv,{})
	if not d.is_empty():
		var u := inverse_lerp(float(d.hits[0][0])-.04,float(d.hits[-1][1])+.055,t)
		if u < 0 or u > 1: return
		var p := _strike_point(d)
		if mv == "ORBIT":
			for i in 8:
				var theta := TAU*(i/8.0+u*.29)
				lay(i,p+Vector3(cos(theta),sin(theta)*.64,0),theta,.84)
		elif mv == "STAMP" or mv == "UNDERHAND":
			for i in 5:
				lay(i,Vector3(p.x,pos.y+.095,0)+dir*(i-2)*.146,PI/2+.12*(i-2),.61)
		else:
			var count := 5 if mv in ["REVEAL","FAN","CROWN"] else 3
			for i in count:
				var angle := (i-(count-1)*.5)*.38
				var offset := Vector3(cos(angle)-1,sin(angle),0)*.39
				if mv == "CROWN": offset = offset.rotated(Vector3.BACK,PI/2)
				offset.x *= facing * (-1 if mv == "BLIND" else 1)
				lay(i,p+offset,angle+u-.55,.84)
	elif mv == "Cut the Deck" and t < .31:
		for i in 6:
			var side := -1 if i%2 else 1
			lay(i,pos+dir*(.34+.11*i)+Vector3.UP*(1+side*(.5-3.4*t)),side*.8)
	elif mv == "House of Cards" and t < .54:
		for i in 3:
			var base := launch_at.lerp(pos,(i+.5)/3)
			for j in 2:
				var sign_x := j*2-1
				lay(i*3+j,base+dir*.23*sign_x+Vector3.UP*.25,sign_x*.55,1.85)
			lay(i*3+2,base+Vector3.UP*.64,PI/2,2.)
	elif mv == "Stack the Deck" and t > .1 and t < .29:
		for i in 4: lay(i,pos+dir*(.43+i*.17)+Vector3.UP*(.115+i*.025),PI/2,.83)

# Posed taunts write the skeleton after the regular pose pass.
func _physics_process(dt: float) -> void:
	super(dt)
	if ledge_grab and ledge_grab.active(): preview.hide()
	elif accepted_taunt and accepted_taunt.active: arrange("",0)

func _strike_point(d: Dictionary) -> Vector3:
	if move_name == "UNDERHAND": return global_position + Vector3(move_heading*.96,.19,0)
	return super(d)

func _show_strike(d: Dictionary, at: Vector3) -> void:
	if move_name in ["UNDERHAND","STAMP"]:
		fx.ring(global_position+Vector3(at.x-global_position.x,.055,0),.11,.48,.19,accent2,true)
	else: super(d,at)

func special(slot: String, _aim: Vector2) -> void:
	match slot:
		"neutral":
			begin_special("Deal",.44)
			SOUND.play(self,"swing_light",-11,.08)
		"side":
			begin_special("Cut the Deck",.43)
			SOUND.play(self,"dash",-11)
		"up":
			begin_special("House of Cards",.60)
			launch_at = global_position
			recovery_spent = true
			jumps_used = 2
			velocity = Vector3(facing*2.8,12.6,0)
			SOUND.play(self,"spin_swing",-10)
		"down":
			begin_special("Stack the Deck",.42)
			SOUND.play(self,"swing_light",-12,.07)

func _tick_special(_dt: float) -> void:
	facing = move_heading
	match move_name:
		"Deal", "Stack the Deck":
			if is_grounded(): velocity.x = 0
			if move_clock < .15 or move_beat >= 0: return
			move_beat = 0
			if move_name == "Deal":
				var projectile := shoot(global_position+Vector3(.40*facing,1.06,0),kit.cards[rank],card(rank))
				projectile.drawing.rotation.z = -.32*facing
			else:
				var at := global_position+Vector3(facing*.88,.22,0)
				hit_capsule(at,at+Vector3.UP*.12,.43,4,3.2,.65,facing)
			rank = (rank+1)%3
			refresh()
		"Cut the Deck":
			if move_clock < .24:
				velocity.x = facing*10.7
				var at := global_position+Vector3(facing*.69,.66,0)
				hit_capsule(at,at+Vector3.UP*.64,.45,9,5.7,.48,facing)
			else: velocity.x = move_toward(velocity.x,0,1.45)
		"House of Cards":
			if move_clock < .31:
				hit_capsule(launch_at+Vector3.UP*.47,global_position+Vector3.UP*1.65,.89,10,5.6,1.8,facing,true)
