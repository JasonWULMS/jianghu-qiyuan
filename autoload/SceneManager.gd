extends Node

## 场景管理器
## 负责场景的异步加载、切换和过渡效果

var _current_scene: String = ""
var _previous_scene: String = ""
var _is_loading: bool = false

## 已注册的场景名称与路径映射
var _scene_registry: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_register_default_scenes()


func _register_default_scenes() -> void:
	register_scene("splash", "res://scenes/splash/SplashScene.tscn")
	register_scene("main_menu", "res://scenes/main_menu/MainMenu.tscn")
	register_scene("game_main", "res://scenes/game/GameMain.tscn")
	register_scene("character_creation", "res://scenes/character_creation/CharacterCreation.tscn")


## 注册场景
func register_scene(scene_name: String, scene_path: String) -> void:
	_scene_registry[scene_name] = scene_path


## 通过注册名称切换场景
func switch_to_scene(scene_name: String) -> void:
	if _is_loading:
		push_warning("SceneManager: 正在加载中，忽略切换请求")
		return

	if not _scene_registry.has(scene_name):
		push_error("SceneManager: 未注册的场景名称: " + scene_name)
		return

	var scene_path: String = _scene_registry[scene_name]
	_load_scene_async(scene_path, scene_name)


## 通过路径直接切换场景
func switch_to_scene_path(scene_path: String) -> void:
	if _is_loading:
		push_warning("SceneManager: 正在加载中，忽略切换请求")
		return

	var scene_name: String = scene_path.get_file().get_basename()
	_load_scene_async(scene_path, scene_name)


## 异步加载场景
func _load_scene_async(scene_path: String, scene_name: String) -> void:
	_is_loading = true
	_previous_scene = _current_scene

	EventBus.scene_changing.emit(_current_scene, scene_name)

	var err := ResourceLoader.load_threaded_request(scene_path, "", true)

	if err == OK:
		var progress_array: Array[float] = []
		while true:
			var load_status := ResourceLoader.load_threaded_get_status(scene_path, progress_array)
			match load_status:
				ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
					push_error("SceneManager: 无法加载场景: " + scene_path)
					_is_loading = false
					return
				ResourceLoader.THREAD_LOAD_IN_PROGRESS:
					EventBus.scene_loading_progress.emit(progress_array[0])
				ResourceLoader.THREAD_LOAD_FAILED:
					push_error("SceneManager: 场景加载失败: " + scene_path)
					_is_loading = false
					return
				ResourceLoader.THREAD_LOAD_LOADED:
					break
			await get_tree().process_frame

		var new_scene := ResourceLoader.load_threaded_get(scene_path) as PackedScene
		if new_scene == null:
			push_error("SceneManager: 场景实例化失败: " + scene_path)
			_is_loading = false
			return

		_current_scene = scene_name
		get_tree().root.add_child(new_scene.instantiate())

		var old_scene := get_tree().current_scene
		get_tree().current_scene = get_tree().root.get_child(-1)

		if old_scene:
			old_scene.queue_free()

		_is_loading = false
		EventBus.scene_changed.emit(scene_name)
	else:
		push_error("SceneManager: 场景加载请求失败: " + scene_path)
		_is_loading = false


## 获取当前场景名称
func get_current_scene() -> String:
	return _current_scene


## 获取上一个场景名称
func get_previous_scene() -> String:
	return _previous_scene


## 是否正在加载中
func is_loading() -> bool:
	return _is_loading
