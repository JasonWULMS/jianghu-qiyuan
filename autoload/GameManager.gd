extends Node

## 游戏主管理器

enum GameState {
	BOOTING,
	MAIN_MENU,
	LOADING,
	PLAYING,
	PAUSED,
	DIALOG,
	GAME_OVER,
}

enum Difficulty {
	EASY = 0,
	NORMAL = 1,
	HARD = 2,
}

var _game_state: GameState = GameState.BOOTING
var _difficulty: Difficulty = Difficulty.NORMAL
var _player_data: PlayerData = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# 不在这里切换场景，让 SplashScene 完成后再切换
	set_game_state(GameState.BOOTING)


func on_splash_finished() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu/MainMenu.tscn")
	set_game_state(GameState.MAIN_MENU)


func start_new_game() -> void:
	set_game_state(GameState.LOADING)
	get_tree().change_scene_to_file("res://scenes/character_creation/CharacterCreation.tscn")
	set_game_state(GameState.MAIN_MENU)


func start_game_after_creation() -> void:
	set_game_state(GameState.LOADING)
	get_tree().change_scene_to_file("res://scenes/game/GameMain.tscn")
	set_game_state(GameState.PLAYING)


func set_player_data(data: PlayerData) -> void:
	_player_data = data


func load_save(slot_index: int) -> void:
	set_game_state(GameState.LOADING)
	var save_data := SaveSystem.load_game(slot_index)
	if save_data.is_empty():
		EventBus.show_message.emit("存档加载失败！", 2.0)
		set_game_state(GameState.MAIN_MENU)
		return

	# 应用存档数据
	SaveSystem.apply_loaded_data(save_data)

	EventBus.save_loaded.emit(save_data)
	get_tree().change_scene_to_file("res://scenes/game/GameMain.tscn")
	set_game_state(GameState.PLAYING)


func save_game(slot_index: int) -> void:
	var save_data := SaveSystem.collect_game_data()
	var result := SaveSystem.save_game(slot_index, save_data)
	if result:
		EventBus.game_saved.emit(slot_index)
		EventBus.show_message.emit("游戏已保存！", 2.0)
	else:
		EventBus.show_message.emit("存档失败！", 2.0)


func pause_game() -> void:
	if _game_state == GameState.PLAYING:
		set_game_state(GameState.PAUSED)
		get_tree().paused = true
		EventBus.game_paused.emit()


func resume_game() -> void:
	if _game_state == GameState.PAUSED:
		get_tree().paused = false
		set_game_state(GameState.PLAYING)
		EventBus.game_resumed.emit()


func return_to_main_menu() -> void:
	set_game_state(GameState.LOADING)
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu/MainMenu.tscn")
	set_game_state(GameState.MAIN_MENU)


func quit_game() -> void:
	get_tree().quit()


func set_game_state(new_state: GameState) -> void:
	_game_state = new_state


func get_game_state() -> GameState:
	return _game_state


func set_difficulty(diff: Difficulty) -> void:
	_difficulty = diff


func get_difficulty() -> Difficulty:
	return _difficulty


func get_player_data() -> PlayerData:
	return _player_data


## 触发战斗
func trigger_battle(enemies: Array[Dictionary], rewards: Dictionary = {}) -> void:
	set_game_state(GameState.LOADING)
	# TODO: 切换到战斗场景
	# 暂时直接开始战斗
	BattleManager.start_battle(_player_data, enemies, rewards)


## 触发轮回
func trigger_reincarnation() -> void:
	# 保存轮回前的数据
	var inheritance := ReincarnationManager.prepare_reincarnation()

	# 切换到轮回界面
	set_game_state(GameState.LOADING)
	get_tree().change_scene_to_file("res://scenes/reincarnation/ReincarnationScene.tscn")


## 完成轮回，开始新游戏
func complete_reincarnation(new_name: String, new_gender: int, background: String) -> void:
	var new_player := ReincarnationManager.perform_reincarnation(new_name, new_gender, background)
	set_player_data(new_player)

	set_game_state(GameState.LOADING)
	get_tree().change_scene_to_file("res://scenes/game/GameMain.tscn")
	set_game_state(GameState.PLAYING)
