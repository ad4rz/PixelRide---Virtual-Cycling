extends Control
## Podsumowanie jazdy (też szczegóły z historii). Węzły (Unique Name): TitleLabel, SimLabel,
## CardTime, CardDist, CardAvgPower, CardMaxPower, CardCadence, CardHr, CardDone, CardAdherence
## (instancje StatCard), Chart (PowerChart), BackBtn.


func _ready() -> void:
    var s: Dictionary = App.last_summary
    %TitleLabel.text = "%s   •   %s" % [s.get("name", "Jazda"), s.get("date", "")]
    %SimLabel.visible = bool(s.get("simulated", false))
    var hr := int(s.get("avg_hr", 0))
    %CardTime.set_value(Workout.fmt_time(float(s.get("duration_s", 0))))
    %CardDist.set_value("%.2f %s" % [Settings.dist_value(float(s.get("distance_km", 0))), Settings.dist_unit()])
    %CardAvgPower.set_value("%d W" % int(s.get("avg_power", 0)))
    %CardMaxPower.set_value("%d W" % int(s.get("max_power", 0)))
    %CardCadence.set_value("%d rpm" % int(s.get("avg_cadence", 0)))
    %CardHr.set_value(("%d bpm" % hr) if hr > 0 else "--")
    var is_erg := String(s.get("mode", "")) == "erg"
    %CardDone.visible = is_erg
    %CardAdherence.visible = is_erg
    if is_erg:
        %CardDone.set_value("%d%%" % int(s.get("completed_pct", 0)))
        var ad := int(s.get("adherence_pct", -1))
        %CardAdherence.set_value(("%d%%" % ad) if ad >= 0 else "--")
    %Chart.set_series(s.get("power", []), s.get("target", []))
    %BackBtn.pressed.connect(func(): App.goto(App.summary_back))


func _unhandled_input(e: InputEvent) -> void:
    if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
        App.goto(App.summary_back)
