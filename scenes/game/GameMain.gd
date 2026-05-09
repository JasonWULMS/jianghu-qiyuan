extends Control

## 游戏主界面

@onready var player_name_label: Label = $TopBar/HBox/PlayerInfo/PlayerName
@onready var level_label: Label = $TopBar/HBox/PlayerInfo/LevelLabel
@onready var hp_bar: ProgressBar = $TopBar/HBox/PlayerInfo/HPBar
@onready var ip_bar: ProgressBar = $TopBar/HBox/PlayerInfo/IPBar
@onready var gold_label: Label = $TopBar/HBox/PlayerInfo/GoldLabel

@onready var location_name: Label = $MainArea/LeftPanel/VBox/LocationName
@onready var location_desc: Label = $MainArea/LeftPanel/VBox/LocationDesc
@onready var action_buttons: VBoxContainer = $MainArea/LeftPanel/VBox/ActionButtons
@onready var travel_buttons: VBoxContainer = $MainArea/LeftPanel/VBox/TravelButtons

@onready var event_log: RichTextLabel = $MainArea/CenterPanel/CenterVBox/EventLog
@onready var npc_list: VBoxContainer = $MainArea/RightPanel/VBox/NPCList

@onready var menu_btn: Button = $TopBar/HBox/MenuButtons/MenuBtn
@onready var save_btn: Button = $TopBar/HBox/MenuButtons/SaveBtn
@onready var status_label: Label = $BottomBar/HBox/StatusLabel


func _ready() -> void:
	_setup_signals()
	_update_ui()
	_load_location()


func _setup_signals() -> void:
	menu_btn.pressed.connect(_on_menu_pressed)
	save_btn.pressed.connect(_on_save_pressed)
	
	# 连接行动按钮
	for btn in action_buttons.get_children():
		btn.pressed.connect(_on_action_pressed.bind(btn.name))


func _update_ui() -> void:
	var player: PlayerData = GameManager.get_player_data()
	if player == null:
		return
	
	player_name_label.text = player.player_name
	level_label.text = "Lv.%d" % player.level
	hp_bar.max_value = player.max_health
	hp_bar.value = player.health
	ip_bar.max_value = player.max_inner_power
	ip_bar.value = player.inner_power
	gold_label.text = "金币: %d" % player.gold


func _load_location() -> void:
	var location: MapLocationData = WorldManager.get_current_location()
	if location == null:
		return
	
	location_name.text = location.location_name
	location_desc.text = location.description
	
	# 更新旅行按钮
	_update_travel_buttons()
	
	# 更新NPC列表
	_update_npc_list()
	
	# 添加欢迎信息
	_add_log("[color=#f0d080]你来到了%s。[/color]" % location.location_name)


func _update_travel_buttons() -> void:
	# 清除现有按钮
	for child in travel_buttons.get_children():
		child.queue_free()
	
	var connected: Array[MapLocationData] = WorldManager.get_connected_locations()
	for loc in connected:
		var btn: Button = Button.new()
		btn.text = loc.location_name
		btn.pressed.connect(_on_travel_pressed.bind(loc.location_id))
		travel_buttons.add_child(btn)


func _update_npc_list() -> void:
	# 清除现有NPC
	for child in npc_list.get_children():
		child.queue_free()
	
	var npcs: Array[NPCData] = NPCManager.get_npcs_at_location(WorldManager.get_current_location_id())
	for npc in npcs:
		var btn: Button = Button.new()
		btn.text = npc.npc_name
		btn.pressed.connect(_on_npc_pressed.bind(npc.npc_id))
		npc_list.add_child(btn)


func _add_log(text: String) -> void:
	event_log.append_text(text + "\n")


func _on_menu_pressed() -> void:
	GameManager.pause_game()


func _on_save_pressed() -> void:
	GameManager.save_game(0)


func _on_action_pressed(action_name: String) -> void:
	match action_name:
		"ExploreBtn":
			_do_explore()
		"RestBtn":
			_do_rest()
		"TrainBtn":
			_do_train()
		"ShopBtn":
			_do_shop()


func _do_explore() -> void:
	_add_log("[color=#80c0ff]你四处探索...[/color]")
	
	var location: MapLocationData = WorldManager.get_current_location()
	if location == null:
		return
	
	# 检查是否有随机遭遇
	var encounter: Dictionary = location.get_random_encounter()
	if not encounter.is_empty():
		_add_log("[color=#ff8080]遭遇了 %s！[/color]" % encounter.get("name", "敌人"))
		# TODO: 触发战斗
	else:
		_add_log("这里没有发现什么特别的东西。")


func _do_rest() -> void:
	var location: MapLocationData = WorldManager.get_current_location()
	if location == null or not location.can_rest:
		_add_log("[color=#ff8080]这里无法休息。[/color]")
		return
	
	var player: PlayerData = GameManager.get_player_data()
	if player == null:
		return
	
	if location.rest_cost > 0 and player.gold < location.rest_cost:
		_add_log("[color=#ff8080]金币不足，无法休息。[/color]")
		return
	
	player.gold -= location.rest_cost
	player.health = player.max_health
	player.inner_power = player.max_inner_power
	
	_update_ui()
	_add_log("[color=#80ff80]你休息了一会，恢复了体力和内力。[/color]")


func _do_train() -> void:
	var location: MapLocationData = WorldManager.get_current_location()
	if location == null or not location.can_train:
		_add_log("[color=#ff8080]这里无法修炼。[/color]")
		return
	
	var player: PlayerData = GameManager.get_player_data()
	if player == null:
		return
	
	# 简单的修炼逻辑
	var exp_gain: int = int(10 * location.training_bonus)
	player.add_experience(exp_gain)
	
	_update_ui()
	_add_log("[color=#80ff80]你进行了一番修炼，获得了 %d 点经验。[/color]" % exp_gain)


func _do_shop() -> void:
	var location: MapLocationData = WorldManager.get_current_location()
	if location == null or not location.has_shop:
		_add_log("[color=#ff8080]这里没有商店。[/color]")
		return
	
	_add_log("[color=#f0d080]商店功能开发中...[/color]")


func _on_travel_pressed(location_id: String) -> void:
	var result: Dictionary = WorldManager.travel_to(location_id)
	
	if result.success:
		_add_log("[color=#80c0ff]%s[/color]" % result.message)
		_load_location()
	else:
		_add_log("[color=#ff8080]%s[/color]" % result.message)


func _on_npc_pressed(npc_id: String) -> void:
	var npc: NPCData = NPCManager.get_npc(npc_id)
	if npc == null:
		return
	
	_add_log("[color=#f0d080]你与%s交谈。[/color]" % npc.npc_name)
	
	if not npc.default_dialog.is_empty():
		DialogManager.start_dialog(npc.default_dialog, npc)
