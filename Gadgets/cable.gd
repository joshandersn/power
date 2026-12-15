extends Node3D

@export var line_radius := 0.1
@export var line_resolution := 64
@export var cable_a: Node3D
@export var cable_b: Node3D

# Rebuild the tube only after an endpoint actually moves (1 mm).
const _MOVE_EPS_SQ := 0.000001
const _SAMPLE_STEP := 0.2

var _last_a := Vector3(INF, INF, INF)
var _last_b := Vector3(INF, INF, INF)

func _ready() -> void:
	var base := load("res://black.tres") as StandardMaterial3D
	var material := base.duplicate() as StandardMaterial3D
	# Draw both sides so the tube stays visible regardless of winding.
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	$CableMesh.material_override = material
	if $Path3D.curve == null:
		$Path3D.curve = Curve3D.new()
	$Path3D.curve.bake_interval = _SAMPLE_STEP
	_refresh_cable(true)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	if cable_a == null or cable_b == null:
		return

	var distance = (cable_a.global_position - cable_b.global_position)
	if cable_a.is_held and distance.length() > 2:
		cable_b.linear_velocity = distance
	elif cable_b.is_held and distance.length() > 2:
		cable_a.linear_velocity = -distance

	_refresh_cable(false)

func _refresh_cable(force: bool) -> void:
	var a: Vector3 = cable_a.position
	var b: Vector3 = cable_b.position
	if not force and a.distance_squared_to(_last_a) < _MOVE_EPS_SQ and b.distance_squared_to(_last_b) < _MOVE_EPS_SQ:
		return
	_last_a = a
	_last_b = b
	_write_curve(a, b)
	_rebuild_mesh()

func _write_curve(a: Vector3, b: Vector3) -> void:
	var curve: Curve3D = $Path3D.curve
	var midpoint = (a + b) / 2
	midpoint.x += 1  # Example: curve upwards by 10 units at midpoint

	if curve.get_point_count() < 3:
		curve.clear_points()
		curve.add_point(a)
		curve.add_point(midpoint)
		curve.add_point(b)
	else:
		curve.set_point_position(0, a)
		curve.set_point_position(1, midpoint)
		curve.set_point_position(2, b)

	# Adjust the handles of the curve points to control the curve's shape
	curve.set_point_in(0, Vector3(-1, 0, 0))  # Adjust as needed
	curve.set_point_out(0, Vector3(1, 0, 0))  # Adjust as needed
	curve.set_point_in(2, Vector3(-1, 0, 0))  # Adjust as needed
	curve.set_point_out(2, Vector3(1, 0, 0))  # Adjust as needed

func _rebuild_mesh() -> void:
	var curve: Curve3D = $Path3D.curve
	var length := curve.get_baked_length()
	var mesh_instance := $CableMesh as MeshInstance3D
	if length < 0.001:
		mesh_instance.mesh = null
		return

	var sides := maxi(3, line_resolution)
	var rings := maxi(2, int(ceil(length / _SAMPLE_STEP)) + 1)
	var positions := PackedVector3Array()
	var normals := PackedVector3Array()
	positions.resize(rings * sides)
	normals.resize(rings * sides)

	var prev_up := Vector3.UP
	for r in rings:
		var dist := length * float(r) / float(rings - 1)
		var pos := curve.sample_baked(dist)
		var ahead := curve.sample_baked(minf(dist + _SAMPLE_STEP, length))
		var tangent := ahead - pos
		if tangent.length_squared() < 0.000001:
			tangent = Vector3.FORWARD
		else:
			tangent = tangent.normalized()
		var up := prev_up
		if absf(tangent.dot(up)) > 0.95:
			up = Vector3.RIGHT
		var side := tangent.cross(up).normalized()
		up = side.cross(tangent).normalized()
		prev_up = up
		for s in sides:
			var ang := TAU * float(s) / float(sides)
			var normal := (side * cos(ang) + up * sin(ang)).normalized()
			var i := r * sides + s
			positions[i] = pos + normal * line_radius
			normals[i] = normal

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rings - 1:
		for s in sides:
			var s2 := (s + 1) % sides
			var i0 := r * sides + s
			var i1 := r * sides + s2
			var i2 := (r + 1) * sides + s
			var i3 := (r + 1) * sides + s2
			# Clockwise when viewed from outside (Godot front faces are clockwise).
			_add_tri(st, positions, normals, i0, i1, i2)
			_add_tri(st, positions, normals, i1, i3, i2)
	mesh_instance.mesh = st.commit()

func _add_tri(st: SurfaceTool, positions: PackedVector3Array, normals: PackedVector3Array, a: int, b: int, c: int) -> void:
	st.set_normal(normals[a])
	st.add_vertex(positions[a])
	st.set_normal(normals[b])
	st.add_vertex(positions[b])
	st.set_normal(normals[c])
	st.add_vertex(positions[c])
