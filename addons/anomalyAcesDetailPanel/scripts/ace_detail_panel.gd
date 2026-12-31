@tool
@icon("res://addons/anomalyAcesDetailPanel/assets/ace_detail_panel_icon.svg")
class_name AceDetailPanel
extends Panel

signal detail_link_clicked(meta: String, section_index: int)
signal detail_link_hovered(meta: String, section_index: int)
signal detail_link_unhovered(meta: String, section_index: int)
signal detail_link_focused(meta: String, section_index: int)
signal page_changed(page_index: int, total_pages: int)
signal navigation_exited(direction: Vector2i)
signal input_device_changed(is_controller: bool)
signal tooltips_toggled(enabled: bool)

enum GlowStyle {
	LUMINOUS_RIM = 0,      ## Preset 1: Thin luminous core rim + soft inner & outer halo
	PURE_SOFT_FEATHER = 1  ## Preset 2: Borderless soft feathered glow along the rounded edge
}

enum DetailLayoutMode {
	PAGINATED = 0,  ## Displays one full-width AceDetailSectionData per page with larger typography
	COLUMNS = 1     ## Displays all AceDetailSectionData side-by-side in 1-3 columns
}

enum PageIndicatorStyle {
	TABS = 0,     ## Clickable subtitle chips highlighting the active page
	DOTS = 1,     ## Clickable glowing pills/dots
	COUNTER = 2   ## Compact "1 / 3" page counter label
}

enum NavZone {
	NONE = 0,
	LINKS = 1,
	PAGINATION = 2
}

enum InputPromptMode {
	AUTO = 0,        ## Automatically switches between keyboard/mouse (< >) and controller (LB / RB)
	CONTROLLER = 1,  ## Always show controller button prompt icons
	KEYBOARD = 2,    ## Always show keyboard/mouse symbols (< >)
	NONE = 3         ## Hide prompt icon overrides
}

enum FocusTooltipMode {
	TOGGLE_ON_ACCEPT = 0,  ## Highlight links on focus without blocking text; press Enter/A to toggle tooltips on/off
	AUTO_SHOW = 1          ## Automatically open tooltips whenever a link receives keyboard/controller focus
}

enum LinkNavigationMode {
	AUTO = 0,           ## Uses 2D row navigation whenever links share a line or [table=N] is present; vertical list otherwise
	VERTICAL_LIST = 1,  ## Up/Down cycles links linearly; Left exits navigation
	HORIZONTAL_2D = 2   ## Left/Right steps across links on the same row; Up/Down moves between rows or neighbor controls
}

const DEFAULT_BORDER_COLOR: Color = Color.WHITE
const DEFAULT_BG_COLOR: Color = Color(0.0, 0.23137255, 0.2784314, 0.6784314)
const DEFAULT_DETAIL_COLOR: Color = Color(0.92, 0.96, 0.98, 1.0)
const DEFAULT_LINK_COLOR: Color = Color(0.0, 1.0, 1.0, 1.0)
const DEFAULT_PREV_CONTROLLER_ICON: Texture2D = preload("res://addons/anomalyAcesDetailPanel/assets/controller_lb.svg")
const DEFAULT_NEXT_CONTROLLER_ICON: Texture2D = preload("res://addons/anomalyAcesDetailPanel/assets/controller_rb.svg")
const TOOLTIP_CURSOR_OFFSET: Vector2 = Vector2(16.0, 18.0)

@export_category("Detail Panel Settings")

@export_group("Appearance")
## If true, scales border, corners, glow, and padding proportionally relative to min(width, height).
## If false, uses exact pixel values.
@export var use_proportional_scaling: bool = true:
	set(value):
		use_proportional_scaling = value
		_update_panel()
		notify_property_list_changed()

## Uniform border thickness in pixels (when use_proportional_scaling is false)
@export_range(0.0, 50.0, 0.5) var border_thickness: float = 4.0:
	set(value):
		border_thickness = max(0.0, value)
		_update_panel()

## Uniform corner radius in pixels (when use_proportional_scaling is false)
@export_range(0.0, 100.0, 1.0) var corner_radius: float = 16.0:
	set(value):
		corner_radius = max(0.0, value)
		_update_panel()

## Proportional border thickness ratio (e.g. 0.05 = 5% of min dimension)
@export_range(0.0, 0.5, 0.005) var border_thickness_ratio: float = 0.05:
	set(value):
		border_thickness_ratio = value
		_update_panel()

## Proportional corner radius ratio (e.g. 0.09 = 9% of min dimension)
@export_range(0.0, 0.5, 0.005) var corner_radius_ratio: float = 0.09:
	set(value):
		corner_radius_ratio = value
		_update_panel()

## Normal border color
@export var border_color: Color = DEFAULT_BORDER_COLOR:
	set(value):
		border_color = value
		_update_panel()
		_update_tooltip_style()

## Background tint color (used for the Figma Multiply glass interior)
@export var bg_color: Color = DEFAULT_BG_COLOR:
	set(value):
		bg_color = value
		_update_panel()
		_update_tooltip_style()

## Enable hover border color state.
@export var enable_hover: bool = false:
	set(value):
		enable_hover = value
		_update_panel()
		notify_property_list_changed()

## Hover border color when enable_hover is true
@export var hover_border_color: Color = DEFAULT_BORDER_COLOR:
	set(value):
		hover_border_color = value
		if _is_hovered:
			_update_panel()

@export_subgroup("Soft Glow")
## Enables the SDF soft glow border shader (set false for legacy crisp border).
@export var enable_soft_glow: bool = true:
	set(value):
		enable_soft_glow = value
		_update_panel()
		_update_tooltip_style()
		notify_property_list_changed()

## Preset 1 (Luminous Rim) or Preset 2 (Pure Soft Feather).
@export var glow_style: GlowStyle = GlowStyle.LUMINOUS_RIM:
	set(value):
		glow_style = value
		_update_panel()
		notify_property_list_changed()

## Outer glow halo width in pixels (when use_proportional_scaling is false).
@export_range(0.0, 80.0, 1.0) var outer_glow_size: float = 16.0:
	set(value):
		outer_glow_size = max(0.0, value)
		_update_panel()

## Inner glow bleed width in pixels (when use_proportional_scaling is false).
@export_range(0.0, 80.0, 1.0) var inner_glow_size: float = 24.0:
	set(value):
		inner_glow_size = max(0.0, value)
		_update_panel()

## Proportional outer glow ratio relative to min(width, height) (when use_proportional_scaling is true).
@export_range(0.0, 0.15, 0.002) var outer_glow_ratio: float = 0.024:
	set(value):
		outer_glow_ratio = max(0.0, value)
		_update_panel()

## Proportional inner glow ratio relative to min(width, height) (when use_proportional_scaling is true).
@export_range(0.0, 0.2, 0.002) var inner_glow_ratio: float = 0.036:
	set(value):
		inner_glow_ratio = max(0.0, value)
		_update_panel()

## Overall luminance multiplier for inner and outer glow.
@export_range(0.0, 3.0, 0.05) var glow_intensity: float = 1.0:
	set(value):
		glow_intensity = max(0.0, value)
		_update_panel()

## Falloff exponent for glow decay (higher = tighter glow, lower = broader haze).
@export_range(0.5, 6.0, 0.1) var glow_falloff: float = 2.2:
	set(value):
		glow_falloff = max(0.5, value)
		_update_panel()

## Fraction of border_thickness used for the luminous core rim (Luminous Rim preset).
@export_range(0.05, 1.0, 0.05) var rim_core_ratio: float = 0.35:
	set(value):
		rim_core_ratio = clampf(value, 0.05, 1.0)
		_update_panel()

## Feathering softness around the luminous core rim (Luminous Rim preset).
@export_range(0.0, 1.0, 0.05) var core_softness: float = 0.35:
	set(value):
		core_softness = clampf(value, 0.0, 1.0)
		_update_panel()

## Subtle white-hot center highlight along the glowing rim peak.
@export_range(0.0, 1.0, 0.05) var core_highlight: float = 0.25:
	set(value):
		core_highlight = clampf(value, 0.0, 1.0)
		_update_panel()

## Override glow color independently of border_color. When false, glow tracks border_color / hover_border_color.
@export var use_custom_glow_color: bool = false:
	set(value):
		use_custom_glow_color = value
		_update_panel()
		_update_tooltip_style()
		notify_property_list_changed()

## Custom glow color used when use_custom_glow_color is true.
@export var glow_color: Color = DEFAULT_BORDER_COLOR:
	set(value):
		glow_color = value
		if use_custom_glow_color:
			_update_panel()
			_update_tooltip_style()

## When true, adds inner glow clearance to MarginContainer margins so text stays outside the inner glow band.
@export var include_inner_glow_in_margins: bool = false:
	set(value):
		include_inner_glow_in_margins = value
		_update_panel()

## Enables a subtle breathing pulse on the soft glow border.
@export var enable_glow_pulse: bool = false:
	set(value):
		enable_glow_pulse = value
		_update_panel()
		notify_property_list_changed()

## Pulse cycles per second (Hz).
@export_range(0.05, 5.0, 0.05) var pulse_frequency: float = 0.6:
	set(value):
		pulse_frequency = clampf(value, 0.05, 5.0)
		_update_panel()

## Depth of the breathing pulse dip (0.0 = static, 1.0 = full fade to 0 and back).
@export_range(0.0, 1.0, 0.05) var pulse_strength: float = 0.25:
	set(value):
		pulse_strength = clampf(value, 0.0, 1.0)
		_update_panel()

@export_subgroup("Content Margins")
## Automatically keeps MarginContainer margins inside the computed panel border.
@export var sync_margins_to_border: bool = true:
	set(value):
		sync_margins_to_border = value
		_update_panel()
		notify_property_list_changed()

## Adds the geometric corner-arc inset so content corners never overlap rounded borders.
@export var account_for_corner_radius: bool = true:
	set(value):
		account_for_corner_radius = value
		_update_panel()

## Extra inner padding in pixels beyond the border (used when use_proportional_scaling is false).
@export_range(0.0, 100.0, 1.0) var extra_content_padding: float = 0.0:
	set(value):
		extra_content_padding = max(0.0, value)
		_update_panel()

## Extra proportional inner padding ratio beyond the border (used when use_proportional_scaling is true).
@export_range(0.0, 0.25, 0.005) var extra_content_padding_ratio: float = 0.0:
	set(value):
		extra_content_padding_ratio = max(0.0, value)
		_update_panel()

@export_group("Content")
@export_subgroup("Typography")
## Optional title font; inherits the active Godot Theme when null.
@export var title_font: Font = null:
	set(value):
		title_font = value
		_apply_typography()

@export_range(8, 128, 1) var title_font_size: int = 48:
	set(value):
		title_font_size = value
		_apply_typography()

@export var title_color: Color = Color.WHITE:
	set(value):
		title_color = value
		_apply_typography()

## Optional subtitle font; falls back to `title_font` or active Theme when unset.
@export var subtitle_font: Font = null:
	set(value):
		subtitle_font = value
		_apply_typography()

@export_range(8, 96, 1) var subtitle_font_size: int = 30:
	set(value):
		subtitle_font_size = value
		_apply_typography()

@export var subtitle_color: Color = Color.WHITE:
	set(value):
		subtitle_color = value
		_apply_typography()

## Optional body font; inherits the active Godot Theme when null.
@export var detail_font: Font = null:
	set(value):
		detail_font = value
		_apply_typography()
		_rebuild_pagination_bar()

## Optional explicit bold font for `[b]` BBCode spans inside sections, tooltips, and glossary cards.
@export var detail_bold_font: Font = null:
	set(value):
		detail_bold_font = value
		_apply_typography()

## Optional explicit italic font for `[i]` BBCode spans inside sections, tooltips, and glossary cards.
@export var detail_italics_font: Font = null:
	set(value):
		detail_italics_font = value
		_apply_typography()

## Optional explicit bold-italic font for `[b][i]` BBCode spans.
@export var detail_bold_italics_font: Font = null:
	set(value):
		detail_bold_italics_font = value
		_apply_typography()

@export_range(8, 96, 1) var detail_font_size: int = 24:
	set(value):
		detail_font_size = value
		_apply_typography()

@export var detail_color: Color = DEFAULT_DETAIL_COLOR:
	set(value):
		detail_color = value
		_apply_typography()

## Extra vertical spacing (in pixels) between lines of text inside detail sections.
@export_range(-10, 48, 1) var detail_line_spacing: int = 0:
	set(value):
		detail_line_spacing = value
		_apply_typography()

@export var link_color: Color = DEFAULT_LINK_COLOR:
	set(value):
		link_color = value
		_rebuild_detail_sections()

@export var underline_links: bool = true:
	set(value):
		underline_links = value
		_apply_typography()

@export_subgroup("Alignment")
@export var title_horizontal_alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT:
	set(value):
		title_horizontal_alignment = value
		_apply_alignment()

@export var title_vertical_alignment: VerticalAlignment = VERTICAL_ALIGNMENT_TOP:
	set(value):
		title_vertical_alignment = value
		_apply_alignment()

@export var subtitle_horizontal_alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT:
	set(value):
		subtitle_horizontal_alignment = value
		_apply_alignment()

@export var subtitle_vertical_alignment: VerticalAlignment = VERTICAL_ALIGNMENT_TOP:
	set(value):
		subtitle_vertical_alignment = value
		_apply_alignment()

@export var detail_horizontal_alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT:
	set(value):
		detail_horizontal_alignment = value
		_apply_alignment()

@export var detail_vertical_alignment: VerticalAlignment = VERTICAL_ALIGNMENT_TOP:
	set(value):
		detail_vertical_alignment = value
		_apply_alignment()

@export_subgroup("Text")
@export var title_text: String = "":
	set(value):
		title_text = value
		_update_title_node()

@export var show_title_divider: bool = true:
	set(value):
		show_title_divider = value
		_update_title_node()
		notify_property_list_changed()

## Vertical spacing (in pixels) between the Title and the horizontal divider line.
@export_range(0, 120, 1) var title_to_divider_spacing: int = 12:
	set(value):
		title_to_divider_spacing = max(0, value)
		_update_title_node()

## Vertical spacing (in pixels) between the horizontal divider (or Title when divider is hidden) and the detail content.
@export_range(0, 120, 1) var divider_to_content_spacing: int = 12:
	set(value):
		divider_to_content_spacing = max(0, value)
		_update_title_node()

