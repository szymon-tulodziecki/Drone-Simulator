class_name DroneRotors
extends Node3D

const CUT_HEIGHT := 0.895
const TOP_SPEED := 38.0
const SPIN_UP_TIME := 0.5
const SPIN_DOWN_TIME := 1.1
const DISC_OPACITY := 0.16

static var _body_mesh: ArrayMesh
static var _rotor_meshes: Array[ArrayMesh] = []
static var _pivots: Array[Vector3] = []

var is_powered := false

var _rotors: Array[Node3D] = []
var _disc_material := MeshFactory.unshaded_material(Color(0.85, 0.88, 0.92, 0.0))
var _throttle := 0.0


func setup(body: MeshInstance3D) -> void:
	if not _body_mesh:
		_split(body.mesh)
	var materials: Array[Material] = []
	for surface in body.mesh.get_surface_count():
		materials.append(body.get_active_material(surface))
	body.mesh = _body_mesh
	_apply_materials(body, materials)
	transform = body.transform
	_disc_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in _rotor_meshes.size():
		var rotor := MeshInstance3D.new()
		rotor.mesh = _rotor_meshes[i]
		rotor.position = _pivots[i]
		_apply_materials(rotor, materials)
		add_child(rotor)
		_rotors.append(rotor)
		var radius := rotor.mesh.get_aabb().size.x * 0.7
		var disc := MeshFactory.cylinder(radius, radius, 0.01, _disc_material)
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rotor.add_child(disc)


func _process(delta: float) -> void:
	var ramp := SPIN_UP_TIME if is_powered else SPIN_DOWN_TIME
	_throttle = move_toward(_throttle, 1.0 if is_powered else 0.0, delta / ramp)
	_disc_material.albedo_color.a = DISC_OPACITY * _throttle
	for i in _rotors.size():
		var direction := 1.0 if _pivots[i].x * _pivots[i].z > 0.0 else -1.0
		_rotors[i].rotate_y(direction * TOP_SPEED * _throttle * delta)


static func _apply_materials(target: MeshInstance3D, materials: Array[Material]) -> void:
	for surface in target.mesh.get_surface_count():
		var index := int(target.mesh.surface_get_name(surface))
		target.set_surface_override_material(surface, materials[index])


static func _split(source: Mesh) -> void:
	_body_mesh = ArrayMesh.new()
	var bounds: Array[AABB] = []
	for i in 4:
		_rotor_meshes.append(ArrayMesh.new())
		bounds.append(AABB())
	var pieces: Array[Dictionary] = []
	for surface in source.get_surface_count():
		var tool := MeshDataTool.new()
		tool.create_from_surface(source, surface)
		for face in tool.get_face_count():
			var piece := _piece_of(tool, face)
			pieces.append({"tool": tool, "face": face, "piece": piece, "surface": surface})
			if piece >= 0:
				for corner in 3:
					var point := tool.get_vertex(tool.get_face_vertex(face, corner))
					if bounds[piece].size == Vector3.ZERO and bounds[piece].position == Vector3.ZERO:
						bounds[piece].position = point
					bounds[piece] = bounds[piece].expand(point)
	for bound in bounds:
		_pivots.append(bound.get_center())
	var builders: Dictionary[Vector2i, SurfaceTool] = {}
	for entry in pieces:
		var key := Vector2i(entry.piece, entry.surface)
		if not builders.has(key):
			builders[key] = SurfaceTool.new()
			builders[key].begin(Mesh.PRIMITIVE_TRIANGLES)
		var offset := _pivots[entry.piece] if entry.piece >= 0 else Vector3.ZERO
		_append_face(builders[key], entry.tool, entry.face, offset)
	for key in builders:
		var target := _rotor_meshes[key.x] if key.x >= 0 else _body_mesh
		builders[key].index()
		builders[key].commit(target)
		target.surface_set_name(target.get_surface_count() - 1, str(key.y))


static func _piece_of(tool: MeshDataTool, face: int) -> int:
	var center := Vector3.ZERO
	for corner in 3:
		var point := tool.get_vertex(tool.get_face_vertex(face, corner))
		if point.y < CUT_HEIGHT:
			return -1
		center += point
	return (1 if center.x > 0.0 else 0) + (2 if center.z > 0.0 else 0)


static func _append_face(
	builder: SurfaceTool, tool: MeshDataTool, face: int, offset: Vector3
) -> void:
	for corner in 3:
		var vertex := tool.get_face_vertex(face, corner)
		builder.set_normal(tool.get_vertex_normal(vertex))
		builder.set_uv(tool.get_vertex_uv(vertex))
		builder.add_vertex(tool.get_vertex(vertex) - offset)
