class_name RideRecorder
extends RefCounted
## Zapisuje próbki jazdy co 1 s i buduje podsumowanie do historii.

var run_name := ""
var mode := "freeride"          # "freeride" | "erg"
var simulated := false
var power: Array = []
var cadence: Array = []
var hr: Array = []
var target: Array = []          # cel mocy (-1 gdy brak)
var elapsed := 0.0
var distance_km := 0.0
var extra: Dictionary = {}      # dodatkowe pola (np. completed_pct)
var _acc := 0.0


func _init(p_name: String, p_mode: String, p_sim: bool) -> void:
    run_name = p_name
    mode = p_mode
    simulated = p_sim


func update(dt: float, p: int, c: float, h: int, speed_kmh: float, t: int) -> void:
    elapsed += dt
    distance_km += speed_kmh / 3600.0 * dt
    _acc += dt
    while _acc >= 1.0:
        _acc -= 1.0
        power.append(p)
        cadence.append(int(c))
        hr.append(h)
        target.append(t)


func build_summary() -> Dictionary:
    var n := power.size()
    var sum_p := 0
    var max_p := 0
    var sum_c := 0
    var n_c := 0
    var sum_h := 0
    var n_h := 0
    var n_t := 0
    var n_ok := 0
    for i in n:
        var p: int = power[i]
        sum_p += p
        max_p = maxi(max_p, p)
        if cadence[i] > 0:
            sum_c += cadence[i]
            n_c += 1
        if hr[i] > 0:
            sum_h += hr[i]
            n_h += 1
        var t: int = target[i]
        if t > 0:
            n_t += 1
            if absf(p - t) <= 0.1 * t:
                n_ok += 1
    var date := Time.get_datetime_string_from_system(false, true)
    var s := {
        "id": date.replace(" ", "_").replace(":", "-"),
        "date": date,
        "name": run_name,
        "mode": mode,
        "simulated": simulated,
        "duration_s": int(elapsed),
        "distance_km": snappedf(distance_km, 0.01),
        "avg_power": int(round(float(sum_p) / maxf(n, 1))),
        "max_power": max_p,
        "avg_cadence": int(round(float(sum_c) / maxf(n_c, 1))) if n_c > 0 else 0,
        "avg_hr": int(round(float(sum_h) / maxf(n_h, 1))) if n_h > 0 else 0,
        "adherence_pct": int(round(100.0 * n_ok / n_t)) if n_t > 0 else -1,
        "power": power,
        "cadence": cadence,
        "hr": hr,
        "target": target,
    }
    s.merge(extra, true)
    return s
