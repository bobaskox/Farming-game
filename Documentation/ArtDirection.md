# Greenhill Farm — Cozy Low Poly × Stylized Fantasy

![Zatwierdzona wizualizacja farmy niziołków](GreenhillStyle.webp)

To wzorzec artystyczny całej gry. Układ budynków, liczba zwierząt i plony na ilustracji są przykładowe. Zachowujemy odrębny charakter regionów i czytelność obiektów na małym ekranie.

## Zasady dla kolejnych modeli

- Najpierw sylwetka widoczna z kamery gracza. Stosuj proste bryły, ścięte krawędzie, nieregularne płaszczyzny i wyraźne różnice proporcji ras.
- Drewno w ciepłych brązach z oszczędnym rysunkiem słojów. Kamień w odcieniach miodu i piasku. Malowane detale skupiaj wokół wejść i miejsc interakcji.
- Zieleń od chłodnych cieni po żółtozielone liście. Zmieniaj paletę z porami roku. Zachowaj łagodny świt i czytelność tekstu.
- Staw w odcieniach turkusu. Stosuj małe grupy refleksów i czytelne brzegi. Pozostawiaj wolne pasy ruchu na ścieżkach i wokół grządek.
- W Halfling Hills powtarzaj motyw złotego liścia, drewna, mosiądzu, fioletowych kwiatów i dachów z darni. Na pozostałych mapach dopasuj ornamenty do kultury mieszkańców.
- Sprawdzaj sylwetki w ruchu i z podstawowej kamery na ekranach pionowych i poziomych. Dekoracje nie mogą zmieniać kolizji, przesłaniać zwierząt ani sugerować dostępności zablokowanych funkcji.
- Współdziel siatki i tekstury, grupuj drobne elementy i sprawdzaj widok po zmianie sezonu. Testy market_human i market_hills mierzą czas symulacji podczas spaceru obok straganu i stawu. Pomiar GPU i płynności wymaga osobnego sprawdzenia na urządzeniu.

## Wariant A — subtelny styl malarski (zatwierdzony 16.12.2026)

- Zachowujemy geometrię low poly, istniejące palety sezonowe, sylwetki i czytelność obiektów interaktywnych. Nie stosujemy rozmycia ani pełnoekranowego filtra. Subtelna akwarela na materiałach jest rozwinięciem wariantu A.
- Cztery współdzielone, deterministyczne tekstury 64 × 64 z mipmapami: trawa/liście, ziemia, drewno, dach. Ślady pędzla mają miękkie brzegi, są miejscami nieregularne i zgodne z kierunkiem materiału. Ścieżki mają ciągłe UV, drzewa proceduralne i sad korzystają z tekstury trawy/liści. Importowane modele Kenney pozostają bez przeróbek; owoce, zwierzęta i HUD bez nowej faktury.
- Parametry intensywności i rozmiar śladów są odwracalnym wyborem technicznym na podstawie zaakceptowanego wariantu A. Brak zmian zapisów, ekonomii, sterowania i kolizji. Testy: check_painterly w full_farm, istniejący orchard_access i pozostałe scenariusze release_performance; testy Chromium oraz porównanie obrazów na rzeczywistym telefonie przed akceptacją artystyczną. Headless mierzy CPU, nie GPU.

## Rozwinięcie A — lekka akwarela na materiałach

- W czterech istniejących teksturach wypalamy łagodne plamy pigmentu, delikatne ciepło/chłód, ślady rozprowadzenia wodą i drobną ziarnistość. Tekstury zachowują 64 × 64, mipmapy i pełną nieprzezroczystość. Nie dodajemy shaderów, przebiegów renderowania, węzłów ani tekstur. Palety sezonowe, sylwetki low poly, modele importowane, zwierzęta, owoce i HUD pozostają bez zmian. Efekt współdzielony przez oba gospodarstwa i sandbox.
- check_painterly sprawdza deterministyczność, różnicę względem samego pędzla, subtelność chromatyczną, nieprzezroczystość i ciągłość. market_human i market_hills zachowują identyczny pomiar i sprawdzają rozmiar oraz ponowne używanie wszystkich czterech tekstur. Testy CI wymagane przed publikacją; ocena artystyczna i GPU na fizycznym telefonie nadal konieczne.

## Rozwinięcie A2 — widoczna akwarela z kamery gry

- Po uwadze gracza zwiększono kontrast pigmentu i rozmiar plam. Trawa ma skalę UV 8 zamiast 22, ścieżki powtarzają teksturę co 2,8 zamiast 1,7 jednostki. Większe plamy na liściach, drewnie, dachach i wybranych zewnętrznych ścianach domu korzystają z tych samych czterech tekstur 64 × 64. Delikatnie jaśniejsze zielenie i wypełnienie światłem w dzień; zachowane parametry świtu, zmierzchu, układ, kolizje i zapisy. Bez dodatkowych shaderów i przebiegów renderowania. Importowane modele, zwierzęta i HUD bez zmian.
- check_painterly sprawdza mocniejszy kontrast także po uśrednieniu bloków 8 × 8, ograniczenie nasycenia, ciągłość i współdzielenie materiałów. market_human/market_hills sprawdzają niezmienność materiału ziemi podczas identycznego pomiaru. Zmiana zakresu testu barw wynika z zatwierdzonego wzmocnienia efektu, nie zmienia limitów wydajności. Wymagane CI i ocena na fizycznym telefonie.

## Rozwinięcie A3 — ilustrowany krajobraz

- Zamiast kolejnego zwiększania kontrastu mikrostruktury zastosowano jedną statyczną siatkę 32 × 32 pól (1089 wierzchołków, 2048 trójkątów) zamiast płaskiej górnej powierzchni bryły farmy. Pigment chłodnej zieleni, ochry i żółtozielonych plam zapisany w kolorach wierzchołków i interpolowany przez renderer; wspólny wzór w przestrzeni świata na zboczach. Bez kolizji, nowego przebiegu, dodatkowego światła ani tekstury. Siatka współdzielona przy przebudowie świata. Wysokość płaskiego terenu niezmieniona.
- Ścieżki mają większe plamy ochry i jasnego piasku w istniejących wierzchołkach. Korony proceduralne i drzewa w sadzie korzystają z jednej siatki korony z interpolowanymi plamami pigmentu; importowane modele Kenney pozostają bez zmian. Palety sezonowe zachowane z jaśniejszym tłem trawy. Testy sprawdzają rzeczywiste dane geometrii i kolorów, ciągłość zboczy, limit 1089 wierzchołków i ponowne używanie siatki podczas tego samego pomiaru market_human/market_hills. Ocena artystyczna na telefonie po publikacji.
