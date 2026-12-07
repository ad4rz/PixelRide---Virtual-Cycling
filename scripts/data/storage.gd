extends Node
## Autoload "Storage" - lokalny zapis treningów i historii (JSON w user://).
## Na Windows: %APPDATA%\Godot\app_userdata\Pixel Ride\

const WORKOUT_DIR := "user://workouts"
const HISTORY_DIR := "user://history"
const SEED_FLAG := "user://seeded_v1"


func _ready() -> void:
    DirAccess.make_dir_recursive_absolute(WORKOUT_DIR)
    DirAccess.make_dir_recursive_absolute(HISTORY_DIR)
    if not FileAccess.file_exists(SEED_FLAG):
        for w in SampleWorkouts.all():
            save_workout(w)
        var f := FileAccess.open(SEED_FLAG, FileAccess.WRITE)
        if f:
            f.store_string("1")


# ---------- pomocnicze ----------
func _read_json(path: String) -> Variant:
    var f := FileAccess.open(path, FileAccess.READ)
    if f == null:
        return null
    return JSON.parse_string(f.get_as_text())


func _write_json(path: String, obj: Variant) -> bool:
    var f := FileAccess.open(path, FileAccess.WRITE)
    if f == null:
        return false
    f.store_string(JSON.stringify(obj, "  "))
    return true


func _new_id(prefix: String) -> String:
    return "%s_%d_%04d" % [prefix, int(Time.get_unix_time_from_system()), randi() % 10000]


# ---------- treningi ----------
func list_workouts() -> Array:
    var out: Array = []
    for fn in DirAccess.get_files_at(WORKOUT_DIR):
        if fn.ends_with(".json"):
            var w: Variant = _read_json(WORKOUT_DIR + "/" + fn)
            if w is Dictionary and w.has("blocks"):
                out.append(w)
    out.sort_custom(func(a, b): return String(a.name).naturalnocasecmp_to(String(b.name)) < 0)
    return out


func save_workout(w: Dictionary) -> String:
    if String(w.get("id", "")) == "":
        w["id"] = _new_id("w")
    _write_json(WORKOUT_DIR + "/" + String(w.id) + ".json", w)
    return String(w.id)


func delete_workout(id: String) -> void:
    DirAccess.remove_absolute(WORKOUT_DIR + "/" + id + ".json")


func duplicate_workout(w: Dictionary) -> Dictionary:
    var c: Dictionary = w.duplicate(true)
    c["id"] = ""
    c["name"] = String(w.name) + " (kopia)"
    save_workout(c)
    return c


# ---------- historia ----------
func list_history() -> Array:
    var out: Array = []
    for fn in DirAccess.get_files_at(HISTORY_DIR):
        if fn.ends_with(".json"):
            var s: Variant = _read_json(HISTORY_DIR + "/" + fn)
            if s is Dictionary:
                out.append(s)
    out.sort_custom(func(a, b): return String(a.get("id", "")) > String(b.get("id", "")))
    return out


func save_history(s: Dictionary) -> void:
    _write_json(HISTORY_DIR + "/" + String(s.id) + ".json", s)


func delete_history(id: String) -> void:
    DirAccess.remove_absolute(HISTORY_DIR + "/" + id + ".json")
