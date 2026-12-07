class_name BleLink
extends Node
## Jedno połączenie BLE (trenażer albo pulsometr) oparte o wtyczkę GDBLE 0.5.4.
## Obsługuje:
##  - FTMS (0x1826): Indoor Bike Data (moc, kadencja, prędkość, tętno), Control Point (ERG)
##  - Heart Rate (0x180D)
##  - Cycling Power (0x1818) - tylko odczyt mocy, BEZ sterowania oporem
## Niczego nie udaje: is_ready jest true dopiero, gdy urządzenie połączono i
## zasubskrybowano jego charakterystyki.

signal state_changed
signal ready_changed(is_ready: bool)
signal bike_data(d: Dictionary)
signal power_data(watts: int)
signal hr_data(bpm: int)
signal log(msg: String)

const FTMS_BIKE := "2ad2"       # Indoor Bike Data
const FTMS_CP := "2ad9"         # Fitness Machine Control Point
const FTMS_FEATURE := "2acc"    # Fitness Machine Feature
const HR_MEAS := "2a37"
const CPS_MEAS := "2a63"

var manager: Object = null      # BluetoothManager (GDBLE)
var device: Object = null       # BleDevice (GDBLE)
var address := ""
var device_name := ""
var status := "Rozłączony"
var connected := false
var is_ready := false
var has_ftms := false
var has_control_point := false
var erg_state := "unknown"      # "unknown" | "yes" | "no"
var control_ready := false      # czy trenażer przyznał nam kontrolę (Request Control OK)
var last_error := ""
var connecting := false         # trwa łączenie / konfiguracja
var lost := false               # połączenie zniknęło po tym, jak było gotowe
var _recover_count := 0
var _write_resp := true
var _got_data := false

var _chars: Dictionary = {}     # krótki uuid -> {service, uuid, props}
var _wanted_power := -1
var _control_pending := false
var _setup_running := false


# ---------------------------------------------------------------- połączenie
func connect_to(mgr: Object, addr: String, dev_name: String) -> void:
    manager = mgr
    address = addr
    device_name = dev_name
    connected = false
    is_ready = false
    connecting = true
    lost = false
    _recover_count = 0
    _write_resp = true
    _got_data = false
    control_ready = false
    has_ftms = false
    has_control_point = false
    erg_state = "unknown"
    _chars.clear()
    _set_status("Łączenie…")
    device = manager.connect_device(addr)
    if device == null:
        _set_status("Nie można połączyć (urządzenie nieznane - zeskanuj ponownie)")
        return
    _hook(device.connected, _on_connected)
    _hook(device.disconnected, _on_disconnected)
    _hook(device.connection_failed, _on_failed)
    _hook(device.services_discovered, _on_services)
    _hook(device.characteristic_notified, _on_notify)
    _hook(device.characteristic_read, _on_read)
    _hook(device.operation_failed, _on_op_failed)
    device.connect_async()


func disconnect_link() -> void:
    if manager != null and address != "":
        manager.disconnect_device(address)
    connected = false
    is_ready = false
    control_ready = false
    _set_status("Rozłączony")
    ready_changed.emit(false)


func _hook(sig: Signal, cb: Callable) -> void:
    if not sig.is_connected(cb):
        sig.connect(cb)


func _on_connected() -> void:
    connected = true
    log.emit("BLE: połączono z " + device_name)
    _set_status("Połączono, wykrywam usługi…")
    device.discover_services()


func _on_disconnected() -> void:
    lost = lost or is_ready
    connecting = false
    connected = false
    log.emit("BLE: rozłączono")
    is_ready = false
    control_ready = false
    _set_status("Rozłączony")
    ready_changed.emit(false)


func _on_failed(err: String) -> void:
    connecting = false
    connected = false
    is_ready = false
    last_error = err
    _set_status("Błąd połączenia: " + err)
    ready_changed.emit(false)


func _on_op_failed(op: String, err: String) -> void:
    last_error = "%s: %s" % [op, err]
    log.emit("BLE błąd: " + last_error)
    state_changed.emit()
    # Windows: "Obiekt został zamknięty" (0x80000013) = nieaktualny uchwyt GATT -> odśwież usługi
    if op.contains("write") and (err.contains("0x80000013") or err.contains("closed") or err.contains("zamkni")):
        _recover()