@export_range(0, 64, 1) var section_spacing: int = 8:
	set(value):
		section_spacing = value
		_rebuild_detail_sections()

@export var detail_sections: Array[AceDetailSectionData] = []:
	set(value):
		_disconnect_section_signals()
		detail_sections = value
		_connect_section_signals()
		_rebuild_detail_sections()

@export_subgroup("Links & Tooltips")
## Master toggle for showing tooltips (both mouse hover and keyboard/controller focus).
@export var tooltips_enabled: bool = true:
	set(value):
		if tooltips_enabled == value:
			return
		tooltips_enabled = value
		if not tooltips_enabled:
			_focus_tooltip_open = false
			_hide_tooltip()
		notify_property_list_changed()
		if is_inside_tree():
			tooltips_toggled.emit(tooltips_enabled)

## Controls whether keyboard/controller focus requires pressing Enter/A to toggle tooltips (preventing text overlap) or auto-shows them.
@export var focus_tooltip_mode: FocusTooltipMode = FocusTooltipMode.TOGGLE_ON_ACCEPT

## Panel-wide glossary map (`meta_key -> tooltip BBCode`) used as a fallback for `[url=key]` links in any section.
@export var shared_tooltips: Dictionary[String, String] = {}

## If true, clicking an `http://` or `https://` link automatically calls `OS.shell_open()`.
## `detail_link_clicked` is always emitted regardless of this setting.
@export var auto_open_external_urls: bool = false

@export_range(120, 800, 10) var tooltip_max_width: int = 360:
	set(value):
		tooltip_max_width = value
		_update_tooltip_style()

@export_range(8, 64, 1) var tooltip_font_size: int = 18:
	set(value):
		tooltip_font_size = value
		_update_tooltip_style()

## When enabled, opening any tooltip scans its text for registered glossary terms and pins definition cards alongside it.
@export var enable_pinned_glossary: bool = true:
	set(value):
		enable_pinned_glossary = value
		if not enable_pinned_glossary:
			_hide_glossary_stack()
		notify_property_list_changed()

## Maximum number of pinned glossary cards rendered alongside a single active tooltip.
@export_range(1, 8, 1) var max_pinned_glossary_cards: int = 4

## Font size (px) used inside pinned glossary cards.
@export_range(10, 48, 1) var glossary_card_font_size: int = 16:
	set(value):
		glossary_card_font_size = value
		_update_tooltip_style()

## Highlights words inside the primary tooltip that have matching Pinned Glossary Cards below/beside it.
@export var highlight_glossary_terms_in_tooltip: bool = true:
	set(value):
		highlight_glossary_terms_in_tooltip = value
		notify_property_list_changed()

## Accent color for highlighted glossary terms inside tooltips (and pinned card headers). Alpha 0 auto-tints from link_color.
@export var glossary_highlight_color: Color = Color(0.0, 0.0, 0.0, 0.0)

## Draws a crisp dotted underline beneath highlighted glossary terms inside tooltips.
@export var glossary_highlight_dotted_underline: bool = true

## Bold-styles highlighted glossary terms inside tooltips.
@export var glossary_highlight_bold: bool = true

@export_group("Layout")
## PAGINATED displays one full-width section per page; COLUMNS renders all sections side-by-side.
@export var layout_mode_type: DetailLayoutMode = DetailLayoutMode.PAGINATED:
	set(value):
		layout_mode_type = value
		_rebuild_detail_sections()
		notify_property_list_changed()

## Enables vertical scrolling inside %DetailScroll. Disable for compact fixed-row panels.
@export var enable_vertical_scroll: bool = true:
	set(value):
		enable_vertical_scroll = value
		_update_scroll_mode()

## Automatically updates custom_minimum_size.y to fit visible content (useful inside VBoxContainers).
@export var auto_fit_height: bool = false:
	set(value):
		auto_fit_height = value
		if auto_fit_height and is_inside_tree():
			call_deferred("fit_minimum_height")

@export_subgroup("Pagination")
## Currently displayed page index in PAGINATED mode (also previews pages live in the Editor).
@export_range(0, 99, 1) var current_page_index: int = 0:
	set(value):
		var page_count: int = get_page_count()
		var clamped: int = clampi(value, 0, max(0, page_count - 1)) if page_count > 0 else max(0, value)
		if current_page_index == clamped and is_inside_tree():
			return
		current_page_index = clamped
		_reset_scroll()
		_rebuild_detail_sections()

## Indicator style rendered between the Prev/Next buttons: TABS (default), DOTS, or COUNTER.
@export var page_indicator_style: PageIndicatorStyle = PageIndicatorStyle.TABS:
	set(value):
		page_indicator_style = value
		_rebuild_pagination_bar()

## Shows the pagination bar in PAGINATED mode whenever there are 2 or more pages.
@export var show_pagination_controls: bool = true:
	set(value):
		show_pagination_controls = value
		_rebuild_pagination_bar()

## When true, Next on the last page wraps to page 0 and Prev on page 0 wraps to the last page.
@export var wrap_pagination: bool = true:
	set(value):
		wrap_pagination = value
		_rebuild_pagination_bar()

@export_range(10, 48, 1) var pagination_font_size: int = 18:
	set(value):
		pagination_font_size = value
		_rebuild_pagination_bar()

## Vertical spacing (in pixels) between the detail content area and the pagination bar.
@export_range(0, 120, 1) var content_to_pagination_spacing: int = 12:
	set(value):
		content_to_pagination_spacing = max(0, value)
		_rebuild_pagination_bar()

@export_subgroup("Columns")
@export_enum("1 Column:1", "2 Columns:2", "3 Columns:3") var detail_columns: int = 1:
	set(value):
		detail_columns = clampi(value, 1, 3)
		_update_grid_layout()

@export_range(0, 120, 2) var column_separation: int = 24:
	set(value):
		column_separation = value
		_update_grid_layout()

@export_range(0, 120, 2) var row_separation: int = 16:
	set(value):
		row_separation = value
		_update_grid_layout()

@export_subgroup("Navigation")
## Allows keyboard arrow keys and controller D-Pad / Stick to focus AceDetailPanel, cycle tooltip links, and switch pages.
@export var enable_keyboard_navigation: bool = true:
	set(value):
		enable_keyboard_navigation = value
		focus_mode = Control.FOCUS_ALL if enable_keyboard_navigation else Control.FOCUS_NONE
		update_configuration_warnings()
		notify_property_list_changed()

## Controls how keyboard/controller arrow keys move between `[url]` links inside this panel.
@export var link_navigation_mode: LinkNavigationMode = LinkNavigationMode.AUTO

## AceInputMap node (set to INPUT_MODE.UI) defining all InputMap action names for navigation, page flipping, and tooltip toggling.
@export var input_map: AceInputMap = null:
	set(value):
		input_map = value
		update_configuration_warnings()

## Allows controller LB/RB (and PageUp/PageDown) to flip pages even when focus is on another UI control.
@export var allow_bumper_pagination_without_focus: bool = true

## Controls whether pagination arrows show controller icons (LB/RB), keyboard arrows (< >), or auto-switch on input.
@export var prompt_display_mode: InputPromptMode = InputPromptMode.AUTO:
	set(value):
		if prompt_display_mode == value:
			return
		prompt_display_mode = value
		_rebuild_pagination_bar()
		notify_property_list_changed()
		if is_inside_tree():
			input_device_changed.emit(should_show_controller_prompts())

## Controller icon shown on %PrevPageButton (defaults to LB bumper SVG; overridable for PS/Switch/custom packs).
@export var prev_page_controller_icon: Texture2D = DEFAULT_PREV_CONTROLLER_ICON:
	set(value):
		prev_page_controller_icon = value
		_rebuild_pagination_bar()

## Controller icon shown on %NextPageButton (defaults to RB bumper SVG; overridable for PS/Switch/custom packs).
@export var next_page_controller_icon: Texture2D = DEFAULT_NEXT_CONTROLLER_ICON:
	set(value):
		next_page_controller_icon = value
		_rebuild_pagination_bar()

## Background highlight behind the currently keyboard/controller-focused link. Alpha 0 auto-tints from link_color.
@export var focused_link_bg_color: Color = Color(0.0, 0.0, 0.0, 0.0):
	set(value):
		focused_link_bg_color = value
		_refresh_link_highlights()

## Text color for the currently keyboard/controller-focused link.
@export var focused_link_text_color: Color = Color.WHITE:
	set(value):
		focused_link_text_color = value
		_refresh_link_highlights()

@onready var margin_container: MarginContainer = %MarginContainer
@onready var title_label: Label = %Title
@onready var title_divider_spacer: Control = %TitleDividerSpacer
@onready var title_divider: HSeparator = %TitleDivider
@onready var divider_content_spacer: Control = %DividerContentSpacer
@onready var detail_scroll: ScrollContainer = %DetailScroll
@onready var detail_grid: GridContainer = %DetailGrid
@onready var content_pagination_spacer: Control = %ContentPaginationSpacer
@onready var pagination_bar: HBoxContainer = %PaginationBar
@onready var prev_page_button: Button = %PrevPageButton
@onready var page_indicator_container: HBoxContainer = %PageIndicatorContainer
@onready var next_page_button: Button = %NextPageButton

var _is_hovered: bool = false
var _connected_sections: Array[AceDetailSectionData] = []
var _section_containers: Array[VBoxContainer] = []
var _subtitle_labels: Array[Label] = []
var _detail_labels: Array[RichTextLabel] = []
var _section_raw_bbcode: Dictionary[RichTextLabel, String] = {}
var _section_index_by_body: Dictionary[RichTextLabel, int] = {}
var _focusable_links: Array[Dictionary] = []
var _nav_zone: NavZone = NavZone.NONE
var _focused_link_index: int = -1
var _using_controller: bool = false
var _tooltip_is_mouse_driven: bool = false
var _focus_tooltip_open: bool = false
var _tooltip_popup: PanelContainer = null
var _tooltip_label: RichTextLabel = null
var _last_tooltip_mouse_pos: Vector2 = Vector2.ZERO
var _last_tooltip_link: Dictionary = {}
var _tooltip_dotted_fx: _GlossaryDottedUnderlineEffect = null
var _glossary_stack: VBoxContainer = null
var _glossary_entries: Dictionary[String, String] = {}
var _glossary_aliases: Dictionary[String, String] = {}
var _excluded_glossary_terms: Array[String] = []
var _glossary_sorted_lookup: Array[Dictionary] = []
var _glossary_span_counter: int = 0
var _link_regex: RegEx = null
var _bbcode_strip_regex: RegEx = null


class _GlossaryDottedUnderlineEffect extends RichTextEffect:
	var bbcode: String = "gdot"
	var font_size: int = 18
	var segments: Dictionary[String, Dictionary] = {}
	var _last_frame: int = -1

	func reset_segments() -> void:
		segments.clear()
		_last_frame = -1

	func _process_custom_fx(char_fx: CharFXTransform) -> bool:
		var frame: int = Engine.get_frames_drawn()
		if frame != _last_frame:
			segments.clear()
			_last_frame = frame

		if char_fx.outline:
			return true

		var span_id: int = int(char_fx.env.get("id", 0))
		var pos: Vector2 = char_fx.transform.origin
		var adv_x: float = 0.0
		if char_fx.font.is_valid():
			adv_x = TextServerManager.get_primary_interface().font_get_glyph_advance(
				char_fx.font, max(1, font_size), char_fx.glyph_index
			).x

		var line_key: String = "%d_%d" % [span_id, int(round(pos.y))]
		if not segments.has(line_key):
			segments[line_key] = {
				"x_min": pos.x,
				"x_max": pos.x + adv_x,
				"y": pos.y
			}
		else:
			var seg: Dictionary = segments[line_key]
			seg.x_min = min(float(seg.x_min), pos.x)
			seg.x_max = max(float(seg.x_max), pos.x + adv_x)
		return true


func _validate_property(property: Dictionary) -> void:
	var prop_name: String = property.name
	var hide_in_editor: bool = false

	match prop_name:
		# Content -> Text
		"title_to_divider_spacing":
			hide_in_editor = not show_title_divider

		# Content -> Links & Tooltips (Tooltips & Pinned Glossary)
		"focus_tooltip_mode", "tooltip_max_width", "tooltip_font_size", "enable_pinned_glossary":
			hide_in_editor = not tooltips_enabled
		"max_pinned_glossary_cards", "glossary_card_font_size", "highlight_glossary_terms_in_tooltip":
			hide_in_editor = (not tooltips_enabled or not enable_pinned_glossary)
		"glossary_highlight_color", "glossary_highlight_dotted_underline", "glossary_highlight_bold":
			hide_in_editor = (not tooltips_enabled or not enable_pinned_glossary or not highlight_glossary_terms_in_tooltip)

		# Layout: Pagination vs Columns
		"current_page_index", "page_indicator_style", "show_pagination_controls", "wrap_pagination", "pagination_font_size", "content_to_pagination_spacing":
			hide_in_editor = (layout_mode_type != DetailLayoutMode.PAGINATED)
		"detail_columns", "column_separation", "row_separation":
			hide_in_editor = (layout_mode_type != DetailLayoutMode.COLUMNS)

		# Layout -> Navigation
		"link_navigation_mode", "input_map", "allow_bumper_pagination_without_focus", "prompt_display_mode", "focused_link_bg_color", "focused_link_text_color":
			hide_in_editor = not enable_keyboard_navigation
		"prev_page_controller_icon", "next_page_controller_icon":
			hide_in_editor = (not enable_keyboard_navigation or prompt_display_mode == InputPromptMode.KEYBOARD or prompt_display_mode == InputPromptMode.NONE)

		# Appearance: Proportional vs Pixel scaling
		"border_thickness", "corner_radius":
			hide_in_editor = use_proportional_scaling
		"border_thickness_ratio", "corner_radius_ratio":
			hide_in_editor = not use_proportional_scaling
		"hover_border_color":
			hide_in_editor = not enable_hover

		# Appearance -> Soft Glow
		"glow_style", "glow_intensity", "glow_falloff", "core_highlight", "use_custom_glow_color", "include_inner_glow_in_margins", "enable_glow_pulse":
			hide_in_editor = not enable_soft_glow
		"outer_glow_size", "inner_glow_size":
			hide_in_editor = (not enable_soft_glow or use_proportional_scaling)
		"outer_glow_ratio", "inner_glow_ratio":
			hide_in_editor = (not enable_soft_glow or not use_proportional_scaling)
		"rim_core_ratio", "core_softness":
			hide_in_editor = (not enable_soft_glow or glow_style != GlowStyle.LUMINOUS_RIM)
		"glow_color":
			hide_in_editor = (not enable_soft_glow or not use_custom_glow_color)
		"pulse_frequency", "pulse_strength":
			hide_in_editor = (not enable_soft_glow or not enable_glow_pulse)

		# Appearance -> Content Margins
		"account_for_corner_radius":
			hide_in_editor = not sync_margins_to_border
		"extra_content_padding":
			hide_in_editor = (not sync_margins_to_border or use_proportional_scaling)
		"extra_content_padding_ratio":
			hide_in_editor = (not sync_margins_to_border or not use_proportional_scaling)

	if hide_in_editor:
		property.usage &= ~PROPERTY_USAGE_EDITOR


