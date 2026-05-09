extends Control

## 战斗界面
## 显示战斗信息和操作按钮

const BATTLE_SCENE_PATH := "res://scenes/battle/BattleScene.tscn"

@onready var enemy_container: HBoxContainer = $BattleArea/EnemyContainer
@onready var player_info: PanelContainer = $BottomArea/PlayerInfo
@onready var action_panel: PanelContainer = $BottomArea/ActionPanel
@onready var skill_panel: PanelContainer = $BottomArea/SkillPanel
@onready var log_panel: PanelContainer = $RightArea/LogPanel
@onready var log_label: RichTextLabel = $RightArea/LogPanel/ScrollContainer/LogLabel

# 玩家信息节点
@onready var player_name_label: Label = $BottomArea/PlayerInfo/VBox/NameLabel
@onready var player_hp_bar: ProgressBar = $BottomArea/PlayerInfo/VBox/HPBar
@onready var player_hp_label: Label = $BottomArea/PlayerInfo/VBox/HPLabel
@onready var player_ip_bar: ProgressBar = $BottomArea/PlayerInfo/VBox/IPBar
@onready var player_ip_label: Label = $BottomArea/PlayerInfo/VBox/IPLabel

# 操作按钮
@onready var attack_button: Button = $BottomArea/ActionPanel/VBox/AttackButton
@onready var skill_button: Button = $BottomArea/ActionPanel/VBox/SkillButton
@onready var defend_button: Button = $BottomArea/ActionPanel/VBox/DefendButton
@onready var flee_button: Button = $BottomArea/ActionPanel/VBox/FleeButton

# 技能按钮容器
@onready var skill_list: VBoxContainer = $BottomArea/SkillPanel/ScrollContainer/SkillList
@onready var back_button: Button = $BottomArea/SkillPanel/BackButton

var _enemy_portraits: Array[Control] = []
var _selected_target: int = 0
var _battle_log: String = ""


func _ready() -> void:
	_setup_signals()
	_hide_skill_panel()


func _setup_signals() -> void:
	attack_button.pressed.connect(_on_attack_pressed)
	skill_button.pressed.connect(_on_skill_pressed)
	defend_button.pressed.connect(_on_defend_pressed)
	flee_button.pressed.connect(_on_flee_pressed)
	back_button.pressed.connect(_hide_skill_panel)

	# 连接战斗管理器信号
	if not BattleManager.action_performed.is_connected(_on_action_performed):
		BattleManager.action_performed.connect(_on_action_performed)
	if not BattleManager.unit_damaged.is_connected(_on_unit_damaged):
		BattleManager.unit_damaged.connect(_on_unit_damaged)
	if not BattleManager.unit_healed.is_connected(_on_unit_healed):
		BattleManager.unit_healed.connect(_on_unit_healed)
	if not BattleManager.unit_died.is_connected(_on_unit_died):
		BattleManager.unit_died.connect(_on_unit_died)
	if not BattleManager.turn_started.is_connected(_on_turn_started):
		BattleManager.turn_started.connect(_on_turn_started)
	if not BattleManager.battle_ended.is_connected(_on_battle_ended):
		BattleManager.battle_ended.connect(_on_battle_ended)


func initialize_battle(enemies: Array[Dictionary], rewards: Dictionary = {}) -> void:
	_clear_enemy_portraits()
	_create_enemy_portraits(enemies)
	_update_player_info()
	_clear_log()
	_add_log("战斗开始！")

	# 获取玩家数据并开始战斗
	var player_data: PlayerData = GameManager.get_player_data()
	BattleManager.start_battle(player_data, enemies, rewards)


func _clear_enemy_portraits() -> void:
	for portrait in _enemy_portraits:
		portrait.queue_free()
	_enemy_portraits.clear()


func _create_enemy_portraits(enemies: Array[Dictionary]) -> void:
	for i in range(enemies.size()):
		var enemy_data = enemies[i]
		var portrait := _create_enemy_portrait(enemy_data, i)
		enemy_container.add_child(portrait)
		_enemy_portraits.append(portrait)


