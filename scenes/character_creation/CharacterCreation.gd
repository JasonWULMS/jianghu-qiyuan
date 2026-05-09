extends Control

const MIN_STAT_VALUE: float = 5.0
const MAX_STAT_VALUE: float = 20.0
const STAT_TOTAL_MIN: float = 60.0
const STAT_TOTAL_MAX: float = 80.0

@onready var name_input: LineEdit = $MainContainer/LeftPanel/VBoxContainer/NameInput
@onready var gender_male: Button = $MainContainer/LeftPanel/VBoxContainer/GenderContainer/GenderMale
@onready var gender_female: Button = $MainContainer/LeftPanel/VBoxContainer/GenderContainer/GenderFemale
@onready var background_option: OptionButton = $MainContainer/LeftPanel/VBoxContainer/BackgroundOption
@onready var background_desc_label: Label = $MainContainer/LeftPanel/VBoxContainer/BackgroundDesc

@onready var strength_label: Label = $MainContainer/RightPanel/VBoxContainer/StatsContainer/StrengthValue
@onready var agility_label: Label = $MainContainer/RightPanel/VBoxContainer/StatsContainer/AgilityValue
@onready var endurance_label: Label = $MainContainer/RightPanel/VBoxContainer/StatsContainer/EnduranceValue
@onready var intelligence_label: Label = $MainContainer/RightPanel/VBoxContainer/StatsContainer/IntelligenceValue
@onready var spirit_label: Label = $MainContainer/RightPanel/VBoxContainer/StatsContainer/SpiritValue
@onready var charm_label: Label = $MainContainer/RightPanel/VBoxContainer/StatsContainer/CharmValue
@onready var stats_total_label: Label = $MainContainer/RightPanel/VBoxContainer/StatsContainer/StatsTotalValue

@onready var trait1_label: Label = $MainContainer/RightPanel/VBoxContainer/TraitsContainer/Trait1Name
@onready var trait1_desc: Label = $MainContainer/RightPanel/VBoxContainer/TraitsContainer/Trait1Desc
@onready var trait2_label: Label = $MainContainer/RightPanel/VBoxContainer/TraitsContainer/Trait2Name
@onready var trait2_desc: Label = $MainContainer/RightPanel/VBoxContainer/TraitsContainer/Trait2Desc

@onready var reroll_stats_button: Button = $MainContainer/RightPanel/VBoxContainer/RerollStatsButton
@onready var reroll_traits_button: Button = $MainContainer/RightPanel/VBoxContainer/RerollTraitsButton
@onready var confirm_button: Button = $BottomContainer/ConfirmButton
@onready var back_button: Button = $BottomContainer/BackButton

var _selected_gender: int = 0
var _current_stats: Dictionary = {}
var _current_traits: Array[TraitData] = []
var _backgrounds: Array[BackgroundData] = []
var _available_traits: Array[TraitData] = []

var _random_names_male: Array[String] = ["云飞扬", "萧峰", "段誉", "令狐冲", "张无忌"]
var _random_names_female: Array[String] = ["赵敏", "黄蓉", "小龙女", "王语嫣", "周芷若"]

func _ready() -> void:
	randomize()
	_setup_signals()
	_load_backgrounds()
	_load_traits()
	_randomize_all()
	_play_enter_animation()

func _setup_signals() -> void:
	gender_male.pressed.connect(_on_gender_male_pressed)
	gender_female.pressed.connect(_on_gender_female_pressed)
	background_option.item_selected.connect(_on_background_selected)
	reroll_stats_button.pressed.connect(_on_reroll_stats_pressed)
	reroll_traits_button.pressed.connect(_on_reroll_traits_pressed)
	confirm_button.pressed.connect(_on_confirm_pressed)
	back_button.pressed.connect(_on_back_pressed)