func _ready() -> void:
	_ensure_unique_resources()
	focus_mode = Control.FOCUS_ALL if enable_keyboard_navigation else Control.FOCUS_NONE

	if not mouse_entered.is_connected(_on_mouse_entered):
		mouse_entered.connect(_on_mouse_entered)
	if not mouse_exited.is_connected(_on_mouse_exited):
		mouse_exited.connect(_on_mouse_exited)
	if not focus_entered.is_connected(_on_panel_focus_entered):
		focus_entered.connect(_on_panel_focus_entered)
	if not focus_exited.is_connected(_on_panel_focus_exited):
		focus_exited.connect(_on_panel_focus_exited)

	var prev_btn: Button = prev_page_button if prev_page_button != null else get_node_or_null("%PrevPageButton") as Button
	if prev_btn != null and not prev_btn.pressed.is_connected(prev_page):
		prev_btn.pressed.connect(prev_page)
	var next_btn: Button = next_page_button if next_page_button != null else get_node_or_null("%NextPageButton") as Button
	if next_btn != null and not next_btn.pressed.is_connected(next_page):
		next_btn.pressed.connect(next_page)

	_connect_section_signals()
	_update_scroll_mode()
	_update_panel()
	_update_title_node()
	_update_grid_layout()
	_rebuild_detail_sections()
	if auto_fit_height:
		call_deferred("fit_minimum_height")


func _exit_tree() -> void:
	_disconnect_section_signals()
	_hide_tooltip()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_update_panel()
	elif what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_hide_tooltip()


func _input(event: InputEvent) -> void:
	if not Engine.is_editor_hint():
		_detect_input_device(event)
	if _tooltip_popup != null and _tooltip_popup.visible and _tooltip_is_mouse_driven and event is InputEventMouseMotion:
		_position_tooltip(get_viewport().get_mouse_position())


func _get_configuration_warnings() -> PackedStringArray:
	var warnings: PackedStringArray = []
	if enable_keyboard_navigation and _resolve_input_map() == null:
		warnings.append("Assign an AceInputMap node (INPUT_MODE.UI) to input_map to customize InputMap bindings (falls back to default ui_* actions when unset).")
	return warnings


func _resolve_input_map() -> AceInputMap:
	if input_map != null and is_instance_valid(input_map):
		return input_map
	var child_map: AceInputMap = get_node_or_null("AceInputMap") as AceInputMap
	if child_map != null:
		return child_map
	return null


func _get_ui_action(prop_name: String, default_action: String) -> String:
	var map_node: AceInputMap = _resolve_input_map()
	if map_node != null:
		var val: String = String(map_node.get(prop_name))
		if not val.is_empty():
			return val
	return default_action


func _is_action_pressed_safe(event: InputEvent, action_name: String, allow_echo: bool = false) -> bool:
	if action_name.is_empty() or not InputMap.has_action(action_name):
		return false
	return event.is_action_pressed(action_name, allow_echo)


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not enable_keyboard_navigation or not is_visible_in_tree():
		return

	# Optional global/focused tooltip toggle action from AceInputMap
	var toggle_tip_action: String = _get_ui_action("ui_toggle_tooltip_input", "")
	if not toggle_tip_action.is_empty() and (has_focus() or allow_bumper_pagination_without_focus):
		if _is_action_pressed_safe(event, toggle_tip_action, false):
			toggle_tooltips()
			if get_viewport() != null:
				get_viewport().set_input_as_handled()
			return

	if layout_mode_type != DetailLayoutMode.PAGINATED or get_page_count() <= 1:
		return
	if not has_focus() and not allow_bumper_pagination_without_focus:
		return

	var prev_action: String = _get_ui_action("ui_prev_page_input", "ui_page_up")
	var next_action: String = _get_ui_action("ui_next_page_input", "ui_page_down")

	if _is_action_pressed_safe(event, prev_action, false):
		prev_page()
		if get_viewport() != null:
			get_viewport().set_input_as_handled()
		return
	if _is_action_pressed_safe(event, next_action, false):
		next_page()
		if get_viewport() != null:
			get_viewport().set_input_as_handled()
		return

	# Graceful controller bumper fallback when using default ui_page_up/ui_page_down (which only bind PageUp/PageDown in Godot by default)
	if event is InputEventJoypadButton and event.pressed:
		if prev_action == "ui_page_up" and event.button_index == JOY_BUTTON_LEFT_SHOULDER:
			set_using_controller(true)
			prev_page()
			if get_viewport() != null:
				get_viewport().set_input_as_handled()
		elif next_action == "ui_page_down" and event.button_index == JOY_BUTTON_RIGHT_SHOULDER:
			set_using_controller(true)
			next_page()
			if get_viewport() != null:
				get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not enable_keyboard_navigation or not has_focus():
		return

	_detect_input_device(event)

	var cancel_action: String = _get_ui_action("ui_cancel_input", "ui_cancel")
	var down_action: String = _get_ui_action("ui_down_input", "ui_down")
	var up_action: String = _get_ui_action("ui_up_input", "ui_up")
	var left_action: String = _get_ui_action("ui_left_input", "ui_left")
	var right_action: String = _get_ui_action("ui_right_input", "ui_right")
	var accept_action: String = _get_ui_action("ui_accept_input", "ui_accept")
	var toggle_tip_action: String = _get_ui_action("ui_toggle_tooltip_input", "")

	if not toggle_tip_action.is_empty() and _is_action_pressed_safe(event, toggle_tip_action, false):
		toggle_tooltips()
		accept_event()
		return

	if _is_action_pressed_safe(event, cancel_action, false):
		if is_tooltip_visible():
			_focus_tooltip_open = false
			_hide_tooltip()
		else:
			exit_navigation(Vector2i.LEFT)
		accept_event()
		return

	if _is_action_pressed_safe(event, down_action, true):
		_handle_nav_down()
		accept_event()
		return

	if _is_action_pressed_safe(event, up_action, true):
		_handle_nav_up()
		accept_event()
		return

	if _is_action_pressed_safe(event, left_action, true):
		_handle_nav_left()
		accept_event()
		return

	if _is_action_pressed_safe(event, right_action, true):
		_handle_nav_right()
		accept_event()
		return

	if _is_action_pressed_safe(event, accept_action, false):
		if _nav_zone == NavZone.LINKS and _focused_link_index >= 0 and _focused_link_index < _focusable_links.size():
			var link: Dictionary = _focusable_links[_focused_link_index]
			if tooltips_enabled and focus_tooltip_mode == FocusTooltipMode.TOGGLE_ON_ACCEPT:
				toggle_focused_tooltip()
			_on_detail_meta_clicked(link.meta, int(link.section_index))
		elif _nav_zone == NavZone.PAGINATION:
			next_page()
		accept_event()
		return


## Public API: returns the inner %ContentVBox container (inside border-synced margins) for hosting custom child controls.
func get_content_vbox() -> VBoxContainer:
	return get_node_or_null("%ContentVBox") as VBoxContainer


## Public API: toggles visibility of the built-in %DetailScroll (useful when hosting custom child controls in get_content_vbox()).
func set_detail_scroll_visible(is_visible: bool) -> void:
	var scroll: ScrollContainer = detail_scroll if detail_scroll != null else get_node_or_null("%DetailScroll") as ScrollContainer
	if scroll != null:
		scroll.visible = is_visible
	if auto_fit_height and is_inside_tree():
		call_deferred("fit_minimum_height")


## Public API: calculates and applies custom_minimum_size.y to snugly fit margins, title, sections, and any hosted children.
func fit_minimum_height() -> float:
	if not is_inside_tree():
		return custom_minimum_size.y
	var mc: MarginContainer = margin_container if margin_container != null else get_node_or_null("%MarginContainer") as MarginContainer
	var vbox: VBoxContainer = get_content_vbox()
	if mc == null or vbox == null:
		return custom_minimum_size.y

	var m_top: float = float(mc.get_theme_constant("margin_top"))
	var m_bot: float = float(mc.get_theme_constant("margin_bottom"))
	var m_left: float = float(mc.get_theme_constant("margin_left"))
	var m_right: float = float(mc.get_theme_constant("margin_right"))
	var inner_w: float = maxf(120.0, (size.x if size.x > 0.0 else custom_minimum_size.x) - m_left - m_right)
	var sep: float = float(vbox.get_theme_constant("separation"))

	var content_h: float = 0.0
	var vis_count: int = 0
	for child in vbox.get_children():
		if not (child is Control):
			continue
		var ctrl: Control = child as Control
		if not ctrl.visible:
			continue
		var ch_h: float = 0.0
		if ctrl == (detail_scroll if detail_scroll != null else get_node_or_null("%DetailScroll")):
			for body in _detail_labels:
				if is_instance_valid(body):
					body.size.x = inner_w
					ch_h += float(body.get_content_height())
			for sub in _subtitle_labels:
				if is_instance_valid(sub) and sub.visible:
					ch_h += sub.get_combined_minimum_size().y + float(section_spacing)
		else:
			ch_h = ctrl.get_combined_minimum_size().y
		if vis_count > 0:
			content_h += sep
		content_h += ch_h
		vis_count += 1

	var total_h: float = ceilf(m_top + m_bot + content_h + 2.0)
	if absf(custom_minimum_size.y - total_h) > 0.5:
		custom_minimum_size.y = total_h
	return total_h


func _update_scroll_mode() -> void:
	if not is_inside_tree():
		return
	var scroll: ScrollContainer = detail_scroll if detail_scroll != null else get_node_or_null("%DetailScroll") as ScrollContainer
	if scroll != null:
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if enable_vertical_scroll else ScrollContainer.SCROLL_MODE_DISABLED


## Public API: focus AceDetailPanel and enter keyboard/controller navigation (Links first, or Pagination).
func enter_navigation(prefer_pagination: bool = false) -> void:
	if not enable_keyboard_navigation or not is_inside_tree():
		return
	if not has_focus():
		grab_focus()
	if prefer_pagination and _has_pagination_bar():
		_enter_pagination_zone()
	elif _focusable_links.size() > 0:
		focus_link(0)
	elif _has_pagination_bar():
		_enter_pagination_zone()


## Public API: focuses this panel entering from [param direction] (e.g. UP from below lands on the last row).
func enter_navigation_from(direction: Vector2i) -> void:
	if not enable_keyboard_navigation or not is_inside_tree():
		return
	if not has_focus():
		grab_focus()
	if _focusable_links.is_empty():
		if _has_pagination_bar():
			_enter_pagination_zone()
		return
	var rows: Array = _build_link_visual_rows()
	if direction == Vector2i.UP and not rows.is_empty():
		var last_row: Array = rows[rows.size() - 1]
		if not last_row.is_empty():
			focus_link(int(last_row[0]))
			return
	elif direction == Vector2i.LEFT and not rows.is_empty():
		var first_row: Array = rows[0]
		if not first_row.is_empty():
			focus_link(int(first_row[first_row.size() - 1]))
			return
	focus_link(0)


## Public API: exit AceDetailPanel navigation, clear highlights/tooltips, and transfer focus to neighbor if configured.
func exit_navigation(direction: Vector2i = Vector2i.LEFT) -> void:
	var target_path: NodePath = NodePath()
	match direction:
		Vector2i.LEFT:
			target_path = focus_neighbor_left
		Vector2i.RIGHT:
			target_path = focus_neighbor_right
		Vector2i.UP:
			target_path = focus_neighbor_top
		Vector2i.DOWN:
			target_path = focus_neighbor_bottom

	_clear_navigation_state()
	if target_path != NodePath():
		var neighbor: Control = get_node_or_null(target_path) as Control
		if neighbor != null and neighbor.is_visible_in_tree():
			if neighbor is AceDetailPanel and (neighbor as AceDetailPanel).enable_keyboard_navigation:
				(neighbor as AceDetailPanel).enter_navigation_from(direction)
			else:
				neighbor.grab_focus()
	elif has_focus():
		release_focus()
	navigation_exited.emit(direction)


## Public API: returns the number of `[url]` links currently navigable on the visible page/sections.
func get_focusable_link_count() -> int:
	return _focusable_links.size()


## Public API: returns the ordered list of `[url]` meta keys currently navigable on the visible page/sections.
func get_link_meta_keys() -> Array[String]:
	var keys: Array[String] = []
	for link in _focusable_links:
		keys.append(String(link.get("meta", "")))
	return keys


## Public API: returns the currently keyboard/controller-focused link's meta key, or "" if none is focused.
func get_focused_link_meta() -> String:
	if _nav_zone == NavZone.LINKS and _focused_link_index >= 0 and _focused_link_index < _focusable_links.size():
		return String(_focusable_links[_focused_link_index].get("meta", ""))
	return ""


## Public API: focus a specific link index (0-based) in the active page, highlighting it and showing its tooltip if active.
func focus_link(index: int) -> void:
	if _focusable_links.is_empty():
		_focused_link_index = -1
		_focus_tooltip_open = false
		_hide_tooltip()
		return

	_nav_zone = NavZone.LINKS
	_focused_link_index = clampi(index, 0, _focusable_links.size() - 1)
	_refresh_link_highlights()
	_rebuild_pagination_bar()

	var link: Dictionary = _focusable_links[_focused_link_index]
	var meta_str: String = String(link.meta)
	var sec_idx: int = int(link.section_index)
	detail_link_focused.emit(meta_str, sec_idx)

	var should_show: bool = tooltips_enabled and (
		focus_tooltip_mode == FocusTooltipMode.AUTO_SHOW or _focus_tooltip_open
	)
	if should_show:
		var tip: String = resolve_tooltip_text(meta_str, sec_idx)
		if tip != "":
			_focus_tooltip_open = true
			_show_tooltip_for_focused_link(tip, link)
		else:
			_hide_tooltip()
	else:
		_hide_tooltip()


