# Greenhill Farm — pierwszy rok z Anią

Test porównuje dwie strategie na 12 polach startowych. Każda farma zaczyna z 20 monetami i 20 porcjami paszy. Pierwszy siew obejmuje 6 pól pszenicy i 6 marchwi. Kolejne zasiewy to marchew, jeśli zdąży dojrzeć. Gracz podlewa uprawy, codziennie karmi i poi Anię, odbiera dostawy oraz pieniądze. Sprzedaż zaliczamy do dnia nadania po rozliczeniu przez handlarza następnego ranka.

| Sezon | Strategia | Sprzedaż | Nasiona | Pasza lub ziarno | Budowa | Zmiana | Saldo | Porcje na stanie |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| Wiosna | Zakup paszy | 726 | 108 | 98 | 0 | +520 | 540 | 12 |
| Wiosna | Żarna | 630 | 108 | 0 | 45 | +477 | 497 | 59 |
| Lato | Zakup paszy | 900 | 120 | 128 | 0 | +652 | 1192 | 16 |
| Lato | Żarna | 900 | 120 | 27 | 0 | +753 | 1250 | 17 |
| Jesień | Zakup paszy | 900 | 84 | 128 | 0 | +688 | 1880 | 4 |
| Jesień | Żarna | 900 | 84 | 81 | 0 | +735 | 1985 | 11 |
| Zima | Zakup paszy | 0 | 0 | 80 | 0 | −80 | 1800 | 0 |
| Zima | Żarna | 0 | 0 | 75 | 0 | −75 | 1910 | 1 |

Obie farmy zebrały po 486 marchewek i 48 jednostek pszenicy. Ania zjadła 237 porcji. Najniższe saldo wyniosło 8 monet. Żadna farma nie korzystała z pomocy.

Budowę żaren zlecono 8. dnia. Od 42. dnia saldo gospodarstwa z żarnami już nie spadało poniżej salda drugiej farmy. Termin zależy od wielkości zamówień. Farma z żarnami kupiła 61 jednostek ziarna i zmieliła łącznie 109. Druga sprzedała zbiory pszenicy za 96 monet i kupiła 217 porcji za 434 monety. Po odjęciu 183 monet za ziarno, 45 za żarna i 96 utraconego przychodu przewaga wyniosła 110 monet.

Zimą dorosła Ania potrzebuje 60 porcji przez 30 dni. Bez zapasów oznacza to 120 monet na paszę lub 90 na ziarno przy gotowych żarnach. W teście część zapasu pochodziła z jesieni. Przy planowaniu trzeba uwzględnić termin dostawy i czas mielenia.

## Zakres i powtarzanie

Symulacja pomija ruch, animacje i losowe choroby. Nie obejmuje innych zwierząt, nawożenia, piwnicy ani inwestycji poza żarnami. Wyniki opisują ten scenariusz przy obecnych cenach. Nie stanowią prognozy dla każdej farmy.

Test działa w ramach Tests/farm_regression.gd. W logach GitHub Actions wyszukaj ECONOMY. Test kontroluje codzienne rozliczenia, bilans paszy, opiekę nad Anią, pojemność plecaka, poprawność stanu zapisu i porównywalność zbiorów. Kwoty w tabeli opisują przebieg bazowy. Test pozwala na późniejszą zmianę cen.
