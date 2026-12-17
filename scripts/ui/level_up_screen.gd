class_name LevelUpScreen
extends Control
## Level-up choice overlay (runs while the tree is paused). Three cards with name, symbol, rank and next
## effect and a procedural icon; pick with the mouse, 1 / 2 / 3, or focus (arrows, D-pad, stick) + accept. Reroll with Q /
## controller Y while rerolls remain. Input is ignored for `input_delay` after opening, so held gameplay
## buttons never pick a card by accident; accepted input is consumed, so it never reaches gameplay.

signal chosen(id: StringName)
signal reroll_requested

@export_range(0.0, 1.0, 0.05, "suffix:s") var input_delay := 0.35
@export var card_size := Vector2(270, 300)

var _choices: Array[StringName] = []
var _cards: Array[Button] = []
var _opened_at := 0
var _title := Label.new()
var _hint := Label.new()
var _row := HBoxContainer.new()
var _reroll := Button.new()


func _ready() -> void:
	hide()
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.06, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override(&"separation", 16)
	add_child(box)
	_title.add_theme_font_size_override(&"font_size", 38)
	_title.add_theme_color_override(&"font_color", Color(1.0, 0.85, 0.35))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title)
	_hint.add_theme_font_size_override(&"font_size", 16)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_hint)
	_row.add_theme_constant_override(&"separation", 22)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(_row)
	_reroll.custom_minimum_size = Vector2(260, 40)
	_reroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_reroll.add_theme_font_size_override(&"font_size", 17)
	_reroll.pressed.connect(_request_reroll)
	box.add_child(_reroll)


func open(choices: Array[StringName], progression: Progression) -> void:
	_choices = choices
	for card in _cards:
		card.queue_free()
	_cards.clear()
	for i in choices.size():
		var card := _make_card(i, choices[i], progression)
		_row.add_child(card)
		_cards.append(card)
	for i in _cards.size():  # wrap focus around the row
		_cards[i].focus_neighbor_left = _cards[(i + _cards.size() - 1) % _cards.size()].get_path()
		_cards[i].focus_neighbor_right = _cards[(i + 1) % _cards.size()].get_path()
		_cards[i].focus_neighbor_bottom = _reroll.get_path()
	_title.text = "LEVEL UP!   Lv %d" % (progression.level - progression.pending + 1)
	var more := progression.pending - 1
	_hint.text = "Choose an upgrade:  click,  1 / 2 / 3,  or arrows / D-pad + Enter / A" + \
		("     (%d more level-up%s waiting)" % [more, "s" if more > 1 else ""] if more > 0 else "")
	_reroll.text = "Reroll  [Q / Y]   %d left" % progression.rerolls
	_reroll.disabled = progression.rerolls <= 0
	_opened_at = Time.get_ticks_msec()
	show()
	if not _cards.is_empty():
		_focus.call_deferred(_cards[0])


func _focus(card: Button) -> void:
	if is_instance_valid(card) and card.is_inside_tree() and visible:
		card.grab_focus()


func close() -> void:
	hide()


func _ready_for_input() -> bool:
	return visible and Time.get_ticks_msec() - _opened_at >= int(input_delay * 1000.0)


func _make_card(index: int, id: StringName, progression: Progression) -> Button:
	var card := Button.new()
	card.custom_minimum_size = card_size
	var color := Upgrades.color(id)
	for state: String in ["normal", "hover", "focus", "pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.07, 0.07, 0.11, 0.96) if state == "normal" else Color(0.14, 0.14, 0.22, 0.98)
		style.border_color = color if state != "normal" else color.darkened(0.35)
		style.set_border_width_all(5 if state != "normal" else 3)
		style.set_corner_radius_all(10)
		card.add_theme_stylebox_override(state, style)
	card.pressed.connect(_pick.bind(index))
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 14
	box.offset_right = -14
	box.offset_top = 12
	box.offset_bottom = -12
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override(&"separation", 8)
	card.add_child(box)
	var rank := progression.rank(id)
	var kind := "PASSIVE"
	var rank_text := "Rank %d -> %d  (max %d)" % [rank, rank + 1, Upgrades.max_rank(id)]
	if Upgrades.is_weapon(id):
		kind = "NEW WEAPON" if rank == 0 else "WEAPON"
		if rank == 0:
			rank_text = "Slot %d / %d" % [progression.weapons.size() + 1, Upgrades.MAX_WEAPONS]
	elif Upgrades.FALLBACKS.has(id):
		kind = "REWARD"
		rank_text = ""
	elif Upgrades.is_ability_upgrade(id):
		kind = "ABILITY"
	_label(box, "%d   %s" % [index + 1, kind], 14, color if kind == "ABILITY" else Color(0.75, 0.75, 0.85))
	var icon := UpgradeIcon.new()
	icon.custom_minimum_size = Vector2(0, 64)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.id = id
	box.add_child(icon)
	_label(box, Upgrades.display_name(id), 23, Color.WHITE)
	_label(box, rank_text, 15, Color(1.0, 0.85, 0.4))
	var desc := _label(box, Upgrades.next_text(id, rank), 17, Color(0.88, 0.9, 0.95))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return card


func _label(parent: Node, text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _pick(index: int) -> void:
	if _ready_for_input() and index < _choices.size():
		chosen.emit(_choices[index])


func _request_reroll() -> void:
	if _ready_for_input() and not _reroll.disabled:
		reroll_requested.emit()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if not _ready_for_input():  # swallow everything until input is accepted
		if event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton:
			get_viewport().set_input_as_handled()
		return
	var key := event as InputEventKey
	if key and key.pressed and not key.echo:
		var n := [KEY_1, KEY_2, KEY_3].find(key.physical_keycode)
		if n < 0:
			n = [KEY_KP_1, KEY_KP_2, KEY_KP_3].find(key.physical_keycode)
		if n >= 0:
			get_viewport().set_input_as_handled()
			_pick(n)
			return
	if event.is_action_pressed(&"reroll"):
		get_viewport().set_input_as_handled()
		_request_reroll()
