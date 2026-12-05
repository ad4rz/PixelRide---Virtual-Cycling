class_name StatCard
extends PanelContainer
## Kafelek ze statystyką na podsumowaniu (scena stat_card.tscn). Podpis ustawiasz w Inspektorze.

@export var caption := ""

@onready var _caption: Label = %Caption
@onready var _value: Label = %Value


func _ready() -> void:
    _caption.text = caption


func set_value(text: String) -> void:
    _value.text = text
