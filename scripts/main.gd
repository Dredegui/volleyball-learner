extends Node3D

const COURT_W := 9.0
const COURT_D := 18.0
const HALF_D := 9.0
const PLAYER_RADIUS := 0.38
const BASE_ROLE_ORDER := ["Setter", "Outside", "Middle", "Opposite", "Outside", "Libero"]

var players: Array[Dictionary] = []
var selected_player := -1
var status_label: Label
var setter_start := 1
var setter_selector: OptionButton
@onready var camera: Camera3D = $Camera3D

func _ready() -> void:
	_build_ui()
	_create_team()
	_update_status("Drag your six players. Check rotation order before the serve.")

func _create_team() -> void:
	# Slot-number order. From the learner's side, front row is 4-3-2 and back row is 5-6-1.
	var starts := [
		Vector3(3, 0, 7),       # Position 1: back-right
		Vector3(3, 0, 2.1),     # Position 2: front-right
		Vector3(0, 0, 2.1),     # Position 3: front-center
		Vector3(-3, 0, 2.1),    # Position 4: front-left
		Vector3(-3, 0, 7),      # Position 5: back-left
		Vector3(0, 0, 7)        # Position 6: back-center
	]
	var roles := _roles_for_setter_start(setter_start)
	for i in range(6):
		var node := _make_player(i + 1, Color("#38c8b0"), roles[i + 1], false)
		add_child(node)
		node.position = starts[i]
		players.append({"node": node, "slot": i + 1, "role": roles[i + 1], "opponent": false})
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
	label.name = "PlayerLabel"
	label.text = ("·" if opponent else role)
	label.font_size = 70 if not opponent else 30
	label.position.y = 1.75
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color("#ffffff")
	label.outline_size = 30
	label.outline_modulate = Color("000000ff")


	root.add_child(label)
	return root

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(18, 18)
	panel.custom_minimum_size = Vector2(320, 0)
	panel.add_theme_stylebox_override("panel", _ui_panel_style())
	layer.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var heading := Label.new()
	heading.name = "TrainerHeader"
	heading.text = "VOLLEYBALL TRAINER"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 22)
	heading.add_theme_color_override("font_color", Color("#d9fff6"))
	box.add_child(heading)
	var divider := HSeparator.new()
	divider.add_theme_color_override("separator", Color("#42635f"))
	box.add_child(divider)
	var check := Button.new()
	check.text = "Check rotation rules"
	check.custom_minimum_size.y = 42
	_style_button(check, true)
	check.pressed.connect(_check_rules)
	box.add_child(check)
	var reset := Button.new()
	reset.text = "Reset starting positions"
	reset.custom_minimum_size.y = 38
	_style_button(reset, false)
	reset.pressed.connect(_reset_positions)
	box.add_child(reset)
	var setter_row := HBoxContainer.new()
	box.add_child(setter_row)
	var previous_button := Button.new()
	previous_button.text = "◀"
	previous_button.custom_minimum_size = Vector2(42, 38)
	_style_button(previous_button, false)
	previous_button.pressed.connect(_step_setter_start.bind(-1))
	setter_row.add_child(previous_button)
	setter_selector = OptionButton.new()
	setter_selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	setter_selector.custom_minimum_size.y = 38
	setter_selector.add_theme_font_size_override("font_size", 15)
	setter_selector.add_theme_color_override("font_color", Color("#e8f5f2"))
	setter_selector.add_theme_stylebox_override("normal", _button_style(Color("#253b3c"), Color("#506d6c")))
	setter_selector.add_theme_stylebox_override("hover", _button_style(Color("#304a4b"), Color("#76a7a0")))
	for position_number in range(1, 7):
		setter_selector.add_item("Setter in position %d" % position_number, position_number)
	setter_selector.select(setter_start - 1)
	setter_selector.item_selected.connect(_on_setter_position_selected)
	setter_row.add_child(setter_selector)
	var next_button := Button.new()
	next_button.text = "▶"
	next_button.custom_minimum_size = Vector2(42, 38)
	_style_button(next_button, false)
	next_button.pressed.connect(_step_setter_start.bind(1))
	setter_row.add_child(next_button)
	status_label = Label.new()
	status_label.text = ""
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_color_override("font_color", Color("#d7e9e5"))
	status_label.add_theme_font_size_override("font_size", 14)
	box.add_child(status_label)
	panel.custom_minimum_size = Vector2(320, 0)

