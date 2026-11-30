# OprirePC.bat - versiunea v27

> **Descarca:** [oprire-pc-v27.zip](https://github.com/MikeyRo96/mcbot/archive/refs/tags/oprire-pc-v27.zip)
> Click dreapta pe arhiva -> **Extract All** -> **Extract**. In folderul extras e `OprirePC.bat`.
>
> **Instalare = dublu-click pe `OprirePC.bat`, apoi `Da` la fereastra albastra. Atat.**
> La prima deschidere se instaleaza singur (ai 8 secunde sa anulezi cu tasta `A`, daca vrei).
> Dupa instalare apare meniul, daca vrei sa testezi (`2`), sa anulezi (`5`) sau sa-l scoti (`6`).
>
> Daca Windows zice "Windows a protejat PC-ul" sau "Open File - Security Warning":
> **Mai multe informatii -> Ruleaza oricum** / **Run**. E normal pentru oricare fisier descarcat de pe internet.

Un singur fisier. Dublu-click, **Da** la fereastra albastra, si se instaleaza singur. Meniul apare dupa.

---

## CE FACE, PE SCURT - 3 reguli

| # | Cand | Se opreste? |
|---|---|---|
| **1** | **E ora 02:00 noaptea** | **DA**, cu 2 exceptii: daca ai atins calculatorul in ultimele 10 minute (lucrezi/citesti) sau daca ruleaza un film |
| **2** | **2 ore fara sa atingi nimic** | **DA**, chiar daca ruleaza muzica sau un joc. **3 ore** daca ruleaza un film |
| **3** | **30 min fara sa atingi nimic** | **DOAR** daca nu se aude nimic, nu reda nimic, nu lucreaza nimic si nu descarca nimic |

### De ce filmul e tratat altfel decat muzica

Un film tine cam 2 ore. Cu regula de 2 ore, ti-ar fi taiat calculatorul exact
la finalul filmului. De asta:

- **film** (video care chiar avanseaza) -> limita de **3 ore** si regula orei fixe il lasa in pace
- **muzica** (doar sunet, fara imagine) -> limita de **2 ore**
- daca adormi cu filmul pornit, calculatorul se opreste oricum la 3 ore

Cum le deosebeste: Windows-ul spune pt. fiecare aplicatie ce reda (Chrome, VLC,
Spotify, Netflix) si **ce tip** de media e (muzica / video) si **la ce minut** e.
Daca tipul e "video", e film. Daca e pe pauza, nu e film.

**YouTube / Netflix / Prime Video in browser** - aici e partea delicata, pentru ca
nu am cum sa vad ce e pe ecran. Regula e: daca in browser ruleaza ceva si aplicatia
NU spune clar ca e muzica, il tratez ca pe un film. Adica:

| Unde ruleaza | Tratat ca |
|---|---|
| YouTube, Netflix, Prime, orice video in browser | **film** (3 ore) |
| VLC, mpv, PotPlayer, MPC | **film** (3 ore) |
| Spotify, Winamp, foobar2000 (aplicatie de muzica) | **muzica** (2 ore) |
| Muzica tot in browser (YouTube Music etc.) | **film** (3 ore) - nu pot sa stiu ca nu e video |

Consecinta: daca asculti muzica in browser si pleci, calculatorul sta 3 ore in loc
de 2. E un consum de ~0,3 kWh in plus, dar in schimb nu-ti taie niciun film.

### Exemplu concret

| Situatia | Se opreste |
|---|---|
| Muzica pornita, tu plecat | la **2 ore** |
| Film pornit, te uiti | nu te intrerupe (pana la 3 ore) |
| Film pornit, ai adormit | la **3 ore** |
| Nimic pornit, tu plecat | la **30 min** |
| Lucrezi in Claude la 02:00 | nu te intrerupe (ai atins tastele sub 10 min) |
| Esti plecat si e 02:00 | **da**, la 02:00 |
| Pleci 20 de minute si revii | nu se intampla nimic |

## Cat te costa, de fapt, un PC care sta 24/7

| Consum la treaz | kWh / zi | kWh / luna | Lei / luna (la 1,3 lei/kWh) |
|---|---|---|---|
| 60 W (desktop simplu) | 1,44 | ~44 | ~57 lei |
| 80 W (desktop obisnuit) | 1,92 | ~58 | ~75 lei |
| 120 W (PC de gaming cu placa video) | 2,88 | ~87 | ~113 lei |

**Doua PC-uri care stau 24/7 = intre 110 si 225 lei pe luna.** Toti banii asta se duc
pe nimic, pentru ca nimeni nu e la calculator.

Cu scriptul, daca il folositi de fapt ~5 ore pe zi in loc de 24:

| Consum la treaz | kWh / luna | Lei / luna | **Economie / luna** |
|---|---|---|---|
| 60 W | ~9 | ~12 lei | **~45 lei** |
| 80 W | ~12 | ~16 lei | **~59 lei** |
| 120 W | ~18 | ~24 lei | **~89 lei** |

Pe doua PC-uri: **intre 90 si 180 lei pe luna**, adica **1000-2000 de lei pe an**.

### De ce am 2 straturi de protectie, nu unul singur

1. **oprirea la 02:00 noaptea** - salveaza toata noaptea
2. **oprirea la 30 min / 2 ore / 3 ore fara tine** - salveaza fiecare zi in care plecati

**Somnul Windows e OPRIT de script (pe alimentare):** calculatorul trebuie oprit
DE TOT, nu adormit. Daca Windows ar adormi la 30 min, ar adormi inainte sa apuce
scriptul sa opreasca - si PC-ul ar sta pe somn in loc sa se stinga. La dezinstalare
somnul revine la setarea de dinainte. Pe baterie (laptop) nu se atinge.

**Corectat in v27:** v23-v26 puneau somnul la 30 min "ca plasa de siguranta" - si
exact aia facea ca PC-ul sa adoarma in loc sa se opreasca de tot.

Verifica in **2 - TESTEAZA** la liniile `somn Windows` si `monitoare`. `somn Windows`
trebuie sa scrie `OPRIT (bine)`. Daca scrie un numar de minute, apasa `1` (INSTALEAZA).

**Si monitoarele:** patru monitoare aprinse non-stop consuma ~100 W, adica ~2 kWh
pe zi, ~72 kWh pe luna. Daca setarea Windows era "never", scriptul o pune acum la
`$cfgMonitorMin` minute.

### Cat costa, de fapt, diferenta dintre 2 ore si 3 ore

Un desktop lasat degeaza consuma cam **80 W**. Deci:

| Situatia | Consum in plus | Cost (la ~1,3 lei/kWh) |
|---|---|---|
| 3 ore in loc de 2 ore, o noapte | 0,08 kWh | **~10 bani** |
| Se intampla de 10 ori pe luna | 0,8 kWh | **~1 leu** |

Adica diferenta dintre 2 si 3 ore **nu se simte deloc la factura**. Banii adevarati
sunt in celelalte doua reguli: oprirea la **02:00** (salveaza toata noaptea, ~0,6 kWh)
si regula de **30 de minute** (salveaza fiecare zi in care pleci si uiti PC-ul pornit,
~0,6 kWh). Regula filmului e aleasa pe confort, nu pe bani.

De ce 3 ore si nu 2: un film inceput la ora 20:00, fara sa misti mouse-ul deloc,
ar fi taiat exact la 22:00 - adica exact la final. Iar filmele lungi (Inelul
Bilantului versiunea extinsa: 4h12m, Oppenheimer: 3h) ar fi taiate in mijloc.

**Important:** cronometrul NU e de la inceputul filmului, ci de la ultima data cand
ai atins mouse-ul. La un film normal atingi mouse-ul des (pauza, volum, subtitrare),
deci cronometrul o ia de la zero de fiecare data. Limita conteaza doar daca stai
complet nemiscat in fata ecranului - de exemplu daca adormi cu filmul pornit.

Inainte sa opreasca

Apare intotdeauna o fereastra: *"Calculatorul se va OPRI in 45 secunde"* cu buton
**ANULEAZA** si cu **sunet**, ca sa o auzi chiar daca te uiti in alt monitor.
Apesi si nu se mai opreste. Merge si daca doar misti mouse-ul.
Intai incearca bland (aplicatiile salveaza), abia daca ceva blocheaza forteaza.

---

## Setari

Toate sunt la inceputul partii de PowerShell:

```
$cfgIdleMin    = 30       # regula 3: minute fara sa atingi nimic
$cfgMaxOre     = 2        # regula 2: ore fara sa atingi nimic (muzica, joc etc.)
$cfgMaxOreFilm = 3        # regula 2 cand ruleaza un FILM
$cfgOraOprire  = '02:00'  # regula 1: ora fixa de oprire
$cfgOraIdleMin = 10       # regula 1: daca ai atins calculatorul in ultimele atatea minute, esti acolo
$cfgFereastra  = 60       # minute de ragaz daca PC-ul era stins/adormit la ora fixa
$cfgAtingeSomn = $true    # OPRESC somnul Windows pe alimentare, ca sa opresc PC-ul de tot (nu sa adoarma)
$cfgMonitorMin = 10       # dupa atatea minute fara tine se sting monitoarele
$cfgAtingeMonitor = $true # pune $false daca NU vrei sa modific setarea monitoarelor
$cfgAvertizare = 45       # secunde de fereastra cu ANULEAZA
$cfgSunetPrag  = 0.008    # prag audio
$cfgNetMinMB   = 2.5      # MB primiti in 5 secunde = "descarca"
$cfgCpuPrag    = 35       # procent din toate nucleele
```

**Daca modifici ceva in partea de PowerShell, schimba si `$cfgVersiune = 'v26'`.**
Batch-ul rescrie `oprire.ps1` doar cand versiunea difera, altfel foloseste fisierul
deja extras (ca meniul sa nu astepte 1 secunda la fiecare ecran).

Jurnal: `%LOCALAPPDATA%\OprireNou\oprire.log` - scrie o linie la fiecare rulare.

---

## Auditul casei - unde se duc banii, de fapt

Numerele de mai jos sunt estimari pentru o luna (30 de zile), la **1,3 lei/kWh**.
Pune pretul tau de pe factura ca sa obtii valorile exacte.

| Aparat | Putere | Ore/zi | kWh/luna | Lei/luna | Se poate? |
|---|---|---|---|---|---|
| **2 PC-uri lasate 24/7** (80 W fiecare) | 160 W | 24 | ~115 | **~150 lei** | DA - scriptul |
| **4 monitoare aprinse 24/7** (25 W fiecare) | 100 W | 24 | ~72 | **~94 lei** | DA - scriptul |
| **10 becuri vechi** (60 W, aprinse 4 h) | 600 W | 4 | ~72 | **~94 lei** | DA - treci pe LED |
| **2 televizoare plasma** (200 W, 4 h/zi) | 400 W | 4 | ~48 | **~62 lei** | partial - stingete |
| **Frigider** | 40 W mediu | 24 | ~29 | **~38 lei** | NU - e necesar |
| **Lada frigorifica** | 40 W mediu | 24 | ~29 | **~38 lei** | NU - e necesara |
| **Telefoane + incarcatoare** | ~5 W | 24 | ~4 | **~5 lei** | nu merita efortul |
| **TOTAL** | | | **~370 kWh** | **~480 lei** | |

### Cele 3 lucruri care conteaza, in ordine

**1. PC-urile si monitoarele (cel mai mult, ~244 lei/luna).** Asta rezolva scriptul.
Daca le folositi de fapt ~5 ore pe zi in loc de 24, consumul scade de la ~187 kWh
la ~39 kWh pe luna. **Economie: ~190 lei/luna, ~2.300 lei/an.**

**2. Becurile (~94 lei/luna).** Daca sunt becuri vechi cu incandescenta (60 W) sau
halogen, trecerea pe LED le aduce la 8 W. Zece becuri LED costa ~80-120 lei si se
**achita din prima luna**. Economie: ~80 lei/luna.

**3. Plasma (~62 lei/luna).** Televizoarele plasma sunt cele mai mari mancatoare
de curent din casa - un plasma de 50" trage 200-350 W, de 3-5 ori mai mult decat
un LED modern. Nu ai ce sa le faci in afara de a le stinge cand nu te uiti.
Daca le lasati aprinse "de fundal", acolo se duc multi bani.

### Ce NU merita efortul

- **Telefoanele si incarcatoarele** - toate laolalta sunt ~5 lei/luna. Un incarcator
  lasat in priza scoate ~0,2 W. Nu aici e problema, chiar daca se aude des invers.
- **Frigiderul si ladă frigorifica** - ~76 lei/luna, dar sunt necesare. Ce poti
  verifica: garniturile usii sa etanseze bine, sa nu pui mancare calda inauntru,
  lada sa fie tinuta plina (aerul gol se incalzeste mai repede) si la -18 grade C.

## De ce nu mergea versiunea veche

### Bug-uri fatale

**1. Instalarea isi stergea propriul script.** Pasul `curat ce era inainte` stergea
`*.ps1` din `%LOCALAPPDATA%\OprireNou` - exact acolo statea `oprire.ps1`, scriptul
care tocmai rula. Dupa instalare task-ul exista, dar fisierul nu => nu se oprea niciodata.
*Reparat:* curatenia sare peste fisierul care ruleaza, cu doua verificari separate.

**2. GetLastInputInfo in sesiunea gresita.** Senzorul citeste inactivitatea doar din
sesiunea procesului. In sesiunea 0 intoarce 0, deci "inactivitate" = timpul de la
pornire => la 2 minute dupa boot ar fi considerat ca ai plecat si ti-ar fi **inchis
PC-ul in timp ce il foloseai**. *Reparat:* task inregistrat explicit cu `LogonType
Interactive`, plus `-1` (= nu opri niciodata) daca sesiunea e gresita, plus verificare
ca inactivitatea sa nu depaseasca uptime-ul.

**3. Testul de la instalare esua fals.** Jurnalul se scria doar cand
`Minute % 30 -lt 5` (1 rulare din 6), iar testul astepta sa creasca jurnalul in 30 s.
Rezultat: "Ceva nu a mers" desi totul era in regula, si un jurnal aproape gol.
*Reparat:* modul ascuns scrie o linie la fiecare rulare.

**4. Bucla infinita de UAC.** `net session` esueaza si cand esti administrator (daca
serviciul Server e oprit), iar scriptul se relansa cu `-Verb RunAs` la nesfarsit.
*Reparat:* `fltmc` + argument `ELEV`.

**5. Stergea task-uri care nu erau ale ei.** `-match 'shutdown'` prindea orice task din
sistem, plus stergea manual din `System32\Tasks`. *Reparat:* doar task-uri din radacina,
cu nume in familia `oprire`.

### Bug-uri secundare

| Bug | Efect inainte | Acum |
|---|---|---|
| `shutdown /s /f /t 20` | `/f` inchidea fortat, pierdeai lucrul nesalvat | fereastra 45 s cu ANULEAZA, apoi bland, abia apoi fortat |
| diacritice in `.bat` | mojibake sau BOM care strica `@echo off` | tot fisierul e ASCII pur, fara BOM |
| regex `AC...0x` la powercfg | pe Windows in romana scrie `CA`, nu gasea nimic | citesc din `root/cimv2/power` (independent de limba) |
| `CPU * 100` | procent pe un singur nucleu | impart la `ProcessorCount` |
| `$ErrorActionPreference='SilentlyContinue'` | ascundea orice eroare | eliminat, `SilentlyContinue` doar per-comanda |
| `-NonInteractive` in lansator | putea bloca fereastra de avertizare | scos |
| `-Anuleaza` / `-Uninstall` / `-Ajutor` | existau in script, dar nu in meniu | au intrat in meniu ca 5, 6, 7 |

---

## De retinut

- Task-ul ruleaza doar cand **esti logat** (intentionat: altfel senzorul de mouse
  nu are ce sa citeasca si e periculos).
- Daca PC-ul e in somn la ora 02:00, `-WakeToRun` il trezeste.
- Regula 1 are o fereastra de 60 de minute: daca PC-ul era stins la 02:00 si il
  pornesti la 02:30, se opreste (daca nu atingi nimic 2 minute).
- La **prima deschidere** instaleaza singur (numaratoare de 8 secunde; tasta `A` = anuleaza si deschide meniul).
- Dupa instalare poti apasa **2 - TESTEAZA** ca sa vezi ce ar decide acum.
