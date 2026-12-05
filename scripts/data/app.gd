extends Node
## Autoload "App" - przełączanie ekranów i dane przekazywane między ekranami.

const MENU := "res://scenes/menu/menu.tscn"
const FREERIDE := "res://scenes/freeride/freeride.tscn"
const ERG_SELECT := "res://scenes/erg/erg_select.tscn"
const ERG := "res://scenes/erg/erg.tscn"
const EDITOR := "res://scenes/editor/editor.tscn"
const SETTINGS := "res://scenes/settings/settings.tscn"
const SUMMARY := "res://scenes/summary/summary.tscn"
const CONNECT := "res://scenes/connect/connect.tscn"
const HISTORY := "res://scenes/history/history.tscn"

var current_workout: Dictionary = {}   # trening wybrany do jazdy w trybie ERG
var last_summary: Dictionary = {}      # podsumowanie pokazywane na ekranie summary
var summary_back: String = MENU        # dokąd wraca przycisk "Wróć" na podsumowaniu


func goto(path: String) -> void:
    get_tree().change_scene_to_file(path)
