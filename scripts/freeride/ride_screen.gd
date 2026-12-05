class_name RideScreen
extends Control
## Wspólna baza ekranów jazdy (Freeride i ERG): HUD, rejestrowanie próbek, pauza, zakończenie.
## Wymaga w scenie węzłów (Unique Name): RideView, Hud, StatusLabel, PauseBtn, EndBtn, PauseLabel, EndDialog.

@onready var view: RideView = %RideView
@onready var hud: Hud = %Hud
@onready var status_lbl: Label = %StatusLabel
@onready var pause_btn: Button = %PauseBtn
@onready var end_btn: Button = %EndBtn
@onready var pause_lbl: Label = %PauseLabel
@onready var end_dialog: ConfirmationDialog = %EndDialog

var rec: RideRecorder
var paused := false
var waiting := false            # ERG: czeka na rozpoczęcie pedałowania
var ended := false
var erg_mode := false


## Wywołaj z _ready() podklasy.
func setup(run_name: String, mode: String) -> void:
    rec = RideRecorder.new(run_name, mode, Trainer.mode() == Trainer.Mode.SIM)
    erg_mode = mode == "erg"
    view.apply_settings()
    pause_lbl.visible = false
    pause_btn.pressed.connect(func(): set_paused(not paused))
    end_btn.pressed.connect(ask_end)
    Audio.play_music("ride")


func set_paused(p: bool) -> void:
    if ended:
        return
    paused = p
    pause_lbl.visible = p
    pause_btn.text = "Wznów (Spacja)" if p else "Pauza (Spacja)"
    Trainer.ride_paused(p)


func ask_end() -> void:
    if ended:
        return
    UI.ask(end_dialog, "Zakończyć jazdę i przejść do podsumowania?", finish, "Zakończ", "Wróć do jazdy")


## Zapisuje jazdę do historii i przechodzi do podsumowania (krótsze niż 10 s - odrzuca).
func finish() -> void:
    if ended:
        return
    ended = true
    Trainer.ride_stopped()
    if rec.elapsed < 10.0:
        App.goto(App.MENU)
        return
    on_before_summary()
    var s := rec.build_summary()
    Storage.save_history(s)
    App.last_summary = s
    App.summary_back = App.MENU
    Audio.play("finish")
    App.goto(App.SUMMARY)


func on_before_summary() -> void:
    pass


func target_for_record() -> int:
    return -1


func on_tick(_dt: float) -> void:
    pass


func _unhandled_input(e: InputEvent) -> void:
    if e is InputEventKey and e.pressed and not e.echo:
        match e.keycode:
            KEY_SPACE, KEY_P:
                set_paused(not paused)
            KEY_ESCAPE:
                ask_end()
            KEY_UP:
                Trainer.sim_adjust(10)
            KEY_DOWN:
                Trainer.sim_adjust(-10)


func _process(dt: float) -> void:
    if ended or rec == null:
        return
    var spd := Trainer.get_speed_kmh()
    var pw := Trainer.get_power()
    var cad := Trainer.get_cadence()
    var hr := Trainer.get_hr()
    if not paused and not waiting:
        rec.update(dt, pw, cad, hr, spd, target_for_record())
    view.set_motion(0.0 if paused else spd, 0.0 if paused else cad)
    hud.set_val("speed", "%.1f %s" % [Settings.speed_value(spd), Settings.speed_unit()])
    hud.set_val("power", "%d W" % pw)
    hud.set_val("cad", "%d rpm" % int(round(cad)))
    hud.set_val("hr", ("%d bpm" % hr) if hr > 0 else "--")
    hud.set_val("time", Workout.fmt_time(rec.elapsed))
    hud.set_val("dist", "%.2f %s" % [Settings.dist_value(rec.distance_km), Settings.dist_unit()])
    _update_status()
    on_tick(dt)


func _update_status() -> void:
    match Trainer.mode():
        Trainer.Mode.SIM:
            status_lbl.text = "• TRYB SYMULACJI (dane syntetyczne) - moc: ^/v"
            status_lbl.add_theme_color_override("font_color", UI.WARN)
        Trainer.Mode.BLE:
            var t := Trainer.trainer_label()
            status_lbl.text = "• Trenażer: %s" % t + ("" if not erg_mode else ("  •  ERG aktywny" if Trainer.supports_erg() else "  •  BEZ sterowania oporem"))
            status_lbl.add_theme_color_override("font_color", UI.GOOD if (not erg_mode or Trainer.supports_erg()) else UI.WARN)
        _:
            if Trainer.trainer != null:
                status_lbl.text = "• Trenażer rozłączony - próbuję połączyć ponownie…"
            else:
                status_lbl.text = "• Brak połączenia z trenażerem"
            status_lbl.add_theme_color_override("font_color", UI.BAD)
