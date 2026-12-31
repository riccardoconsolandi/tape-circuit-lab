# Verifica della libreria TAPE Circuit Lab

> **Pericolo.** Circuiti a valvole, collegati alla rete o oltre 24 V sono esclusi dalla breadboard. I layout saldati di questi circuiti sono esempi di studio. Isolamento, distanze, conduttori e messa a terra richiedono una verifica separata.

## Risultati per raccolta

Le quattro colonne a destra riportano **PASS / FAIL**. Un FAIL comprende anche uno schema che il catalogo non consente di costruire, un montaggio escluso dalle regole di sicurezza o un contenitore privo di dati sufficienti. Il CSV riporta il motivo per ogni scheda.

| Raccolta | Schede | WORKS | NEEDS_VALUE | CONSULT_ONLY | FAILS | Breadboard | Stripboard | Turret board | 3D |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| analog-power | 25 | 24 | 0 | 1 | 0 | 19 / 6 | 23 / 2 | 11 / 14 | 11 / 14 |
| digital-sensors | 90 | 52 | 0 | 38 | 0 | 52 / 38 | 52 / 38 | 3 / 87 | 0 / 90 |
| diodes-bjt | 319 | 138 | 163 | 18 | 0 | 88 / 231 | 130 / 189 | 130 / 189 | 129 / 190 |
| electroacoustic | 579 | 225 | 0 | 354 | 0 | 225 / 354 | 225 / 354 | 225 / 354 | 0 / 579 |
| electromechanical | 108 | 20 | 0 | 88 | 0 | 20 / 88 | 20 / 88 | 0 / 108 | 0 / 108 |
| jfet-mosfet | 21 | 18 | 3 | 0 | 0 | 8 / 13 | 8 / 13 | 8 / 13 | 8 / 13 |
| opamps | 105 | 88 | 8 | 9 | 0 | 58 / 47 | 88 / 17 | 0 / 105 | 0 / 105 |
| passive | 25 | 2 | 23 | 0 | 0 | 16 / 9 | 16 / 9 | 16 / 9 | 9 / 16 |
| section-13 | 57 | 51 | 0 | 6 | 0 | 27 / 30 | 50 / 7 | 0 / 57 | 0 / 57 |
| tubes-transformers | 81 | 37 | 33 | 11 | 0 | 4 / 77 | 37 / 44 | 37 / 44 | 0 / 81 |
| **Totale** | 1410 | 655 | 230 | 525 | 0 | 517 / 893 | 649 / 761 | 430 / 980 | 157 / 1253 |

## Metodo e ambito

- L'inventario è quello delle schede distribuite in `library/components`, caricato dal backend con la stessa funzione usata dal catalogo dell'app. Ogni ID appare una volta in [library-sweep.csv](library-sweep.csv). Librerie personali, preset rapidi del simulatore e partizioni di modelli SPICE esterni sono fuori da questo inventario.
- Lo script [sweep_library.py](../scripts/sweep_library.py) inserisce e collega le schede tramite le operazioni revisionate `transaction` e `use_library_component` su un archivio temporaneo. Le fixture riutilizzano i pin del backend, i punti operativi delle schede o quelli già documentati nelle prove della suite. I valori dei componenti ausiliari definiscono lo stimolo e il carico della prova. Ogni scheda simulabile ha una propria esecuzione su ngspice 47.
- **WORKS** indica il superamento dei controlli numerici indicati nella colonna `check`. Le grandezze controllate includono punto di riposo, caduta e impedenza dei diodi, guadagno dei BJT, conduzione dei FET, guadagno e banda degli operazionali, impedenza degli altoparlanti, rapporto dei trasformatori, corrente anodica, logica e temporizzazione, uscita dei regolatori e trasferimento degli optoisolatori. La tolleranza fa parte della singola prova. Le varianti di scheda dei FET sono incluse nella verifica di conduzione. Per le valvole con più rappresentazioni si usa il primo tipo offerto dal catalogo.
- **NEEDS_VALUE** elenca gli ingressi richiesti. Per le serie passive con un estremo numerico pubblicato, lo script prova anche quell'estremo come esempio della serie e tenta il layout. L'acquisto o il montaggio richiede la scelta del valore e del contenitore specifici.
- Per ciascuna tecnologia il backend tenta il layout sul circuito di prova con un budget di 2 secondi. Per 58 operazionali la breadboard usa un'alimentazione entro l'intervallo raccomandato dal record e il limite di 24 V. Il confronto ricostruisce le reti dai contatti, dai ponticelli e dalle piste e le confronta con le reti dello schema. Un PASS attesta questa equivalenza nel software. Il contenitore posizionato compare nella colonna di dettaglio e può essere un adattatore o una sagoma indicativa.
- Per il **3D** lo script controlla l'ingombro nelle tre dimensioni, la documentazione dei pin, l'univocità dei numeri e la corrispondenza del conteggio con lo schema. Controlla anche il contenitore predefinito restituito dal backend. Le righe di consultazione senza uno schema collegabile falliscono la verifica completa, anche quando il record riporta alcune misure.