## Public API: enable or disable all tooltips globally (immediately hides open tooltips when disabled).
func set_tooltips_enabled(enabled: bool) -> void:
	tooltips_enabled = enabled


## Public API: toggle tooltips globally on/off and return the new enabled state.
func toggle_tooltips() -> bool:
	tooltips_enabled = not tooltips_enabled
	return tooltips_enabled


## Public API: returns true if the floating tooltip popup is currently visible.
func is_tooltip_visible() -> bool:
	return _tooltip_popup != null and is_instance_valid(_tooltip_popup) and _tooltip_popup.visible


## Public API: toggles the tooltip on/off for the currently keyboard/controller-focused link.
func toggle_focused_tooltip() -> bool:
	if not tooltips_enabled or _nav_zone != NavZone.LINKS or _focused_link_index < 0 or _focused_link_index >= _focusable_links.size():
		_focus_tooltip_open = false
		_hide_tooltip()
		return false

	if is_tooltip_visible() and not _tooltip_is_mouse_driven:
		_focus_tooltip_open = false
		_hide_tooltip()
		return false

	var link: Dictionary = _focusable_links[_focused_link_index]
	var tip: String = resolve_tooltip_text(String(link.meta), int(link.section_index))
	if tip != "":
		_focus_tooltip_open = true
		_show_tooltip_for_focused_link(tip, link)
		return true

	_focus_tooltip_open = false
	_hide_tooltip()
	return false


## Public API: explicitly toggle controller vs. keyboard prompt icons (useful for AUTO testing or parent sync).
func set_using_controller(using_controller: bool) -> void:
	if _using_controller == using_controller:
		return
	_using_controller = using_controller
	_rebuild_pagination_bar()
	input_device_changed.emit(_using_controller)


func is_using_controller() -> bool:
	return _using_controller


## Public API: returns true when controller button prompt icons should currently be displayed.
func should_show_controller_prompts() -> bool:
	return _should_show_controller_prompts()


## Public API: replace title, detail sections, and optionally column count in one call.
func set_content(
	p_title: String,
	p_sections: Array[AceDetailSectionData],
	p_columns: int = -1
) -> void:
	title_text = p_title
	if p_columns >= 1 and p_columns <= 3:
		detail_columns = p_columns
	current_page_index = 0
	detail_sections = p_sections


## Public API: total number of valid (non-null) detail pages/sections.
func get_page_count() -> int:
	return _get_valid_section_indices().size()


## Public API: navigate directly to the specified 0-based page index in PAGINATED mode.
func go_to_page(index: int) -> void:
	var page_count: int = get_page_count()
	if page_count <= 0:
		current_page_index = 0
		return

	var target: int = clampi(index, 0, page_count - 1)
	var changed: bool = (target != current_page_index)
	var prev_zone: NavZone = _nav_zone
	current_page_index = target
	_focus_tooltip_open = false
	_hide_tooltip()
	_reset_scroll()
	_rebuild_detail_sections()
	if has_focus() and enable_keyboard_navigation:
		if prev_zone == NavZone.PAGINATION and _has_pagination_bar():
			_enter_pagination_zone()
		elif _focusable_links.size() > 0:
			focus_link(0)
		elif _has_pagination_bar():
			_enter_pagination_zone()
	if changed:
		page_changed.emit(current_page_index, page_count)


## Public API: advance to the next page (wraps to 0 if wrap_pagination is true).
func next_page() -> void:
	var page_count: int = get_page_count()
	if page_count <= 1:
		return
	var next_idx: int = current_page_index + 1
	if next_idx >= page_count:
		next_idx = 0 if wrap_pagination else page_count - 1
	go_to_page(next_idx)


## Public API: step back to the previous page (wraps to last page if wrap_pagination is true).
func prev_page() -> void:
	var page_count: int = get_page_count()
	if page_count <= 1:
		return
	var prev_idx: int = current_page_index - 1
	if prev_idx < 0:
		prev_idx = (page_count - 1) if wrap_pagination else 0
	go_to_page(prev_idx)


## Public API: append a new detail section programmatically and return it.
func add_section(
	p_subtitle: String,
	p_body_bbcode: String,
	p_tooltips: Dictionary[String, String] = {}
) -> AceDetailSectionData:
	var section := AceDetailSectionData.new()
	section.subtitle = p_subtitle
	section.body_bbcode = p_body_bbcode
	section.tooltips = p_tooltips

	var updated: Array[AceDetailSectionData] = detail_sections.duplicate()
	updated.append(section)
	detail_sections = updated
	return section


## Public API: remove all detail sections.
func clear_sections() -> void:
	var empty: Array[AceDetailSectionData] = []
	detail_sections = empty


## Public API: register or update a panel-wide glossary tooltip for `[url=key]` links.
func set_shared_tooltip(key: String, tooltip_bbcode: String) -> void:
	shared_tooltips[key] = tooltip_bbcode


## Public API: configure game-agnostic Pinned Keyword Card Stack glossary entries and optional plural/variant aliases.
func set_glossary(entries: Dictionary[String, String], aliases: Dictionary[String, String] = {}) -> void:
	_glossary_entries = entries.duplicate()
	_glossary_aliases = aliases.duplicate()
	_rebuild_glossary_lookup()


## Public API: exclude context-redundant glossary terms (e.g. the currently viewed item/archetype title) from pinning.
func set_excluded_glossary_terms(terms: Array[String]) -> void:
	_excluded_glossary_terms.clear()
	for term in terms:
		var cleaned: String = term.strip_edges().to_lower()
		if cleaned != "" and not _excluded_glossary_terms.has(cleaned):
			_excluded_glossary_terms.append(cleaned)


## Public API: returns matched glossary entries (each `{ "term": String, "definition": String }`) found in `bbcode_text`.
func find_matching_glossary_terms(bbcode_text: String) -> Array[Dictionary]:
	var matched: Array[Dictionary] = []
	if not enable_pinned_glossary or _glossary_entries.is_empty() or bbcode_text == "":
		return matched

	var plain: String = _strip_bbcode(bbcode_text)
	var plain_lower: String = plain.to_lower()

	# Avoid pinning a glossary card for the tooltip's own heading line (e.g., "[b]Critical Hit[/b]\n...")
	var first_line_lower: String = plain.split("\n", false)[0].strip_edges().to_lower() if plain.strip_edges() != "" else ""

	var seen_canonical: Dictionary[String, bool] = {}
	var hits: Array[Dictionary] = []

	for item in _glossary_sorted_lookup:
		var canonical: String = String(item.canonical)
		var canonical_lower: String = canonical.to_lower()
		if seen_canonical.has(canonical):
			continue
		if _excluded_glossary_terms.has(canonical_lower) or canonical_lower == first_line_lower:
			continue

		var needle: String = String(item.needle_lower)
		var pos: int = _find_whole_term(plain_lower, needle)
		if pos >= 0:
			seen_canonical[canonical] = true
			hits.append({
				"pos": pos,
				"term": canonical,
				"definition": _glossary_entries[canonical]
			})

	# Sort cards in order of appearance inside the tooltip for natural reading flow
	hits.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.pos) < int(b.pos))

	var limit: int = min(max_pinned_glossary_cards, hits.size())
	for i in range(limit):
		matched.append({
			"term": hits[i].term,
			"definition": hits[i].definition
		})
	return matched


func _rebuild_glossary_lookup() -> void:
	_glossary_sorted_lookup.clear()
	for key in _glossary_entries.keys():
		var cleaned: String = key.strip_edges()
		if cleaned != "":
			_glossary_sorted_lookup.append({
				"needle_lower": cleaned.to_lower(),
				"canonical": key
			})
	for alias_key in _glossary_aliases.keys():
		var canonical: String = _glossary_aliases[alias_key]
		if _glossary_entries.has(canonical):
			var cleaned_alias: String = alias_key.strip_edges()
			if cleaned_alias != "":
				_glossary_sorted_lookup.append({
					"needle_lower": cleaned_alias.to_lower(),
					"canonical": canonical
				})
	# Longest match first so "Special Event Deck" wins before "Special Event"
	_glossary_sorted_lookup.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			return String(a.needle_lower).length() > String(b.needle_lower).length()
	)


static func _is_word_char(code: int) -> bool:
	return (code >= 48 and code <= 57) or (code >= 65 and code <= 90) or (code >= 97 and code <= 122) or code == 95


func _resolve_glossary_highlight_color() -> Color:
	return glossary_highlight_color if glossary_highlight_color.a > 0.0 else link_color


## Public API: highlights words in `bbcode_text` that match the provided pinned glossary terms without corrupting BBCode tags.
func format_tooltip_with_glossary_highlights(bbcode_text: String, matched_terms: Array[Dictionary]) -> String:
	if not highlight_glossary_terms_in_tooltip or matched_terms.is_empty() or bbcode_text == "":
		return bbcode_text

	var allowed_canonicals: Dictionary[String, bool] = {}
	for item in matched_terms:
		allowed_canonicals[String(item.term)] = true

	var active_needles: Array[String] = []
	for entry in _glossary_sorted_lookup:
		if allowed_canonicals.has(String(entry.canonical)):
			active_needles.append(String(entry.needle_lower))
	if active_needles.is_empty():
		return bbcode_text

	var hl_color: Color = _resolve_glossary_highlight_color()
	var hl_hex: String = hl_color.to_html()
	_glossary_span_counter = 0

	# Keep the first heading line (e.g. "[b]Title[/b]\n...") clean when tooltip has a title + body
	var prefix: String = ""
	var body_to_process: String = bbcode_text
	var first_nl: int = bbcode_text.find("\n")
	if first_nl >= 0:
		var first_line: String = bbcode_text.substr(0, first_nl).strip_edges()
		if first_line.begins_with("[b]") and first_line.ends_with("[/b]"):
			prefix = bbcode_text.substr(0, first_nl + 1)
			body_to_process = bbcode_text.substr(first_nl + 1)

	_ensure_link_regex()
	var output: String = prefix
	var last_end: int = 0
	for tag_match in _bbcode_strip_regex.search_all(body_to_process):
		var plain_chunk: String = body_to_process.substr(last_end, tag_match.get_start() - last_end)
		if plain_chunk != "":
			output += _highlight_plain_chunk(plain_chunk, active_needles, hl_hex)
		output += tag_match.get_string(0)
		last_end = tag_match.get_end()

	if last_end < body_to_process.length():
		output += _highlight_plain_chunk(body_to_process.substr(last_end), active_needles, hl_hex)

	return output


func _highlight_plain_chunk(chunk: String, active_needles_lower: Array[String], hl_hex: String) -> String:
	var chunk_lower: String = chunk.to_lower()
	var chunk_len: int = chunk.length()
	var out: String = ""
	var cursor: int = 0

	while cursor < chunk_len:
		var best_pos: int = -1
		var best_len: int = 0

		for needle in active_needles_lower:
			var pos: int = _find_whole_term_from(chunk_lower, needle, cursor)
			if pos == -1:
				continue
			if best_pos == -1 or pos < best_pos or (pos == best_pos and needle.length() > best_len):
				best_pos = pos
				best_len = needle.length()

		if best_pos == -1:
			out += chunk.substr(cursor)
			break

		out += chunk.substr(cursor, best_pos - cursor)
		var matched_text: String = chunk.substr(best_pos, best_len)
		out += _wrap_glossary_highlight(matched_text, hl_hex)
		cursor = best_pos + best_len

	return out


func _wrap_glossary_highlight(text: String, hl_hex: String) -> String:
	var wrapped: String = text
	if glossary_highlight_bold:
		wrapped = "[b]%s[/b]" % wrapped
	wrapped = "[color=#%s]%s[/color]" % [hl_hex, wrapped]
	if glossary_highlight_dotted_underline:
		var span_id: int = _glossary_span_counter
		_glossary_span_counter += 1
		wrapped = "[gdot id=%d]%s[/gdot]" % [span_id, wrapped]
	return wrapped


static func _find_whole_term(haystack_lower: String, needle_lower: String) -> int:
	return _find_whole_term_from(haystack_lower, needle_lower, 0)


static func _find_whole_term_from(haystack_lower: String, needle_lower: String, start_idx: int) -> int:
	if needle_lower == "" or haystack_lower == "":
		return -1
	var search_from: int = max(0, start_idx)
	var needle_len: int = needle_lower.length()
	var hay_len: int = haystack_lower.length()
	while search_from <= hay_len - needle_len:
		var idx: int = haystack_lower.find(needle_lower, search_from)
		if idx == -1:
			return -1
		var left_ok: bool = (idx == 0) or not _is_word_char(haystack_lower.unicode_at(idx - 1))
		var right_idx: int = idx + needle_len
		var right_ok: bool = (right_idx >= hay_len) or not _is_word_char(haystack_lower.unicode_at(right_idx))
		if left_ok and right_ok:
			return idx
		search_from = idx + 1
	return -1


## Helper to format a clickable/hoverable BBCode link tag.
static func format_link(label: String, meta_key: String, color_override: Color = Color(0.0, 0.0, 0.0, 0.0)) -> String:
	if color_override.a > 0.0:
		return "[url=%s][color=#%s]%s[/color][/url]" % [meta_key, color_override.to_html(), label]
	return "[url=%s]%s[/url]" % [meta_key, label]


## Resolves tooltip text for a `[url=key]` meta value: checks section tooltips first, then shared_tooltips.
func resolve_tooltip_text(meta_key: String, section_index: int) -> String:
	if section_index >= 0 and section_index < detail_sections.size():
		var section: AceDetailSectionData = detail_sections[section_index]
		if section != null and section.tooltips.has(meta_key):
			return section.tooltips[meta_key]
	if shared_tooltips.has(meta_key):
		return shared_tooltips[meta_key]
	return ""


func _ensure_unique_resources() -> void:
	if material:
		material = material.duplicate()
	var style = get_theme_stylebox("panel")
	if style:
		add_theme_stylebox_override("panel", style.duplicate())


