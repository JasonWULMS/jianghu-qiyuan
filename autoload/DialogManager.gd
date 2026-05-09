extends Node

## 对话管理器
## 管理游戏中的对话系统

signal dialog_started(dialog_id: String, npc: NPCData)
signal dialog_line_displayed(speaker: String, text: String, portrait: Texture2D)
signal dialog_options_presented(options: Array)
signal dialog_ended()
signal dialog_action_triggered(action: String, data: Dictionary)

var _current_dialog: DialogData = null
var _current_npc: NPCData = null
var _current_line_index: int = 0
var _is_in_dialog: bool = false
var _dialogs: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_register_default_dialogs()


func _register_default_dialogs() -> void:
	# 村长对话
	var chief_greeting: DialogData = DialogData.new()
	chief_greeting.dialog_id = "village_chief_greeting"
	chief_greeting.speaker_name = "村长"
	chief_greeting.dialog_text = "年轻人，欢迎来到青云村。这里是许多江湖新人的起点。"

	var opt1: DialogOption = DialogOption.new()
	opt1.option_text = "请问有什么我可以帮忙的吗？"
	opt1.next_dialog_id = "village_chief_quest"
	opt1.effects = {"relation_village_chief": 5}

	var opt2: DialogOption = DialogOption.new()
	opt2.option_text = "我想了解一下这个村子。"
	opt2.next_dialog_id = "village_chief_info"

	var opt3: DialogOption = DialogOption.new()
	opt3.option_text = "告辞。"
	opt3.next_dialog_id = ""

	chief_greeting.options = [opt1, opt2, opt3]
	_dialogs[chief_greeting.dialog_id] = chief_greeting

	# 村长任务对话
	var chief_quest: DialogData = DialogData.new()
	chief_quest.dialog_id = "village_chief_quest"
	chief_quest.speaker_name = "村长"
	chief_quest.dialog_text = "最近竹林里有些野兽出没，扰得村民们人心惶惶。若你能去清理一些，必有重谢。"

	var quest_opt: DialogOption = DialogOption.new()
	quest_opt.option_text = "我这就去看看。"
	quest_opt.next_dialog_id = ""
	quest_opt.action = "quest"
	quest_opt.action_data = {"quest_id": "clear_bamboo"}

	var quest_opt2: DialogOption = DialogOption.new()
	quest_opt2.option_text = "我需要考虑一下。"
	quest_opt2.next_dialog_id = ""

	chief_quest.options = [quest_opt, quest_opt2]
	_dialogs[chief_quest.dialog_id] = chief_quest

	# 村长介绍对话
	var chief_info: DialogData = DialogData.new()
	chief_info.dialog_id = "village_chief_info"
	chief_info.speaker_name = "村长"
	chief_info.dialog_lines = [
		"青云村已有百年历史，是连接南北的要道。",
		"村中有铁匠铺可以打造兵器，药铺可以购买丹药。",
		"若想修炼武功，可以去村后的练武场。",
		"年轻人，好好努力，他日必成大器！"
	]
	_dialogs[chief_info.dialog_id] = chief_info

	# 铁匠对话
	var blacksmith_greeting: DialogData = DialogData.new()
	blacksmith_greeting.dialog_id = "blacksmith_greeting"
	blacksmith_greeting.speaker_name = "铁匠"
	blacksmith_greeting.dialog_text = "要打造兵器吗？我的手艺可是方圆百里最好的！"

	var shop_opt: DialogOption = DialogOption.new()
	shop_opt.option_text = "看看你的货物。"
	shop_opt.action = "shop"
	shop_opt.action_data = {"shop_id": "blacksmith_shop"}

	var repair_opt: DialogOption = DialogOption.new()
	repair_opt.option_text = "修理装备。"
	repair_opt.action = "repair"

	var leave_opt: DialogOption = DialogOption.new()
	leave_opt.option_text = "下次再来。"
	leave_opt.next_dialog_id = ""

	blacksmith_greeting.options = [shop_opt, repair_opt, leave_opt]
	_dialogs[blacksmith_greeting.dialog_id] = blacksmith_greeting

	# 药师对话
	var herbalist_greeting: DialogData = DialogData.new()
	herbalist_greeting.dialog_id = "herbalist_greeting"
	herbalist_greeting.speaker_name = "药师"
	herbalist_greeting.dialog_text = "身体不适？还是想买些丹药防身？"

	var herb_shop: DialogOption = DialogOption.new()
	herb_shop.option_text = "购买丹药。"
	herb_shop.action = "shop"
	herb_shop.action_data = {"shop_id": "herbalist_shop"}

	var herb_heal: DialogOption = DialogOption.new()
	herb_heal.option_text = "治疗伤势（10金币）"
	herb_heal.conditions = {"gold": 10}
	herb_heal.effects = {"gold": -10}
	herb_heal.action = "heal"
	herb_heal.action_data = {"heal_percent": 100}

	var herb_leave: DialogOption = DialogOption.new()
	herb_leave.option_text = "告辞。"
	herb_leave.next_dialog_id = ""

	herbalist_greeting.options = [herb_shop, herb_heal, herb_leave]
	_dialogs[herbalist_greeting.dialog_id] = herbalist_greeting


