extends Control

@onready var panel: AceDetailPanel = %DemoDetailPanel
@onready var status_label: Label = %StatusLabel
@onready var focus_panel_btn: Button = %FocusPanelButton


func _ready() -> void:
	_setup_demo_content()
	_connect_panel_signals()
	_wire_controls()


func _setup_demo_content() -> void:
	panel.set_glossary({
		"Soft Glow": "Concentric rounded-SDF inner and outer halo rendered in a single canvas_item shader pass.",
		"Pinned Keyword Card": "A secondary definition card automatically stacked beneath or beside any open tooltip with zero nested hover.",
		"Two-Zone Navigation": "Keyboard/controller flow that cycles inline [url] links vertically and flips pages horizontally on the pagination bar.",
		"Dotted Underline": "Per-glyph baseline decoration drawn beneath matched glossary words without bleeding across wrapped lines."
	}, {
		"Pinned Keyword Cards": "Pinned Keyword Card",
		"Dotted Underlines": "Dotted Underline"
	})

	panel.clear_sections()

	panel.add_section(
		"Overview",
		"Welcome to [b]AceDetailPanel[/b] — a standalone Godot 4.8 UI panel featuring %s, %s, and %s.\n\nTry hovering any highlighted link or click [b]Focus Panel[/b] to test keyboard / controller navigation." % [
			AceDetailPanel.format_link("Soft Glow Presets", "soft_glow_info"),
			AceDetailPanel.format_link("Pinned Glossary Cards", "glossary_info"),
			AceDetailPanel.format_link("Two-Zone Navigation", "nav_info")
		],
		{
			"soft_glow_info": "[b]Soft Glow Shader[/b]\nSwitch between Luminous Rim and Pure Soft Feather using Soft Glow with optional breathing pulse animation.",
			"glossary_info": "[b]Zero-Friction Glossary[/b]\nOpening any tooltip scans for registered terms, adds Dotted Underlines to matched words, and displays Pinned Keyword Cards automatically.",
			"nav_info": "[b]Gamepad & Keyboard Ready[/b]\nUse Two-Zone Navigation with Up/Down arrows or D-Pad to inspect links, Left/Right on the Pagination Bar to flip pages, and Esc/B to exit."
		}
	)

	panel.add_section(
		"Layouts & Links",
		"Switch between [b]PAGINATED[/b] (%s, %s, %s) and [b]COLUMNS[/b] (1–3 columns) at runtime or live in the Inspector.\n\n• Hover or focus %s to inspect its tooltip.\n• Press [b]LB / RB[/b] or [b]PageUp / PageDown[/b] to flip pages from anywhere." % [
			AceDetailPanel.format_link("Tabs", "tabs_tip"),
			AceDetailPanel.format_link("Dots", "dots_tip"),
			AceDetailPanel.format_link("Counter", "counter_tip"),
			AceDetailPanel.format_link("Dotted Underlines", "underline_tip")
		],
		{
			"tabs_tip": "[b]Tabs Indicator[/b]\nRenders clickable subtitle chips highlighting the active page.",
			"dots_tip": "[b]Dots Indicator[/b]\nRenders compact glowing pills for minimal HUD panels.",
			"counter_tip": "[b]Counter Indicator[/b]\nRenders a compact \"1 / 3\" label between navigation buttons.",
			"underline_tip": "[b]Dotted Underlines[/b]\nWords with matching Pinned Keyword Cards receive crisp Dotted Underlines aligned to each glyph baseline."
		}
	)

	panel.add_section(
		"Styling & Fonts",
		"All fonts default to [b]null[/b] so AceDetailPanel inherits your project's active Godot Theme cleanly.\n\nAssign optional overrides for %s, %s, and explicit %s weights directly in the Inspector." % [
			AceDetailPanel.format_link("Title & Subtitle", "title_font_tip"),
			AceDetailPanel.format_link("Body Font", "body_font_tip"),
			AceDetailPanel.format_link("Bold / Italic", "weight_font_tip")
		],
		{
			"title_font_tip": "[b]Title & Subtitle Fonts[/b]\nAssign display fonts per instance without hardcoding paths in the addon.",
			"body_font_tip": "[b]Body Font[/b]\nApplies across section RichTextLabels, tooltips, pagination, and Pinned Keyword Cards.",
			"weight_font_tip": "[b]Explicit Font Weights[/b]\nSet detail_bold_font, detail_italics_font, and detail_bold_italics_font for crisp [b]bold[/b] and [i]italic[/i] BBCode."
		}
	)

	panel.title_text = "ACE DETAIL PANEL"
	panel.border_color = Color(0.26, 0.95, 1.0, 1.0)
	panel.link_color = Color(0.26, 0.95, 1.0, 1.0)
	panel.focus_neighbor_left = panel.get_path_to(focus_panel_btn)
	focus_panel_btn.focus_neighbor_right = focus_panel_btn.get_path_to(panel)
	panel.go_to_page(0)