## Odświeża usługi GATT i subskrypcje po błędzie zapisu (maks. 3 próby).
func _recover() -> void:
    if _recover_count >= 3 or not connected or _setup_running:
        return
    _recover_count += 1
    if _recover_count >= 3:
        _write_resp = false          # ostatnia próba: zapis bez potwierdzenia
    log.emit("Odświeżam usługi GATT (próba %d/3)…" % _recover_count)
    control_ready = false
    _control_pending = false
    await get_tree().create_timer(1.0).timeout
    if connected:
        device.discover_services()


# ---------------------------------------------------------------- usługi
static func _short(u: String) -> String:
    var l := u.to_lower()
    if l.begins_with("0x"):
        l = l.substr(2)
    if l.length() == 36 and l.ends_with("-0000-1000-8000-00805f9b34fb"):
        return l.substr(4, 4)
    return l


func _on_services(services: Array) -> void:
    _chars.clear()
    for s in services:
        var su: String = UI.str_of(s.get("uuid"))
        for c in s.get("characteristics", []):
            var cu: String = UI.str_of(c.get("uuid"))
            _chars[_short(cu)] = {"service": su, "uuid": cu, "props": c.get("properties", {})}
    has_ftms = _chars.has(FTMS_BIKE)
    has_control_point = _chars.has(FTMS_CP)
    _run_setup()


## Subskrypcje robimy po kolei z krótkimi przerwami - niektóre trenażery gubią szybkie komendy.
func _run_setup() -> void:
    if _setup_running:
        return
    _setup_running = true
    if has_control_point:
        _subscribe(FTMS_CP)    # odpowiedzi Control Point przychodzą jako indication
        await get_tree().create_timer(0.4).timeout
    if has_ftms:
        _subscribe(FTMS_BIKE)
        await get_tree().create_timer(0.4).timeout
    if _chars.has(FTMS_FEATURE):
        _read(FTMS_FEATURE)
        await get_tree().create_timer(0.4).timeout
    if _chars.has(HR_MEAS):
        _subscribe(HR_MEAS)
        await get_tree().create_timer(0.4).timeout
    if not has_ftms and _chars.has(CPS_MEAS):
        _subscribe(CPS_MEAS)
    _setup_running = false
    connecting = false
    if not connected:
        return
    is_ready = has_ftms or _chars.has(CPS_MEAS) or _chars.has(HR_MEAS)
    if is_ready:
        _set_status(describe())
    else:
        _set_status("Połączono, ale urządzenie nie udostępnia FTMS / mocy / tętna")
    ready_changed.emit(is_ready)
    log.emit("BLE: konfiguracja gotowa - " + describe())
    if _wanted_power >= 0:
        set_target_power(_wanted_power)      # po odświeżeniu usług ponów ostatnie polecenie


func _subscribe(short: String) -> void:
    var c: Dictionary = _chars[short]
    device.subscribe_characteristic(c.service, c.uuid)


func _read(short: String) -> void:
    var c: Dictionary = _chars[short]
    device.read_characteristic(c.service, c.uuid)


func _write_cp(data: PackedByteArray) -> void:
    if not _chars.has(FTMS_CP):
        return
    var c: Dictionary = _chars[FTMS_CP]
    device.write_characteristic(c.service, c.uuid, data, _write_resp)


func describe() -> String:
    var parts: Array = []
    if has_ftms:
        parts.append("FTMS")
        match erg_state:
            "yes": parts.append("ERG: tak")
            "no": parts.append("ERG: NIE (brak sterowania mocą)")
            _: parts.append("ERG: nieznane" if has_control_point else "ERG: NIE (brak Control Point)")
    elif _chars.has(CPS_MEAS):
        parts.append("tylko pomiar mocy (bez ERG)")
    if _chars.has(HR_MEAS):
        parts.append("tętno")
    return "Połączony • " + " • ".join(parts)


func erg_ready() -> bool:
    return is_ready and has_control_point and erg_state != "no"


# ---------------------------------------------------------------- odbiór danych
func _on_notify(char_uuid: String, data: PackedByteArray) -> void:
    if not _got_data and _short(char_uuid) == FTMS_BIKE:
        _got_data = true
        log.emit("FTMS: pierwsze dane z trenażera (%d B)" % data.size())
    match _short(char_uuid):
        FTMS_BIKE:
            bike_data.emit(_parse_bike(data))
        FTMS_CP:
            _on_control_point(data)
        HR_MEAS:
            var bpm := _parse_hr(data)
            if bpm > 0:
                hr_data.emit(bpm)
        CPS_MEAS:
            if data.size() >= 4:
                power_data.emit(data.decode_s16(2))


