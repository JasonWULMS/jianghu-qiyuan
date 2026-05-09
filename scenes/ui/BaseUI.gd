extends Control
class_name BaseUI

## UI面板基类
## 所有UI面板继承自此，提供打开/关闭/动画等通用功能

@export var ui_name: String = ""
@export var close_on_back: bool = true
@export var animate_open: bool = false
@export var animate_close: bool = false


func _ready() -> void:
	if close_on_back:
		visibility_changed.connect(_on_visibility_changed)


func on_open(data: Dictionary = {}) -> void:
	if animate_open:
		_play_open_animation()


func on_close() -> void:
	if animate_close:
		_play_close_animation()
	else:
		UIManager.close_ui(ui_name)


func _play_open_animation() -> void:
	modulate.a = 0.0
	var tween := create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_BACK)
	tween.tween_property(self, "modulate:a", 1.0, 0.3)


func _play_close_animation() -> void:
	var tween := create_tween()
	tween.set_ease(Tween.EASE_IN)
	tween.set_trans(Tween.TRANS_BACK)
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	await tween.finished
	UIManager.close_ui(ui_name)


func _on_visibility_changed() -> void:
	if visible:
		_on_show()
	else:
		_on_hide()


func _on_show() -> void:
	pass


func _on_hide() -> void:
	pass


func _unhandled_input(event: InputEvent) -> void:
	if close_on_back and Input.is_action_just_pressed("ui_cancel"):
		on_close()
		accept_event()
