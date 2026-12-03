extends Control
const RACE_SCENE := "res://scenes/Race3D.tscn"
const CUSTOM_DUCKS_SCENE := "res://scenes/CustomDucks.tscn"
func _ready() -> void:
	$CenterContainer/VBoxContainer/PlayButton.pressed.connect(_on_play_pressed)
	$CenterContainer/VBoxContainer/CustomDucksButton.pressed.connect(_on_custom_ducks_pressed)

func _on_play_pressed() -> void:
	get_tree().change_scene_to_file(RACE_SCENE)

func _on_custom_ducks_pressed() -> void:
	get_tree().change_scene_to_file(CUSTOM_DUCKS_SCENE)
