<div align="center">

# 🚴 PixelRide

**Wirtualna jazda na trenażerze w pixel-artowym świecie.**
Łączysz trenażer i pulsometr przez Bluetooth, jedziesz swobodnie albo realizujesz trening w trybie ERG.

![Godot](https://img.shields.io/badge/Godot-4.7-478CBF?logo=godotengine&logoColor=white)
![GDScript](https://img.shields.io/badge/GDScript-100%25-355570)
![Renderer](https://img.shields.io/badge/renderer-GL%20Compatibility-blue)
![Platform](https://img.shields.io/badge/platforma-Windows%20x64-0078D6?logo=windows&logoColor=white)
![Bluetooth](https://img.shields.io/badge/BLE-FTMS%20%7C%20HR%20%7C%20CPS-informational)

</div>

---

## Spis treści

- [O projekcie](#o-projekcie)
- [Funkcje](#funkcje)
- [Obsługiwany sprzęt](#obsługiwany-sprzęt)
- [Szybki start](#szybki-start)
- [Sterowanie](#sterowanie)
- [Tryb symulatora](#tryb-symulatora)
- [Treningi i format danych](#treningi-i-format-danych)
- [Architektura](#architektura)
- [Struktura projektu](#struktura-projektu)
- [Budowanie wersji Windows](#budowanie-wersji-windows)
- [Personalizacja grafiki](#personalizacja-grafiki)
- [Znane ograniczenia](#znane-ograniczenia)
- [Autor](#autor)

---

## O projekcie

**PixelRide** to lekka aplikacja/gra w **Godot 4.7** do jazdy na trenażerze rowerowym. Dane z urządzeń (moc, kadencja, prędkość, tętno) odczytywane są przez **Bluetooth Low Energy**, a rowerzysta na ekranie pedałuje i jedzie dokładnie tak szybko, jak Ty – klatka pedałowania zależy od kadencji, a obrót kół od prędkości, na tle wielowarstwowego tła z paralaksą.

Projekt nie udaje niczego, czego nie ma: stan połączenia jest raportowany dopiero wtedy, gdy urządzenie jest faktycznie połączone i zasubskrybowano jego charakterystyki, a dane syntetyczne z symulatora są zawsze wyraźnie oznaczone.

## Funkcje

| Moduł | Opis |
|---|---|
| **Freeride** | Swobodna jazda z HUD-em (prędkość, moc, kadencja, tętno, czas, dystans) i opcjonalnym wykresem mocy z ostatnich 3 minut. |
| **ERG** | Wykonywanie treningu blok po bloku – aplikacja wysyła docelową moc do trenażera. W trakcie można pominąć blok, skorygować czas bloku (±30 s) i intensywność (±5%). |
| **Edytor treningów** | Tworzenie, edycja, duplikowanie i usuwanie treningów, edycja bloków na wykresie (przeciąganie), **łączenie kilku treningów w jeden**. Treningi przykładowe dodawane są przy pierwszym uruchomieniu. |
| **Historia jazd** | Tabela wszystkich jazd (data, nazwa, czas, dystans, średnia/maks. moc, średnia kadencja i tętno) z podglądem szczegółów. |
| **Podsumowanie** | Karty ze statystykami i wykres mocy; w ERG dodatkowo procent ukończenia oraz zgodność z celem (*adherence*). |
| **Ustawienia** | FTP, jednostki (metryczne/imperialne), głośność muzyki i efektów, pełny ekran, styl rowerzysty, motyw tła, wykres mocy, automatyczne łączenie z ostatnimi urządzeniami. |
| **Połączenia BLE** | Skanowanie z listą urządzeń posortowaną po sile sygnału, osobne przypisanie trenażera i pulsometru, automatyczne ponowne łączenie po utracie sygnału. |

## Obsługiwany sprzęt

Komunikacja oparta jest na standardowych profilach Bluetooth, więc nie jest przywiązana do jednego producenta:

| Profil | UUID | Zastosowanie |
|---|---|---|
| **FTMS** – Indoor Bike Data | `0x1826` / `2AD2` | moc, kadencja, prędkość, tętno z trenażera |
| **FTMS** – Control Point | `2AD9` | sterowanie oporem w trybie **ERG** |
| **Heart Rate** | `0x180D` / `2A37` | pulsometr |
| **Cycling Power** | `0x1818` / `2A63` | odczyt mocy (**bez** sterowania oporem) |

> Urządzenia bez FTMS Control Point mogą być używane we Freeride i do pomiaru, ale ERG będzie dla nich niedostępny – interfejs jasno to sygnalizuje (*„BEZ sterowania oporem”*).

Obsługa BLE realizowana jest przez rozszerzenie **GDBLE 0.5.4** (Rust / GDExtension) dołączone w `addons/gdble/`.

## Szybki start

### Wymagania

- [Godot **4.7**](https://godotengine.org/download) (renderer *GL Compatibility*)
- **Windows x64** – do obsługi Bluetooth (patrz [Znane ograniczenia](#znane-ograniczenia))
- Trenażer z FTMS i/lub pulsometr BLE – **opcjonalnie**, można użyć [symulatora](#tryb-symulatora)

### Uruchomienie

```bash
git clone https://github.com/ad4rz/PixelRide---Virtual-Cycling.git
cd PixelRide---Virtual-Cycling
```

1. Otwórz Godot → **Import** → wskaż plik `project.godot`.
2. Uruchom projekt (**F5**) – scena startowa to `res://scenes/menu/menu.tscn`.
3. Wejdź w **Połączenie**, kliknij **Skanuj urządzenia**, zaznacz trenażer i wybierz **Użyj jako trenażer** (analogicznie pulsometr).
4. Wróć do menu i wybierz **Freeride** lub **ERG**.

Nie masz sprzętu? Włącz **Symulator** na ekranie połączenia.

## Sterowanie

| Klawisz | Akcja |
|---|---|
| `Spacja` / `P` | pauza / wznowienie jazdy |
| `Esc` | zakończenie jazdy (z potwierdzeniem) / powrót w menu |
| `↑` / `↓` | zmiana mocy symulatora o ±10 W *(tylko tryb symulacji)* |

Jazdy krótsze niż **10 sekund** nie są zapisywane w historii.

## Tryb symulatora

Symulator (`SimTrainer`) służy wyłącznie do testowania interfejsu bez sprzętu i jest całkowicie odseparowany od warstwy BLE. Generuje syntetyczną moc, kadencję i tętno z bezwładnością i niewielkim szumem; w ERG „trzyma” zadaną moc. Jazdy z symulatora są **oznaczane** w historii i podsumowaniu jako dane syntetyczne.

Prędkość wyliczana jest z mocy w modelu fizycznym (opór toczenia + opór powietrza, rozwiązywane bisekcją):

```
P = v · (Crr · m · g + ½ · ρ · CdA · v²) / η
```

| Parametr | Wartość |
|---|---|
| masa (rowerzysta + rower) | 85 kg |
| Crr | 0,004 |
| CdA | 0,36 m² |
| ρ | 1,2 kg/m³ |
| sprawność układu η | 0,97 |

Ten sam model służy jako zapas, gdy trenażer nie podaje prędkości.

## Treningi i format danych

Trening to zwykły słownik zapisywany jako JSON:

```json
{
  "id": "workout_1733580000_1234",
  "name": "Sweet Spot 3x8",
  "blocks": [
    { "type": "warmup",   "duration": 600, "mode": "ftp", "value": 55 },
    { "type": "interval", "duration": 480, "mode": "ftp", "value": 90 },
    { "type": "rest",     "duration": 240, "mode": "ftp", "value": 55 }
  ]
}
```

- **`type`**: `warmup` · `steady` · `interval` · `rest` · `cooldown`
- **`duration`**: czas bloku w sekundach
- **`mode`**: `watts` (wartość bezwzględna) lub `ftp` (procent FTP z ustawień)

Treningi przykładowe: *2 interwały (waty)*, *Sweet Spot 3x8*, *Wytrzymałość 45 min* oraz „klocki” do łączenia (rozgrzewka, interwały, wytrzymałość, schłodzenie).

**Lokalizacja danych użytkownika** (JSON w `user://`):

| Dane | Ścieżka |
|---|---|
| ustawienia | `user://settings.json` |
| treningi | `user://workouts/` |
| historia jazd | `user://history/` |

Na Windows: `%APPDATA%\Godot\app_userdata\Pixel Ride\` (przycisk w Ustawieniach otwiera ten folder).

## Architektura

Projekt opiera się na **autoloadach** (singletonach) oraz sceneryjnym podziale na ekrany:

| Autoload | Plik | Odpowiedzialność |
|---|---|---|
| `Settings` | `scripts/data/settings.gd` | ustawienia użytkownika, jednostki |
| `Storage` | `scripts/data/storage.gd` | zapis treningów i historii (JSON) |
| `App` | `scripts/data/app.gd` | nawigacja między scenami, stan przekazywany między ekranami |
| `Audio` | `scenes/audio/audio.tscn` | muzyka (menu/jazda) i efekty dźwiękowe |
| `Trainer` | `scripts/trainer/trainer_hub.gd` | **jedyny punkt dostępu do danych z urządzeń**: skan BLE, trenażer, pulsometr, symulator, ERG |

Przepływ danych podczas jazdy:

```
 Trenażer / Pulsometr ──BLE──▶ BleLink ─┐
                                        ├─▶ Trainer (hub) ─▶ RideScreen ─▶ HUD / RideView / RideRecorder
 SimTrainer (symulacja) ────────────────┘                        │
                                                                 └─▶ Storage ─▶ Podsumowanie / Historia
```

Kluczowe klasy:

- **`BleLink`** – pojedyncze połączenie BLE (FTMS / HR / CPS), `is_ready` ustawiane dopiero po subskrypcji charakterystyk.
- **`RideScreen`** – wspólna baza ekranów jazdy (HUD, pauza, rejestrowanie próbek co 1 s, zakończenie); dziedziczą po niej `Freeride` i `ERG`.
- **`WorkoutRunner`** – wykonuje trening blok po bloku i wylicza moc docelową.
- **`ScrollingWorld` / `Rider`** – tło z paralaksą oraz animowany rowerzysta zależny od kadencji i prędkości.

## Struktura projektu

```
PixelRide/
├── addons/gdble/          # rozszerzenie BLE (GDExtension, binaria wielu platform)
├── assets/
│   ├── backgrounds/       # warstwy tła (nieba, góry, drzewa, droga…)
│   ├── bikes/             # arkusz obrotu koła
│   ├── characters/        # arkusze pedałowania rowerzysty
│   ├── fonts/             # Pixelify Sans
│   └── ui/                # ikony statystyk i motyw interfejsu
├── scenes/                # ekrany: menu, connect, freeride, erg, editor,
│                          #         history, summary, settings + komponenty UI
├── scripts/
│   ├── data/              # Settings, Storage, App, RideRecorder
│   ├── freeride/          # RideScreen, Rider, ScrollingWorld, WorldThemes
│   ├── trainer/           # BleLink, TrainerHub, SimTrainer, Physics
│   ├── ui/                # HUD, wykresy, karty, narzędzia UI, Audio
│   └── workout/           # Workout, WorkoutRunner, SampleWorkouts
├── export_presets.cfg     # preset eksportu Windows Desktop
└── project.godot
```

## Budowanie wersji Windows

Repozytorium zawiera gotowy preset **Windows Desktop** (x86_64, `build/Pixel Ride.exe`).

1. Zainstaluj szablony eksportu Godot 4.7 (**Editor → Manage Export Templates**).
2. **Project → Export…** → preset *Windows Desktop* → **Export Project**.
3. Wynik trafi do katalogu `build/` – pamiętaj, aby obok pliku `.exe` zostały pliki `.pck` oraz biblioteka GDBLE (`gdble.windows.x86_64.dll`), jeśli nie używasz osadzonego PCK.

## Personalizacja grafiki

Grafika jest w pełni oparta o pliki PNG, więc łatwo ją podmienić:

- **Rowerzysta** – `assets/characters/rider_<styl>.png`: arkusz klatek pedałowania (kwadratowe klatki, kolejne kąty korby). Style zdefiniowane w `Rider.STYLES`.
- **Koło** – `assets/bikes/wheel.png`: arkusz obrotu (zakres 60°, 6 szprych).
- **Motyw tła** – folder `assets/backgrounds/<motyw>/` z warstwami: `sky`, `sun`, `stars`, `clouds`, `mountains_far`, `hills_mid`, `trees_far`, `trees_near`, `ground_far`, `ground_front`, `road`, `post`. Nowy motyw dopisz w `scripts/freeride/world_themes.gd`.
- **Dźwięki** – scena `audio.tscn` zawiera odtwarzacze: `MusicMenu`, `MusicRide`, `SfxClick`, `SfxTick`, `SfxGo`, `SfxFinish`, `SfxConnect`; przypisz do nich własne pliki w Inspectorze.

Skala grafiki: 1 piksel obrazu = 4 piksele ekranu, filtr tekstur ustawiony na *nearest*.

## Znane ograniczenia

- **Bluetooth działa na Windows x64.** Wtyczka GDBLE jest ładowana jako GDExtension; na innych systemach (lub bez folderu `addons/gdble`) aplikacja uruchomi się w trybie bez BLE, a dostępny będzie symulator.
- Projekt nie był jeszcze testowany z szerszą gamą trenażerów – zgłoszenia o kompatybilności są mile widziane.
- Z wbudowanych motywów tła w repozytorium dostarczone są grafiki motywu **Dzień**; motywy *Zachód słońca* i *Noc* są zdefiniowane w kodzie i wymagają dodania własnych plików PNG.
- Wersja mobilna nie jest obecnie wspierana.

## Autor

**Adrian Węglarz** – [@ad4rz](https://github.com/ad4rz)

---

<div align="center">
<sub>Zbudowano w Godot 4.7 · GDScript · GDBLE</sub>
</div>
