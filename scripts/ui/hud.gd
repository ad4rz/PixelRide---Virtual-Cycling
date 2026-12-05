class_name Hud
extends PanelContainer
## Pasek statystyk (scena hud.tscn): PanelContainer > Row (HBoxContainer) > 6 instancji HudStat
## o nazwach Speed, Power, Cad, Hr, Time, Dist.


func set_val(key: String, text: String, color: Color = UI.TEXT) -> void:
    var stat := get_node_or_null("Row/" + key.capitalize()) as HudStat
    if stat:
        stat.set_value(text, color)
