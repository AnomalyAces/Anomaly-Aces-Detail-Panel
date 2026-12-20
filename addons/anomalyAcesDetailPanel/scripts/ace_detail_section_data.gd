@tool
class_name AceDetailSectionData extends Resource
## Structured section entry for AceDetailPanel.
## Supports an optional subtitle header, BBCode body text, and per-section `[url=key]...[/url]` hover/focus tooltips.

@export var subtitle: String = "":
	set(value):
		subtitle = value
		emit_changed()

@export_multiline var body_bbcode: String = "":
	set(value):
		body_bbcode = value
		emit_changed()

## Maps `[url=key]Term[/url]` meta keys inside `body_bbcode` to hover/focus tooltip text (supports BBCode).
@export var tooltips: Dictionary[String, String] = {}:
	set(value):
		tooltips = value
		emit_changed()
