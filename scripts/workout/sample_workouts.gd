class_name SampleWorkouts
extends RefCounted
## Treningi przykładowe zapisywane przy pierwszym uruchomieniu (można je edytować/usuwać).

static func _b(type: String, minutes: float, mode: String, v: float) -> Dictionary:
    return Workout.make_block(type, int(minutes * 60), mode, v)


static func _w(wname: String, blocks: Array) -> Dictionary:
    var w := Workout.new_workout(wname)
    w.blocks = blocks
    return w


static func all() -> Array:
    var out: Array = []
    out.append(_w("Przykład: 2 interwały (waty)", [
        _b("warmup", 5, "watts", 100), _b("interval", 3, "watts", 180), _b("rest", 2, "watts", 100),
        _b("interval", 3, "watts", 200), _b("rest", 2, "watts", 100), _b("cooldown", 5, "watts", 80)]))
    var sst: Array = [_b("warmup", 10, "ftp", 55)]
    for i in 3:
        sst.append(_b("interval", 8, "ftp", 90))
        sst.append(_b("rest", 4, "ftp", 55))
    sst.append(_b("cooldown", 8, "ftp", 45))
    out.append(_w("Sweet Spot 3x8", sst))
    out.append(_w("Wytrzymałość 45 min", [
        _b("warmup", 10, "ftp", 50), _b("steady", 30, "ftp", 65), _b("cooldown", 5, "ftp", 45)]))
    # Klocki do łączenia treningów
    out.append(_w("Rozgrzewka 15 min", [_b("warmup", 15, "ftp", 55)]))
    var iv: Array = []
    for i in 5:
        iv.append(_b("interval", 3, "ftp", 105))
        iv.append(_b("rest", 3, "ftp", 50))
    out.append(_w("Interwały 30 min", iv))
    out.append(_w("Wytrzymałość 40 min", [_b("steady", 40, "ftp", 68)]))
    out.append(_w("Schłodzenie 10 min", [_b("cooldown", 10, "ftp", 45)]))
    return out