func _load_backgrounds() -> void:
	var bg1 := BackgroundData.new()
	bg1.background_id = "commoner"
	bg1.background_name = "平民子弟"
	bg1.description = "出身平凡人家，自幼习武强身，心怀江湖梦。"
	bg1.base_stat_modifiers = {"strength": 1.0, "endurance": 1.0}
	bg1.starting_gold = 50
	_backgrounds.append(bg1)

	var bg2 := BackgroundData.new()
	bg2.background_id = "noble"
	bg2.background_name = "世家子弟"
	bg2.description = "出身武林世家，自幼接受严格训练，资源丰厚。"
	bg2.base_stat_modifiers = {"intelligence": 2.0, "spirit": 1.0}
	bg2.starting_gold = 200
	_backgrounds.append(bg2)

	var bg3 := BackgroundData.new()
	bg3.background_id = "orphan"
	bg3.background_name = "江湖孤儿"
	bg3.description = "自幼流落江湖，见惯世态炎凉，意志坚韧。"
	bg3.base_stat_modifiers = {"agility": 2.0, "charm": -1.0}
	bg3.starting_gold = 20
	_backgrounds.append(bg3)

	background_option.clear()
	for bg in _backgrounds:
		background_option.add_item(bg.background_name)

	if _backgrounds.size() > 0:
		background_option.selected = 0
		_update_background_desc()

func _load_traits() -> void:
	var t1 := TraitData.new()
	t1.trait_id = "strong"
	t1.trait_name = "天生神力"
	t1.description = "力大无穷，攻击力提升"
	t1.is_positive = true
	t1.stat_modifiers = {"strength": 3.0}
	t1.rarity = 1
	_available_traits.append(t1)

	var t2 := TraitData.new()
	t2.trait_id = "swift"
	t2.trait_name = "身轻如燕"
	t2.description = "行动敏捷，速度提升"
	t2.is_positive = true
	t2.stat_modifiers = {"agility": 3.0}
	t2.rarity = 1
	_available_traits.append(t2)

	var t3 := TraitData.new()
	t3.trait_id = "wise"
	t3.trait_name = "天资聪颖"
	t3.description = "悟性极高，修炼速度提升"
	t3.is_positive = true
	t3.stat_modifiers = {"intelligence": 3.0}
	t3.rarity = 1
	_available_traits.append(t3)

	var t4 := TraitData.new()
	t4.trait_id = "lucky"
	t4.trait_name = "福星高照"
	t4.description = "运气极佳，各项属性小幅提升"
	t4.is_positive = true
	t4.stat_modifiers = {"strength": 1.0, "agility": 1.0, "endurance": 1.0, "intelligence": 1.0, "spirit": 1.0, "charm": 1.0}
	t4.rarity = 2
	_available_traits.append(t4)

func _randomize_all() -> void:
	_randomize_name()
	_randomize_stats()
	_randomize_traits()
	_update_ui()

func _randomize_name() -> void:
	if _selected_gender == 0:
		name_input.text = _random_names_male.pick_random()
	else:
		name_input.text = _random_names_female.pick_random()

func _randomize_stats() -> void:
	var total_target: float = randf_range(STAT_TOTAL_MIN, STAT_TOTAL_MAX)
	var remaining: float = total_target
	var stat_names := ["strength", "agility", "endurance", "intelligence", "spirit", "charm"]

	_current_stats.clear()

	for i in range(stat_names.size() - 1):
		var stat_name: String = stat_names[i]
		var max_for_this: float = min(remaining - (stat_names.size() - 1 - i) * MIN_STAT_VALUE, MAX_STAT_VALUE)
		var min_for_this: float = max(MIN_STAT_VALUE, remaining - (stat_names.size() - 1 - i) * MAX_STAT_VALUE)
		var value: float = randf_range(min_for_this, max_for_this)
		_current_stats[stat_name] = snapped(value, 0.5)
		remaining -= value

	var last_stat: String = stat_names[-1]
	_current_stats[last_stat] = snapped(clamp(remaining, MIN_STAT_VALUE, MAX_STAT_VALUE), 0.5)

