extends RideScreen
## Sesja ERG: wykonuje trening blok po bloku i wysyła docelową moc do trenażera.
## Poza węzłami z RideScreen scena ma: TargetLabel, CurLabel, BlockLabel, NextLabel, BlockBar,
## WorkoutChart oraz przyciski SkipBtn, MinusTimeBtn, PlusTimeBtn, MinusPowerBtn, PlusPowerBtn.

@onready var wchart: WorkoutChart = %WorkoutChart
@onready var target_lbl: Label = %TargetLabel
@onready var cur_lbl: Label = %CurLabel
@onready var block_lbl: Label = %BlockLabel
@onready var next_lbl: Label = %NextLabel
@onready var bar: ProgressBar = %BlockBar
@onready var skip_btn: Button = %SkipBtn
@onready var minus_time_btn: Button = %MinusTimeBtn
@onready var plus_time_btn: Button = %PlusTimeBtn
@onready var minus_power_btn: Button = %MinusPowerBtn
@onready var plus_power_btn: Button = %PlusPowerBtn

var runner: WorkoutRunner
var _last_sent := -1
var _last_sec := -1


func _ready() -> void:
    var w: Dictionary = App.current_workout
    runner = WorkoutRunner.new(w, Settings.ftp())
    setup(String(w.get("name", "Trening")), "erg")
    waiting = true
    wchart.set_workout(runner.workout, runner.ftp)
    skip_btn.pressed.connect(func(): runner.skip(); _after_change())
    minus_time_btn.pressed.connect(func(): runner.adjust_time(-30); _after_change())
    plus_time_btn.pressed.connect(func(): runner.adjust_time(30); _after_change())
    minus_power_btn.pressed.connect(func(): _intensity(-0.05))
    plus_power_btn.pressed.connect(func(): _intensity(0.05))
    runner.block_changed.connect(_on_block)
    runner.finished.connect(_on_finished)
    Trainer.ride_started(true)
    _send_target()


func target_for_record() -> int:
    return -1 if waiting else runner.target_watts()


func on_before_summary() -> void:
    rec.extra = {"completed_pct": runner.completed_pct(), "workout_id": String(runner.workout.get("id", "")), "ftp": runner.ftp}


func set_paused(p: bool) -> void:
    super.set_paused(p)
    if not p:
        _last_sent = -1      # po wznowieniu wyślij cel ponownie


func _intensity(d: float) -> void:
    runner.intensity = clampf(snappedf(runner.intensity + d, 0.01), 0.5, 1.5)
    _after_change()


func _after_change() -> void:
    _send_target()
    wchart.queue_redraw()


func _on_block(_i: int) -> void:
    Audio.play("go")
    _last_sent = -1
    _send_target()


func _on_finished() -> void:
    Audio.play("go")
    finish()


func _send_target() -> void:
    if paused or runner.done:
        return
    var t := runner.target_watts()
    if t != _last_sent:
        _last_sent = t
        Trainer.set_target_power(t)


func on_tick(dt: float) -> void:
    if waiting:
        block_lbl.text = "Zacznij pedałować, aby rozpocząć trening"
        if Trainer.get_power() >= 20:
            waiting = false
            Audio.play("go")
    elif not paused and not ended:
        runner.tick(dt)
        if ended:
            return
        var rem := ceili(runner.block_remaining())
        if rem != _last_sec:
            _last_sec = rem
            if rem >= 1 and rem <= 3:
                Audio.play("tick")
    _send_target()
    _update_labels()


func _update_labels() -> void:
    var target := runner.target_watts()
    var pw := Trainer.get_power()
    target_lbl.text = "%d W" % target
    var dev := absf(pw - target) / maxf(target, 1.0)
    var col := UI.GOOD if dev <= 0.05 else (UI.WARN if dev <= 0.15 else UI.BAD)
    if waiting or pw == 0:
        col = UI.TEXT
    target_lbl.add_theme_color_override("font_color", col)
    var pct := "" if is_equal_approx(runner.intensity, 1.0) else "   (intensywność %d%%)" % int(round(runner.intensity * 100.0))
    cur_lbl.text = "aktualnie %d W%s" % [pw, pct]
    if not waiting:
        var b := runner.block()
        block_lbl.text = "%s   •   pozostało %s" % [Workout.NAMES.get(String(b.type), "Blok"), Workout.fmt_time(runner.block_remaining())]
    bar.max_value = maxf(runner.block_duration(), 1.0)
    bar.value = runner.block_elapsed
    var nb := runner.next_block()
    if nb.is_empty():
        next_lbl.text = "To ostatni blok"
    else:
        next_lbl.text = "Następny: %s  %s  @ %d W" % [Workout.NAMES.get(String(nb.type), "Blok"), Workout.fmt_time(float(nb.duration)), runner.watts_of(nb)]
    wchart.current = runner.index
    wchart.position_s = runner.position_s()
    wchart.queue_redraw()
