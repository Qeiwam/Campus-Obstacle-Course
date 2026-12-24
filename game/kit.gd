extends Node3D

# Group the static scenery by mesh so every additional window or brick needn't
# be a separate draw call. Only walkable/sizable objects get a physics shape.
var groups := {}
var bodies := StaticBody3D.new()
var face := SystemFont.new()
var materials := {}
var library := {}

func _init() -> void:
    face.font_names = PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","SimHei"])
    face.font_weight = 600
    bodies.name = "Architecture"
    add_child(bodies)
    var box := BoxMesh.new()
    library.box = box
    var tube := CylinderMesh.new()
    tube.radial_segments = 12
    tube.rings = 1
    library.tube = tube
    var cone := CylinderMesh.new()
    cone.radial_segments = 7
    cone.rings = 1
    cone.top_radius = 0.02
    library.cone = cone
    var sphere := SphereMesh.new()
    sphere.radial_segments = 10
    sphere.rings = 5
    library.ball = sphere
    var leaves := SphereMesh.new()
    leaves.radial_segments = 7
    leaves.rings = 3
    leaves.is_hemisphere = false
    library.leaf = leaves
    for type in library:
        if type != "box":
            library[type].height = 1.0
        groups[type] = []

func material(color: Color) -> StandardMaterial3D:
    if not materials.has(color):
        var mat := StandardMaterial3D.new()
        mat.albedo_color = color
        mat.roughness = 0.91
        materials[color] = mat
    return materials[color]

func solid(p: Vector3, size: Vector3, yaw := 0.0, layer := 1) -> void:
    var box := BoxShape3D.new()
    box.size = size
    var shape := CollisionShape3D.new()
    shape.shape = box
    shape.position = p
    shape.rotation.y = yaw
    if layer == 1:
        bodies.add_child(shape)
    else:
        var prop := StaticBody3D.new()
        prop.collision_layer = layer
        add_child(prop)
        prop.add_child(shape)

func part(type: String, p: Vector3, size: Vector3, color: Color, rot := Vector3.ZERO) -> void:
    groups[type].append([Transform3D(Basis.from_euler(rot).scaled_local(size), p), color])

func box(p: Vector3, size: Vector3, color: Color, collides := false, yaw := 0.0) -> void:
    part("box", p, size, color, Vector3(0,yaw,0))
    if collides:
        solid(p, size, yaw)

func cylinder(p: Vector3, radius: float, h: float, color: Color) -> void:
    part("tube", p, Vector3(2*radius,h,2*radius),color)

func beam(a: Vector3, b: Vector3, r: float, color: Color, type := "tube") -> void:
    var up := (b - a).normalized()
    var frame := Basis(Quaternion(Vector3.UP, up))
    var t := Transform3D(frame.scaled_local(Vector3(r*2, a.distance_to(b), r*2)), (a+b)*0.5)
    groups[type].append([t, color])

func text3d(p: Vector3, caption: String, size: float, color: Color, yaw := 0.0) -> Label3D:
    var label := Label3D.new()
    label.position = p
    label.rotation.y = yaw
    label.text = caption
    label.font = face
    label.font_size = 64
    label.outline_size = 0
    label.pixel_size = size / 64.0
    label.modulate = color
    label.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
    label.double_sided = false
    label.visibility_range_end = 88.0
    add_child(label)
    return label

func dynamic(parent: Node3D, type: String, p: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
    var item := MeshInstance3D.new()
    item.mesh = library[type]
    item.position = p
    item.scale = size
    item.material_override = material(color)
    parent.add_child(item)
    return item

func flush() -> void:
    var mat := StandardMaterial3D.new()
    mat.vertex_color_use_as_albedo = true
    mat.roughness = 0.88
    for kind in groups:
        var items: Array = groups[kind]
        if items.is_empty():
            continue
        var mm := MultiMesh.new()
        mm.transform_format = MultiMesh.TRANSFORM_3D
        mm.use_colors = true
        mm.mesh = library[kind]
        mm.instance_count = items.size()
        for i in items.size():
            mm.set_instance_transform(i,items[i][0])
            mm.set_instance_color(i,items[i][1])
        var node := MultiMeshInstance3D.new()
        node.name = "Batch_" + kind
        node.multimesh = mm
        node.material_override = mat
        add_child(node)
        items.clear()
