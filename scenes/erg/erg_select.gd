extends Control
## Wybór treningu ERG. Węzły (Unique Name): List, Chart (WorkoutChart), InfoLabel, StatusLabel,
## BackBtn, ConnectBtn, StartBtn, InfoDialog (AcceptDialog), ConfirmDialog (ConfirmationDialog).

@onready var list: ItemList = %List
@onready var chart: WorkoutChart = %Chart
@onready var info: Label = %InfoLabel
@onready var status: Label = %StatusLabel
@onready var start_btn: Button = %StartBtn
@onready var info_dialog: AcceptDialog = %InfoDialog
@onready var confirm_dialog: ConfirmationDialog = %ConfirmDialog

var workouts: Array = []
var _sel := -1


func _ready() -> void:
    %BackBtn.pressed.connect(func(): App.goto(App.MENU))
    %ConnectBtn.pressed.connect(func(): App.goto(App.CONNECT))
    start_btn.pressed.connect(_start)
    list.item_selected.connect(_on_select)
    list.item_activated.connect(func(_i): _start())
    workouts = Storage.list_workouts()
    for w in workouts:
        list.add_item("%s   (%s)" % [w.name, Workout.fmt_time(Workout.total_seconds(w))])
    if not workouts.is_empty():
        list.select(0)
        _on_select(0)
    else:
        info.text = "Brak treningów - utwórz je w Workout Editor."
    start_btn.disabled = workouts.is_empty()
    Trainer.status_changed.connect(_update_status)
    _update_status()


func _on_select(i: int) -> void:
    _sel = i
    var w: Dictionary = workouts[i]
    chart.set_workout(w, Settings.ftp())
    info.text = "%s\nCzas: %s   •   bloków: %d   •   FTP: %d W" % [w.name, Workout.fmt_time(Workout.total_seconds(w)), w.blocks.size(), Settings.ftp()]


func _update_status() -> void:
    match Trainer.mode():
        Trainer.Mode.SIM:
            status.text = "• Tryb symulacji - dane syntetyczne (tylko test interfejsu)."
            status.add_theme_color_override("font_color", UI.WARN)
        Trainer.Mode.BLE:
            if Trainer.supports_erg():
                status.text = "• Trenażer: %s - sterowanie oporem (ERG) dostępne." % Trainer.trainer_label()
                status.add_theme_color_override("font_color", UI.GOOD)
            else:
                status.text = "• Trenażer: %s - brak sterowania oporem, tylko wskazówki mocy." % Trainer.trainer_label()
                status.add_theme_color_override("font_color", UI.WARN)
        _:
            status.text = "• Brak połączenia z trenażerem. Połącz go (przycisk „Trenażer…”) albo włącz symulator."
            status.add_theme_color_override("font_color", UI.BAD)


func _start() -> void:
    if _sel < 0 or workouts.is_empty():
        return
    var w: Dictionary = workouts[_sel]
    if w.blocks.is_empty():
        UI.say(info_dialog, "Ten trening nie ma bloków. Dodaj je w Workout Editor.")
        return
    App.current_workout = w
    match Trainer.mode():
        Trainer.Mode.NONE:
            UI.ask(confirm_dialog, "Brak połączenia z trenażerem - nic nie zmieni oporu ani nie dostarczy danych.\nPrzejść do ekranu połączenia?",
                func(): App.goto(App.CONNECT), "Połącz trenażer", "Anuluj")
        Trainer.Mode.BLE:
            if Trainer.supports_erg():
                App.goto(App.ERG)
            else:
                UI.ask(confirm_dialog, "Ten trenażer nie udostępnia sterowania mocą (ERG).\nTrening pokaże cele mocy, ale opór ustawisz sam.",
                    func(): App.goto(App.ERG), "Jedź mimo to", "Anuluj")
        _:
            App.goto(App.ERG)


func _unhandled_input(e: InputEvent) -> void:
    if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
        App.goto(App.MENU)