func _on_mouse_entered() -> void:
	_is_hovered = true
	if enable_hover:
		_update_panel()


func _on_mouse_exited() -> void:
	_is_hovered = false
	if enable_hover:
		_update_panel()


func _update_panel() -> void:
	if not is_inside_tree():
		return

	var current_size: Vector2 = size
	if current_size.x <= 0.0 or current_size.y <= 0.0:
		return

	var min_dim: float = min(current_size.x, current_size.y)

	# Compute uniform border thickness, corner radius, and glow extents in pixels
	var target_border: float = border_thickness
	var target_radius: float = corner_radius
	var target_outer_glow: float = outer_glow_size
	var target_inner_glow: float = inner_glow_size

	if use_proportional_scaling:
		target_border = border_thickness_ratio * min_dim
		target_radius = corner_radius_ratio * min_dim
		target_outer_glow = outer_glow_ratio * min_dim
		target_inner_glow = inner_glow_ratio * min_dim

	# Clamp so glow, border, and radius don't exceed geometry limits
	var effective_outer_glow: float = clampf(target_outer_glow, 0.0, min_dim * 0.225) if enable_soft_glow else 0.0
	var inset_min_dim: float = max(2.0, min_dim - effective_outer_glow * 2.0)
	var max_radius: float = inset_min_dim * 0.5
	target_radius = clamp(target_radius, 0.0, max_radius)
	target_border = clamp(target_border, 0.0, max_radius)
	target_inner_glow = clamp(target_inner_glow, 0.0, max_radius)

	var active_border_color: Color = (hover_border_color if (_is_hovered and enable_hover) else border_color)
	var active_glow_color: Color = glow_color if use_custom_glow_color else active_border_color

	# 1. Update Material Shader parameters
	var mat: ShaderMaterial = material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("size", current_size)
		mat.set_shader_parameter("border_thickness", target_border)
		mat.set_shader_parameter("corner_radius", target_radius)
		mat.set_shader_parameter("border_color_override", active_glow_color)
		mat.set_shader_parameter("enable_soft_glow", enable_soft_glow)
		mat.set_shader_parameter("glow_style", int(glow_style))
		mat.set_shader_parameter("outer_glow_size", effective_outer_glow)
		mat.set_shader_parameter("inner_glow_size", target_inner_glow)
		mat.set_shader_parameter("glow_intensity", glow_intensity)
		mat.set_shader_parameter("glow_falloff", glow_falloff)
		mat.set_shader_parameter("rim_core_ratio", rim_core_ratio)
		mat.set_shader_parameter("core_softness", core_softness)
		mat.set_shader_parameter("core_highlight", core_highlight)
		mat.set_shader_parameter("enable_glow_pulse", enable_glow_pulse)
		mat.set_shader_parameter("pulse_frequency", pulse_frequency)
		mat.set_shader_parameter("pulse_strength", pulse_strength)

	# 2. Update StyleBoxFlat
	# When the soft-glow shader is active, keep StyleBoxFlat full-rect (0 border/corner radius)
	# so Godot rasterizes all corner fragments for the outer glow halo without polygon mesh clipping.
	var curr_style_box: StyleBoxFlat = get_theme_stylebox("panel") as StyleBoxFlat
	var updated_style_box: StyleBoxFlat
	if curr_style_box:
		updated_style_box = curr_style_box.duplicate()
	else:
		updated_style_box = StyleBoxFlat.new()

	updated_style_box.bg_color = bg_color
	updated_style_box.border_color = active_glow_color

	if mat != null and enable_soft_glow:
		updated_style_box.set_border_width_all(0)
		updated_style_box.set_corner_radius_all(0)
	else:
		var border_int: int = max(1, int(round(target_border))) if target_border > 0.0 else 0
		var radius_int: int = int(round(target_radius))
		updated_style_box.set_border_width_all(border_int)
		updated_style_box.set_corner_radius_all(radius_int)

	add_theme_stylebox_override("panel", updated_style_box)

	# 3. Dynamically sync MarginContainer so child content stays strictly inside the glowing border
	if sync_margins_to_border:
		_update_content_margins(min_dim, effective_outer_glow, target_border, target_radius, target_inner_glow)

	# 4. Refresh pagination bar colors so active tabs & arrows track active glow/border color
	_rebuild_pagination_bar()


func _update_content_margins(
	min_dim: float,
	effective_outer_glow: float,
	target_border: float,
	target_radius: float,
	target_inner_glow: float
) -> void:
	var mc: MarginContainer = margin_container if margin_container != null else get_node_or_null("%MarginContainer") as MarginContainer
	if mc == null:
		return

	var visual_rim_width: float = target_border
	if enable_soft_glow:
		if glow_style == GlowStyle.LUMINOUS_RIM:
			visual_rim_width = max(1.0, target_border * (rim_core_ratio + core_softness * 0.5))
		else:
			visual_rim_width = max(target_border * 0.5, 4.0)

	var corner_inset: float = 0.0
	if account_for_corner_radius and target_radius > visual_rim_width:
		# Minimum inset along 45-degree corner diagonal so content corners stay inside the inner rounded arc
		corner_inset = (target_radius - visual_rim_width) * (1.0 - (1.0 / sqrt(2.0)))

	var inner_glow_pad: float = (target_inner_glow * 0.5) if (enable_soft_glow and include_inner_glow_in_margins) else 0.0
	var extra_pad: float = (extra_content_padding_ratio * min_dim) if use_proportional_scaling else extra_content_padding
	var margin_px: int = int(ceil(effective_outer_glow + visual_rim_width + corner_inset + inner_glow_pad + extra_pad))

	mc.add_theme_constant_override("margin_left", margin_px)
	mc.add_theme_constant_override("margin_top", margin_px)
	mc.add_theme_constant_override("margin_right", margin_px)
	mc.add_theme_constant_override("margin_bottom", margin_px)


func _update_title_node() -> void:
	if not is_inside_tree():
		return
	var title_node: Label = title_label if title_label != null else get_node_or_null("%Title") as Label
	var top_spacer: Control = title_divider_spacer if title_divider_spacer != null else get_node_or_null("%TitleDividerSpacer") as Control
	var divider_node: HSeparator = title_divider if title_divider != null else get_node_or_null("%TitleDivider") as HSeparator
	var bottom_spacer: Control = divider_content_spacer if divider_content_spacer != null else get_node_or_null("%DividerContentSpacer") as Control

	var has_title: bool = title_text != ""
	var show_divider: bool = has_title and show_title_divider

	if title_node != null:
		title_node.text = title_text
		title_node.visible = has_title
	if top_spacer != null:
		top_spacer.custom_minimum_size = Vector2(0.0, float(title_to_divider_spacing))
		top_spacer.visible = show_divider and title_to_divider_spacing > 0
	if divider_node != null:
		divider_node.visible = show_divider
	if bottom_spacer != null:
		bottom_spacer.custom_minimum_size = Vector2(0.0, float(divider_to_content_spacing))
		bottom_spacer.visible = has_title and divider_to_content_spacing > 0

	_apply_typography()


func _update_grid_layout() -> void:
	if not is_inside_tree():
		return
	var grid: GridContainer = detail_grid if detail_grid != null else get_node_or_null("%DetailGrid") as GridContainer
	if grid == null:
		return

	grid.columns = 1 if layout_mode_type == DetailLayoutMode.PAGINATED else clampi(detail_columns, 1, 3)
	grid.add_theme_constant_override("h_separation", column_separation)
	grid.add_theme_constant_override("v_separation", row_separation)


func _get_valid_section_indices() -> Array[int]:
	var valid: Array[int] = []
	for idx in range(detail_sections.size()):
		if detail_sections[idx] != null:
			valid.append(idx)
	return valid


func _reset_scroll() -> void:
	if not is_inside_tree():
		return
	var scroll: ScrollContainer = detail_scroll if detail_scroll != null else get_node_or_null("%DetailScroll") as ScrollContainer
	if scroll != null:
		scroll.scroll_vertical = 0


func _rebuild_detail_sections() -> void:
	if not is_inside_tree():
		return
	var grid: GridContainer = detail_grid if detail_grid != null else get_node_or_null("%DetailGrid") as GridContainer
	if grid == null:
		return

	var prev_nav_zone: NavZone = _nav_zone
	var had_focus: bool = has_focus()
	var prev_focused_idx: int = _focused_link_index
	var prev_focused_meta: String = ""
	if prev_nav_zone == NavZone.LINKS and prev_focused_idx >= 0 and prev_focused_idx < _focusable_links.size():
		prev_focused_meta = String(_focusable_links[prev_focused_idx].get("meta", ""))

	_hide_tooltip()
	_section_containers.clear()
	_subtitle_labels.clear()
	_detail_labels.clear()
	_section_raw_bbcode.clear()
	_section_index_by_body.clear()
	_focusable_links.clear()
	_focused_link_index = -1

	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()

	var valid_indices: Array[int] = _get_valid_section_indices()
	var indices_to_render: Array[int] = []

	if layout_mode_type == DetailLayoutMode.PAGINATED:
		if valid_indices.size() > 0:
			var clamped_page: int = clampi(current_page_index, 0, valid_indices.size() - 1)
			if clamped_page != current_page_index:
				current_page_index = clamped_page
			indices_to_render.append(valid_indices[current_page_index])
		else:
			current_page_index = 0
	else:
		indices_to_render = valid_indices

	for idx in indices_to_render:
		var section: AceDetailSectionData = detail_sections[idx]
		if section == null:
			continue

		var section_vbox := VBoxContainer.new()
		section_vbox.name = "DetailSection_%d" % idx
		section_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		section_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
		section_vbox.add_theme_constant_override("separation", section_spacing)

		if section.subtitle != "":
			var sub := Label.new()
			sub.name = "Subtitle"
			sub.text = section.subtitle
			sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			section_vbox.add_child(sub)
			_subtitle_labels.append(sub)

		var body := RichTextLabel.new()
		body.name = "DetailText"
		body.bbcode_enabled = true
		body.fit_content = true
		body.scroll_active = false
		body.meta_underlined = underline_links
		body.hint_underlined = underline_links
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body.mouse_filter = Control.MOUSE_FILTER_PASS
		_section_raw_bbcode[body] = section.body_bbcode
		_section_index_by_body[body] = idx
		_extract_focusable_links(section.body_bbcode, idx, body)
		body.text = _format_section_bbcode(section.body_bbcode, -1)

		body.meta_clicked.connect(_on_detail_meta_clicked.bind(idx))
		body.meta_hover_started.connect(_on_detail_meta_hover_started.bind(idx, body))
		body.meta_hover_ended.connect(_on_detail_meta_hover_ended.bind(idx, body))

		section_vbox.add_child(body)
		_section_containers.append(section_vbox)
		_detail_labels.append(body)
		grid.add_child(section_vbox)

	_update_grid_layout()
	_apply_typography()
	_apply_alignment()
	_rebuild_pagination_bar()
	if auto_fit_height:
		fit_minimum_height()
		call_deferred("fit_minimum_height")

	# Preserve active keyboard/controller focus cleanly across live rebuilds & page flips
	if had_focus and enable_keyboard_navigation:
		if prev_nav_zone == NavZone.PAGINATION and _has_pagination_bar():
			_enter_pagination_zone()
		elif _focusable_links.size() > 0:
			var restored_idx: int = 0
			if not prev_focused_meta.is_empty():
				var found_meta: bool = false
				for i in range(_focusable_links.size()):
					if String(_focusable_links[i].get("meta", "")) == prev_focused_meta:
						restored_idx = i
						found_meta = true
						break
				if not found_meta and prev_focused_idx >= 0:
					restored_idx = clampi(prev_focused_idx, 0, _focusable_links.size() - 1)
			focus_link(restored_idx)
		elif _has_pagination_bar():
			_enter_pagination_zone()
		else:
			_nav_zone = NavZone.NONE


func _rebuild_pagination_bar() -> void:
	if not is_inside_tree():
		return
	var bar: HBoxContainer = pagination_bar if pagination_bar != null else get_node_or_null("%PaginationBar") as HBoxContainer
	if bar == null:
		return

	var valid_indices: Array[int] = _get_valid_section_indices()
	var page_count: int = valid_indices.size()
	var should_show: bool = (
		layout_mode_type == DetailLayoutMode.PAGINATED
		and show_pagination_controls
		and page_count > 1
	)
	bar.visible = should_show

	var pag_spacer: Control = content_pagination_spacer if content_pagination_spacer != null else get_node_or_null("%ContentPaginationSpacer") as Control
	if pag_spacer != null:
		pag_spacer.custom_minimum_size = Vector2(0.0, float(content_to_pagination_spacing))
		pag_spacer.visible = should_show and content_to_pagination_spacing > 0

	if not should_show:
		return

	var active_accent: Color = glow_color if use_custom_glow_color else (hover_border_color if (_is_hovered and enable_hover) else border_color)
	var resolved_font: Font = detail_font

	var prev_btn: Button = prev_page_button if prev_page_button != null else get_node_or_null("%PrevPageButton") as Button
	var next_btn: Button = next_page_button if next_page_button != null else get_node_or_null("%NextPageButton") as Button
	if prev_btn != null:
		prev_btn.disabled = (not wrap_pagination and current_page_index <= 0)
		_style_nav_button(prev_btn, active_accent, resolved_font, true)
	if next_btn != null:
		next_btn.disabled = (not wrap_pagination and current_page_index >= page_count - 1)
		_style_nav_button(next_btn, active_accent, resolved_font, false)

	var container: HBoxContainer = page_indicator_container if page_indicator_container != null else get_node_or_null("%PageIndicatorContainer") as HBoxContainer
	if container == null:
		return

	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()

	match page_indicator_style:
		PageIndicatorStyle.TABS:
			for page_idx in range(page_count):
				var sec: AceDetailSectionData = detail_sections[valid_indices[page_idx]]
				var tab := Button.new()
				tab.name = "PageTab_%d" % page_idx
				tab.text = sec.subtitle if (sec != null and sec.subtitle != "") else "Page %d" % (page_idx + 1)
				tab.focus_mode = Control.FOCUS_NONE
				tab.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
				_style_tab_button(tab, page_idx == current_page_index, active_accent, resolved_font)
				tab.pressed.connect(go_to_page.bind(page_idx))
				container.add_child(tab)
		PageIndicatorStyle.DOTS:
			for page_idx in range(page_count):
				var dot := Button.new()
				dot.name = "PageDot_%d" % page_idx
				dot.focus_mode = Control.FOCUS_NONE
				dot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
				dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				_style_dot_button(dot, page_idx == current_page_index, active_accent)
				dot.pressed.connect(go_to_page.bind(page_idx))
				container.add_child(dot)
		PageIndicatorStyle.COUNTER:
			var counter := Label.new()
			counter.name = "PageCounter"
			counter.text = "%d / %d" % [current_page_index + 1, page_count]
			counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			counter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			if resolved_font != null:
				counter.add_theme_font_override("font", resolved_font)
			counter.add_theme_font_size_override("font_size", pagination_font_size)
			counter.add_theme_color_override("font_color", detail_color)
			container.add_child(counter)


