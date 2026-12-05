extends Control
## Połączenie z trenażerem i pulsometrem (BLE przez GDBLE) + tryb symulacji.
## Węzły (Unique Name): TrainerLabel, HrLabel, LastBtn, DisTrainerBtn, DisHrBtn, SimBtn, TestBtn,
## StopTestBtn, LogLabel, ScanBtn, HideUnnamed (CheckBox), List, AsTrainerBtn, AsHrBtn, BackBtn, InfoDialog.

@onready var list: ItemList = %List
@onready var scan_btn: Button = %ScanBtn
@onready var trainer_lbl: Label = %TrainerLabel
@onready var hr_lbl: Label = %HrLabel
@onready var sim_btn: Button = %SimBtn
@onready var log_lbl: Label = %LogLabel
@onready var hide_unnamed: CheckBox = %HideUnnamed
@onready var info_dialog: AcceptDialog = %InfoDialog
var _addrs: Array = []


func _ready() -> void:
    %LastBtn.pressed.connect(func(): Trainer.connect_saved())
    %DisTrainerBtn.pressed.connect(func(): Trainer.disconnect_trainer())
    %DisHrBtn.pressed.connect(func(): Trainer.disconnect_hr())
    sim_btn.pressed.connect(func(): Trainer.set_sim_enabled(not Trainer.sim_enabled))
    %TestBtn.pressed.connect(func(): Trainer.set_target_power(100))
    %StopTestBtn.pressed.connect(func(): Trainer.ride_stopped())
    scan_btn.pressed.connect(_on_scan)
    hide_unnamed.toggled.connect(func(_b): _refresh())
    %AsTrainerBtn.pressed.connect(func(): _use(true))
    %AsHrBtn.pressed.connect(func(): _use(false))
    %BackBtn.pressed.connect(func(): App.goto(App.MENU))
    Trainer.status_changed.connect(_refresh)
    Trainer.devices_changed.connect(_refresh)
    _refresh()


func _on_scan() -> void:
    if Trainer.scanning:
        Trainer.stop_scan()
    else:
        Trainer.start_scan()


func _use(as_trainer: bool) -> void:
    var sel := list.get_selected_items()
    if sel.is_empty():
        UI.say(info_dialog, "Najpierw zaznacz urządzenie na liście.")
        return
    var addr: String = _addrs[sel[0]]
    var info: Dictionary = Trainer.found.get(addr, {})
    var n: String = UI.str_of(info.get("name"))
    if as_trainer:
        Trainer.connect_trainer(addr, n)
    else:
        Trainer.connect_hr(addr, n)


func _refresh() -> void:
    var avail := Trainer.ble_available
    scan_btn.disabled = not avail
    scan_btn.text = "Skanowanie… (zatrzymaj)" if Trainer.scanning else "Skanuj urządzenia"
    sim_btn.text = "Wyłącz symulator" if Trainer.sim_enabled else "Włącz symulator (bez trenażera)"
    var t := ""
    if not avail:
        t = "Bluetooth: wtyczka GDBLE nie została załadowana (potrzebny Windows x64 i folder addons/gdble)."
    elif Trainer.sim_enabled:
        t = "Trenażer: SYMULATOR WŁĄCZONY"
    elif Trainer.trainer != null:
        t = "Trenażer: %s\n%s" % [Trainer.trainer.device_name if Trainer.trainer.device_name != "" else Trainer.trainer.address, Trainer.trainer.status]
        if Trainer.trainer.last_error != "":
            t += "\nOstatni błąd: " + Trainer.trainer.last_error
    else:
        t = "Trenażer: niepołączony"
        if String(Settings.data.last_trainer_name) != "":
            t += "\nOstatnio: " + String(Settings.data.last_trainer_name)
    trainer_lbl.text = t
    hr_lbl.text = ("Pulsometr: %s" % Trainer.hr_link.status) if Trainer.hr_link != null else "Pulsometr: niepołączony"
    var lines: Array = Trainer.log_lines.slice(-9)
    log_lbl.text = "\n".join(lines)
    # lista urządzeń (najsilniejszy sygnał na górze)
    var keep := ""
    var sel := list.get_selected_items()
    if not sel.is_empty() and sel[0] < _addrs.size():
        keep = _addrs[sel[0]]
    var items: Array = Trainer.found.values()
    items.sort_custom(func(a, b): return UI.int_of(a.get("rssi"), -100) > UI.int_of(b.get("rssi"), -100))
    list.clear()
    _addrs.clear()
    for d in items:
        var n: String = UI.str_of(d.get("name"))
        var addr: String = UI.str_of(d.get("address"))
        if n == "" and hide_unnamed.button_pressed:
            continue
        list.add_item("%s    %d dBm" % [n if n != "" else "(bez nazwy) " + addr, UI.int_of(d.get("rssi"))])
        _addrs.append(addr)
        if addr == keep:
            list.select(list.item_count - 1)


func _unhandled_input(e: InputEvent) -> void:
    if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
        App.goto(App.MENU)