func _create_enemy_portrait(data: Dictionary, index: int) -> Control:
	var container := VBoxContainer.new()
	container.alignment = BoxContainer.ALIGNMENT_CENTER

	# 敌人名称
	var name_label := Label.new()
	name_label.text = data.get("name", "敌人")
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	container.add_child(name_label)

	# 生命条
	var hp_bar := ProgressBar.new()
	hp_bar.custom_minimum_size = Vector2(100, 20)
	hp_bar.max_value = data.get("max_health", 100)
	hp_bar.value = data.get("max_health", 100)
	hp_bar.show_percentage = false
	container.add_child(hp_bar)

	# 生命值标签
	var hp_label := Label.new()
	hp_label.text = "%d/%d" % [data.get("max_health", 100), data.get("max_health", 100)]
	hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	container.add_child(hp_label)

	# 选择按钮
	var select_btn := Button.new()
	select_btn.text = "选择"
	select_btn.pressed.connect(_on_enemy_selected.bind(index))
	container.add_child(select_btn)

	# 存储引用
	container.set_meta("hp_bar", hp_bar)
	container.set_meta("hp_label", hp_label)
	container.set_meta("select_btn", select_btn)
	container.set_meta("enemy_index", index)

	return container


func _update_player_info() -> void:
	var player: CombatUnitData = BattleManager.get_player_unit()
	if player == null:
		return

	player_name_label.text = player.unit_name
	player_hp_bar.max_value = player.max_health
	player_hp_bar.value = player.health
	player_hp_label.text = "%d/%d" % [int(player.health), int(player.max_health)]

	player_ip_bar.max_value = player.max_inner_power
	player_ip_bar.value = player.inner_power
	player_ip_label.text = "%d/%d" % [int(player.inner_power), int(player.max_inner_power)]


func _update_enemy_info() -> void:
	var enemies := BattleManager.get_enemy_units()
	for i in range(_enemy_portraits.size()):
		if i < enemies.size():
			var enemy: CombatUnitData = enemies[i]
			var portrait: Control = _enemy_portraits[i]
			var hp_bar: ProgressBar = portrait.get_meta("hp_bar")
			var hp_label: Label = portrait.get_meta("hp_label")
			var select_btn: Button = portrait.get_meta("select_btn")

			hp_bar.max_value = enemy.max_health
			hp_bar.value = enemy.health
			hp_label.text = "%d/%d" % [int(enemy.health), int(enemy.max_health)]

			# 更新选择按钮状态
			select_btn.disabled = not enemy.is_alive()
			if not enemy.is_alive():
				portrait.modulate.a = 0.5


func _on_attack_pressed() -> void:
	if BattleManager.is_player_turn():
		BattleManager.player_attack(_selected_target)


func _on_skill_pressed() -> void:
	_show_skill_panel()


func _on_defend_pressed() -> void:
	if BattleManager.is_player_turn():
		BattleManager.player_defend()


func _on_flee_pressed() -> void:
	if BattleManager.is_player_turn():
		BattleManager.player_flee()


func _on_enemy_selected(index: int) -> void:
	_selected_target = index
	# 更新选中状态
	for i in range(_enemy_portraits.size()):
		var portrait: Control = _enemy_portraits[i]
		if i == index:
			portrait.modulate = Color(1.2, 1.2, 0.8)
		else:
			portrait.modulate = Color.WHITE


func _show_skill_panel() -> void:
	action_panel.hide()
	skill_panel.show()
	_populate_skill_list()


func _hide_skill_panel() -> void:
	skill_panel.hide()
	action_panel.show()


func _populate_skill_list() -> void:
	# 清除现有技能按钮
	for child in skill_list.get_children():
		child.queue_free()

	var player: CombatUnitData = BattleManager.get_player_unit()
	if player == null:
		return

	for martial_id in player.martial_arts:
		var martial: MartialArtData = BattleManager.get_martial_art(martial_id)
		if martial == null:
			continue

		var level: int = player.martial_levels.get(martial_id, 1)
		var ip_cost: float = martial.get_inner_power_cost_at_level(level)
		var can_use := player.inner_power >= ip_cost and not player.is_on_cooldown(martial_id)

		var btn := Button.new()
		btn.text = "%s (Lv.%d) - %d内力" % [martial.martial_name, level, int(ip_cost)]
		btn.disabled = not can_use

		if martial.cooldown > 0 and player.is_on_cooldown(martial_id):
			btn.text += " [冷却:%d]" % player.get_cooldown(martial_id)

		btn.pressed.connect(_on_skill_selected.bind(martial_id))
		skill_list.add_child(btn)


