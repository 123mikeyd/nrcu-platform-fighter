extends Node3D

var data:Array=[]
var parts:Array=[]
var beam_length:=12.0
func _ready():
    data=JSON.parse_string(FileAccess.get_file_as_string("res://assets/don_kit/final_flash/fx.json"))
    for d in data:
        var arrays:Array=[];arrays.resize(Mesh.ARRAY_MAX)
        var vertices:=PackedVector3Array()
        for v in d.vertices:vertices.append(Vector3(v[0],v[1],v[2]))
        arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_INDEX]=PackedInt32Array(d.indices)
        var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
        var node:=MeshInstance3D.new();node.mesh=mesh;node.name=d.name
        var material:=StandardMaterial3D.new();material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;material.cull_mode=BaseMaterial3D.CULL_DISABLED
        var c:Array=d.color;material.albedo_color=Color(c[0],c[1],c[2],c[3])
        if c[3]<1:material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;material.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
        node.material_override=material;add_child(node);parts.append(node)
    hide()
func transform_for(d:Dictionary,t:float)->Transform3D:
    var last:int=d.transforms.size()-1
    var frame:float=clampf(t*30,0,last)
    var a:Array=d.transforms[int(frame)];var b:Array=d.transforms[mini(last,int(frame)+1)]
    var v:Array=[]
    for i in 12:v.append(lerpf(float(a[i]),float(b[i]),frame-int(frame)))
    return Transform3D(Basis(Vector3(v[0],v[1],v[2]),Vector3(v[3],v[4],v[5]),Vector3(v[6],v[7],v[8])),Vector3(v[9],v[10],v[11]))
func origin_at(t:float)->Vector3:
    for d in data:
        if d.name=="Pressure_Core":return transform_for(d,t).origin
    return Vector3.ZERO
func display(t:float):
    show()
    for i in parts.size():
        var d:Dictionary=data[i];var transform:Transform3D=transform_for(d,t)
        if String(d.name).begins_with("Pressure"):

            transform.basis.y*=beam_length/(1.8*2.4*.85)
        parts[i].transform=transform
        parts[i].visible=absf(transform.basis.determinant())>.0000000001
func stop():hide()