## Gruppi con simulazione incompleta

### NEEDS_VALUE

Campi richiesti dal modello o valore nominale della serie.

- `vf` · 61.
- `hfe, vbe` · 37.
- `breakdown_voltage` · 25.
- `hfe, vbe, vbe_current, vbe_vce` · 20.
- `capacitance` · 17.
- `vbe` · 13.
- `value, primary_ohms, secondary_ohms` · 10.
- `turns_ratio, primary_ohms, secondary_ohms` · 7.
- `value` · 7.
- `hfe` · 5 (`onsemi-bc546b`, `onsemi-bc549b`, `onsemi-bc549c`, `onsemi-bc550b`, `onsemi-bc550c`).
- `output_headroom_high, output_headroom_low` · 5 (`nisshinbo-njm2068`, `ti-ne5532`, `ti-ne5532a`, `ti-sa5532`, `ti-sa5532a`).
- `value, secondary_ohms` · 4 (`lundahl-ll1620`, `lundahl-ll1623`, `lundahl-ll1627`, `lundahl-ll9202`).
- `inductance` · 3 (`bourns-srn6045`, `bourns-srp1265a`, `bourns-srr1260`).
- `resistance` · 3 (`bourns-css2h-2512`, `yageo-cfr`, `yageo-mfr`).
- `breakdown_current, breakdown_voltage` · 2 (`vishay-smaj-uni`, `vishay-smbj-uni`).
- `gbw, output_headroom_high, output_headroom_low` · 2 (`ti-lm741`, `ti-lm741c`).
- `primary_ohms, secondary_ohms` · 2 (`lundahl-ll1660`, `lundahl-ll1677`).
- `value, turns_ratio, primary_ohms, secondary_ohms` · 2 (`hammond-125h`, `hammond-125j`).
- `vgs_th` · 2 (`renesas-2sj162`, `renesas-2sk1058`).
- `idss, vgs_off` · 1 (`onsemi-mpf102`).
- `open_loop_gain` · 1 (`ti-lm741a`).
- `turns_ratio` · 1 (`hammond-125fse`).

### CONSULT_ONLY

Motivi per cui le schede sono disponibili per consultazione.

- Modello assente nel programma · 330.
- Modello verificato assente nel programma · 97.
- Parametri acustici insufficienti (`re, le, qms, qes`) · 49.
- Topologia Darlington senza modello · 12.
- Modello da curve anodiche assente · 7.
- Parametri acustici insufficienti (`le, qms, qes`) · 6.
- Curve a griglia schermo fissa senza modello di griglia schermo · 4 (`tube-6ak5`, `tube-kt66`, `tube-kt77`, `tube-kt88`).
- Punti operativi incompatibili con i modelli disponibili · 4 (`onsemi-bc557a`, `onsemi-bc557b`, `onsemi-bc557c`, `onsemi-bc558b`).
- Parametri acustici insufficienti (`re, le, fs, qms, qes`) · 4 (`celestion-heritage-series-g12m-55`, `eminence-governor-mk-2`, `eminence-l12-60n`, `eminence-muse-1292-12-lead-rhythm-guitar-speaker-60w`).
- Parametri acustici insufficienti (`le`) · 3 (`dayton-cfc150-8`, `jensen-p6v-4ohm`, `jensen-p6v-8ohm`).
- Diodo doppio senza modello per l’intero dispositivo · 2 (`diotec-bav199`, `diotec-bav99`).
- Modello alimentato per amplificatore a retroazione di corrente assente · 1 (`ti-ths3001`).
- Piedinatura verificata del dispositivo assente · 1 (`section13-mn3205`).
- Supporto per 20 terminali e rivelatore RMS assente · 1 (`section13-that4301`).
- Supporto per 28 terminali e stadio di potenza assente · 1 (`section13-tpa3110d2`).
- Supporto per 32 terminali e stadio di potenza assente · 1 (`section13-tpa3116d2`).
- Supporto per 44 terminali e stadio di potenza assente · 1 (`section13-tpa3255`).
- Dati verificati per divisione del clock esterno e VGG assenti · 1 (`section13-v3102`).

### FAILS

Errori numerici o di collegamento rimasti.

Nessuno.

## Cause dei FAIL di layout e 3D

