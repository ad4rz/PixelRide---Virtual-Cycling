extends Node
## Autoload "Trainer" - jedyny punkt, z którego ekrany czytają dane i sterują trenażerem.
## Zarządza: skanowaniem BLE (GDBLE), połączeniem z trenażerem i pulsometrem,
## trybem symulacji (SimTrainer) oraz poleceniami ERG.

signal status_changed
signal devices_changed
signal data_updated

enum Mode { NONE, BLE, SIM }

const STALE_MS := 4000          # po tylu ms bez danych wartości spadają do zera

var manager: Object = null      # GDBLE BluetoothManager
var ble_available := false
var adapter_ready := false
var scanning := false
var found: Dictionary = {}     # address -> {name,address,rssi}
var trainer: BleLink = null
var hr_link: BleLink = null
var sim: SimTrainer
var sim_enabled := false
var log_lines: Array = []

var _power := 0
var _cadence := 0.0
var _speed := 0.0
var _hr := 0
var _t_data := 0
var _t_hr := 0
var _auto_trainer := ""
var _auto_hr := ""
var _want_trainer := false       # użytkownik chce być połączony (auto-reconnect)
var _reconnect_t := 0.0
var _resend_t := 0.0
var _pending_scan_after_init := false


func _ready() -> void:
    sim = SimTrainer.new()
    add_child(sim)
    sim.data.connect(_on_sim_data)
    ble_available = ClassDB.class_exists("BluetoothManager")
    if not ble_available:
        _log("Wtyczka GDBLE niedostępna (wymagany Windows x64 + addons/gdble).")
    elif bool(Settings.data.auto_connect) and (String(Settings.data.last_trainer_addr) != "" or String(Settings.data.last_hr_addr) != ""):
        connect_saved()


func _log(s: String) -> void:
    log_lines.append(s)
    if log_lines.size() > 30:
        log_lines.pop_front()
    status_changed.emit()


# ---------------------------------------------------------------- adapter / skan
func init_ble() -> void:
    if not ble_available or manager != null:
        return
    manager = ClassDB.instantiate("BluetoothManager")
    add_child(manager)
    manager.adapter_initialized.connect(_on_adapter)
    manager.device_discovered.connect(_on_device_found)
    manager.device_updated.connect(_on_device_found)
    manager.scan_started.connect(func(): scanning = true; status_changed.emit())
    manager.scan_stopped.connect(_on_scan_stopped)
    manager.error_occurred.connect(func(e): _log("Błąd BLE: " + String(e)))
    manager.initialize()
    _log("Inicjalizacja adaptera Bluetooth…")


func _on_adapter(success: bool, error: String) -> void:
    adapter_ready = success
    _log("Adapter Bluetooth gotowy." if success else "Adapter Bluetooth: błąd - " + error)
    if success and _pending_scan_after_init:
        _pending_scan_after_init = false
        manager.start_scan(10.0)


func start_scan() -> void:
    if not ble_available:
        return
    found.clear()
    devices_changed.emit()
    if manager == null:
        _pending_scan_after_init = true
        init_ble()
    elif adapter_ready:
        manager.start_scan(10.0)


func stop_scan() -> void:
    if manager != null and scanning:
        manager.stop_scan()


func _on_scan_stopped() -> void:
    scanning = false
    status_changed.emit()


func _on_device_found(info: Dictionary) -> void:
    var addr: String = UI.str_of(info.get("address"))
    if addr == "":
        return
    found[addr] = info
    devices_changed.emit()
    # auto-łączenie z zapamiętanymi urządzeniami
    if _auto_trainer != "" and addr == _auto_trainer:
        _auto_trainer = ""
        connect_trainer(addr, UI.str_of(info.get("name")))
    elif _auto_hr != "" and addr == _auto_hr:
        _auto_hr = ""
        connect_hr(addr, UI.str_of(info.get("name")))
    if _auto_trainer == "" and _auto_hr == "" and scanning and _auto_scan_active:
        _auto_scan_active = false
        manager.stop_scan()