func _connect_panel_signals() -> void:
	panel.detail_link_clicked.connect(func(meta: String, sec: int) -> void:
		status_label.text = "Signal: detail_link_clicked('%s', section=%d)" % [meta, sec]
	)
	panel.detail_link_focused.connect(func(meta: String, sec: int) -> void:
		status_label.text = "Signal: detail_link_focused('%s', section=%d)" % [meta, sec]
	)
	panel.page_changed.connect(func(idx: int, total: int) -> void:
		status_label.text = "Signal: page_changed(%d / %d)" % [idx + 1, total]
	)
	panel.navigation_exited.connect(func(dir: Vector2i) -> void:
		status_label.text = "Signal: navigation_exited(%s)" % str(dir)
	)


func _wire_controls() -> void:
	(%RimButton as Button).pressed.connect(func() -> void:
		panel.enable_soft_glow = true
		panel.glow_style = AceDetailPanel.GlowStyle.LUMINOUS_RIM
		status_label.text = "Glow Style: Luminous Rim"
	)
	(%FeatherButton as Button).pressed.connect(func() -> void:
		panel.enable_soft_glow = true
		panel.glow_style = AceDetailPanel.GlowStyle.PURE_SOFT_FEATHER
		status_label.text = "Glow Style: Pure Soft Feather"
	)
	(%CrispButton as Button).pressed.connect(func() -> void:
		panel.enable_soft_glow = false
		status_label.text = "Glow Style: Legacy Crisp Border"
	)
	(%PulseCheck as CheckButton).toggled.connect(func(on: bool) -> void:
		panel.enable_glow_pulse = on
		status_label.text = "Glow Pulse: %s" % ("ON" if on else "OFF")
	)
	(%DottedCheck as CheckButton).toggled.connect(func(on: bool) -> void:
		panel.glossary_highlight_dotted_underline = on
		status_label.text = "Glossary Dotted Underline: %s" % ("ON" if on else "OFF")
	)
	(%TooltipsCheck as CheckButton).toggled.connect(func(on: bool) -> void:
		panel.set_tooltips_enabled(on)
		status_label.text = "Tooltips Enabled: %s" % ("ON" if on else "OFF")
	)
	(%AutoShowCheck as CheckButton).toggled.connect(func(on: bool) -> void:
		panel.focus_tooltip_mode = AceDetailPanel.FocusTooltipMode.AUTO_SHOW if on else AceDetailPanel.FocusTooltipMode.TOGGLE_ON_ACCEPT
		status_label.text = "Focus Tooltip Mode: %s" % ("Auto-Show" if on else "Toggle on Enter/A")
	)

	(%TabsButton as Button).pressed.connect(func() -> void:
		panel.layout_mode_type = AceDetailPanel.DetailLayoutMode.PAGINATED
		panel.page_indicator_style = AceDetailPanel.PageIndicatorStyle.TABS
		status_label.text = "Layout: Paginated (Tabs)"
	)
	(%DotsButton as Button).pressed.connect(func() -> void:
		panel.layout_mode_type = AceDetailPanel.DetailLayoutMode.PAGINATED
		panel.page_indicator_style = AceDetailPanel.PageIndicatorStyle.DOTS
		status_label.text = "Layout: Paginated (Dots)"
	)
	(%CounterButton as Button).pressed.connect(func() -> void:
		panel.layout_mode_type = AceDetailPanel.DetailLayoutMode.PAGINATED
		panel.page_indicator_style = AceDetailPanel.PageIndicatorStyle.COUNTER
		status_label.text = "Layout: Paginated (Counter)"
	)
	(%Cols2Button as Button).pressed.connect(func() -> void:
		panel.layout_mode_type = AceDetailPanel.DetailLayoutMode.COLUMNS
		panel.detail_columns = 2
		status_label.text = "Layout: 2 Columns"
	)
	(%Cols3Button as Button).pressed.connect(func() -> void:
		panel.layout_mode_type = AceDetailPanel.DetailLayoutMode.COLUMNS
		panel.detail_columns = 3
		status_label.text = "Layout: 3 Columns"
	)

	(%CyanButton as Button).pressed.connect(_set_accent.bind(Color(0.26, 0.95, 1.0, 1.0), "Cyan"))
	(%MagentaButton as Button).pressed.connect(_set_accent.bind(Color(1.0, 0.0, 1.0, 1.0), "Magenta"))
	(%OrangeButton as Button).pressed.connect(_set_accent.bind(Color(1.0, 0.62, 0.25, 1.0), "Orange"))
	(%EmeraldButton as Button).pressed.connect(_set_accent.bind(Color(0.25, 0.95, 0.58, 1.0), "Emerald"))

	focus_panel_btn.pressed.connect(func() -> void:
		panel.enter_navigation()
	)


func _set_accent(col: Color, label_name: String) -> void:
	panel.border_color = col
	panel.link_color = col
	status_label.text = "Accent Color: %s" % label_name
