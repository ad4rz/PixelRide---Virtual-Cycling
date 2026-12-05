extends Node
## Autoload "Settings" - ustawienia użytkownika zapisywane lokalnie w user://settings.json

const PATH := "user://settings.json"
const DEFAULTS := {
    "ftp": 200,
    "units": "metric",          # "metric" (km/h, km) albo "imperial" (mph, mi)
    "volume": 0.7,              # głośność efektów 0..1
    "music_volume": 0.5,         # głośność muzyki 0..1
    "fullscreen": false,
    "rider_style": 0,           # indeks stylu rowerzysty (patrz rider.gd)
    "world_theme": 0,           # indeks motywu tła (patrz world_themes.gd)
    "show_chart": true,         # wykres mocy w Freeride
    "auto_connect": true,       # po starcie spróbuj połączyć ostatnie urządzenia
    "last_trainer_addr": "",
    "last_trainer_name": "",
    "last_hr_addr": "",
    "last_hr_name": "",
}

var data: Dictionary = DEFAULTS.duplicate(true)


func _ready() -> void:
    load_settings()
    apply()


func load_settings() -> void:
    if not FileAccess.file_exists(PATH):
        return
    var f := FileAccess.open(PATH, FileAccess.READ)
    if f == null:
        return
    var parsed: Variant = JSON.parse_string(f.get_as_text())
    if parsed is Dictionary:
        for k in parsed:
            data[k] = parsed[k]


func save_settings() -> void:
    var f := FileAccess.open(PATH, FileAccess.WRITE)
    if f:
        f.store_string(JSON.stringify(data, "  "))


## Zastosuj ustawienia, które działają od razu (ekran).
func apply() -> void:
    if bool(data.fullscreen):
        DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
    else:
        DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


func ftp() -> int:
    return int(data.ftp)


func use_mph() -> bool:
    return String(data.units) == "imperial"


func speed_value(kmh: float) -> float:
    return kmh * 0.621371 if use_mph() else kmh


func speed_unit() -> String:
    return "mph" if use_mph() else "km/h"


func dist_value(km: float) -> float:
    return km * 0.621371 if use_mph() else km


func dist_unit() -> String:
    return "mi" if use_mph() else "km"