func _should_show_controller_prompts() -> bool:
	match prompt_display_mode:
		InputPromptMode.CONTROLLER:
			return true
		InputPromptMode.KEYBOARD, InputPromptMode.NONE:
			return false
		_:
			return _using_controller


func _style_nav_button(btn: Button, accent: Color, font: Font, is_prev: bool) -> void:
	var show_ctrl_icon: bool = _should_show_controller_prompts()
	var ctrl_icon: Texture2D = prev_page_controller_icon if is_prev else next_page_controller_icon
	if show_ctrl_icon and ctrl_icon != null:
		btn.icon = ctrl_icon
		btn.text = ""
	else:
		btn.icon = null
		btn.text = "<" if is_prev else ">"

	var is_bar_focused: bool = (_nav_zone == NavZone.PAGINATION)
	if font != null:
		btn.add_theme_font_override("font", font)
	btn.add_theme_font_size_override("font_size", pagination_font_size)
	btn.add_theme_color_override("font_color", accent if is_bar_focused else detail_color)
	btn.add_theme_color_override("font_hover_color", accent)
	btn.add_theme_color_override("font_pressed_color", accent)
	btn.add_theme_color_override("font_disabled_color", Color(detail_color.r, detail_color.g, detail_color.b, 0.3))
	btn.add_theme_color_override("icon_normal_color", accent if is_bar_focused else detail_color)
	btn.add_theme_color_override("icon_hover_color", accent)
	btn.add_theme_color_override("icon_pressed_color", accent)
	btn.add_theme_color_override("icon_disabled_color", Color(detail_color.r, detail_color.g, detail_color.b, 0.3))

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(accent.r, accent.g, accent.b, 0.22) if is_bar_focused else Color(bg_color.r, bg_color.g, bg_color.b, 0.45)
	normal.border_color = accent if is_bar_focused else Color(accent.r, accent.g, accent.b, 0.55)
	normal.set_border_width_all(2 if is_bar_focused else 1)
	normal.set_corner_radius_all(8)
	normal.content_margin_left = 10 if (show_ctrl_icon and ctrl_icon != null) else 12
	normal.content_margin_right = 10 if (show_ctrl_icon and ctrl_icon != null) else 12
	normal.content_margin_top = 4
	normal.content_margin_bottom = 4

	var hover := normal.duplicate()
	hover.bg_color = Color(accent.r, accent.g, accent.b, 0.28)
	hover.border_color = accent

	var disabled_sb := normal.duplicate()
	disabled_sb.bg_color = Color(bg_color.r, bg_color.g, bg_color.b, 0.2)
	disabled_sb.border_color = Color(accent.r, accent.g, accent.b, 0.2)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_stylebox_override("disabled", disabled_sb)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func _style_tab_button(tab: Button, is_active: bool, accent: Color, font: Font) -> void:
	var is_bar_focused: bool = (_nav_zone == NavZone.PAGINATION)
	if font != null:
		tab.add_theme_font_override("font", font)
	tab.add_theme_font_size_override("font_size", pagination_font_size)
	var text_col: Color = Color.WHITE if is_active else Color(detail_color.r, detail_color.g, detail_color.b, 0.65)
	tab.add_theme_color_override("font_color", text_col)
	tab.add_theme_color_override("font_hover_color", Color.WHITE)
	tab.add_theme_color_override("font_pressed_color", Color.WHITE)

	var sb := StyleBoxFlat.new()
	var active_fill_alpha: float = 0.36 if is_bar_focused else 0.22
	sb.bg_color = Color(accent.r, accent.g, accent.b, active_fill_alpha) if is_active else Color(bg_color.r, bg_color.g, bg_color.b, 0.3)
	sb.border_color = Color.WHITE if (is_active and is_bar_focused) else (accent if is_active else Color(accent.r, accent.g, accent.b, 0.3))
	sb.set_border_width_all(3 if (is_active and is_bar_focused) else (2 if is_active else 1))
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6

	var hover := sb.duplicate()
	hover.bg_color = Color(accent.r, accent.g, accent.b, 0.28 if is_active else 0.14)
	hover.border_color = accent

	tab.add_theme_stylebox_override("normal", sb)
	tab.add_theme_stylebox_override("hover", hover)
	tab.add_theme_stylebox_override("pressed", hover)
	tab.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func _style_dot_button(dot: Button, is_active: bool, accent: Color) -> void:
	dot.custom_minimum_size = Vector2(28.0, 10.0) if is_active else Vector2(10.0, 10.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = accent if is_active else Color(detail_color.r, detail_color.g, detail_color.b, 0.35)
	sb.set_corner_radius_all(5)

	var hover := sb.duplicate()
	hover.bg_color = accent if is_active else Color(accent.r, accent.g, accent.b, 0.65)

	dot.add_theme_stylebox_override("normal", sb)
	dot.add_theme_stylebox_override("hover", hover)
	dot.add_theme_stylebox_override("pressed", hover)
	dot.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func _apply_alignment() -> void:
	if not is_inside_tree():
		return

	var title_node: Label = title_label if title_label != null else get_node_or_null("%Title") as Label
	if title_node != null:
		title_node.horizontal_alignment = title_horizontal_alignment
		title_node.vertical_alignment = title_vertical_alignment

	var box_alignment: BoxContainer.AlignmentMode = BoxContainer.ALIGNMENT_BEGIN
	match detail_vertical_alignment:
		VERTICAL_ALIGNMENT_CENTER:
			box_alignment = BoxContainer.ALIGNMENT_CENTER
		VERTICAL_ALIGNMENT_BOTTOM:
			box_alignment = BoxContainer.ALIGNMENT_END
		_:
			box_alignment = BoxContainer.ALIGNMENT_BEGIN

	for section_vbox in _section_containers:
		if is_instance_valid(section_vbox):
			section_vbox.alignment = box_alignment

	for sub in _subtitle_labels:
		if is_instance_valid(sub):
			sub.horizontal_alignment = subtitle_horizontal_alignment
			sub.vertical_alignment = subtitle_vertical_alignment

	for body in _detail_labels:
		if is_instance_valid(body):
			body.horizontal_alignment = detail_horizontal_alignment
			body.vertical_alignment = detail_vertical_alignment
			body.size_flags_vertical = Control.SIZE_EXPAND_FILL if detail_vertical_alignment == VERTICAL_ALIGNMENT_FILL else Control.SIZE_SHRINK_BEGIN


func _apply_richtext_fonts(rtl: RichTextLabel) -> void:
	if rtl == null or not is_instance_valid(rtl):
		return
	if detail_font != null:
		rtl.add_theme_font_override("normal_font", detail_font)
	else:
		rtl.remove_theme_font_override("normal_font")
	if detail_bold_font != null:
		rtl.add_theme_font_override("bold_font", detail_bold_font)
	else:
		rtl.remove_theme_font_override("bold_font")
	if detail_italics_font != null:
		rtl.add_theme_font_override("italics_font", detail_italics_font)
	else:
		rtl.remove_theme_font_override("italics_font")
	if detail_bold_italics_font != null:
		rtl.add_theme_font_override("bold_italics_font", detail_bold_italics_font)
	else:
		rtl.remove_theme_font_override("bold_italics_font")


func _apply_typography() -> void:
	if not is_inside_tree():
		return

	var resolved_title_font: Font = title_font
	var resolved_subtitle_font: Font = subtitle_font if subtitle_font != null else resolved_title_font

	var title_node: Label = title_label if title_label != null else get_node_or_null("%Title") as Label
	if title_node != null:
		if resolved_title_font != null:
			title_node.add_theme_font_override("font", resolved_title_font)
		else:
			title_node.remove_theme_font_override("font")
		title_node.add_theme_font_size_override("font_size", title_font_size)
		title_node.add_theme_color_override("font_color", title_color)

	for sub in _subtitle_labels:
		if not is_instance_valid(sub):
			continue
		if resolved_subtitle_font != null:
			sub.add_theme_font_override("font", resolved_subtitle_font)
		else:
			sub.remove_theme_font_override("font")
		sub.add_theme_font_size_override("font_size", subtitle_font_size)
		sub.add_theme_color_override("font_color", subtitle_color)

	for body in _detail_labels:
		if not is_instance_valid(body):
			continue
		_apply_richtext_fonts(body)
		body.add_theme_font_size_override("normal_font_size", detail_font_size)
		body.add_theme_font_size_override("bold_font_size", detail_font_size)
		body.add_theme_font_size_override("italics_font_size", detail_font_size)
		body.add_theme_font_size_override("bold_italics_font_size", detail_font_size)
		body.add_theme_color_override("default_color", detail_color)
		body.add_theme_constant_override("line_separation", detail_line_spacing)
		body.meta_underlined = underline_links
		body.hint_underlined = underline_links

	_update_tooltip_style()


func _ensure_link_regex() -> void:
	if _link_regex == null:
		_link_regex = RegEx.new()
		_link_regex.compile("\\[url([^\\]]*)\\](.*?)\\[/url\\]")
	if _bbcode_strip_regex == null:
		_bbcode_strip_regex = RegEx.new()
		_bbcode_strip_regex.compile("\\[[^\\]]*\\]")


func _strip_bbcode(text: String) -> String:
	_ensure_link_regex()
	return _bbcode_strip_regex.sub(text, "", true)


func _strip_color_tags_keep_img(text: String) -> String:
	var rx := RegEx.new()
	rx.compile("\\[/?(color|bgcolor)(=[^\\]]*)?\\]")
	return rx.sub(text, "", true)


func _extract_focusable_links(raw_bbcode: String, section_index: int, body: RichTextLabel) -> void:
	if raw_bbcode == "" or raw_bbcode.find("[url") == -1:
		return
	_ensure_link_regex()
	var img_rx := RegEx.new()
	img_rx.compile("\\[img[^\\]]*\\].*?\\[/img\\]")

	var match_idx: int = 0
	var occurrence_counts: Dictionary[String, int] = {}
	for m in _link_regex.search_all(raw_bbcode):
		var url_attr: String = m.get_string(1).strip_edges()
		var inner_text: String = m.get_string(2)
		var plain_label: String = _strip_bbcode(inner_text)
		var parsed_label: String = _strip_bbcode(img_rx.sub(inner_text, "\uFFFC", true))
		var meta_key: String = plain_label
		if url_attr.begins_with("="):
			meta_key = url_attr.substr(1).strip_edges().trim_prefix("\"").trim_suffix("\"")

		var occ_key: String = parsed_label if not parsed_label.is_empty() else "\uFFFC"
		var occ: int = int(occurrence_counts.get(occ_key, 0))
		occurrence_counts[occ_key] = occ + 1

		var prefix_chunk: String = raw_bbcode.substr(0, m.get_start())
		var source_row: int = prefix_chunk.count("\n")

		_focusable_links.append({
			"section_index": section_index,
			"body": body,
			"meta": meta_key,
			"label": plain_label,
			"parsed_label": parsed_label,
			"source_row": source_row,
			"match_index": match_idx,
			"occurrence": occ
		})
		match_idx += 1


func _preserve_img_true_color(text: String) -> String:
	if text.find("[img") == -1:
		return text
	var rx := RegEx.new()
	rx.compile("\\[img[^\\]]*\\].*?\\[/img\\]")
	return rx.sub(text, "[color=#ffffffff]$0[/color]", true)


func _format_section_bbcode(bbcode: String, focused_match_index: int = -1) -> String:
	if bbcode == "" or bbcode.find("[url") == -1:
		return bbcode
	_ensure_link_regex()

	var color_hex: String = link_color.to_html()
	var focus_bg: Color = focused_link_bg_color
	if focus_bg.a <= 0.0:
		focus_bg = Color(link_color.r, link_color.g, link_color.b, 0.32)
	var focus_bg_hex: String = focus_bg.to_html()
	var focus_text_hex: String = focused_link_text_color.to_html()

	var output: String = ""
	var last_end: int = 0
	var match_idx: int = 0

	for m in _link_regex.search_all(bbcode):
		output += bbcode.substr(last_end, m.get_start() - last_end)
		var url_attr: String = m.get_string(1)
		var inner_text: String = m.get_string(2)
		if match_idx == focused_match_index:
			var focused_inner: String = _preserve_img_true_color(_strip_color_tags_keep_img(inner_text)) if inner_text.find("[img") != -1 else _strip_bbcode(inner_text)
			output += "[url%s][bgcolor=#%s][color=#%s] %s [/color][/bgcolor][/url]" % [url_attr, focus_bg_hex, focus_text_hex, focused_inner]
		elif inner_text.find("[color=") != -1:
			output += m.get_string(0)
		else:
			var safe_inner: String = _preserve_img_true_color(inner_text)
			output += "[url%s][color=#%s]%s[/color][/url]" % [url_attr, color_hex, safe_inner]
		last_end = m.get_end()
		match_idx += 1

	output += bbcode.substr(last_end)
	return output


func _refresh_link_highlights() -> void:
	var focused_body: RichTextLabel = null
	var focused_match_idx: int = -1
	if _nav_zone == NavZone.LINKS and _focused_link_index >= 0 and _focused_link_index < _focusable_links.size():
		var link: Dictionary = _focusable_links[_focused_link_index]
		focused_body = link.body as RichTextLabel
		focused_match_idx = int(link.match_index)

	for body in _detail_labels:
		if not is_instance_valid(body) or not _section_raw_bbcode.has(body):
			continue
		var raw: String = _section_raw_bbcode[body]
		var match_idx: int = focused_match_idx if body == focused_body else -1
		body.text = _format_section_bbcode(raw, match_idx)


func _has_pagination_bar() -> bool:
	return layout_mode_type == DetailLayoutMode.PAGINATED and show_pagination_controls and get_page_count() > 1


func _on_panel_focus_entered() -> void:
	if not enable_keyboard_navigation:
		return
	if _focusable_links.size() > 0:
		focus_link(0)
	elif _has_pagination_bar():
		_enter_pagination_zone()


func _on_panel_focus_exited() -> void:
	_clear_navigation_state()


func _clear_navigation_state() -> void:
	_nav_zone = NavZone.NONE
	_focused_link_index = -1
	_focus_tooltip_open = false
	_refresh_link_highlights()
	_rebuild_pagination_bar()
	_hide_tooltip()


func _enter_pagination_zone() -> void:
	_nav_zone = NavZone.PAGINATION
	_focused_link_index = -1
	_focus_tooltip_open = false
	_refresh_link_highlights()
	_hide_tooltip()
	_rebuild_pagination_bar()


func _get_active_link_grid_columns() -> int:
	if _focusable_links.is_empty():
		return 1
	var link_idx: int = clampi(_focused_link_index, 0, _focusable_links.size() - 1) if _focused_link_index >= 0 else 0
	var body: RichTextLabel = _focusable_links[link_idx].get("body") as RichTextLabel
	if body == null or not _section_raw_bbcode.has(body):
		return 1
	var raw: String = _section_raw_bbcode[body]
	var rx := RegEx.new()
	rx.compile("\\[table=(\\d+)\\]")
	var m: RegExMatch = rx.search(raw)
	if m != null:
		return maxi(1, int(m.get_string(1)))
	return 1


func _is_2d_horizontal_link_nav_active() -> bool:
	if link_navigation_mode == LinkNavigationMode.VERTICAL_LIST:
		return false
	if link_navigation_mode == LinkNavigationMode.HORIZONTAL_2D:
		return true
	if _get_active_link_grid_columns() > 1:
		return true
	# AUTO: enable 2D row nav if multiple links share any visual row
	var rows: Array = _build_link_visual_rows()
	for r in rows:
		if (r as Array).size() > 1:
			return true
	return false


func _build_link_visual_rows() -> Array:
	var rows: Array = []
	if _focusable_links.is_empty():
		return rows

	var table_cols: int = _get_active_link_grid_columns()
	if table_cols > 1:
		var idx: int = 0
		while idx < _focusable_links.size():
			var row: Array[int] = []
			for _c in range(table_cols):
				if idx < _focusable_links.size():
					row.append(idx)
					idx += 1
			rows.append(row)
		return rows

	# Group links by (section_index, source_row) in document order
	var row_keys: Array[String] = []
	var row_map: Dictionary = {}
	for i in range(_focusable_links.size()):
		var link: Dictionary = _focusable_links[i]
		var rk: String = "%d:%d" % [int(link.get("section_index", 0)), int(link.get("source_row", 0))]
		if not row_map.has(rk):
			row_keys.append(rk)
			row_map[rk] = []
		(row_map[rk] as Array).append(i)
	for rk in row_keys:
		rows.append(row_map[rk])
	return rows


func _find_link_row_col(rows: Array, link_idx: int) -> Vector2i:
	for r_idx in range(rows.size()):
		var row: Array = rows[r_idx]
		var c_idx: int = row.find(link_idx)
		if c_idx != -1:
			return Vector2i(c_idx, r_idx)
	return Vector2i(0, 0)


func _handle_nav_left() -> void:
	if _nav_zone == NavZone.PAGINATION:
		prev_page()
		return
	if _nav_zone == NavZone.LINKS and _focusable_links.size() > 0 and _is_2d_horizontal_link_nav_active():
		var rows: Array = _build_link_visual_rows()
		var pos: Vector2i = _find_link_row_col(rows, _focused_link_index)
		var row: Array = rows[pos.y]
		if pos.x > 0:
			focus_link(int(row[pos.x - 1]))
			return
		if focus_neighbor_left == NodePath():
			if pos.y > 0:
				var prev_row: Array = rows[pos.y - 1]
				focus_link(int(prev_row[prev_row.size() - 1]))
				return
			return
	exit_navigation(Vector2i.LEFT)


func _handle_nav_right() -> void:
	if _nav_zone == NavZone.PAGINATION:
		next_page()
		return
	if _nav_zone == NavZone.LINKS and _focusable_links.size() > 0 and _is_2d_horizontal_link_nav_active():
		var rows: Array = _build_link_visual_rows()
		var pos: Vector2i = _find_link_row_col(rows, _focused_link_index)
		var row: Array = rows[pos.y]
		if pos.x + 1 < row.size():
			focus_link(int(row[pos.x + 1]))
			return
		if focus_neighbor_right == NodePath():
			if pos.y + 1 < rows.size():
				var next_row: Array = rows[pos.y + 1]
				focus_link(int(next_row[0]))
				return
			return
	if focus_neighbor_right != NodePath():
		exit_navigation(Vector2i.RIGHT)


func _handle_nav_down() -> void:
	if _nav_zone == NavZone.LINKS:
		if _is_2d_horizontal_link_nav_active():
			var rows: Array = _build_link_visual_rows()
			var pos: Vector2i = _find_link_row_col(rows, _focused_link_index)
			if pos.y + 1 < rows.size():
				var next_row: Array = rows[pos.y + 1]
				var target_col: int = mini(pos.x, next_row.size() - 1)
				focus_link(int(next_row[target_col]))
			elif _has_pagination_bar():
				_enter_pagination_zone()
			elif focus_neighbor_bottom != NodePath():
				exit_navigation(Vector2i.DOWN)
			elif not rows.is_empty():
				var first_row: Array = rows[0]
				focus_link(int(first_row[mini(pos.x, first_row.size() - 1)]))
		else:
			if _focused_link_index + 1 < _focusable_links.size():
				focus_link(_focused_link_index + 1)
			elif _has_pagination_bar():
				_enter_pagination_zone()
			elif focus_neighbor_bottom != NodePath():
				exit_navigation(Vector2i.DOWN)
			elif _focusable_links.size() > 0:
				focus_link(0)
	elif _nav_zone == NavZone.NONE:
		if _focusable_links.size() > 0:
			focus_link(0)
		elif _has_pagination_bar():
			_enter_pagination_zone()


func _handle_nav_up() -> void:
	if _nav_zone == NavZone.PAGINATION:
		if _focusable_links.size() > 0:
			focus_link(_focusable_links.size() - 1)
		elif focus_neighbor_top != NodePath():
			exit_navigation(Vector2i.UP)
	elif _nav_zone == NavZone.LINKS:
		if _is_2d_horizontal_link_nav_active():
			var rows: Array = _build_link_visual_rows()
			var pos: Vector2i = _find_link_row_col(rows, _focused_link_index)
			if pos.y > 0:
				var prev_row: Array = rows[pos.y - 1]
				var target_col: int = mini(pos.x, prev_row.size() - 1)
				focus_link(int(prev_row[target_col]))
			elif focus_neighbor_top != NodePath():
				exit_navigation(Vector2i.UP)
		else:
			if _focused_link_index > 0:
				focus_link(_focused_link_index - 1)
			elif focus_neighbor_top != NodePath():
				exit_navigation(Vector2i.UP)
	elif _nav_zone == NavZone.NONE:
		if _focusable_links.size() > 0:
			focus_link(_focusable_links.size() - 1)
		elif focus_neighbor_top != NodePath():
			exit_navigation(Vector2i.UP)


func _detect_input_device(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed:
		set_using_controller(true)
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.35:
		set_using_controller(true)
	elif event is InputEventKey and event.pressed:
		set_using_controller(false)
	elif event is InputEventMouseButton and event.pressed:
		set_using_controller(false)


func _on_detail_meta_clicked(meta: Variant, section_index: int) -> void:
	var meta_str: String = str(meta)
	detail_link_clicked.emit(meta_str, section_index)
	if auto_open_external_urls and (meta_str.begins_with("http://") or meta_str.begins_with("https://")):
		OS.shell_open(meta_str)


func _on_detail_meta_hover_started(meta: Variant, section_index: int, body: RichTextLabel) -> void:
	var meta_str: String = str(meta)
	if is_instance_valid(body):
		body.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if _nav_zone == NavZone.LINKS:
		_focused_link_index = -1
		_refresh_link_highlights()
	detail_link_hovered.emit(meta_str, section_index)

	if not tooltips_enabled:
		return
	var tip: String = resolve_tooltip_text(meta_str, section_index)
	if tip != "":
		_tooltip_is_mouse_driven = true
		_show_tooltip(tip)


func _on_detail_meta_hover_ended(meta: Variant, section_index: int, body: RichTextLabel) -> void:
	var meta_str: String = str(meta)
	if is_instance_valid(body):
		body.mouse_default_cursor_shape = Control.CURSOR_ARROW
	detail_link_unhovered.emit(meta_str, section_index)
	if _tooltip_is_mouse_driven:
		_hide_tooltip()


func _ensure_tooltip_popup() -> void:
	if _tooltip_popup != null and is_instance_valid(_tooltip_popup):
		return

	_tooltip_popup = PanelContainer.new()
	_tooltip_popup.name = "_DetailTooltipPopup"
	_tooltip_popup.top_level = true
	_tooltip_popup.visible = false
	_tooltip_popup.z_index = 100
	_tooltip_popup.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_left", 12)
	pad.add_theme_constant_override("margin_top", 8)
	pad.add_theme_constant_override("margin_right", 12)
	pad.add_theme_constant_override("margin_bottom", 8)
	_tooltip_popup.add_child(pad)

	_tooltip_label = RichTextLabel.new()
	_tooltip_label.bbcode_enabled = true
	_tooltip_label.fit_content = true
	_tooltip_label.scroll_active = false
	_tooltip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tooltip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip_dotted_fx = _GlossaryDottedUnderlineEffect.new()
	_tooltip_dotted_fx.font_size = tooltip_font_size
	_tooltip_label.install_effect(_tooltip_dotted_fx)
	_tooltip_label.draw.connect(_on_tooltip_label_draw)
	pad.add_child(_tooltip_label)

	add_child(_tooltip_popup)
	_update_tooltip_style()


func _on_tooltip_label_draw() -> void:
	if not glossary_highlight_dotted_underline or not highlight_glossary_terms_in_tooltip:
		return
	if _tooltip_label == null or not is_instance_valid(_tooltip_label) or _tooltip_dotted_fx == null:
		return
	if _tooltip_dotted_fx.segments.is_empty():
		return

	var base_col: Color = _resolve_glossary_highlight_color()
	var dot_col: Color = Color(base_col.r, base_col.g, base_col.b, 0.85)
	for seg in _tooltip_dotted_fx.segments.values():
		var x0: float = float(seg.x_min)
		var x1: float = float(seg.x_max)
		var y: float = float(seg.y) + 3.0
		if x1 - x0 > 1.0:
			_tooltip_label.draw_dashed_line(Vector2(x0, y), Vector2(x1, y), dot_col, 1.5, 2.5, true, true)


func _update_tooltip_style() -> void:
	if _tooltip_popup == null or not is_instance_valid(_tooltip_popup):
		return

	var active_glow: Color = glow_color if use_custom_glow_color else border_color
	var style := StyleBoxFlat.new()
	style.bg_color = Color(bg_color.r, bg_color.g, bg_color.b, max(bg_color.a, 0.94))
	style.border_color = active_glow
	style.set_border_width_all(1 if enable_soft_glow else 2)
	style.set_corner_radius_all(8)
	if enable_soft_glow:
		style.shadow_color = Color(active_glow.r, active_glow.g, active_glow.b, 0.45)
		style.shadow_size = 10
		style.shadow_offset = Vector2.ZERO
	_tooltip_popup.add_theme_stylebox_override("panel", style)

	if _tooltip_label != null and is_instance_valid(_tooltip_label):
		_apply_richtext_fonts(_tooltip_label)
		_tooltip_label.add_theme_font_size_override("normal_font_size", tooltip_font_size)
		_tooltip_label.add_theme_font_size_override("bold_font_size", tooltip_font_size)
		_tooltip_label.add_theme_font_size_override("italics_font_size", tooltip_font_size)
		_tooltip_label.add_theme_font_size_override("bold_italics_font_size", tooltip_font_size)
		_tooltip_label.add_theme_color_override("default_color", detail_color)
		var inner_w: float = maxf(160.0, _get_effective_tooltip_width() - 28.0)
		_tooltip_label.custom_minimum_size = Vector2(inner_w, 0.0)
		_tooltip_label.size.x = inner_w
	if _tooltip_dotted_fx != null:
		_tooltip_dotted_fx.font_size = tooltip_font_size


func _get_effective_tooltip_width() -> float:
	var max_w: float = maxf(200.0, float(tooltip_max_width))
	var target_w: float = max_w
	if size.x > 0.0:
		target_w = clampf(size.x * 0.92, minf(260.0, max_w), max_w)
	if get_viewport() != null:
		var vp_w: float = get_viewport().get_visible_rect().size.x
		if vp_w > 0.0:
			target_w = minf(target_w, maxf(200.0, vp_w - 24.0))
	return target_w


func _fit_tooltip_popup_size(target_w: float) -> Vector2:
	if _tooltip_popup == null or not is_instance_valid(_tooltip_popup):
		return Vector2.ZERO
	var inner_w: float = maxf(160.0, target_w - 28.0)
	if _tooltip_label != null and is_instance_valid(_tooltip_label):
		_tooltip_label.custom_minimum_size = Vector2(inner_w, 0.0)
		_tooltip_label.size.x = inner_w
	var content_h: float = float(_tooltip_label.get_content_height()) if (_tooltip_label != null and is_instance_valid(_tooltip_label)) else 0.0
	# Padding accounts for MarginContainer (top 8 + bottom 8) + StyleBox border thickness (2..4 px).
	var target_h: float = maxf(32.0, content_h + 20.0)
	if get_viewport() != null:
		var vp_h: float = get_viewport().get_visible_rect().size.y
		if vp_h > 0.0:
			target_h = minf(target_h, maxf(120.0, vp_h * 0.65))
	_tooltip_popup.custom_minimum_size = Vector2(target_w, 0.0)
	_tooltip_popup.size = Vector2(target_w, target_h)
	return _tooltip_popup.size


func _fit_glossary_stack_size() -> Vector2:
	if _glossary_stack == null or not is_instance_valid(_glossary_stack) or not _glossary_stack.visible:
		return Vector2.ZERO
	var card_w: float = minf(_get_effective_tooltip_width(), 340.0)
	var inner_w: float = maxf(160.0, card_w - 24.0)
	var total_h: float = 0.0
	var sep: float = 6.0
	var visible_count: int = 0
	for child in _glossary_stack.get_children():
		if not (child is PanelContainer):
			continue
		var card: PanelContainer = child as PanelContainer
		var lbl: RichTextLabel = card.get_node_or_null("CardMargin/CardLabel") as RichTextLabel
		var card_h: float = 32.0
		if lbl != null and is_instance_valid(lbl):
			lbl.custom_minimum_size = Vector2(inner_w, 0.0)
			lbl.size.x = inner_w
			card_h = maxf(28.0, float(lbl.get_content_height()) + 16.0)
		card.custom_minimum_size = Vector2(card_w, 0.0)
		card.size = Vector2(card_w, card_h)
		if visible_count > 0:
			total_h += sep
		total_h += card_h
		visible_count += 1
	_glossary_stack.custom_minimum_size = Vector2(card_w, 0.0)
	_glossary_stack.size = Vector2(card_w, total_h)
	return _glossary_stack.size


func _refit_active_tooltip_deferred() -> void:
	if not is_inside_tree() or _tooltip_popup == null or not is_instance_valid(_tooltip_popup) or not _tooltip_popup.visible:
		return
	_fit_tooltip_popup_size(_get_effective_tooltip_width())
	_fit_glossary_stack_size()
	if _tooltip_is_mouse_driven:
		var mpos: Vector2 = get_viewport().get_mouse_position() if get_viewport() != null else _last_tooltip_mouse_pos
		_position_tooltip(mpos)
	elif not _last_tooltip_link.is_empty():
		_position_tooltip_for_focused_link(_last_tooltip_link)


func _show_tooltip(bbcode_text: String) -> void:
	if not is_inside_tree() or not tooltips_enabled:
		return
	_ensure_tooltip_popup()
	if _tooltip_dotted_fx != null:
		_tooltip_dotted_fx.reset_segments()
	var target_w: float = _get_effective_tooltip_width()
	var inner_w: float = maxf(160.0, target_w - 28.0)
	# Pre-size RichTextLabel width BEFORE assigning text so first-render shaping never wraps at 0 px width.
	_tooltip_label.custom_minimum_size = Vector2(inner_w, 0.0)
	_tooltip_label.size = Vector2(inner_w, 0.0)
	_tooltip_popup.custom_minimum_size = Vector2(target_w, 0.0)
	_tooltip_popup.size = Vector2(target_w, 0.0)
	var matched_terms: Array[Dictionary] = find_matching_glossary_terms(bbcode_text)
	_tooltip_label.text = format_tooltip_with_glossary_highlights(bbcode_text, matched_terms)
	_fit_tooltip_popup_size(target_w)
	_tooltip_popup.visible = true
	_populate_glossary_stack_from_terms(matched_terms)
	if get_viewport() != null:
		_last_tooltip_mouse_pos = get_viewport().get_mouse_position()
		_position_tooltip(_last_tooltip_mouse_pos)
	call_deferred("_refit_active_tooltip_deferred")


func _show_tooltip_for_focused_link(bbcode_text: String, link: Dictionary) -> void:
	if not is_inside_tree() or not tooltips_enabled:
		return
	_tooltip_is_mouse_driven = false
	_last_tooltip_link = link
	_ensure_tooltip_popup()
	if _tooltip_dotted_fx != null:
		_tooltip_dotted_fx.reset_segments()
	var target_w: float = _get_effective_tooltip_width()
	var inner_w: float = maxf(160.0, target_w - 28.0)
	# Pre-size RichTextLabel width BEFORE assigning text so first-render shaping never wraps at 0 px width.
	_tooltip_label.custom_minimum_size = Vector2(inner_w, 0.0)
	_tooltip_label.size = Vector2(inner_w, 0.0)
	_tooltip_popup.custom_minimum_size = Vector2(target_w, 0.0)
	_tooltip_popup.size = Vector2(target_w, 0.0)
	var matched_terms: Array[Dictionary] = find_matching_glossary_terms(bbcode_text)
	_tooltip_label.text = format_tooltip_with_glossary_highlights(bbcode_text, matched_terms)
	_fit_tooltip_popup_size(target_w)
	_tooltip_popup.visible = true
	_populate_glossary_stack_from_terms(matched_terms)
	_position_tooltip_for_focused_link(link)
	call_deferred("_refit_active_tooltip_deferred")


func _ensure_glossary_stack() -> void:
	if _glossary_stack != null and is_instance_valid(_glossary_stack):
		return
	_glossary_stack = VBoxContainer.new()
	_glossary_stack.name = "_DetailGlossaryStack"
	_glossary_stack.top_level = true
	_glossary_stack.visible = false
	_glossary_stack.z_index = 99
	_glossary_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glossary_stack.add_theme_constant_override("separation", 6)
	add_child(_glossary_stack)


func _populate_glossary_stack_from_terms(terms: Array[Dictionary]) -> void:
	if terms.is_empty():
		_hide_glossary_stack()
		return

	_ensure_glossary_stack()
	for child in _glossary_stack.get_children():
		_glossary_stack.remove_child(child)
		child.queue_free()

	var active_glow: Color = glow_color if use_custom_glow_color else border_color
	var header_hex: String = _resolve_glossary_highlight_color().to_html()
	var card_width: float = minf(_get_effective_tooltip_width(), 340.0)
	var card_inner_w: float = maxf(160.0, card_width - 24.0)

	for item in terms:
		var card := PanelContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var style := StyleBoxFlat.new()
		style.bg_color = Color(bg_color.r * 0.85, bg_color.g * 0.85, bg_color.b * 0.85, max(bg_color.a, 0.94))
		style.border_color = Color(active_glow.r, active_glow.g, active_glow.b, 0.72)
		style.set_border_width_all(1)
		style.set_corner_radius_all(6)
		if enable_soft_glow:
			style.shadow_color = Color(active_glow.r, active_glow.g, active_glow.b, 0.28)
			style.shadow_size = 6
			style.shadow_offset = Vector2.ZERO
		card.add_theme_stylebox_override("panel", style)

		var pad := MarginContainer.new()
		pad.name = "CardMargin"
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pad.add_theme_constant_override("margin_left", 10)
		pad.add_theme_constant_override("margin_top", 6)
		pad.add_theme_constant_override("margin_right", 10)
		pad.add_theme_constant_override("margin_bottom", 6)
		card.add_child(pad)

		var lbl := RichTextLabel.new()
		lbl.name = "CardLabel"
		lbl.bbcode_enabled = true
		lbl.fit_content = true
		lbl.scroll_active = false
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.custom_minimum_size = Vector2(card_inner_w, 0.0)
		lbl.size = Vector2(card_inner_w, 0.0)
		_apply_richtext_fonts(lbl)
		lbl.add_theme_font_size_override("normal_font_size", glossary_card_font_size)
		lbl.add_theme_font_size_override("bold_font_size", glossary_card_font_size)
		lbl.add_theme_font_size_override("italics_font_size", glossary_card_font_size)
		lbl.add_theme_font_size_override("bold_italics_font_size", glossary_card_font_size)
		lbl.add_theme_color_override("default_color", Color(detail_color.r, detail_color.g, detail_color.b, 0.92))
		lbl.text = "[b][color=#%s]%s[/color][/b]\n%s" % [header_hex, String(item.term), String(item.definition)]
		pad.add_child(lbl)

		_glossary_stack.add_child(card)

	_glossary_stack.visible = true
	_fit_glossary_stack_size()


func _hide_glossary_stack() -> void:
	if _glossary_stack != null and is_instance_valid(_glossary_stack):
		_glossary_stack.visible = false


func _position_glossary_stack() -> void:
	if _glossary_stack == null or not is_instance_valid(_glossary_stack) or not _glossary_stack.visible:
		return
	if _tooltip_popup == null or not is_instance_valid(_tooltip_popup) or get_viewport() == null:
		return

	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	var tip_pos: Vector2 = _tooltip_popup.global_position
	var tip_size: Vector2 = _tooltip_popup.size
	if tip_size.x <= 0.0 or tip_size.y <= 0.0:
		tip_size = _fit_tooltip_popup_size(_get_effective_tooltip_width())

	var stack_size: Vector2 = _glossary_stack.size
	if stack_size.x <= 0.0 or stack_size.y <= 0.0:
		stack_size = _fit_glossary_stack_size()

	var gap: float = 8.0
	var target_pos: Vector2 = Vector2(tip_pos.x, tip_pos.y + tip_size.y + gap)

	# Prefer directly below the primary tooltip; if it overflows the bottom, place beside it (left or right).
	if target_pos.y + stack_size.y > vp_size.y - 12.0:
		var left_x: float = tip_pos.x - stack_size.x - gap
		var right_x: float = tip_pos.x + tip_size.x + gap
		if left_x >= 12.0:
			target_pos = Vector2(left_x, clampf(tip_pos.y, 12.0, max(12.0, vp_size.y - stack_size.y - 12.0)))
		elif right_x + stack_size.x <= vp_size.x - 12.0:
			target_pos = Vector2(right_x, clampf(tip_pos.y, 12.0, max(12.0, vp_size.y - stack_size.y - 12.0)))
		else:
			target_pos = Vector2(
				clampf(tip_pos.x, 12.0, max(12.0, vp_size.x - stack_size.x - 12.0)),
				max(12.0, tip_pos.y - stack_size.y - gap)
			)
	else:
		target_pos.x = clampf(target_pos.x, 12.0, max(12.0, vp_size.x - stack_size.x - 12.0))

	_glossary_stack.global_position = target_pos


func _position_tooltip_for_focused_link(link: Dictionary) -> void:
	if _tooltip_popup == null or not is_instance_valid(_tooltip_popup) or get_viewport() == null:
		return

	var body: RichTextLabel = link.body as RichTextLabel
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	var tip_size: Vector2 = _tooltip_popup.size
	if tip_size.x <= 0.0 or tip_size.y <= 0.0:
		tip_size = _fit_tooltip_popup_size(_get_effective_tooltip_width())

	var anchor_pos: Vector2 = global_position + Vector2(24.0, 80.0)
	var line_height: float = float(detail_font_size) + 8.0

	if body != null and is_instance_valid(body):
		var parsed: String = body.get_parsed_text()
		var label_str: String = String(link.get("parsed_label", link.get("label", "")))
		if label_str.is_empty():
			label_str = "\uFFFC"
		var occ: int = int(link.occurrence)
		var search_from: int = 0
		var char_idx: int = -1
		for _i in range(occ + 1):
			char_idx = parsed.find(label_str, search_from)
			if char_idx == -1:
				break
			search_from = char_idx + max(1, label_str.length())

		var line_y: float = 0.0
		if char_idx >= 0 and body.get_line_count() > 0:
			var line_idx: int = body.get_character_line(char_idx)
			line_y = body.get_line_offset(line_idx)
			line_height = max(body.get_line_height(line_idx), float(detail_font_size))

		# Auto-scroll %DetailScroll to keep the focused line visible
		var scroll: ScrollContainer = detail_scroll if detail_scroll != null else get_node_or_null("%DetailScroll") as ScrollContainer
		if scroll != null and scroll.size.y > 0.0:
			var body_top_in_scroll: float = (body.global_position.y - scroll.global_position.y) + float(scroll.scroll_vertical)
			var abs_line_y: float = body_top_in_scroll + line_y
			if abs_line_y < float(scroll.scroll_vertical):
				scroll.scroll_vertical = int(max(0.0, abs_line_y - 8.0))
			elif abs_line_y + line_height > float(scroll.scroll_vertical) + scroll.size.y:
				scroll.scroll_vertical = int(max(0.0, abs_line_y + line_height - scroll.size.y + 8.0))

		anchor_pos = Vector2(body.global_position.x + 12.0, body.global_position.y + line_y)

	var target_pos: Vector2 = Vector2(anchor_pos.x, anchor_pos.y + line_height + 10.0)
	if target_pos.y + tip_size.y > vp_size.y - 12.0:
		target_pos.y = max(12.0, anchor_pos.y - tip_size.y - 10.0)
	target_pos.x = clampf(target_pos.x, 12.0, max(12.0, vp_size.x - tip_size.x - 12.0))

	_tooltip_popup.global_position = target_pos
	_position_glossary_stack()


func _hide_tooltip() -> void:
	_tooltip_is_mouse_driven = false
	_last_tooltip_link = {}
	if _tooltip_popup != null and is_instance_valid(_tooltip_popup):
		_tooltip_popup.visible = false
	_hide_glossary_stack()


func _position_tooltip(mouse_pos: Vector2) -> void:
	if _tooltip_popup == null or not is_instance_valid(_tooltip_popup) or get_viewport() == null:
		return

	_last_tooltip_mouse_pos = mouse_pos
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	var tip_size: Vector2 = _tooltip_popup.size
	if tip_size.x <= 0.0 or tip_size.y <= 0.0:
		tip_size = _fit_tooltip_popup_size(_get_effective_tooltip_width())

	var target_pos: Vector2 = mouse_pos + TOOLTIP_CURSOR_OFFSET
	if target_pos.x + tip_size.x > vp_size.x - 8.0:
		target_pos.x = max(8.0, mouse_pos.x - tip_size.x - 12.0)
	if target_pos.y + tip_size.y > vp_size.y - 8.0:
		target_pos.y = max(8.0, mouse_pos.y - tip_size.y - 12.0)

	_tooltip_popup.global_position = target_pos
	_position_glossary_stack()


func _connect_section_signals() -> void:
	for section in detail_sections:
		if section != null and not section.changed.is_connected(_on_section_changed):
			section.changed.connect(_on_section_changed)
			_connected_sections.append(section)


func _disconnect_section_signals() -> void:
	for section in _connected_sections:
		if is_instance_valid(section) and section.changed.is_connected(_on_section_changed):
			section.changed.disconnect(_on_section_changed)
	_connected_sections.clear()


func _on_section_changed() -> void:
	_rebuild_detail_sections()
