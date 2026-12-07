extends Control
## Menu główne. Węzły sceny (Unique Name): RideView, StatusLabel, FreerideBtn, ErgBtn, EditorBtn,
## ConnectBtn, SettingsBtn, HistoryBtn, QuitBtn.

@onready var view: RideView = %RideView
@onready var status_lbl: Label = %StatusLabel


func _ready() -> void:
    view.apply_settings()
    view.set_motion(22.0, 78.0)      # tło dekoracyjne (to nie są dane z trenażera)
    %FreerideBtn.pressed.connect(func(): App.goto(App.FREERIDE))
    %ErgBtn.pressed.connect(func(): App.goto(App.ERG_SELECT))
    %EditorBtn.pressed.connect(func(): App.goto(App.EDITOR))
    %ConnectBtn.pressed.connect(func(): App.goto(App.CONNECT))
    %SettingsBtn.pressed.connect(func(): App.goto(App.SETTINGS))
    %HistoryBtn.pressed.connect(func(): App.goto(App.HISTORY))
    %QuitBtn.pressed.connect(func(): get_tree().quit())
    Trainer.status_changed.connect(_refresh)
    Audio.play_music("menu")
    _refresh()


func _refresh() -> void:
    var t := ""
    match Trainer.mode():
        Trainer.Mode.SIM:
            t = "Trenażer: • SYMULATOR (dane syntetyczne)"
        Trainer.Mode.BLE:
            t = "Trenażer: • %s\n%s" % [Trainer.trainer_label(), "ERG: tak" if Trainer.supports_erg() else "ERG: niedostępny"]
        _:
            if not Trainer.ble_available:
                t = "Trenażer: · brak wtyczki Bluetooth"
            elif Trainer.trainer != null:
                t = "Trenażer: … %s" % Trainer.trainer.status
            elif Trainer.scanning:
                t = "Trenażer: … szukam urządzeń…"
            else:
                t = "Trenażer: · niepołączony"
    if Trainer.hr_link != null and Trainer.hr_link.is_ready:
        t += "\nPulsometr: • połączony"
    else:
        t += "\nPulsometr: · niepołączony"
    status_lbl.text = t
