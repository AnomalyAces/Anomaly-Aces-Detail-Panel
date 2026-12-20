@tool
extends EditorPlugin

const TOOL_MENU_CREATE_SECTION: String = "Create Ace Detail Section..."

var _section_dialog: EditorFileDialog = null


func _enter_tree() -> void:
	add_tool_menu_item(TOOL_MENU_CREATE_SECTION, _on_create_detail_section)


func _exit_tree() -> void:
	remove_tool_menu_item(TOOL_MENU_CREATE_SECTION)
	if is_instance_valid(_section_dialog):
		_section_dialog.queue_free()


func _on_create_detail_section() -> void:
	if not is_instance_valid(_section_dialog):
		_section_dialog = EditorFileDialog.new()
		_section_dialog.file_mode = EditorFileDialog.FILE_MODE_SAVE_FILE
		_section_dialog.add_filter("*.tres", "Ace Detail Section Data (*.tres)")
		_section_dialog.title = "Create New Ace Detail Section Data"
		_section_dialog.file_selected.connect(_on_detail_section_selected)
		get_editor_interface().get_base_control().add_child(_section_dialog)

	_section_dialog.current_file = "NewDetailSection.tres"
	if _section_dialog.has_method("popup_file_dialog"):
		_section_dialog.popup_file_dialog()
	else:
		_section_dialog.popup_centered_ratio(0.6)


func _on_detail_section_selected(path: String) -> void:
	var section := AceDetailSectionData.new()
	var err := ResourceSaver.save(section, path)
	if err == OK:
		get_editor_interface().get_resource_filesystem().rescan()
		get_editor_interface().edit_resource(section)
	else:
		push_error("AceDetailPanel: Failed to save AceDetailSectionData at '%s' (Error: %s)" % [path, err])
