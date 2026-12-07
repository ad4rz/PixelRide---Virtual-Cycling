class_name HudStat
extends VBoxContainer
## Jedna statystyka na pasku HUD: ikona + podpis + duża wartość (scena hud_stat.tscn).
## Podpis, ikonę i kolor ikony ustawiasz w Inspektorze każdej instancji.

@export var caption := ""
@export var icon: Texture2D
@export var icon_color := Color.WHITE

@onready var _icon: TextureRect = %Icon
@onready var _caption: Label = %Caption
@onready var _value: Label = %Value


func _ready() -> void:
    _caption.text = caption
    _icon.texture = icon
    _icon.modulate = icon_color
    _icon.visible = icon != null


func set_value(text: String, color: Color = UI.TEXT) -> void:
    _value.text = text
    _value.add_theme_color_override("font_color", color)
