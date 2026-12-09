extends Node3D

var core:MeshInstance3D
var shell:MeshInstance3D
var endpoint:MeshInstance3D
func _ready():
    top_level=true;global_transform=Transform3D.IDENTITY
    for outer in [false,true]:
        var n:=MeshInstance3D.new();n.mesh=ImmediateMesh.new()
        var m:=StandardMaterial3D.new();m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;m.cull_mode=BaseMaterial3D.CULL_DISABLED
        m.albedo_color=Color(.08,.55,1,.35) if outer else Color(.85,1,1)
        if outer:m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;m.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
        n.material_override=m;add_child(n)
        if outer:shell=n
        else:core=n
    endpoint=MeshInstance3D.new()
    var sphere:=SphereMesh.new();sphere.radius=.5;sphere.height=1.0
    endpoint.mesh=sphere
    var mat:=StandardMaterial3D.new();mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
    mat.albedo_color=Color(.65,.9,1,1);endpoint.material_override=mat
    add_child(endpoint);endpoint.hide()
func draw_endpoint(point:Vector3,age:float):
    endpoint.visible=age>=0 and age<.30
    if not endpoint.visible:return
    endpoint.global_position=point
    var t:float=clampf(age/.30,0,1)
    endpoint.scale=Vector3.ONE*lerpf(.20,.90,t)
    endpoint.material_override.albedo_color=Color(.65,.9,1,1.0-t)
func stop():
    hide()
    if endpoint:endpoint.hide()
func draw_path(points:PackedVector3Array,widths:PackedFloat32Array):
    show()
    for n in [core,shell]:
        var mesh:ImmediateMesh=n.mesh;mesh.clear_surfaces()
        if points.size()<2:continue
        mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
        for i in points.size()-1:
            var tangent:Vector3=(points[i+1]-points[i]).normalized()
            var side:=Vector3(-tangent.y,tangent.x,0)
            var ra:float=widths[i]*(1.65 if n==shell else 1.0)
            var rb:float=widths[i+1]*(1.65 if n==shell else 1.0)
            for j in 12:
                var u:float=j*TAU/12;var v:float=(j+1)*TAU/12
                var a:Vector3=points[i]+(side*cos(u)+Vector3.BACK*sin(u))*ra
                var b:Vector3=points[i]+(side*cos(v)+Vector3.BACK*sin(v))*ra
                var cc:Vector3=points[i+1]+(side*cos(u)+Vector3.BACK*sin(u))*rb
                var d:Vector3=points[i+1]+(side*cos(v)+Vector3.BACK*sin(v))*rb
                for p in [a,b,cc,b,d,cc]:mesh.surface_add_vertex(p)
        mesh.surface_end()
