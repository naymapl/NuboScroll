<p align="center">
  <img src="docs/icon.png" width="128" alt="Ikona NuboScroll">
</p>

<h1 align="center">NuboScroll</h1>

<p align="center">
  <b>Płynne przewijanie rolką myszy na macOS.</b><br>
  Mała aplikacja w pasku menu, która zamienia skoki zwykłej rolki w gładki ruch.
</p>

<p align="center">
  <a href="https://github.com/naymapl/NuboScroll/releases/latest"><img src="https://img.shields.io/github/v/release/naymapl/NuboScroll?label=wersja&color=6b73fa" alt="Najnowsza wersja"></a>
  <img src="https://img.shields.io/badge/macOS-14%2B-000000?logo=apple&logoColor=white" alt="macOS 14+">
  <img src="https://img.shields.io/badge/Apple%20Silicon-M1%2B-555555" alt="Apple Silicon">
  <img src="https://img.shields.io/badge/Swift-SwiftUI-F05138?logo=swift&logoColor=white" alt="Swift i SwiftUI">
  <img src="https://img.shields.io/badge/j%C4%99zyk-PL%20%7C%20EN-38bdf8" alt="Polski i angielski">
  <a href="LICENSE"><img src="https://img.shields.io/badge/licencja-MIT-0a7ebf" alt="Licencja MIT"></a>
</p>

<p align="center">
  <a href="https://github.com/naymapl/NuboScroll/releases/latest"><b>⬇︎ Pobierz NuboScroll dla macOS</b></a>
  &nbsp;·&nbsp;
  <a href="#instalacja">Instalacja</a>
  &nbsp;·&nbsp;
  <a href="#english">English</a>
</p>

![Okno ustawień NuboScroll z wykresem ruchu, suwakami i listą wyjątków](docs/screenshot.png)

## Co robi

- **Dopasowuje się do ręki.** Wolny obrót daje mały, dokładny krok, a szybkie zakręcenie dłuższy ślizg.
- **Hamuje od razu.** Ruch rolką w przeciwną stronę natychmiast zatrzymuje ślizg.
- **Dwa suwaki:** szybkość i płynność, do tego trzy gotowe ustawienia i miejsce do wypróbowania.
- **Kierunek rolki** niezależny od gładzika: naturalny albo tradycyjny. Na początku taki jak w systemie.
- **Wyjątki.** W wybranych aplikacjach, np. w grach, rolka działa po staremu.
- **Klawisze.** Przytrzymany <kbd>⌥ Option</kbd> przywraca zwykłą rolkę, a <kbd>⇧ Shift</kbd> przewija w bok.
- **Gładzik i Magic Mouse** działają bez zmian.
- **Aktualizacje** z GitHuba, instalowane dopiero po Twojej zgodzie.
- **Po polsku i angielsku.** Język wybiera się sam według ustawień systemu.

## Instalacja

1. Pobierz **`NuboScroll.zip`** z [najnowszego wydania](https://github.com/naymapl/NuboScroll/releases/latest) i rozpakuj go.
2. Przenieś **`NuboScroll.app`** do folderu **Aplikacje** i uruchom.
3. Aplikacja nie jest notaryzowana przez Apple, więc macOS najpierw ją zablokuje. Otwórz **Ustawienia systemowe → Prywatność i ochrona** i kliknij **Otwórz mimo to**.
4. Nadaj zgodę na zmianę działania rolki:
   - **macOS 27.3 i nowsze:** Prywatność i ochrona → **Obejście ochrony systemowej i aplikacji** → **+** → NuboScroll. Kliknij szary przycisk po lewej (nie wybór pojedynczych aplikacji), potem **OK** przy każdej pozycji i przycisk na dole.
   - **Starsze wersje:** Prywatność i ochrona → **Dostępność** → włącz NuboScroll.

**Wymagania:** macOS 14 lub nowszy, Mac z procesorem Apple. Aplikacja była sprawdzana na macOS 27.3.

## Prywatność

Zgoda systemu jest szeroka, bo macOS nie ma węższej, która pozwala zmieniać działanie rolki. NuboScroll odbiera tylko zdarzenia przewijania. Nie widzi klawiatury i niczego nie zbiera. Gdy są ustawione wyjątki, sprawdza też, która aplikacja jest pod kursorem.

Jedyne połączenie z siecią to sprawdzanie i pobieranie aktualizacji z GitHuba. Automatyczne sprawdzanie (raz dziennie) można wyłączyć. Aktualizacja jest instalowana tylko wtedy, gdy zgadza się suma SHA-256 i podpis autora.

## Budowanie ze źródeł

Wymaga Xcode 15 lub nowszego.

```bash
git clone https://github.com/naymapl/NuboScroll.git
cd NuboScroll
swift test
./scripts/build.sh --install
```

Bez certyfikatu autora aplikacja dostaje podpis tymczasowy. Po każdej przebudowie trzeba wtedy ponownie nadać zgodę, a wbudowane aktualizacje nie zadziałają.

```
Sources/
├── ScrollCore/   # matematyka ruchu, bez zależności od systemu
├── UpdateCore/   # sprawdzanie i podmiana aktualizacji
└── NuboScroll/   # przechwytywanie rolki, menu i okno
```

## English

**NuboScroll** is a small macOS menu bar app that turns stepped mouse wheel scrolling into smooth motion.

![NuboScroll settings window with a motion chart, sliders and a list of exceptions](docs/screenshot-en.png)

- Slow turns move in small, precise steps; a fast spin glides further. Turning the wheel back stops the glide at once.
- Speed and smoothness sliders, three presets and a place to try them.
- Wheel direction separate from the trackpad: natural or traditional. It follows the system setting until you change it.
- Exceptions for apps that should keep the regular wheel, such as games.
- Hold <kbd>⌥ Option</kbd> for the regular wheel, <kbd>⇧ Shift</kbd> to scroll sideways. Trackpads and Magic Mouse are left alone.
- No data collection. The only network use is checking GitHub for updates, which you can turn off.

**Install:** download `NuboScroll.zip` from the [latest release](https://github.com/naymapl/NuboScroll/releases/latest), move the app to Applications and open it. It is not notarized, so macOS blocks it at first: go to **System Settings → Privacy & Security** and click **Open Anyway**. Then grant access:

- **macOS 27.3 and later:** Privacy & Security → **System & App Protection Override** → **+** → NuboScroll → **Override System Protections** (not Choose Apps), then **OK** beside each item and the button at the bottom.
- **Earlier versions:** Privacy & Security → **Accessibility** → turn on NuboScroll.

Requires macOS 14 or later on Apple silicon. Tested on macOS 27.3. The app follows your system language: Polish or English.

## Licencja

[MIT](LICENSE)