var _auto_scan_active := false


## Połącz z ostatnio używanymi urządzeniami (skanuje i łączy po adresie).
func connect_saved() -> void:
    if not ble_available:
        return
    _auto_trainer = String(Settings.data.last_trainer_addr)
    _auto_hr = String(Settings.data.last_hr_addr)
    if _auto_trainer == "" and _auto_hr == "":
        return
    _auto_scan_active = true
    _log("Szukam zapamiętanych urządzeń…")
    start_scan()


# ---------------------------------------------------------------- połączenia
func connect_trainer(addr: String, dev_name: String) -> void:
    if not ble_available or manager == null:
        return
    set_sim_enabled(false)
    stop_scan()
    # nie łącz drugi raz z tym samym urządzeniem - to unieważnia uchwyty GATT
    if trainer != null and trainer.address == addr and (trainer.connecting or trainer.connected):
        return
    if trainer != null:
        trainer.disconnect_link()
        trainer.queue_free()
    trainer = BleLink.new()
    add_child(trainer)
    trainer.state_changed.connect(func(): status_changed.emit())
    trainer.log.connect(_log)
    trainer.ready_changed.connect(_on_trainer_ready)
    trainer.bike_data.connect(_on_bike_data)
    trainer.power_data.connect(func(w): _push(w, _cadence, _speed, _hr, false))
    trainer.hr_data.connect(_on_hr)
    _want_trainer = true
    trainer.connect_to(manager, addr, dev_name)
    _log("Łączenie z trenażerem: " + (dev_name if dev_name != "" else addr))


func connect_hr(addr: String, dev_name: String) -> void:
    if not ble_available or manager == null:
        return
    stop_scan()
    if hr_link != null and hr_link.address == addr and (hr_link.connecting or hr_link.connected):
        return
    if hr_link != null:
        hr_link.disconnect_link()
        hr_link.queue_free()
    hr_link = BleLink.new()
    add_child(hr_link)
    hr_link.state_changed.connect(func(): status_changed.emit())
    hr_link.ready_changed.connect(_on_hr_ready)
    hr_link.hr_data.connect(_on_hr)
    hr_link.connect_to(manager, addr, dev_name)
    _log("Łączenie z pulsometrem: " + (dev_name if dev_name != "" else addr))


func disconnect_trainer() -> void:
    _want_trainer = false
    if trainer != null:
        trainer.disconnect_link()
        trainer.queue_free()
        trainer = null
    _power = 0
    status_changed.emit()


func disconnect_hr() -> void:
    if hr_link != null:
        hr_link.disconnect_link()
        hr_link.queue_free()
        hr_link = null
    _hr = 0
    status_changed.emit()


func _on_trainer_ready(is_ready: bool) -> void:
    if is_ready:
        Settings.data.last_trainer_addr = trainer.address
        Settings.data.last_trainer_name = trainer.device_name
        Settings.save_settings()
        _log("Trenażer gotowy: " + trainer.describe())
        Audio.play("connect")
    status_changed.emit()


func _on_hr_ready(is_ready: bool) -> void:
    if is_ready:
        Settings.data.last_hr_addr = hr_link.address
        Settings.data.last_hr_name = hr_link.device_name
        Settings.save_settings()
        _log("Pulsometr gotowy.")
    status_changed.emit()


## Automatyczne ponowne łączenie, gdy trenażer zniknął w trakcie jazdy + ponawianie ERG.
func _process(dt: float) -> void:
    _reconnect_t += dt
    if _reconnect_t >= 6.0:
        _reconnect_t = 0.0
        if _want_trainer and trainer != null and trainer.lost and not trainer.connecting and not trainer.connected and manager != null and not scanning:
            trainer.connect_to(manager, trainer.address, trainer.device_name)
    _resend_t += dt
    if _resend_t >= 5.0:
        _resend_t = 0.0
        if trainer != null:
            trainer.resend()


