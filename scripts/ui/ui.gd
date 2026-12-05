class_name UI
extends RefCounted
## Stałe kolory (te same co w theme.tres) oraz małe pomocniki dla okien dialogowych i danych z BLE.
## Wygląd kontrolek definiuje motyw res://assets/ui/theme.tres, a ekrany są scenami zrobionymi w edytorze.

const BG := Color("12141f")
const PANEL := Color("1c2033")
const ACCENT := Color("ffcc33")
const TEXT := Color("f2f4ff")
const DIM := Color("8a93b8")
const GOOD := Color("3ddc84")
const WARN := Color("ffb02e")
const BAD := Color("ff5a5f")


## Pokazuje okno potwierdzenia (węzeł ConfirmationDialog ze sceny) z podanym tekstem.
static func ask(d: ConfirmationDialog, text: String, on_ok: Callable, ok_text: String = "Tak", cancel_text: String = "Anuluj") -> void:
    d.dialog_text = text
    d.ok_button_text = ok_text
    d.cancel_button_text = cancel_text
    for c in d.confirmed.get_connections():
        d.confirmed.disconnect(c.callable)
    d.confirmed.connect(on_ok, CONNECT_ONE_SHOT)
    d.popup_centered(Vector2i(520, 160))


## Pokazuje okno z informacją (węzeł AcceptDialog ze sceny).
static func say(d: AcceptDialog, text: String) -> void:
    d.dialog_text = text
    d.popup_centered(Vector2i(520, 160))


## Bezpieczne konwersje wartości z BLE (mogą być null albo innego typu).
static func str_of(v: Variant) -> String:
    return "" if v == null else str(v)


static func int_of(v: Variant, def: int = 0) -> int:
    return def if v == null else int(v)
