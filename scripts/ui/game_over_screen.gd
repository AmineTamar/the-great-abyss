class_name GameOverScreen
extends Control
## End-of-run overlay (victory or defeat) with the run summary. Runs while the tree is paused. Restart with
## the "restart" action (Enter / controller A or Start) after a short delay, or with the button.

signal restart_requested

@export var input_delay := 0.6  ## Seconds before restart input is accepted (avoids accidental restarts).

var _opened_at := 0

@onready var _title: Label = $Box/Title
@onready var _summary: Label = %Summary
@onready var _button: Button = %RestartButton


func _ready() -> void:
	hide()
	_button.pressed.connect(_request)


func open(title: String, summary: String) -> void:
	_title.text = title
	_title.add_theme_color_override(&"font_color", Color(1.0, 0.85, 0.35) if title == "VICTORY" else Color.WHITE)
	_summary.text = summary
	_opened_at = Time.get_ticks_msec()
	show()
	_button.grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"restart"):
		get_viewport().set_input_as_handled()
		_request()


func _request() -> void:
	if Time.get_ticks_msec() - _opened_at >= int(input_delay * 1000.0):
		restart_requested.emit()