# ---------------------------------------------------------------- symulator
func set_sim_enabled(on: bool) -> void:
    if on and trainer != null:
        _log("Najpierw rozłącz prawdziwy trenażer, aby włączyć symulator.")
        return
    sim_enabled = on
    if not on:
        sim.active = false
        sim.target_power = -1
    _power = 0
    _cadence = 0.0
    _speed = 0.0
    status_changed.emit()


func sim_adjust(delta_w: int) -> void:
    if sim_enabled:
        sim.manual_power = clampi(sim.manual_power + delta_w, 0, 600)


func _on_sim_data(p: int, c: float, s: float, h: int) -> void:
    if sim_enabled:
        _power = p
        _cadence = c
        _speed = s
        _hr = h
        _t_data = Time.get_ticks_msec()
        _t_hr = _t_data
        data_updated.emit()


# ---------------------------------------------------------------- dane z BLE
func _on_bike_data(d: Dictionary) -> void:
    var p: int = int(d.get("power", _power))
    var c: float = float(d.get("cadence", _cadence))
    var s: float
    if d.has("speed_kmh"):
        s = float(d.speed_kmh)
    else:
        s = Physics.speed_kmh(p)         # trenażer nie podał prędkości - szacujemy z mocy
    _push(p, c, s, _hr, false)
    if d.has("hr") and hr_link == null and int(d.hr) > 0:
        _on_hr(int(d.hr))


func _on_hr(bpm: int) -> void:
    _hr = bpm
    _t_hr = Time.get_ticks_msec()
    data_updated.emit()


func _push(p: int, c: float, s: float, h: int, _from_sim: bool) -> void:
    _power = p
    _cadence = c
    _speed = s
    _hr = h if h > 0 else _hr
    _t_data = Time.get_ticks_msec()
    data_updated.emit()


# ---------------------------------------------------------------- odczyt (dla ekranów)
func mode() -> int:
    if sim_enabled:
        return Mode.SIM
    if trainer != null and trainer.is_ready:
        return Mode.BLE
    return Mode.NONE


func _fresh() -> bool:
    return Time.get_ticks_msec() - _t_data < STALE_MS


func get_power() -> int:
    return _power if _fresh() else 0


func get_cadence() -> float:
    return _cadence if _fresh() else 0.0


func get_speed_kmh() -> float:
    return _speed if _fresh() else 0.0


func get_hr() -> int:
    return _hr if Time.get_ticks_msec() - _t_hr < STALE_MS * 2 else 0


func supports_erg() -> bool:
    match mode():
        Mode.SIM: return true
        Mode.BLE: return trainer.erg_ready()
    return false


func trainer_label() -> String:
    match mode():
        Mode.SIM: return "SYMULATOR (dane syntetyczne)"
        Mode.BLE: return trainer.device_name if trainer.device_name != "" else trainer.address
    return "brak połączenia"


# ---------------------------------------------------------------- sterowanie jazdą
func ride_started(erg: bool) -> void:
    if sim_enabled:
        sim.active = true
        sim.target_power = -1
    _want_trainer = trainer != null or _want_trainer


func ride_paused(p: bool) -> void:
    if sim_enabled:
        sim.active = not p
    elif mode() == Mode.BLE:
        if p:
            trainer.pause_erg()
        else:
            trainer.resume_erg()


func ride_stopped() -> void:
    if sim_enabled:
        sim.active = false
        sim.target_power = -1
    elif trainer != null:
        trainer.stop_erg()


## ERG: ustaw docelową moc (W). Zwraca false, jeśli nie ma jak sterować oporem.
func set_target_power(watts: int) -> bool:
    match mode():
        Mode.SIM:
            sim.target_power = watts
            return true
        Mode.BLE:
            return trainer.set_target_power(watts)
    return false
