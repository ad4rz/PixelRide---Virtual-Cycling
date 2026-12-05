extends Node
## Autoload "Audio" (scena res://scenes/audio.tscn) - muzyka i efekty dźwiękowe z plików.
## Węzły dźwiękowe (AudioStreamPlayer) i przypisane do nich pliki są w scenie audio.tscn.
## Szyny: "Music" i "SFX" (plik default_bus_layout.tres). Głośności ustawia się w Ustawieniach.

@onready var music_menu: AudioStreamPlayer = %MusicMenu
@onready var music_ride: AudioStreamPlayer = %MusicRide
@onready var sfx: Dictionary = {
    "click": %SfxClick, "tick": %SfxTick, "go": %SfxGo, "finish": %SfxFinish, "connect": %SfxConnect,
}
var _current := ""


func _ready() -> void:
    # muzyka ma się zapętlać
    for p in [music_menu, music_ride]:
        if p.stream and "loop" in p.stream:
            p.stream.loop = true
    apply_volumes()
    # każdy przycisk w grze dostaje dźwięk kliknięcia automatycznie
    get_tree().node_added.connect(_on_node_added)


func _on_node_added(n: Node) -> void:
    if n is BaseButton:
        n.pressed.connect(func(): play("click"))


## Ustawia głośność szyn z Ustawień (0..1).
func apply_volumes() -> void:
    _set_bus("SFX", float(Settings.data.volume))
    _set_bus("Music", float(Settings.data.music_volume))


func _set_bus(bus_name: String, linear: float) -> void:
    var i := AudioServer.get_bus_index(bus_name)
    if i >= 0:
        AudioServer.set_bus_volume_db(i, linear_to_db(maxf(linear, 0.0001)))
        AudioServer.set_bus_mute(i, linear <= 0.01)


func play(sound_name: String) -> void:
    var p: AudioStreamPlayer = sfx.get(sound_name)
    if p:
        p.play()


## which: "menu" albo "ride". Jeśli ten utwór już gra - nie restartuje go.
func play_music(which: String) -> void:
    if which == _current:
        return
    _current = which
    music_menu.stop()
    music_ride.stop()
    if which == "menu":
        music_menu.play()
    elif which == "ride":
        music_ride.play()
