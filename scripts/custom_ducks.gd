extends Control
const MENU_SCENE := "res://scenes/MainMenu.tscn"
@onready var file_dialog: FileDialog = $DuckFileDialog
@onready var preview_sprite: AnimatedSprite2D = $MarginContainer/VBoxContainer/PreviewCenter/PreviewContainer/PreviewViewport/PreviewSprite
@onready var status_label: Label = $MarginContainer/VBoxContainer/StatusLabel
var preview_sequence := ["idle", "walk", "run"]
var preview_durations := [2.0, 6.0, 6.0]
var preview_index := 0
var browser_file_callback: JavaScriptObject
func _ready() -> void:
	$MarginContainer/VBoxContainer/UploadButton.pressed.connect(_on_upload_pressed)
	$MarginContainer/VBoxContainer/BackButton.pressed.connect(_on_back_pressed)
	$MarginContainer/VBoxContainer/DownloadTemplateButton.pressed.connect(_on_download_template_pressed)
	file_dialog.file_selected.connect(_on_file_selected)
	preview_sprite.visible = false
func _on_upload_pressed() -> void:
	if OS.has_feature("web"):
		open_browser_file_picker()
	else:
		file_dialog.popup_centered()
func _on_file_selected(path: String) -> void:
	var image := Image.load_from_file(path)
	process_uploaded_image(image)
func process_uploaded_image(image: Image) -> void:
	var result := DuckSheetParser.extract(image)
	if not result["valid"]:
		status_label.text = result["error"]
		return
	var frames := DuckSheetParser.create_sprite_frames(image)
	if frames == null:
		status_label.text = "Couldn't create duck animations."
		return
	CustomDuckData.sprite_frames = frames
	preview_sprite.sprite_frames = frames
	preview_sprite.visible = true
	preview_index = 0
	preview_sprite.play(preview_sequence[preview_index])
	play_preview_sequence()
	status_label.text = "Custom duck uploaded successfully :D"
func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(MENU_SCENE)
func _on_download_template_pressed() -> void:
	var source_path := "res://assets/player sheet.png"
	var destination_name := "QuackRacingDuckTemplate.png"
	var texture := load(source_path) as Texture2D
	if texture == null:
		status_label.text = "Couldn't load template texture ;-;"
		return
	var image := texture.get_image()
	var file_bytes := image.save_png_to_buffer()
	if file_bytes.is_empty():
		status_label.text = "Couldn't convert template to PNG ;-;"
		return
	if OS.has_feature("web"):
		var base64_data := Marshalls.raw_to_base64(file_bytes)
		var javascript := """
            (function() {
                const binary = atob('%s');
                const bytes = new Uint8Array(binary.length);
                for (let i = 0; i < binary.length; i++) {
                    bytes[i] = binary.charCodeAt(i);
                }
                const blob = new Blob([bytes], {type: 'image/png'});
                const url = URL.createObjectURL(blob);
                const link = document.createElement('a');
                link.href = url;
                link.download = '%s';
                document.body.appendChild(link);
                link.click();
                link.remove();
                setTimeout(() => URL.revokeObjectURL(url), 1000);
            })();
		""" % [base64_data, destination_name]
		JavaScriptBridge.eval(javascript)
	else:
		var destination_path := OS.get_system_dir(
			OS.SYSTEM_DIR_DOWNLOADS
		) + "/" + destination_name
		var error := DirAccess.copy_absolute(
			ProjectSettings.globalize_path(source_path),
			destination_path
		)
		if error != OK:
			status_label.text = "Download error: " + str(error)
			return
	status_label.text = "Template Download Started :]"
func play_preview_sequence() -> void:
	while is_inside_tree() and preview_sprite.visible:
		await get_tree().create_timer(preview_durations[preview_index]).timeout
		if not is_inside_tree() or not preview_sprite.visible:
			return
		preview_index = (preview_index + 1) % preview_sequence.size()
		preview_sprite.play(preview_sequence[preview_index])

func open_browser_file_picker() -> void:
	browser_file_callback = JavaScriptBridge.create_callback(_on_browser_file_selected)
	var window := JavaScriptBridge.get_interface("window")
	window.set("godotFileSelected", browser_file_callback)
	JavaScriptBridge.eval("""
        (function() {
            const input = document.createElement('input');
            input.type = 'file';
            input.accept = '.png,image/png';
            input.onchange = function() {
                const file = input.files[0];
                if (!file) return;
                const reader = new FileReader();
                reader.onload = function() {
                    const base64 = reader.result.split(',')[1];
                    window.godotFileSelected(file.name, base64);
                };
                reader.readAsDataURL(file);
            };
            input.click();
        })();
	""")
func _on_browser_file_selected(args: Array) -> void:
	var base64_data: String = args[1]
	var image_bytes := Marshalls.base64_to_raw(base64_data)
	var image := Image.new()
	var error := image.load_png_from_buffer(image_bytes)
	if error != OK:
		status_label.text = "Couldn't load that PNG."
		return
	process_uploaded_image(image)
