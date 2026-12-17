extends Node3D

const COURT_W := 9.0
const COURT_D := 18.0
const HALF_D := 9.0
const PLAYER_RADIUS := 0.38

var players: Array[Dictionary] = []
var selected_player := -1
var status_label: Label
@onready var camera: Camera3D = $Camera3D

func _ready() -> void:
	_build_ui()
	_create_team()
	_update_status("Drag your six players. Check rotation order before the serve.")

func _create_team() -> void:
	# Initial legal rotation: front 4-3-2, back 5-6-1. Player 1 is the setter in this prototype.
	var starts := [Vector3(-3,0,2.1), Vector3(0,0,2.1), Vector3(3,0,2.1), Vector3(-3,0,7), Vector3(0,0,7), Vector3(3,0,7)]
	var roles := ["Outside", "Middle", "Setter", "Outside", "Libero", "Opposite"]
	for i in range(6):
		var node := _make_player(i + 1, Color("#38c8b0"), roles[i], false)
		add_child(node)
		node.position = starts[i]
		players.append({"node": node, "slot": i + 1, "role": roles[i], "opponent": false})
	for i in range(6):
		var node := _make_player(i + 1, Color("#61717b"), "", true)
		add_child(node)
		node.position = Vector3(-3 + (i % 3) * 3, 0, -2.0 - int(i / 3) * 4.5)
		players.append({"node": node, "slot": i + 1, "role": "", "opponent": true})

func _make_player(number: int, color: Color, role: String, opponent: bool) -> Node3D:
	var root := Node3D.new()
	root.name = ("StandIn" if opponent else "Player") + str(number)
	var body := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = PLAYER_RADIUS
	mesh.height = 1.45
	body.mesh = mesh
	body.position.y = 0.8
	body.material_override = _material(color)
	root.add_child(body)
	var label := Label3D.new()
	label.text = ("·" if opponent else str(number) + "\n" + role)
	label.font_size = 30 if not opponent else 22
	label.position.y = 1.75
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color("#ffffff")
	root.add_child(label)
	return root

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(18, 18)
	panel.custom_minimum_size = Vector2(310, 0)
	layer.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var heading := Label.new()
	heading.text = "VOLLEYBALL TRAINER"
	heading.add_theme_font_size_override("font_size", 22)
	box.add_child(heading)
	var hint := Label.new()
	hint.text = "Drag a teal player to move them.\nThe other side is stationary for now."
	box.add_child(hint)
	var check := Button.new()
	check.text = "Check rotation rules"
	check.pressed.connect(_check_rules)
	box.add_child(check)
	var reset := Button.new()
	reset.text = "Reset starting positions"
	reset.pressed.connect(_reset_positions)
	box.add_child(reset)
	status_label = Label.new()
	status_label.text = "Ready"
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(status_label)
	var footer := Label.new()
	footer.text = "Prototype • Rule check is an initial teaching aid"
	footer.add_theme_font_size_override("font_size", 12)
	box.add_child(footer)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			selected_player = _pick_player(event.position)
		else:
			selected_player = -1
	elif event is InputEventMouseMotion and selected_player >= 0:
		var hit: Variant = _screen_to_court(event.position)
		if hit != null:
			var p: Vector3 = hit
			players[selected_player].node.position = Vector3(clampf(p.x, -COURT_W/2 + 0.45, COURT_W/2 - 0.45), 0, clampf(p.z, 0.45, COURT_D/2 - 0.45))

func _pick_player(screen_pos: Vector2) -> int:
	var best := -1
	var best_dist := 70.0
	for i in range(6):
		var node: Node3D = players[i].node
		var point := camera.unproject_position(node.global_position + Vector3.UP * 0.9)
		var dist := point.distance_to(screen_pos)
		if dist < best_dist:
			best = i
			best_dist = dist
	return best

func _screen_to_court(screen_pos: Vector2):
	var origin := camera.project_ray_origin(screen_pos)
	var direction := camera.project_ray_normal(screen_pos)
	if absf(direction.y) < 0.001:
		return null
	var distance := -origin.y / direction.y
	if distance < 0:
		return null
	return origin + direction * distance

func _check_rules() -> void:
	# Compare each player's foot point. At serve contact, each back-row player must be
	# behind their corresponding front-row player; left-right order is also checked.
	var p := {}
	for i in range(6):
		p[i + 1] = players[i].node.position
	var errors: Array[String] = []
	for pair in [[1,2], [6,3], [5,4]]:
		var back: Vector3 = p[pair[0]]
		var front: Vector3 = p[pair[1]]
		if back.z < front.z - 0.03:
			errors.append("Position %d is in front of position %d." % [pair[0], pair[1]])
	# Court's left side has smaller X. For positions 4-3-2 and 5-6-1, enforce lateral order.
	for trio in [[4,3,2], [5,6,1]]:
		if p[trio[0]].x > p[trio[1]].x + 0.03:
			errors.append("Position %d must be left of position %d." % [trio[0], trio[1]])
		if p[trio[1]].x > p[trio[2]].x + 0.03:
			errors.append("Position %d must be left of position %d." % [trio[1], trio[2]])
	if errors.is_empty():
		_update_status("Legal starting order. Players may move after the serve.")
	else:
		_update_status("Position fault:\n• " + "\n• ".join(errors))

func _reset_positions() -> void:
	var starts := [Vector3(-3,0,2.1), Vector3(0,0,2.1), Vector3(3,0,2.1), Vector3(-3,0,7), Vector3(0,0,7), Vector3(3,0,7)]
	for i in range(6):
		players[i].node.position = starts[i]
	_update_status("Starting positions restored.")

func _update_status(message: String) -> void:
	status_label.text = message

func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	return material
