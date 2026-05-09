extends Control

## 主菜单场景脚本

@onready var new_game_button: Button = $MainContainer/NewGameButton
@onready var continue_button: Button = $MainContainer/ContinueButton
@onready var settings_button: Button = $MainContainer/SettingsButton
@onready var quit_button: Button = $MainContainer/QuitButton
@onready var main_container: VBoxContainer = $MainContainer


func _ready() -> void:
	new_game_button.pressed.connect(_on_new_game_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	
	_play_enter_animation()
	_refresh_continue_button()


func _play_enter_animation() -> void:
	modulate.a = 0.0
	main_container.position.y -= 50
	
	var tween = create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_BACK)
	tween.tween_property(self, "modulate:a", 1.0, 0.8)
	tween.tween_property(main_container, "position:y", main_container.position.y + 50, 0.8).from_current()
	
	await get_tree().process_frame
	for child in main_container.get_children():
		if child is Button or child is PanelContainer:
			var child_tween = create_tween()
			child_tween.set_ease(Tween.EASE_OUT)
			child_tween.set_trans(Tween.TRANS_BOUNCE)
			child_tween.tween_property(child, "scale", Vector2(1, 1), 0.3).from(Vector2(0.95, 0.95))


func _refresh_continue_button() -> void:
	var slots: Array[Dictionary] = SaveSystem.get_save_slots()
	var has_save := false
	for slot in slots:
		if slot.get("exists", false):
			has_save = true
			break
	continue_button.disabled = not has_save


func _on_new_game_pressed() -> void:
	GameManager.start_new_game()


func _on_continue_pressed() -> void:
	var slots: Array[Dictionary] = SaveSystem.get_save_slots()
	var latest_slot := -1
	var latest_time := 0
	
	for slot in slots:
		if slot.get("exists", false):
			var t: int = slot.get("timestamp", 0)
			if t > latest_time:
				latest_time = t
				latest_slot = slot.get("slot", 0)
	
	if latest_slot >= 0:
		GameManager.load_save(latest_slot)


func _on_settings_pressed() -> void:
	UIManager.open_ui("SettingsPanel")


func _on_quit_pressed() -> void:
	GameManager.quit_game()