func _on_read(char_uuid: String, data: PackedByteArray) -> void:
    if _short(char_uuid) == FTMS_FEATURE and data.size() >= 8:
        var target_features := data.decode_u32(4)
        # bit 3 = Power Target Setting Supported
        erg_state = "yes" if (target_features & (1 << 3)) != 0 else "no"
        if is_ready:
            _set_status(describe())
        state_changed.emit()


## Indoor Bike Data (0x2AD2). Pola występują w stałej kolejności zależnie od flag.
static func _parse_bike(d: PackedByteArray) -> Dictionary:
    var out := {}
    if d.size() < 2:
        return out
    var flags := d.decode_u16(0)
    var i := 2
    if (flags & 0x01) == 0:                        # prędkość chwilowa 0.01 km/h
        if i + 2 > d.size(): return out
        out["speed_kmh"] = d.decode_u16(i) * 0.01
        i += 2
    if (flags & 0x02) != 0: i += 2                 # prędkość średnia
    if (flags & 0x04) != 0:                        # kadencja chwilowa 0.5 rpm
        if i + 2 > d.size(): return out
        out["cadence"] = d.decode_u16(i) * 0.5
        i += 2
    if (flags & 0x08) != 0: i += 2                 # kadencja średnia
    if (flags & 0x10) != 0: i += 3                 # dystans całkowity (uint24)
    if (flags & 0x20) != 0: i += 2                 # poziom oporu
    if (flags & 0x40) != 0:                        # moc chwilowa (sint16, W)
        if i + 2 > d.size(): return out
        out["power"] = d.decode_s16(i)
        i += 2
    if (flags & 0x80) != 0: i += 2                 # moc średnia
    if (flags & 0x100) != 0: i += 5                # energia (2+2+1)
    if (flags & 0x200) != 0:                       # tętno
        if i + 1 > d.size(): return out
        out["hr"] = d[i]
        i += 1
    return out


static func _parse_hr(d: PackedByteArray) -> int:
    if d.size() < 2:
        return 0
    if (d[0] & 0x01) != 0 and d.size() >= 3:
        return d.decode_u16(1)
    return d[1]


# ---------------------------------------------------------------- sterowanie ERG
## Ustawia docelową moc. Zwraca false, gdy nie da się sterować (brak ERG).
func set_target_power(watts: int) -> bool:
    if not erg_ready():
        return false
    _wanted_power = clampi(watts, 0, 2000)
    if not control_ready:
        _request_control()
    else:
        _flush_wanted()
    return true


func resend() -> void:
    if control_ready:
        _flush_wanted()


func _flush_wanted() -> void:
    if _wanted_power < 0 or not control_ready:
        return
    var cmd := PackedByteArray([0x05, 0, 0])       # Set Target Power
    cmd.encode_s16(1, _wanted_power)
    _write_cp(cmd)


func _request_control() -> void:
    if _control_pending:
        return
    _control_pending = true
    _write_cp(PackedByteArray([0x00]))              # Request Control
    get_tree().create_timer(3.0).timeout.connect(func(): _control_pending = false)


func _on_control_point(d: PackedByteArray) -> void:
    if d.size() < 3 or d[0] != 0x80:
        return
    var req: int = d[1]
    var res: int = d[2]                              # 0x01 = sukces
    _recover_count = 0
    log.emit("ERG: odpowiedź trenażera na komendę 0x%02X = 0x%02X %s" % [req, res, "(OK)" if res == 1 else "(odmowa)"])
    if req == 0x00:
        _control_pending = false
        if res == 0x01:
            control_ready = true
            _write_cp(PackedByteArray([0x07]))       # Start or Resume
            await get_tree().create_timer(0.3).timeout
            _flush_wanted()
        else:
            control_ready = false
            last_error = "Trenażer odrzucił Request Control (kod %d)" % res
    elif req == 0x05:
        if res == 0x01:
            erg_state = "yes"
        elif res == 0x02:
            erg_state = "no"
        elif res == 0x05:                            # utracona kontrola - poproś ponownie
            control_ready = false
            _request_control()
        if is_ready:
            _set_status(describe())
    state_changed.emit()


func pause_erg() -> void:
    if control_ready:
        _write_cp(PackedByteArray([0x08, 0x02]))     # Stop or Pause: pause


func resume_erg() -> void:
    if control_ready:
        _write_cp(PackedByteArray([0x07]))
        await get_tree().create_timer(0.3).timeout
        _flush_wanted()


func stop_erg() -> void:
    if control_ready:
        _write_cp(PackedByteArray([0x08, 0x01]))     # Stop or Pause: stop
    control_ready = false
    _wanted_power = -1


func _set_status(s: String) -> void:
    status = s
    state_changed.emit()
