# Ace Detail Panel (`anomalyAcesDetailPanel`)

A standalone, zero-dependency **Godot 4.8** UI plugin providing a luminous SDF soft-glow detail panel (`AceDetailPanel`) with live `@tool` previews, pagination & multi-column layouts, BBCode link tooltips, a game-agnostic **Pinned Keyword Card Stack** glossary with dotted keyword underlines, and full mouse/keyboard/controller navigation.

---

## Features

- **SDF Soft Glow Shader (`ace_detail_panel.gdshader`)**:
  - `GlowStyle.LUMINOUS_RIM` (thin luminous core rim + concentric inner & outer halo)
  - `GlowStyle.PURE_SOFT_FEATHER` (borderless soft feathered glow matching exact border corner radius)
  - Optional breathing pulse (`enable_glow_pulse`, `pulse_frequency`, `pulse_strength`) and legacy crisp border fallback (`enable_soft_glow = false`).
- **Proportional vs. Pixel Scaling & Border-Synced Margins**: Automatically keeps `MarginContainer` padding clear of rounded corners, outer glow, and optional inner glow clearance.
- **Flexible Layouts**:
  - `DetailLayoutMode.PAGINATED` with `TABS`, `DOTS`, or `COUNTER` indicators and wrap-around paging.
  - `DetailLayoutMode.COLUMNS` (1 to 3 columns side-by-side).
- **Theme-Friendly Typography**: All font exports (`title_font`, `subtitle_font`, `detail_font`, `detail_bold_font`, `detail_italics_font`, `detail_bold_italics_font`) default to `null` so the panel inherits your active Godot `Theme` and accepts per-instance overrides cleanly.
- **Interactive Links, Tooltips & Pinned Keyword Card Stack**:
  - Format inline links with `AceDetailPanel.format_link(label, meta_key)` and register tooltip BBCode per section or panel-wide via `set_shared_tooltip()`.
  - Inject any game's glossary dictionary via `set_glossary(entries, aliases)` and `set_excluded_glossary_terms(terms)`—matched words in active tooltips automatically receive crisp **dotted underlines** and pin matching definition cards beside/below the tooltip with zero nested hover friction.
- **Two-Zone Keyboard & Controller Navigation**:
  - Focus `AceDetailPanel` via Godot's standard `focus_neighbor_*` graph or `enter_navigation()`.
  - `Up / Down` cycles inline `[url]` links (anchoring tooltips to each link's line and auto-scrolling) down into the Pagination Bar.
  - `Left / Right` flips pages on the Pagination Bar or exits cleanly to `focus_neighbor_left` / `focus_neighbor_right`.
  - `LB / RB` and `PageUp / PageDown` flip pages globally when `allow_bumper_pagination_without_focus` is enabled.
  - Auto-switches between keyboard (`< >`) and bundled vector controller icons (`LB / RB`) via `prompt_display_mode`.

---

## Installation

1. Copy `addons/anomalyAcesDetailPanel/` into your project's `addons/` folder (or install via Anomaly Aces Addon Manager using `addons.json`).
2. Enable **Ace Detail Panel** under **Project → Project Settings → Plugins**.
3. Instance `res://addons/anomalyAcesDetailPanel/scenes/AceDetailPanel.tscn` in any UI scene.
4. Open `res://addons/anomalyAcesDetailPanel/demo/AceDetailPanelDemo.tscn` to preview all presets, layouts, glossary cards, and controller/keyboard navigation live.

---

## Quick Start (GDScript)

```gdscript
@onready var detail_panel: AceDetailPanel = %DetailPanel

func show_item_details() -> void:
	detail_panel.border_color = Color(0.26, 0.95, 1.0)
	detail_panel.link_color = Color(0.26, 0.95, 1.0)

	# Optional: feed a game-specific glossary into the Pinned Keyword Card Stack
	detail_panel.set_glossary({
		"Durability": "How much wear an equipped item can take before it breaks."
	})
	detail_panel.set_excluded_glossary_terms(["Reinforced Shield"])

	detail_panel.clear_sections()
	detail_panel.add_section(
		"Overview",
		"Blocks hits with 0 wear. Inspect %s for details." % AceDetailPanel.format_link("Shield Rules", "rules"),
		{
			"rules": "[b]Shield Rules[/b]\nAbsorbs physical attacks without losing Durability."
		}
	)
	detail_panel.title_text = "REINFORCED SHIELD"
	detail_panel.go_to_page(0)
```

---

## Public API & Signals

### Signals
- `detail_link_clicked(meta: String, section_index: int)`
- `detail_link_hovered(meta: String, section_index: int)`
- `detail_link_unhovered(meta: String, section_index: int)`
- `detail_link_focused(meta: String, section_index: int)`
- `page_changed(page_index: int, total_pages: int)`
- `navigation_exited(direction: Vector2i)`
- `input_device_changed(is_controller: bool)`

### Key Methods
- `add_section(subtitle, body_bbcode, tooltips = {}) -> AceDetailSectionData`
- `set_content(title, sections, columns = -1)` / `clear_sections()`
- `set_shared_tooltip(key, tooltip_bbcode)`
- `set_glossary(entries, aliases = {})` / `set_excluded_glossary_terms(terms)`
- `go_to_page(index)` / `next_page()` / `prev_page()` / `get_page_count()`
- `enter_navigation(prefer_pagination = false)` / `exit_navigation(direction = Vector2i.LEFT)` / `focus_link(index)`
- `AceDetailPanel.format_link(label, meta_key, color_override = Color(0, 0, 0, 0)) -> String`

---

## Directory Structure

```text
addons/anomalyAcesDetailPanel/
├── plugin.cfg
├── addons.json
├── anomalyAcesDetailPanelPlugin.gd
├── README.md
├── assets/
│   ├── ace_detail_panel_icon.svg
│   ├── controller_lb.svg
│   └── controller_rb.svg
├── scenes/
│   └── AceDetailPanel.tscn
├── scripts/
│   ├── ace_detail_panel.gd
│   └── ace_detail_section_data.gd
├── shaders/
│   └── ace_detail_panel.gdshader
└── demo/
    ├── AceDetailPanelDemo.tscn
    └── ace_detail_panel_demo.gd
```
