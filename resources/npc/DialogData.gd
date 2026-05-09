extends Resource
class_name DialogData

## 对话数据模型
## 定义对话内容和选项

@export var dialog_id: String = ""
@export var speaker_name: String = ""
@export var speaker_portrait: Texture2D

@export var dialog_text: String = ""
@export_multiline var dialog_lines: Array[String] = []

@export var options: Array[DialogOption] = []

@export var auto_advance: bool = false
@export var auto_advance_delay: float = 2.0

@export var effects_on_start: Dictionary = {}
@export var effects_on_end: Dictionary = {}


func get_valid_options(player: PlayerData) -> Array[DialogOption]:
	var valid: Array[DialogOption] = []
	for option in options:
		if option.meets_conditions(player):
			valid.append(option)
	return valid


func has_options() -> bool:
	return options.size() > 0


func is_multiline() -> bool:
	return dialog_lines.size() > 0
