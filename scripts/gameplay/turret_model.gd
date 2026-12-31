extends RefCounted
## Turret geometry for each upgrade level. The moving head faces local -Z.

const BASE = Color("#514378")
const EDGE = Color("#675587")
const SHAFT = Color("#9281b2")
const PALE = Color("#bcb0d6")
const DARK = Color("#302643")
const RECESS = Color("#45365e")

static func build(base: Node3D, head: Node3D, level: int, accent: Color) -> void:
	block(base, Vector3(0, 0.087, 0), Vector3(0.58, 0.174, 0.58), BASE)
	block(base, Vector3(0, 0.202, 0), Vector3(0.36, 0.070, 0.36), EDGE)
	block(base, Vector3(0, 0.483, 0), Vector3(0.19, 0.542, 0.19), SHAFT)
	block(base, Vector3(0, 0.674, 0), Vector3(0.29, 0.18, 0.255), BASE)
	for side in [-1, 1]:
		var width = 0.045 if level == 1 else 0.078
		var x = side * (0.145 + width / 2.0)
		block(base, Vector3(x, 0.654, 0), Vector3(width, 0.124, 0.145), EDGE)
		block(base, Vector3(x + side * width / 2.0, 0.654, 0), Vector3(0.016, 0.061, 0.067), SHAFT)

	head.position.y = 0.928
	block(head, Vector3(0, -0.163, 0), Vector3(0.39, 0.084, 0.37), RECESS)
	block(head, Vector3.ZERO, Vector3(0.49, 0.31, 0.49), BASE)
	block(head, Vector3(0, 0.163, 0), Vector3(0.39, 0.05, 0.39), accent)

	var columns = [0.0] if level == 1 else [-0.118, 0.118]
	var rows = [0.0] if level < 3 else [-0.073, 0.073]
	var rim: Color = accent if level == 1 else PALE
	for x in columns:
		for y in rows:
			barrel(head, x, y, rim)

	block(head, Vector3(0, 0, 0.254), Vector3(0.34, 0.193, 0.034), EDGE)
	match level:
		2:
			for x in [-0.114, -0.057, 0.0, 0.057, 0.114]:
				block(head, Vector3(x, 0, 0.273), Vector3(0.025, 0.13, 0.008), DARK)
		3:
			block(head, Vector3(-0.083, 0, 0.274), Vector3(0.069, 0.105, 0.012), SHAFT)
			for y in [-0.049, 0.0, 0.049]:
				block(head, Vector3(0.070, y, 0.274), Vector3(0.095, 0.023, 0.012), DARK)

	if level > 1:
		for side in [-1, 1]:
			side_module(head, side, level, accent)

static func barrel(head: Node3D, x: float, y: float, rim: Color) -> void:
	block(head, Vector3(x, y, -0.27), Vector3(0.126, 0.124, 0.094), EDGE)
	block(head, Vector3(x, y, -0.411), Vector3(0.078, 0.079, 0.23), SHAFT)
	block(head, Vector3(x, y, -0.541), Vector3(0.112, 0.111, 0.060), rim)
	block(head, Vector3(x, y, -0.573), Vector3(0.055, 0.055, 0.008), DARK)

static func side_module(head: Node3D, side: int, level: int, accent: Color) -> void:
	var large = level == 3
	var x = side * (0.392 if large else 0.336)
	var height = 0.249 if large else 0.185
	var width = 0.186 if large else 0.155
	var length = 0.333 if large else 0.262
	block(head, Vector3(side * 0.263, 0, 0), Vector3(0.091, height * 0.74, length * 0.72), RECESS)
	block(head, Vector3(x, 0, 0), Vector3(width, height, length), BASE)
	block(head, Vector3(x, height / 2.0, 0), Vector3(width * 0.80, 0.034, length * 0.82), EDGE)
	var front = -length / 2.0
	block(head, Vector3(x, 0, front), Vector3(width * 0.84, height * 0.85, 0.042), EDGE)
	block(head, Vector3(x, 0, front - 0.023), Vector3(width * 0.57, height * 0.66, 0.009), DARK)
	if large:
		for y in [-0.042, 0.042]:
			block(head, Vector3(x, y, front - 0.03), Vector3(0.055, 0.047, 0.013), PALE)
		block(head, Vector3(x, 0, front - 0.03), Vector3(0.031, 0.015, 0.012), accent)
		for y in [-0.062, 0.0, 0.062]:
			block(head, Vector3(x, y, length / 2.0), Vector3(0.11, 0.025, 0.024), SHAFT)
	else:
		block(head, Vector3(x, 0, front - 0.03), Vector3(0.056, 0.104, 0.012), accent)
		for z in [-0.064, 0.025]:
			block(head, Vector3(x, height / 2.0 + 0.02, z), Vector3(0.088, 0.017, 0.031), accent)

static func block(parent: Node3D, center: Vector3, size: Vector3, color: Color) -> void:
	var mesh = BoxMesh.new()
	mesh.size = size
	var material = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	mesh.material = material
	var part = MeshInstance3D.new()
	part.mesh = mesh
	part.position = center
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