func _randomize_traits() -> void:
	_current_traits.clear()

	var positive_traits: Array[TraitData] = []
	for t in _available_traits:
		if t.is_positive:
			positive_traits.append(t)

	positive_traits.shuffle()

	var num_positive: int = randi_range(1, 2)
	for i in range(min(num_positive, positive_traits.size())):
		_current_traits.append(positive_traits[i])

func _update_background_desc() -> void:
	var idx: int = background_option.selected
	if idx >= 0 and idx < _backgrounds.size():
		background_desc_label.text = _backgrounds[idx].description
	else:
		background_desc_label.text = "选择出身背景"

func _update_ui() -> void:
	strength_label.text = str(_current_stats.get("strength", 10.0))
	agility_label.text = str(_current_stats.get("agility", 10.0))
	endurance_label.text = str(_current_stats.get("endurance", 10.0))
	intelligence_label.text = str(_current_stats.get("intelligence", 10.0))
	spirit_label.text = str(_current_stats.get("spirit", 10.0))
	charm_label.text = str(_current_stats.get("charm", 10.0))

	var total := 0.0
	for stat_value in _current_stats.values():
		total += stat_value
	stats_total_label.text = str(snapped(total, 0.1))

	if _current_traits.size() >= 1:
		trait1_label.text = _current_traits[0].trait_name
		var color: Color = Color(0.4, 0.9, 0.4, 1) if _current_traits[0].is_positive else Color(0.9, 0.4, 0.4, 1)
		trait1_label.add_theme_color_override("font_color", color)
		trait1_desc.text = _current_traits[0].description
	else:
		trait1_label.text = "无"
		trait1_desc.text = ""

	if _current_traits.size() >= 2:
		trait2_label.text = _current_traits[1].trait_name
		var color2: Color = Color(0.4, 0.9, 0.4, 1) if _current_traits[1].is_positive else Color(0.9, 0.4, 0.4, 1)
		trait2_label.add_theme_color_override("font_color", color2)
		trait2_desc.text = _current_traits[1].description
	else:
		trait2_label.text = "无"
		trait2_desc.text = ""

func _play_enter_animation() -> void:
	modulate.a = 0.0
	var tween := create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_QUAD)
	tween.tween_property(self, "modulate:a", 1.0, 0.5)

func _on_gender_male_pressed() -> void:
	_selected_gender = 0
	gender_male.button_pressed = true
	gender_female.button_pressed = false
	_randomize_name()

func _on_gender_female_pressed() -> void:
	_selected_gender = 1
	gender_male.button_pressed = false
	gender_female.button_pressed = true
	_randomize_name()

func _on_background_selected(_index: int) -> void:
	_update_background_desc()

func _on_reroll_stats_pressed() -> void:
	_randomize_stats()
	_update_ui()

func _on_reroll_traits_pressed() -> void:
	_randomize_traits()
	_update_ui()

func _on_confirm_pressed() -> void:
	var player_name := name_input.text.strip_edges()
	if player_name.is_empty():
		player_name = "无名侠客"

	var player_data := PlayerData.new()
	player_data.player_name = player_name
	player_data.gender = _selected_gender
	player_data.age = 18

	player_data.strength = _current_stats.get("strength", 10.0)
	player_data.agility = _current_stats.get("agility", 10.0)
	player_data.endurance = _current_stats.get("endurance", 10.0)
	player_data.intelligence = _current_stats.get("intelligence", 10.0)
	player_data.spirit = _current_stats.get("spirit", 10.0)
	player_data.charm = _current_stats.get("charm", 10.0)

	var bg_index := background_option.selected
	if bg_index >= 0 and bg_index < _backgrounds.size():
		_backgrounds[bg_index].apply_to_player(player_data)

	for t in _current_traits:
		t.apply_to_player(player_data)

	player_data._recalculate_combat_stats()
	player_data.health = player_data.max_health
	player_data.inner_power = player_data.max_inner_power

	GameManager.set_player_data(player_data)
	GameManager.start_game_after_creation()

func _on_back_pressed() -> void:
	GameManager.return_to_main_menu()
