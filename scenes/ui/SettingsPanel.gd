extends BaseUI

@onready var panel: PanelContainer = $Panel
@onready var close_button: Button = $Panel/VBoxContainer/CloseButton
@onready var master_slider: HSlider = $Panel/VBoxContainer/MasterSlider
@onready var bgm_slider: HSlider = $Panel/VBoxContainer/BgmSlider
@onready var sfx_slider: HSlider = $Panel/VBoxContainer/SfxSlider
@onready var fullscreen_check: CheckBox = $Panel/VBoxContainer/FullscreenCheck


func _ready() -> void:
	super._ready()
	ui_name = "SettingsPanel"
	
	close_button.pressed.connect(on_close)
	master_slider.value_changed.connect(_on_master_volume_changed)
	bgm_slider.value_changed.connect(_on_bgm_volume_changed)
	sfx_slider.value_changed.connect(_on_sfx_volume_changed)
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	
	_load_settings()


func on_open(data: Dictionary = {}) -> void:
	super.on_open(data)
	
	panel.modulate.a = 0.0
	panel.scale = Vector2(0.85, 0.85)
	panel.position.y += 30
	
	var tween = create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_BACK)
	tween.tween_property(panel, "modulate:a", 1.0, 0.35)
	tween.tween_property(panel, "scale", Vector2(1, 1), 0.35).from_current()
	tween.tween_property(panel, "position:y", panel.position.y - 30, 0.35).from_current()


func on_close() -> void:
	var tween = create_tween()
	tween.set_ease(Tween.EASE_IN)
	tween.set_trans(Tween.TRANS_BACK)
	tween.tween_property(panel, "modulate:a", 0.0, 0.25)
	tween.tween_property(panel, "scale", Vector2(0.85, 0.85), 0.25).from_current()
	
	await tween.finished
	super.on_close()


func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load("user://settings.cfg") == OK:
		master_slider.value = config.get_value("audio", "master_volume", 1.0)
		bgm_slider.value = config.get_value("audio", "bgm_volume", 0.8)
		sfx_slider.value = config.get_value("audio", "sfx_volume", 1.0)
		fullscreen_check.button_pressed = config.get_value("display", "fullscreen", false)


func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "master_volume", master_slider.value)
	config.set_value("audio", "bgm_volume", bgm_slider.value)
	config.set_value("audio", "sfx_volume", sfx_slider.value)
	config.set_value("display", "fullscreen", fullscreen_check.button_pressed)
	config.save("user://settings.cfg")


func _on_master_volume_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), linear_to_db(value))
	_save_settings()


func _on_bgm_volume_changed(value: float) -> void:
	var bus_idx: int = AudioServer.get_bus_index("BGM")
	if bus_idx >= 0:
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(value))
	_save_settings()


func _on_sfx_volume_changed(value: float) -> void:
	var bus_idx: int = AudioServer.get_bus_index("SFX")
	if bus_idx >= 0:
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(value))
	_save_settings()


func _on_fullscreen_toggled(button_pressed: bool) -> void:
	if button_pressed:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	_save_settings()
