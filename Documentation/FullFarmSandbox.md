# Greenhill Farm — osobna farma testowa

Wersja Web Sandbox (flaga eksportu full_farm) jest publikowana pod /sandbox/ razem z normalną grą /godot/. Gałąź sandbox/full-farm wskazuje wdrożenie początkowe. Normalna gra nie ma aktywnego trybu testowego.

Nowa gra testowa: 100 000 G, wszystkie istniejące budynki i ulepszenia na maksymalnym poziomie, narzędzia poziomu 3, plecak poziomu 4, wszystkie meble, wszystkie rodzaje zwierząt (nie pełne zagrody), wszystkie dostępne pola przygotowane, próbki nasion, plonów i produktów oraz zapasy. Ania jest chroniona. Nie ma nieskończonych zasobów ani zmian cen, chorób, produkcji czy zasad rozrodu. Nowa gra testowa korzysta z istniejącego generatora i walidacji zapisów; Continue zachowuje postęp zamiast ponownie przyznawać wyposażenie.

Zapis user://greenhill-full-farm.save i jego trzy kopie są niezależne od user://greenhill.save. Nowa gra testowa nie nadpisuje zwykłej farmy. Testy obejmują stan początkowy, zgodność zapisu, ponowne wczytanie i niezmienność zwykłego zapisu.