func _on_skill_selected(martial_id: String) -> void:
	_hide_skill_panel()
	if BattleManager.is_player_turn():
		BattleManager.player_use_martial(martial_id, _selected_target)


func _on_action_performed(action: Dictionary) -> void:
	var log_text := ""
	match action.get("type"):
		"attack":
			var attacker: CombatUnitData = action.get("attacker")
			var target: CombatUnitData = action.get("target")
			var damage: float = action.get("damage", 0)
			var is_crit: bool = action.get("is_crit", false)
			log_text = "%s 攻击 %s，造成 %d 点伤害！" % [attacker.unit_name, target.unit_name, int(damage)]
			if is_crit:
				log_text += "（暴击！）"
		"martial":
			var attacker: CombatUnitData = action.get("attacker")
			var target: CombatUnitData = action.get("target")
			var martial_name: String = action.get("martial", "")
			var damage: float = action.get("damage", 0)
			log_text = "%s 使用 %s，对 %s 造成 %d 点伤害！" % [attacker.unit_name, martial_name, target.unit_name, int(damage)]
		"heal":
			var user: CombatUnitData = action.get("user")
			var amount: float = action.get("amount", 0)
			log_text = "%s 恢复了 %d 点生命！" % [user.unit_name, int(amount)]
		"defend":
			var unit: CombatUnitData = action.get("unit")
			log_text = "%s 进入防御姿态。" % unit.unit_name
		"restore_ip":
			var user: CombatUnitData = action.get("user")
			var amount: float = action.get("amount", 0)
			log_text = "%s 恢复了 %d 点内力。" % [user.unit_name, int(amount)]
		"effect_applied":
			var target: CombatUnitData = action.get("target")
			var effect: String = action.get("effect", "")
			log_text = "%s 受到 %s 效果影响！" % [target.unit_name, _get_effect_name(effect)]
		"flee_failed":
			log_text = "逃跑失败！"
		"failed":
			log_text = "行动失败：%s" % action.get("reason", "未知原因")

	if not log_text.is_empty():
		_add_log(log_text)


func _on_unit_damaged(unit: CombatUnitData, damage: float, is_crit: bool) -> void:
	_update_player_info()
	_update_enemy_info()


func _on_unit_healed(unit: CombatUnitData, amount: float) -> void:
	_update_player_info()
	_update_enemy_info()


func _on_unit_died(unit: CombatUnitData) -> void:
	_add_log("%s 被击败了！" % unit.unit_name)
	_update_player_info()
	_update_enemy_info()


func _on_turn_started(unit: CombatUnitData) -> void:
	_add_log("--- 第 %d 回合 ---" % BattleManager._turn_count)
	_add_log("轮到 %s 行动。" % unit.unit_name)
	_update_player_info()
	_update_enemy_info()

	# 如果是玩家回合，刷新技能列表
	if unit.unit_type == CombatUnitData.UnitType.PLAYER:
		_set_buttons_enabled(true)
	else:
		_set_buttons_enabled(false)


func _on_battle_ended(victory: bool, rewards: Dictionary) -> void:
	_set_buttons_enabled(false)

	if victory:
		_add_log("=== 战斗胜利！===")
		if rewards.size() > 0:
			_add_log("获得经验：%d" % rewards.get("experience", 0))
			_add_log("获得金钱：%d" % rewards.get("gold", 0))

		# 应用奖励
		var player_data: PlayerData = GameManager.get_player_data()
		if player_data:
			player_data.add_experience(rewards.get("experience", 0))
			player_data.gold += rewards.get("gold", 0)

		# 延迟后返回
		await get_tree().create_timer(2.0).timeout
		GameManager.return_to_main_menu()
	else:
		_add_log("=== 战斗失败 ===")
		await get_tree().create_timer(2.0).timeout
		GameManager.return_to_main_menu()


func _set_buttons_enabled(enabled: bool) -> void:
	attack_button.disabled = not enabled
	skill_button.disabled = not enabled
	defend_button.disabled = not enabled
	flee_button.disabled = not enabled


func _add_log(text: String) -> void:
	_battle_log += text + "\n"
	log_label.text = _battle_log


func _clear_log() -> void:
	_battle_log = ""
	log_label.text = ""


func _get_effect_name(effect: String) -> String:
	match effect:
		"poison": return "中毒"
		"burn": return "灼烧"
		"stun": return "眩晕"
		"bleed": return "流血"
		"dodge_boost": return "闪避提升"
		_: return effect
