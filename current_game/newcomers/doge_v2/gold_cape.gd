extends MeshInstance3D
# Shoulder-bound strip in facing space; one dyed cloth, folds from geometry.
func _init():
	name = "GoldCape"
	mesh = ImmediateMesh.new()
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color("ffbc24")
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	cloth.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cloth.vertex_color_use_as_albedo = true
	material_override = cloth

func dye(id: String):
	material_override.albedo_color = Color({"02":"9c85ff", "03":"34e7ac", "04":"ffb928"}.get(id,"ffbc24"))

func drape(a, roll: float):
	var collar := to_local(a.bone_at("Neck"))
	var spine := (collar - to_local(a.bone_at("Hips"))).normalized()
	var back := Vector3(-spine.y,spine.x,0).normalized()
	var origin := collar + back*0.11 - spine*0.065
	var speed := smoothstep(0.2,8.8,absf(a.velocity.x))
	var lift := maxf(speed, smoothstep(0.28,1.35,absf(roll)))
	if not a.is_grounded(): lift = maxf(lift,clampf(0.48-a.velocity.y*0.045,0.12,0.94))
	var t: float = a.frame_clock*(3.5+speed*10.)
	var cloth := mesh as ImmediateMesh
	cloth.clear_surfaces()
	cloth.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for row in 14:
		for col in 11:
			var w := (col-5)*0.2*(1 if row%2==0 else -1)
			for j in 2:
				var u := (row+j)/14.0
				var fold := 0.035*cos(9*w+u)+0.06*w*w
				var flutter := u*(0.04+0.075*lift)*sin(t-u*7+w)
				var angle := 0.36+1.14*lift+0.12*sin(t-u*3)
				var tangent := Vector3(-sin(angle),-cos(angle),0)
				var normal := Vector3(-cos(angle),sin(angle),0)
				var pt := origin+tangent*(1.25*u)+normal*(flutter+fold+0.09*sin(PI*u))
				pt += normal*(0.18*w*w+0.08*w)*u
				pt.z += w*(0.205+0.23*u)
				pt.y = maxf(0.055,pt.y)
				var shade := 0.90+0.08*cos(w*9+u)-0.09*u
				cloth.surface_set_color(Color(shade,shade,shade))
				cloth.surface_set_normal((normal+Vector3(0,0,0.35*sin(9*w+u))).normalized())
				cloth.surface_add_vertex(pt)
	cloth.surface_end()
