extends Control

const PILLAR_SEGMENTS := 8

var _pillar_segments: Array[ColorRect] = []
var _screen_overlay: ColorRect
var _title_label: Label

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_create_background()
	_create_pillar()
	_create_title()
	await get_tree().process_frame
	_start_animation()


func _create_background() -> void:
	var bg := ColorRect.new()
	bg.name = "Background"
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.05, 0.1, 0.05, 1.0)
	add_child(bg)
	
	_screen_overlay = ColorRect.new()
	_screen_overlay.name = "ScreenOverlay"
	_screen_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen_overlay.color = Color(0.0, 0.0, 0.0, 1.0)
	_screen_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_screen_overlay)


func _create_pillar() -> void:
	var viewport_size := get_viewport_rect().size
	var pillar_width := 40.0
	var pillar_total_height := 300.0
	var segment_height := pillar_total_height / float(PILLAR_SEGMENTS)
	var pillar_x := viewport_size.x * 0.5
	var pillar_y := viewport_size.y - pillar_total_height - 50
	
	for i in range(PILLAR_SEGMENTS):
		var seg := ColorRect.new()
		seg.name = "PillarSeg" + str(i)
		seg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		seg.position = Vector2(pillar_x - pillar_width / 2.0, pillar_y + i * segment_height)
		seg.size = Vector2(pillar_width, segment_height)
		seg.pivot_offset = Vector2(pillar_width / 2.0, segment_height / 2.0)
		
		var t := float(i) / float(PILLAR_SEGMENTS - 1)
		seg.color = Color(
			lerpf(0.25, 0.4, t),
			lerpf(0.12, 0.22, t),
			lerpf(0.05, 0.1, t),
			1.0
		)
		
		add_child(seg)
		_pillar_segments.append(seg)


func _create_title() -> void:
	_title_label = Label.new()
	_title_label.name = "TitleLabel"
	_title_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_title_label.position = Vector2(-150.0, 80.0)
	_title_label.size = Vector2(300.0, 60.0)
	_title_label.text = "江湖奇缘"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 52)
	_title_label.add_theme_color_override("font_color", Color(0.95, 0.8, 0.4, 1.0))
	_title_label.modulate = Color(1.0, 1.0, 1.0, 0.0)
	add_child(_title_label)


func _start_animation() -> void:
	await _fade_in()
	await _show_title_text()
	await get_tree().create_timer(1.0).timeout
	await _execute_slash()
	await get_tree().create_timer(0.5).timeout
	await _pillar_collapse()
	await get_tree().create_timer(0.5).timeout
	await _fade_to_black()
	await get_tree().create_timer(0.3).timeout
	_transition_to_main_menu()


func _fade_in() -> void:
	var tween := create_tween()
	tween.tween_property(_screen_overlay, "color:a", 0.0, 1.0).from(1.0)
	await tween.finished


func _show_title_text() -> void:
	_title_label.modulate.a = 0.0
	
	var tween := create_tween()
	tween.tween_property(_title_label, "modulate:a", 1.0, 0.8)
	await tween.finished


func _execute_slash() -> void:
	var flash := ColorRect.new()
	flash.name = "SlashFlash"
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.color = Color(0.9, 0.95, 1.0, 0.4)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)
	
	var tween := create_tween()
	tween.tween_property(flash, "color:a", 0.0, 0.15)
	tween.finished.connect(flash.queue_free)
	await tween.finished


func _pillar_collapse() -> void:
	var viewport_size := get_viewport_rect().size
	var ground_y := viewport_size.y - 50
	
	for i in range(_pillar_segments.size()):
		var seg: Node = _pillar_segments[i]
		
		var tween := create_tween()
		tween.set_parallel(true)
		
		var slide_dir: float = 1.0 if (i % 2 == 0) else -1.0
		var slide_dist: float = randf_range(20.0, 60.0)
		
		tween.tween_property(seg, "position:x", seg.position.x + slide_dir * slide_dist, 0.3)
		tween.tween_property(seg, "position:y", ground_y + randf_range(5.0, 20.0), 0.4)
		tween.tween_property(seg, "rotation", deg_to_rad(slide_dir * randf_range(5.0, 20.0)), 0.4)
	
	await get_tree().create_timer(0.5).timeout


func _fade_to_black() -> void:
	var tween := create_tween()
	tween.tween_property(_screen_overlay, "color:a", 1.0, 0.8)
	await tween.finished


func _transition_to_main_menu() -> void:
	if GameManager.has_method("on_splash_finished"):
		GameManager.on_splash_finished()
	else:
		get_tree().change_scene_to_file("res://scenes/main_menu/MainMenu.tscn")