func _ui_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#132326", 0.94)
	style.border_color = Color("#355653")
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	style.shadow_color = Color(0, 0, 0, 0.16)
	style.shadow_size = 4
	style.shadow_offset = Vector2(0, 2)
	return style

func _button_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(7)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style

func _style_button(button: Button, primary: bool) -> void:
	var base := Color("#17695e") if primary else Color("#253b3c")
	var edge := Color("#54b8a2") if primary else Color("#506d6c")
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", Color("#f1fffb"))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_stylebox_override("normal", _button_style(base, edge))
	button.add_theme_stylebox_override("hover", _button_style(base.lightened(0.13), edge.lightened(0.15)))
	button.add_theme_stylebox_override("pressed", _button_style(base.darkened(0.12), edge))
	button.add_theme_stylebox_override("focus", _button_style(base, edge.lightened(0.25)))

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
	for player in players:
		if not player.opponent:
			p[player.slot] = player.node.position
	var errors: Array[String] = []
	for pair in [[1,2], [6,3], [5,4]]:
		var back: Vector3 = p[pair[0]]
		var front: Vector3 = p[pair[1]]
		if back.z < front.z - 0.03:
			errors.append("%s must stay behind %s." % [_role_description(pair[0]), _role_description(pair[1])])
	# Court's left side has smaller X. For positions 4-3-2 and 5-6-1, enforce lateral order.
	for trio in [[4,3,2], [5,6,1]]:
		if p[trio[0]].x > p[trio[1]].x + 0.03:
			errors.append("%s must be left of %s." % [_role_description(trio[0]), _role_description(trio[1])])
		if p[trio[1]].x > p[trio[2]].x + 0.03:
			errors.append("%s must be left of %s." % [_role_description(trio[1]), _role_description(trio[2])])
	if errors.is_empty():
		_update_status("Legal starting order. Players may move after the serve.")
	else:
		_update_status("Position fault:\n• " + "\n• ".join(errors))

func _role_description(slot: int) -> String:
	for player in players:
		if not player.opponent and player.slot == slot:
			return "%s (%d)" % [player.role, slot]
	return "position %d" % slot

func _reset_positions() -> void:
	var starts := [
		Vector3(3, 0, 7), Vector3(3, 0, 2.1), Vector3(0, 0, 2.1),
		Vector3(-3, 0, 2.1), Vector3(-3, 0, 7), Vector3(0, 0, 7)
	]
	for i in range(6):
		players[i].node.position = starts[i]
	_update_status("")
	_apply_roles()

func _on_setter_position_selected(index: int) -> void:
	setter_start = index + 1
	_apply_roles()
	_update_status("")

func _step_setter_start(step: int) -> void:
	setter_start = posmod(setter_start - 1 + step, 6) + 1
	setter_selector.select(setter_start - 1)
	_apply_roles()
	_update_status("")

func _roles_for_setter_start(start_slot: int) -> Dictionary:
	# Treat the six roles as a cyclic lineup. The selected setter slot anchors the
	# base order there; roles before it wrap around to the end of the sequence.
	var result := {}
	for slot in range(1, 7):
		var role_index := posmod(slot - start_slot, BASE_ROLE_ORDER.size())
		result[slot] = BASE_ROLE_ORDER[role_index]
	return result

func _apply_roles() -> void:
	var roles := _roles_for_setter_start(setter_start)
	for player in players:
		if player.opponent:
			continue
		player.role = roles[player.slot]
		var label: Label3D = player.node.get_node("PlayerLabel")
		label.text = player.role

func _update_status(message: String) -> void:
	status_label.text = message
	status_label.add_theme_color_override(
		"font_color",
		Color("#ff6b6b") if message.begins_with("Position fault") else Color("#d7e9e5")
	)

func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	return material
