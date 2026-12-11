# Greenhill Farm — polityka zasobów CC0 (audyt 2026-12-11)

## Decyzja
Publiczny katalog i import zasobów do gry: tylko CC0 1.0, potwierdzone dla konkretnej wersji źródłowej. Nie kupujemy płatnych wariantów. Sam fakt, że plik jest darmowy albo ma zezwolenie na użycie komercyjne, nie wystarcza do jego redystrybucji w katalogu.

Wykluczono rekomendację Characters – Fantasy Races (QAL). QAL zezwala na komercyjne wykorzystanie w produkcie, lecz zabrania redystrybucji samych zasobów. Pliki tej paczki nie były importowane. Studio lokalnego podglądu nie publikuje plików użytkownika. Nie używać go jako importera do produkcyjnej biblioteki.

## Źródła zatwierdzone
- Kenney: https://kenney.nl/support — CC0; licencje i SHA-256 konkretnych archiwów w importerach.
- Quaternius: https://quaternius.com/packs/ultimateanimatedanimals.html i https://opengameart.org/content/lowpoly-animated-farm-animal-pack — CC0, archiwum i przypięte pliki GLB.
- Holizna: https://opengameart.org/content/quiet-village-collection
- isaiah658: https://opengameart.org/content/ambient-bird-sounds
- Spring Spring: https://opengameart.org/content/birds-and-wind-ambient-birds-wind-and-synth
- TinyWorlds: https://opengameart.org/content/different-steps-on-wood-stone-leaves-gravel-and-mud
- Poly Haven: https://polyhaven.com/license — CC0; API https://polyhaven.com/our-api, oznaczenie źródła i unikalny User-Agent.
- ambientCG: https://docs.ambientcg.com/license/ — CC0.

CC0: https://creativecommons.org/publicdomain/zero/1.0/
QAL: https://quaternius.com/license.html

## Paczki CC0 rozważane w przyszłości — niezaimportowane
Poniższe strony autora oznaczają paczki jako CC0, ale nie są dowodem pobrania ani zbadania konkretnego archiwum. Można wykorzystać darmowe warianty po weryfikacji plików.
- https://quaternius.com/packs/ultimatedanimatedcharacter
- https://quaternius.com/packs/universalbasecharacters.html
- https://quaternius.com/packs/modularcharacteroutfitsfantasy.html
- https://quaternius.com/packs/universalanimationlibrary.html
- https://quaternius.com/packs/universalanimationlibrary2.html
- https://quaternius.com/packs/medievalvillagemegakit.html
- https://quaternius.com/packs/fantasypropsmegakit.html
- https://quaternius.com/packs/medievalvillage.html
- https://kenney.nl/assets/furniture-kit

## Wyniki techniczne przed audytem
Publiczna wersja przed poprawkami: 715 modeli + 236 dźwięków = 951 zasobów. Kompilacja UI: 3510 grafik i 11 czcionek; VFX: 629 grafik; niezależny test audio: 254 nagrania (18 nowych), PASS. Nie są to liczby opublikowanej wersji rozszerzonej.
Blokery: czcionka kenpixel.ttf odrzucona przez Chromium, importer Poly Haven KeyError: diff. Nie należy utożsamiać zgodności licencyjnej z poprawnością techniczną.
Źródłowe drzewa Git main i audytowanej gałęzi nie zawierały zapisanych plików modeli, audio, obrazów, czcionek ani ZIP; import następuje w CI.
  
## Kontrola publikacji
Tools/audit_cc0.py sprawdza zamkniętą listę źródeł i autorów, deklarację CC0, identyfikatory, istnienie plików, ścieżki, zgodność katalogów, dowody licencji i katalogi paczek. Publikacja wymaga pomyślnego audytu oraz testów. Raport maszynowy: library/license-audit.json po udanym audycie.
Kod silnika i bibliotek technicznych (np. Godot, Three.js, model-viewer) ma odrębne licencje oprogramowania; nie należy ich traktować jako zasoby graficzne CC0 ani usuwać ich informacji licencyjnych. Audyt katalogu nie zastępuje odrębnej kontroli praw do znaków towarowych i nazw gry przed sprzedażą.