| Motivo del layout | Breadboard | Stripboard | Turret board |
|---|---:|---:|---:|
| Contenitore compatibile assente o non disponibile per il montaggio scelto | 18 | 18 | 18 |
| Contenitore con più di tre terminali senza montaggio supportato su torrette | 0 | 0 | 221 |
| Esclusione di sicurezza per valvole o tensione | 132 | 0 | 0 |
| Schema di prova collegabile assente | 741 | 741 | 741 |
| Verifica dei limiti nominali senza punto operativo convergente | 2 | 2 | 0 |

Motivi 3D, con più motivi possibili per una stessa scheda.

- Schema collegato assente · 734.
- Piedinatura assente o non verificata · 655.
- Ingombro della scheda incompleto · 629.
- Contenitore predefinito con ingombro o pin incompleti · 434.
- Numero di pin diverso dallo schema · 275.
- Contenitore specifico assente · 7.
- Mappa dei terminali incoerente · 4.

## Difetti corretti

- Il modello di raddrizzatore a vuoto `tubediode` ora attiva il blocco breadboard anche con un'alimentazione da 10 V. La stripboard riporta l'avviso nella validazione e Flutter attiva lo stesso avviso persistente. Le prove distinguono il raddrizzatore a vuoto dai normali modelli di diodo.
- 6AK5, KT66, KT77 e KT88 erano collegabili come triodi da curve rilevate con griglia schermo a tensione fissa. Il collegamento ora restituisce un motivo di sola consultazione. Le curve e i dati originali sono conservati. I circuiti già salvati mantengono le proprie definizioni.
- LM7705 e otto amplificatori INA senza tipo schematico erano elencati senza il motivo di sola consultazione. Il catalogo ora espone il motivo e la UI può disabilitare la scelta. Le prove coprono un regolatore e un INA.
- Chiudendo l'editor dopo un errore del socket eventi rimaneva attivo il timer di riconnessione. Ora la chiusura lo annulla. Il test della palette smonta l'editor con il socket indisponibile e verifica che la prova termini senza timer pendenti.
- Una nuova istanza del grafico poteva cercare la localizzazione nel contesto di un pannello già rimosso. Ora usa la localizzazione acquisita quando il pannello era attivo. Un test smonta il pannello e crea un nuovo grafico.

## Controlli automatici e verifiche in finestra

L'inventario, i punti operativi, le risposte simulabili, i confronti di rete e i dati 3D sono evidenza automatica. Il test esistente genera la geometria dei corpi del catalogo e il nuovo test widget monta tutte le famiglie della palette dell'editor. Con il motore Flutter headless installato, i file `test/*_test.dart` hanno dato 816 prove e 10 operazioni di setup o teardown riuscite, 5 prove saltate e nessun fallimento. Il controllo mirato di geometria 3D, catalogo dei contenitori, palette e avvisi ha dato 24 prove passate. L'analisi Dart di `lib` e `test` è riuscita.

Il comando backend richiesto ha dato 1.620 test passati, 17 sottotest passati, uno saltato e un fallimento del launcher per il bind su loopback. La successiva esecuzione via `Start.command --test` dopo le correzioni a valvole e controlli digitali ha dato 1.625 test passati, 17 sottotest passati, uno saltato e lo stesso fallimento. Sono poi passate 164 prove mirate, inclusi i test della classificazione aggiunti al catalogo e la corrispondenza della fixture dei contenitori.

Il comando standard `flutter` è stato bloccato dalla scrittura nella cache SDK. Il sandbox ha bloccato anche il bind loopback di `--live-check` e `test-editor.sh`. La richiesta di esecuzione fuori sandbox è stata respinta automaticamente.

La build locale è rimasta in sospeso. L'app desktop non è stata avviata, fermata né sostituita. Rendering 3D in finestra, uso della palette e persistenza dell'avviso restano da verificare su una build nativa identificata. La prova elettrica vale per i modelli e per le condizioni indicate. Collaudo da banco, montabilità, adattatori, isolamento e sicurezza del prodotto richiedono verifiche distinte.

## Riproduzione

Dalla radice del repository, con l'interprete e i percorsi locali di `Start.command` e una home isolata:

```sh
export PYTHONDONTWRITEBYTECODE=1
export PYTHONPATH="$PWD/backend:$PWD/backend/.local-packages:$PWD/backend/.venv/lib/python3.13/site-packages"
export HOME="$(mktemp -d)"
source scripts/python.sh && tape_find_python "$PWD" && "$python" -P scripts/sweep_library.py
```

Le opzioni `--family`, `--record`, `--csv` e `--board-timeout` permettono di ripetere una prova mirata.
