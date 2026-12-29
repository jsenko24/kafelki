<div align="center">

<img src="docs/img/logo.png" alt="Logo Kafelki" width="160">

# Kafelki

### 206 natywnych widżetów na pulpit Maca

Zegary, pogoda, kursy, Spotify, liczniki, minutniki i losowania.<br>
Prawdziwe widżety Apple: **Edytuj widżety → Kafelki → przeciągnij na pulpit**.

[![build](https://github.com/jsenko24/kafelki/actions/workflows/build.yml/badge.svg)](https://github.com/jsenko24/kafelki/actions/workflows/build.yml)
[![release](https://img.shields.io/github/v/release/jsenko24/kafelki?color=7c3aed)](https://github.com/jsenko24/kafelki/releases/latest)
![macOS 14+](https://img.shields.io/badge/macOS-14%2B-black?logo=apple)
![Swift](https://img.shields.io/badge/SwiftUI-WidgetKit-orange?logo=swift)
[![MIT](https://img.shields.io/badge/licencja-MIT-green)](LICENSE)

**[⬇️ Pobierz instalator](https://github.com/jsenko24/kafelki/releases/latest/download/Kafelki.pkg)** · **[🌐 Strona](https://jsenko24.github.io/kafelki/)**

<img src="docs/img/hero.png" alt="Widżety Kafelki" width="100%">

<sub>Obrazki to rendery widżetów na przykładowych danych.</sub>

</div>

## ✨ Co jest w środku

| Kategoria | Ile | Przykłady |
|---|---:|---|
| 🕐 Zegary | 25 | analogowy, binarny, słowny po polsku, miasta świata, beat |
| 📅 Data | 8 | kalendarz, numer tygodnia, faza Księżyca |
| 📊 Postęp | 11 | dzień, rok, dzień pracy, do wypłaty |
| ⏳ Odliczania | 23 | długi weekend, święta w Polsce, zmiana czasu |
| 💻 Mac | 10 | bateria, dysk, RAM, procesor, sieć |
| 🌦️ Pogoda | 26 | godzinowa, 5 dni, powietrze, „co ubrać”, polskie miasta |
| 💱 Kursy | 35 | waluty i złoto z NBP, krypto, przeliczniki |
| ✅ Liczniki | 21 | woda, kawa, pierogi, nastrój, wynik meczu |
| ⏱️ Minutniki | 15 | pomodoro, herbata, jajko, makaron, stoper |
| 🎲 Zabawa | 20 | kostka, „kto płaci”, „co zjeść”, przysłowie dnia |
| 🚀 Skróty | 10 | strony i foldery jednym kliknięciem |
| 🎵 Muzyka | 2 | sterowanie Spotify i sama okładka |

## 🖼️ Galeria

### Zegary i czas
<img src="docs/img/zegary.png" alt="Zegary" width="100%">

### Pogoda
<img src="docs/img/pogoda.png" alt="Pogoda" width="100%">

### Kursy
<img src="docs/img/pieniadze.png" alt="Kursy" width="100%">

### Liczniki, minutniki i zabawa
<img src="docs/img/zabawa.png" alt="Zabawa" width="100%">

## 📦 Instalacja

1. Pobierz [`Kafelki.pkg`](https://github.com/jsenko24/kafelki/releases/latest/download/Kafelki.pkg) i otwórz go.
2. Instalator nie jest podpisany przez Apple, więc macOS go zablokuje: wejdź w **Ustawienia systemowe → Prywatność i ochrona → Otwórz mimo to**. Potem klikaj **Dalej**, a aplikacja sama się zainstaluje i uruchomi.
3. Kliknij prawym na pulpicie → **Edytuj widżety** → wyszukaj **Kafelki**.
4. W ikonce w pasku menu wybierz miasto i włącz **Uruchamiaj przy logowaniu**.

Jeśli widżety nie pojawiają się na liście, zbuduj aplikację samodzielnie:

```sh
git clone https://github.com/jsenko24/kafelki.git
cd kafelki
./build.sh        # wymaga Xcode 16 lub nowszego
```

Sprawdzane na macOS 27. Starsze wersje (od 14) powinny działać, ale nie były testowane.

Wolisz bez instalatora? W [Releases](https://github.com/jsenko24/kafelki/releases/latest) jest też `Kafelki.zip`: rozpakuj i przenieś aplikację do **Programów**. Paczki budujesz sam przez `tools/release.sh`.

## 🔒 Prywatność

- Brak kont, kluczy API i analityki.
- Spotify: aplikacja rozmawia z programem na Twoim Macu (AppleScript) i pobiera okładkę z serwera Spotify.
- Z internetu pobierane są: pogoda i powietrze ([Open-Meteo](https://open-meteo.com), CC BY 4.0; wysyłane są tylko współrzędne miast z listy), kursy i złoto ([NBP](https://api.nbp.pl)), krypto (Coinbase).
- Dane o Macu i liczniki zostają na komputerze.

## 🛠️ Jak to działa

```mermaid
flowchart LR
  A[Aplikacja w pasku menu] -->|pogoda, kursy, Mac, Spotify| B[(pliki JSON)]
  B --> C[Widżety WidgetKit]
  C -->|przyciski Spotify| A
```

Nowy widżet to jeden wpis w [`Widget/Catalog.swift`](Widget/Catalog.swift). Potem `python3 tools/generate.py <liczba wpisów>` i `./build.sh`.

## ⚠️ Ograniczenia

- Minutniki nie dzwonią.
- macOS sam decyduje, jak często odświeżać widżety, więc dane mogą się spóźniać.
- Aplikacja musi działać, żeby odświeżać pogodę, kursy, dane o Macu i Spotify.

## 🗺️ W planach

- [ ] Widżety z linku
- [ ] Kreator własnych widżetów
- [ ] Podgląd konta bankowego (tylko odczyt)

---

<sub>Niezależny projekt, niezwiązany z Apple ani Spotify. Licencja [MIT](LICENSE).</sub>