func start_dialog(dialog_id: String, npc: NPCData = null) -> void:
	var dialog: DialogData = _dialogs.get(dialog_id)
	if dialog == null:
		push_warning("DialogManager: 对话不存在: " + dialog_id)
		return

	_current_dialog = dialog
	_current_npc = npc
	_current_line_index = 0
	_is_in_dialog = true

	dialog_started.emit(dialog_id, npc)

	if not dialog.effects_on_start.is_empty():
		_apply_effects(dialog.effects_on_start)

	_display_current_line()


func _display_current_line() -> void:
	if _current_dialog == null:
		return

	var text: String = ""
	if _current_dialog.is_multiline():
		if _current_line_index < _current_dialog.dialog_lines.size():
			text = _current_dialog.dialog_lines[_current_line_index]
		else:
			_end_dialog()
			return
	else:
		text = _current_dialog.dialog_text

	dialog_line_displayed.emit(
		_current_dialog.speaker_name,
		text,
		_current_dialog.speaker_portrait
	)


func advance_dialog() -> void:
	if not _is_in_dialog or _current_dialog == null:
		return

	if _current_dialog.is_multiline():
		_current_line_index += 1
		if _current_line_index >= _current_dialog.dialog_lines.size():
			if _current_dialog.has_options():
				_present_options()
			else:
				_end_dialog()
		else:
			_display_current_line()
	else:
		if _current_dialog.has_options():
			_present_options()
		else:
			_end_dialog()


func _present_options() -> void:
	var player: PlayerData = GameManager.get_player_data()
	var valid_options: Array[DialogOption] = _current_dialog.get_valid_options(player)
	dialog_options_presented.emit(valid_options)


func select_option(option_index: int) -> void:
	if _current_dialog == null:
		return

	var player: PlayerData = GameManager.get_player_data()
	var valid_options: Array[DialogOption] = _current_dialog.get_valid_options(player)

	if option_index < 0 or option_index >= valid_options.size():
		return

	var selected: DialogOption = valid_options[option_index]

	selected.apply_effects(player)

	if not selected.action.is_empty():
		dialog_action_triggered.emit(selected.action, selected.action_data)

	if not selected.next_dialog_id.is_empty():
		start_dialog(selected.next_dialog_id, _current_npc)
	else:
		_end_dialog()


func _end_dialog() -> void:
	if _current_dialog != null and not _current_dialog.effects_on_end.is_empty():
		_apply_effects(_current_dialog.effects_on_end)

	_is_in_dialog = false
	_current_dialog = null
	_current_npc = null

	dialog_ended.emit()


func _apply_effects(effects: Dictionary) -> void:
	var player: PlayerData = GameManager.get_player_data()
	if player == null:
		return

	for effect_name in effects:
		var value = effects[effect_name]
		match effect_name:
			"gold":
				player.gold += value
			"experience":
				player.add_experience(value)
			"reputation":
				player.reputation += value
			"virtue":
				player.virtue += value


func is_in_dialog() -> bool:
	return _is_in_dialog


func get_current_npc() -> NPCData:
	return _current_npc


func register_dialog(dialog: DialogData) -> void:
	_dialogs[dialog.dialog_id] = dialog


func get_dialog(dialog_id: String) -> DialogData:
	return _dialogs.get(dialog_id)
