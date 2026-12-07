class_name Workout
extends RefCounted
## Pomocnicze funkcje do treningów. Trening to zwykły Dictionary (zapisywany jako JSON):
## { "id": "...", "name": "...", "blocks": [ {"type","duration"(s),"mode"("watts"|"ftp"),"value"} ] }

const TYPES := ["warmup", "steady", "interval", "rest", "cooldown"]
const NAMES := {
    "warmup": "Rozgrzewka", "steady": "Jazda ciągła", "interval": "Interwał",
    "rest": "Odpoczynek", "cooldown": "Schłodzenie",
}
const COLORS := {
    "warmup": Color("4aa3ff"), "steady": Color("3ddc84"), "interval": Color("ff5a5f"),
    "rest": Color("7d8bb0"), "cooldown": Color("b48cff"),
}
# Domyślne wartości nowego bloku: [czas s, % FTP]
const DEFAULTS := {
    "warmup": [300, 55], "steady": [600, 70], "interval": [180, 105],
    "rest": [120, 50], "cooldown": [300, 45],
}


static func make_block(type: String, seconds: int, mode: String, value: float) -> Dictionary:
    return {"type": type, "duration": seconds, "mode": mode, "value": value}


static func default_block(type: String) -> Dictionary:
    var d: Array = DEFAULTS[type]
    return make_block(type, d[0], "ftp", d[1])


static func new_workout(wname: String) -> Dictionary:
    return {"id": "", "name": wname, "blocks": []}


## Moc bloku w watach (przelicza % FTP).
static func block_watts(block: Dictionary, ftp: int) -> float:
    var v: float = float(block.get("value", 0))
    if String(block.get("mode", "watts")) == "ftp":
        return v / 100.0 * ftp
    return v


static func total_seconds(w: Dictionary) -> int:
    var t := 0
    for b in w.get("blocks", []):
        t += int(b.duration)
    return t


static func max_watts(w: Dictionary, ftp: int) -> float:
    var m := 0.0
    for b in w.get("blocks", []):
        m = maxf(m, block_watts(b, ftp))
    return m


static func fmt_time(sec: float) -> String:
    var s := int(sec)
    var h := floori(s / 3600.0)
    var m := floori((s % 3600) / 60.0)
    if h > 0:
        return "%d:%02d:%02d" % [h, m, s % 60]
    return "%02d:%02d" % [m, s % 60]
