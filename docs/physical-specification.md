# TAPE Circuit Lab — Physical Prototyping & Interactive Electronics Laboratory Extension

## 1. Estensione dell'obiettivo del progetto

Estendi la specifica tecnica esistente di TAPE Circuit Lab introducendo un ambiente completo di progettazione, simulazione, prototipazione fisica e assemblaggio dei circuiti elettronici.

Il software non deve limitarsi alla rappresentazione schematica e alla simulazione SPICE, ma deve consentire all'utente di trasformare un circuito virtuale in un circuito fisicamente assemblabile.

Mantieni integralmente l'architettura esistente:

- Flutter e Dart.
- Python e FastAPI.
- ngspice.
- NumPy, SciPy e SymPy.
- SQLite.
- MCP.
- Funzionamento local-first.
- Compatibilità desktop multipiattaforma.

Non ricominciare il progetto da zero.

Integra questa specifica nel repository esistente, nella roadmap, nel backlog, nei criteri di accettazione e nell'obiettivo di completamento generale.

## 2. Modalità di visualizzazione

Implementa quattro modalità principali, accessibili mediante tab o finestre dedicate:

1. Schematic View.
2. Breadboard View.
3. Perfboard View.
4. Stripboard View.

Predisponi l'architettura per una futura PCB View, senza rendere la progettazione PCB un requisito obbligatorio della versione 1.0.

Ogni modalità deve poter essere aperta:

- Come tab principale.
- Come pannello affiancato.
- Come finestra dedicata, se supportato dalla piattaforma.
- In modalità fullscreen.
- In Presentation Mode.

Consenti di visualizzare contemporaneamente schema elettrico, layout fisico e risultati scientifici.

## 3. Architettura e sincronizzazione

Tutte le rappresentazioni devono condividere lo stesso Circuit Core.

Non implementare quattro circuiti elettricamente indipendenti.

Mantieni separate:

- Topologia elettrica.
- Parametri elettrici.
- Modelli SPICE.
- Geometria dello schema.
- Package fisici.
- Posizionamento sulla breadboard.
- Posizionamento sulla perfboard.
- Posizionamento sulla stripboard.
- Collegamenti fisici.
- Risultati delle simulazioni.

Ogni componente deve possedere un identificatore stabile comune a tutte le viste.

Una modifica del valore di R1 nella Breadboard View deve aggiornare automaticamente:

- Il componente R1 nel Circuit Core.
- La Schematic View.
- Le altre rappresentazioni fisiche.
- La netlist.
- La revisione del circuito.
- Le simulazioni configurate.
- Le analisi scientifiche.
- Le informazioni disponibili attraverso MCP.

Lo stesso vale per qualsiasi modifica effettuata nello schema elettrico, nell'inspector o attraverso un agente AI.

Utilizza gli eventi WebSocket e il sistema di command execution esistenti.

Distingui le modifiche puramente geometriche dalle modifiche elettriche.

Spostare un componente mantenendo inalterata la connettività non deve richiedere una nuova simulazione SPICE.

Quando una modifica fisica altera la topologia, ricostruisci e valida la connettività.

Supporta due modalità di modifica:

- Layout mode: modifica del montaggio senza alterare la topologia elettrica prevista.
- Circuit editing mode: modifica intenzionale della topologia elettrica attraverso la rappresentazione fisica.

Non modificare silenziosamente il circuito quando l'utente commette un errore di montaggio.

## 4. Estensione della struttura del repository

Aggiungi progressivamente i seguenti moduli:

```text
frontend/lib/
├── physical_editor/
│   ├── common/
│   ├── canvas/
│   ├── breadboard/
│   ├── perfboard/
│   ├── stripboard/
│   ├── packages/
│   ├── placement/
│   ├── routing/
│   ├── wiring/
│   ├── inspection/
│   └── assembly/
├── interactive_lab/
├── component_packages/
└── manufacturing/

backend/app/
├── physical/
│   ├── boards.py
│   ├── holes.py
│   ├── packages.py
│   ├── placement.py
│   ├── connectivity.py
│   ├── routing.py
│   ├── validation.py
│   ├── optimization.py
│   ├── breadboard/
│   ├── perfboard/
│   └── stripboard/
├── assembly/
│   ├── instructions.py
│   ├── sequence.py
│   └── verification.py
├── manufacturing/
│   ├── bom.py
│   ├── exports.py
│   └── wiring_list.py
└── analysis/
    ├── power.py
    ├── energy.py
    ├── headroom.py
    └── live_analysis.py

library/
├── packages/
│   ├── resistors/
│   ├── capacitors/
│   ├── diodes/
│   ├── transistors/
│   ├── integrated_circuits/
│   ├── potentiometers/
│   ├── tubes/
│   ├── sockets/
│   ├── connectors/
│   └── switches/
├── footprints/
├── boards/
│   ├── breadboards/
│   ├── perfboards/
│   └── stripboards/
└── physical_assets/

docs/
├── PHYSICAL_EDITOR.md
├── PACKAGE_FORMAT.md
├── BOARD_FORMAT.md
├── BREADBOARD_ENGINE.md
├── PERFBOARD_ENGINE.md
├── STRIPBOARD_ENGINE.md
├── AUTO_PLACEMENT.md
├── ASSEMBLY_MODE.md
└── PHYSICAL_VALIDATION.md
```

Adatta la struttura al repository effettivamente esistente, evitando duplicazioni e moduli vuoti.

## 5. Modello dati fisico

Estendi il modello dati con le seguenti entità:

- PhysicalPackage.
- PhysicalPin.
- PinMapping.
- Footprint.
- ComponentDimensions.
- BoardDefinition.
- BoardHole.
- BoardPad.
- CopperStrip.
- CopperSegment.
- BoardPlacement.
- JumperWire.
- SolderConnection.
- TrackCut.
- ExternalComponent.
- AssemblyInstruction.
- PhysicalValidationResult.
- PhysicalLayoutRevision.

Ogni package deve contenere almeno:

- Identificatore.
- Nome commerciale.
- Tipologia.
- Dimensioni in millimetri.
- Posizione dei terminali.
- Orientamento.
- Passo tra i terminali.
- Diametro dei terminali, quando disponibile.
- Ingombro del corpo.
- Piedinatura.
- Polarità.
- Compatibilità con i tipi di basetta.
- Datasheet di riferimento.
- Provenienza degli asset grafici.
- Licenza.
- Stato di verifica.

Esempio indicativo:

```json
{
  "package_id": "TO-92-example",
  "package_type": "TO-92",
  "pin_pitch_mm": 1.27,
  "pins": [
    {"number": 1},
    {"number": 2},
    {"number": 3}
  ],
  "electrical_pin_mapping": {},
  "datasheet_reference": null,
  "verification_status": "unverified"
}
```

L'esempio descrive un package indicativo e non costituisce una piedinatura verificata di un transistor commerciale.

Mantieni separati l'ordine dei terminali utilizzato da SPICE e l'ordine dei pin fisici.

Non assumere che tutti i transistor appartenenti allo stesso package abbiano la stessa piedinatura.

Non inventare dimensioni, orientamenti o pinout dei componenti commerciali.

Utilizza datasheet ufficiali, documentazione tecnica o definizioni fisiche verificabili.

## 6. Physical Component Renderer

Implementa un renderer vettoriale 2D attraverso Flutter CustomPainter.

I componenti devono essere rappresentati in maniera riconoscibile e proporzionata.

Supporta:

- Resistori assiali con codice colore.
- Condensatori ceramici.
- Condensatori a film.
- Condensatori elettrolitici.
- Diodi assiali.
- LED.
- Transistor TO-92.
- Transistor TO-18.
- Transistor TO-220.
- Circuiti integrati DIP.
- Potenziometri.
- Trimmer.
- Induttori.
- Trasformatori.
- Valvole.
- Zoccoli valvolari.
- Jack audio.
- Interruttori.
- Footswitch.
- Connettori di alimentazione.
- Jumper.
- Fili.

Ogni componente deve supportare:

- Rotazione.
- Selezione.
- Spostamento.
- Identificazione dei terminali.
- Evidenziazione della polarità.
- Visualizzazione dell'identificatore.
- Visualizzazione del valore.
- Modifica mediante inspector.
- Tooltip.
- Evidenziazione delle connessioni.
- Visualizzazione della piedinatura.

Prevedi una rappresentazione fisica realistica in 2D, senza introdurre obbligatoriamente un motore 3D.

Per i resistori, implementa la generazione deterministica del codice colore in funzione del valore e della tolleranza.

Supporta distanze variabili tra i terminali dei componenti assiali, considerando i limiti fisici di piegatura dei reofori.

Non confondere il pitch originale del package con la distanza di montaggio ottenibile mediante piegatura dei terminali.

## 7. Breadboard Engine

### 7.1 Definizione delle breadboard

Implementa un sistema parametrico di breadboard.

Supporta inizialmente:

- Mini breadboard da circa 170 punti.
- Breadboard da circa 400 punti.
- Breadboard da circa 830 punti.
- Breadboard personalizzabili.
- Breadboard multiple nello stesso progetto.

Le quantità indicate identificano formati comuni, non specifiche universali.

Ogni modello deve definire esplicitamente:

- Numero delle righe.
- Numero delle colonne.
- Passo dei fori.
- Coordinate dei fori.
- Identificatori dei fori.
- Separazione centrale.
- Gruppi di terminali internamente connessi.
- Power rail.
- Eventuali interruzioni dei power rail.
- Dimensioni fisiche.
- Zone non utilizzabili.

Non assumere che tutte le breadboard abbiano la stessa connettività.

### 7.2 Connettività fisica

Implementa un modello elettrico dei gruppi di fori internamente collegati.

Per una breadboard standard, rappresenta correttamente:

- Gruppi di cinque contatti.
- Separazione elettrica tra i due lati del canale centrale.
- Rail di alimentazione.
- Eventuali rail segmentati.
- Collegamenti tra rail ottenuti mediante jumper.

Ogni foro deve poter essere identificato attraverso coordinate leggibili, ad esempio:

- A1.
- E15.
- F15.
- J30.
- Positive Rail 1.
- Negative Rail 2.

La connettività deve derivare dalla definizione effettiva della breadboard, non da convenzioni grafiche hardcoded.

Implementa la possibilità di visualizzare direttamente tutti i fori elettricamente connessi a quello selezionato.

### 7.3 Inserimento dei componenti

Consenti:

- Posizionamento manuale.
- Drag and drop.
- Snap sui fori.
- Rotazione.
- Inserimento automatico.
- Spostamento dei terminali flessibili.
- Aggiunta di jumper.
- Collegamenti tra breadboard differenti.
- Componenti esterni collegati mediante fili.

Verifica:

- Fori occupati.
- Sovrapposizione fisica dei componenti.
- Compatibilità dei terminali.
- Passo dei pin.
- Collegamenti accidentali.
- Polarità.
- Cortocircuiti.
- Connessioni mancanti.

Non permettere l'inserimento di un componente in una posizione fisicamente impossibile senza mostrare un errore o un avviso appropriato.

### 7.4 Generazione automatica del layout

Implementa il comando:

`Generate Breadboard Layout`

Il motore deve:

1. Analizzare il circuito elettrico.
2. Identificare i componenti e i package.
3. Verificare la disponibilità delle definizioni fisiche.
4. Selezionare una breadboard compatibile.
5. Posizionare i componenti.
6. Assegnare i terminali ai fori.
7. Utilizzare correttamente i gruppi di contatti.
8. Assegnare i power rail.
9. Generare i jumper.
10. Ridurre collegamenti inutilmente lunghi.
11. Ridurre sovrapposizioni.
12. Mantenere leggibile il montaggio.
13. Estrarre la topologia fisica risultante.
14. Confrontarla con la topologia elettrica originale.
15. Segnalare eventuali differenze.
16. Produrre un layout modificabile manualmente.

Prevedi il supporto a componenti bloccati in posizioni definite dall'utente.

L'algoritmo deve poter ripetere il routing senza spostare i componenti bloccati.

## 8. Perfboard Engine

Implementa un ambiente di progettazione per basette millefori con piazzole isolate.

Ogni foro deve rappresentare inizialmente una piazzola elettricamente indipendente.

Supporta:

- Dimensioni configurabili.
- Passo standard di 2,54 mm e altri passi configurabili.
- Posizionamento manuale.
- Posizionamento automatico.
- Collegamenti punto-punto.
- Ponticelli.
- Collegamenti mediante reofori.
- Collegamenti mediante fili isolati.
- Connessioni saldate tra piazzole.
- Vista superiore.
- Vista inferiore.
- Visualizzazione del lato rame.
- Identificazione delle saldature.
- Componenti esterni.

Implementa:

`Generate Perfboard Layout`

L'algoritmo deve minimizzare, secondo una funzione di costo configurabile:

- Dimensioni della basetta.
- Numero dei collegamenti.
- Lunghezza dei fili.
- Incroci problematici.
- Sovrapposizioni.
- Difficoltà di assemblaggio.

Mantieni come vincolo obbligatorio l'equivalenza elettrica con il circuito originale.

Distingui chiaramente fili isolati che si incrociano da collegamenti elettrici effettivi.

La vista inferiore deve rappresentare correttamente la basetta specchiata rispetto alla vista superiore, mantenendo identificatori e orientamento coerenti.

## 9. Stripboard Engine

Implementa un ambiente di progettazione per stripboard, comunemente denominate anche veroboard.

Ogni basetta deve contenere:

- Griglia di fori.
- Piste di rame parallele.
- Direzione delle piste.
- Segmenti conduttivi.
- Interruzioni delle piste.
- Componenti.
- Jumper.
- Connessioni esterne.

Supporta:

- Piste orizzontali.
- Piste verticali.
- Dimensioni personalizzabili.
- Track cuts.
- Wire links.
- Power rails.
- Vista superiore.
- Vista inferiore.
- Vista del solo rame.
- Evidenziazione dei segmenti conduttivi.
- Identificazione delle piste connesse.

Implementa il comando:

`Generate Stripboard Layout`

L'algoritmo deve:

1. Analizzare la netlist.
2. Identificare le reti elettriche.
3. Posizionare i componenti.
4. Assegnare le reti ai segmenti di rame.
5. Determinare le interruzioni necessarie.
6. Generare i ponticelli.
7. Verificare che reti differenti non condividano segmenti conduttivi.
8. Verificare la continuità di ogni rete.
9. Minimizzare la dimensione della basetta.
10. Ridurre il numero di track cuts.
11. Ridurre il numero di jumper.
12. Verificare la compatibilità fisica.
13. Produrre il layout finale.

Ogni track cut deve modificare realmente il grafo elettrico della stripboard.

Non rappresentare le interruzioni come semplici elementi grafici.

Consenti di esportare separatamente:

- Schema del lato componenti.
- Schema del lato rame.
- Mappa delle interruzioni.
- Coordinate delle interruzioni.
- Mappa dei jumper.
- Elenco delle saldature.

## 10. Physical Connectivity Engine

Implementa un motore di connettività fisica indipendente dal renderer.

Utilizza una rappresentazione a grafo oppure una struttura Disjoint Set Union per identificare gli insiemi di terminali elettricamente equivalenti.

Le connessioni devono derivare da:

- Gruppi interni della breadboard.
- Piazzole.
- Segmenti di rame.
- Jumper.
- Saldature.
- Terminali dei componenti.
- Collegamenti esterni.

I terminali di uno stesso componente non devono essere automaticamente uniti dal motore di connettività: il comportamento elettrico interno del componente appartiene al modello SPICE.

Implementa due operazioni fondamentali:

`extract_physical_netlist()`

`compare_electrical_and_physical_topology()`

La verifica deve confrontare le partizioni dei terminali nelle reti elettriche, indipendentemente dal nome assegnato ai nodi.

Identifica:

- Connessioni mancanti.
- Connessioni aggiuntive.
- Cortocircuiti tra reti differenti.
- Terminali scollegati.
- Errori di piedinatura.
- Interruzioni mancanti.
- Jumper non necessari.
- Collegamenti incompatibili.

Non eseguire il confronto mediante semplice uguaglianza testuale delle netlist.

Prevedi la possibilità di simulare anche la topologia fisica effettivamente estratta, ad esempio per analizzare le conseguenze elettriche di un errore di montaggio, quando la simulazione è valida e sicura.

## 11. Automatic Placement and Routing

Implementa un motore di posizionamento e routing specifico per ciascuna tecnologia.

Mantieni un'interfaccia comune.

Utilizza progressivamente:

- Constraint-based placement.
- Graph-based routing.
- Greedy algorithms.
- A* pathfinding, quando appropriato.
- Backtracking.
- Constraint satisfaction.
- Ottimizzazione combinatoria.
- Simulated annealing o altri algoritmi euristici, se necessari.

Non introdurre algoritmi complessi prima di aver implementato e verificato una baseline deterministica.

Ogni algoritmo deve distinguere tra vincoli obbligatori e obiettivi di ottimizzazione.

Vincoli obbligatori:

- Equivalenza elettrica.
- Compatibilità fisica.
- Assenza di cortocircuiti indesiderati.
- Assenza di sovrapposizioni incompatibili.
- Posizioni bloccate.
- Collegamenti richiesti.

Obiettivi di ottimizzazione:

- Superficie occupata.
- Lunghezza dei fili.
- Numero di jumper.
- Numero di interruzioni.
- Facilità di assemblaggio.
- Leggibilità.
- Distribuzione dell'alimentazione.
- Separazione funzionale degli stadi.

Implementa limiti temporali e cancellazione.

Se non viene individuato un layout valido, comunica il fallimento e le relative cause.

Non presentare come valido un layout incompleto.

## 12. Potenziometri e componenti esterni

Introduci un sistema dedicato ai controlli fisici e ai componenti montati fuori dalla basetta.

Supporta:

- Potenziometri lineari.
- Potenziometri logaritmici.
- Potenziometri reverse-log.
- Potenziometri doppi.
- Trimmer.
- Jack TS.
- Jack TRS.
- Footswitch DPDT.
- Footswitch 3PDT.
- Switch SPST e SPDT.
- DC power jack.
- LED di stato.
- Batterie.
- Connettori.
- Zoccoli valvolari.
- Trasformatori.

Per ogni potenziometro rappresenta:

- Terminale iniziale.
- Wiper.
- Terminale finale.
- Resistenza nominale.
- Posizione normalizzata.
- Legge di variazione.
- Orientamento fisico.
- Collegamenti alla basetta.
- Eventuali terminali collegati tra loro.

La mappatura dei terminali deve rispettare il componente fisico effettivo.

Implementa controlli interattivi in forma di manopole e slider.

La rotazione della manopola deve aggiornare il modello elettrico e avviare le analisi configurate.

Gestisci correttamente le posizioni estreme del potenziometro, documentando eventuali resistenze minime introdotte per esigenze numeriche.

Per i componenti esterni, visualizza il collegamento tra ciascun terminale e la coordinata effettiva della basetta.

## 13. Tube and High-Voltage Circuit Support

Estendi la libreria fisica per supportare:

- Triodi.
- Doppi triodi.
- Pentodi.
- Zoccoli noval.
- Zoccoli octal.
- Connessioni heater.
- Anodo.
- Griglia.
- Catodo.
- Alimentazioni.
- Trasformatori.
- Componenti esterni.

Mantieni separati:

- Simulazione del dispositivo.
- Piedinatura.
- Geometria.
- Montaggio dello zoccolo.
- Collegamenti fisici.

Implementa controlli specifici per:

- Tensione nominale dei condensatori.
- Potenza dissipata dai resistori.
- Corrente assorbita dagli heater.
- Limiti dei componenti documentati.
- Tensione tra nodi.
- Compatibilità della tecnologia costruttiva.
- Requisiti di isolamento.

Non generare automaticamente layout su breadboard sperimentali standard per circuiti ad alta tensione o circuiti direttamente collegati alla rete elettrica.

Consenti la simulazione virtuale di tali circuiti, ma separala esplicitamente dalla generazione di istruzioni di assemblaggio fisico.

Non considerare la verifica della connettività come certificazione della sicurezza elettrica.

## 14. Live Component Inspector

Implementa un inspector condiviso tra tutte le rappresentazioni.

Selezionando un componente, mostra:

- Identificatore.
- Nome.
- Valore.
- Unità.
- Package.
- Modello SPICE.
- Piedinatura.
- Tolleranza.
- Datasheet.
- Condizioni operative.
- Potenza nominale, se disponibile.
- Tensione nominale, se disponibile.
- Corrente nominale, se disponibile.
- Valori simulati.

Consenti:

- Modifica diretta del valore.
- Slider.
- Input numerico.
- Selezione da serie E6, E12, E24, E48, E96 ed E192.
- Selezione di componenti commerciali alternativi.
- Sostituzione del modello SPICE.
- Sostituzione del package.
- Modifica della tolleranza.
- Confronto tra configurazioni.

Quando cambia il package o la piedinatura:

1. Verifica la compatibilità fisica.
2. Aggiorna il layout se possibile.
3. Evidenzia i collegamenti da modificare.
4. Segnala eventuali incompatibilità.
5. Richiedi una nuova validazione fisica.

Non sostituire automaticamente un componente con un altro incompatibile senza informare l'utente.

## 15. Live Simulation Mode

Implementa una modalità interattiva denominata Live Simulation.

Quando l'utente modifica un parametro elettrico, esegui automaticamente le analisi abilitate.

Supporta:

- DC Operating Point.
- AC Analysis.
- Transient Analysis.
- FFT.
- THD.
- Power Analysis.
- Energy Analysis.
- Impedance Analysis.
- Headroom Analysis.
- Audio Simulation.

Implementa:

- Debouncing configurabile.
- Simulation jobs asincroni.
- Cancellazione dei job obsoleti.
- Controllo delle revisioni.
- Cache.
- Aggiornamento progressivo.
- Priorità delle analisi.
- Gestione degli errori.
- Stato dei risultati.

Utilizza inizialmente un debounce configurabile nell'intervallo 150–500 ms per le modifiche continue dei parametri.

Dai priorità alle analisi veloci, ad esempio DC e AC.

Le simulazioni transitorie pesanti e le simulazioni audio devono essere avviabili al rilascio del controllo oppure esplicitamente dall'utente.

Non bloccare l'interfaccia.

Non mostrare come aggiornato un risultato appartenente a una revisione precedente.

Non sostituire le simulazioni reali con interpolazioni grafiche fittizie.

## 16. Power and Energy Analyzer

Implementa un sistema di analisi energetica.

Calcola, quando le grandezze necessarie sono disponibili:

- Corrente assorbita dalle alimentazioni.
- Potenza erogata dalle alimentazioni.
- Potenza assorbita dal circuito.
- Potenza dissipata dai componenti.
- Potenza istantanea.
- Potenza media.
- Potenza di picco.
- Energia assorbita.
- Energia dissipata.
- Energia immagazzinata.
- Efficienza, quando definibile.
- Autonomia teorica della batteria.

Utilizza convenzioni di segno documentate.

Equazioni fondamentali:

```text
p(t) = v(t) * i(t)

E = integral(p(t), dt)

Pavg = E / T

PR = I_rms² * R

EC = 0.5 * C * V²

EL = 0.5 * L * I²
```

Le ultime due equazioni valgono per condensatori e induttori lineari ideali.

Distingui energia dissipata da energia reversibilmente immagazzinata nei componenti reattivi.

Per circuiti alimentati a batteria, calcola l'autonomia stimata sulla base della capacità e della corrente media.

Dichiara le ipotesi e non presentare una semplice divisione capacità/corrente come una previsione accurata della durata reale di qualsiasi batteria.

Implementa avvisi quando i valori simulati superano limiti nominali documentati.

## 17. Live Analysis Dashboard

Realizza un pannello riconfigurabile contenente:

- Bode magnitude.
- Bode phase.
- Oscilloscope.
- Transfer curve.
- Spectrum analyzer.
- Harmonic spectrum.
- THD.
- THD+N.
- RMS.
- Peak voltage.
- Crest factor.
- Input impedance.
- Output impedance.
- Current consumption.
- Average power.
- Component dissipation.
- Energy consumption.
- DC operating point.
- Headroom.

Le analisi devono mostrare:

- Configurazione originale.
- Configurazione attuale.
- Differenza assoluta.
- Differenza percentuale.
- Condizioni operative.
- Revisione del circuito.
- Stato della simulazione.

Consenti di congelare una configurazione come riferimento.

Implementa confronto A/B e overlay dei risultati.

## 18. Assembly Mode

Implementa una modalità guidata per la realizzazione fisica denominata Assembly Mode.

Genera istruzioni di montaggio sequenziali.

Ogni passaggio deve includere:

- Componente interessato.
- Immagine o rappresentazione vettoriale.
- Valore.
- Package.
- Piedinatura.
- Orientamento.
- Polarità.
- Coordinate dei terminali.
- Collegamenti da realizzare.
- Eventuali saldature.
- Eventuali track cuts.
- Indicazioni di verifica.

Durante il montaggio:

- Evidenzia il componente corrente.
- Attenua gli altri componenti.
- Evidenzia i fori interessati.
- Mostra i collegamenti da effettuare.
- Permetti di contrassegnare il passaggio come completato.
- Permetti di tornare ai passaggi precedenti.
- Mantieni una checklist persistente.

Per la stripboard genera una sequenza coerente con la preparazione della basetta, le interruzioni, l'inserimento dei componenti e le saldature.

Aggiungi punti di verifica della continuità elettrica e dell'assenza di cortocircuiti derivati dalla topologia prevista.

Non presentare tali verifiche come certificazione di sicurezza.

## 19. Bill of Materials

Implementa la generazione automatica della distinta componenti.

La BOM deve contenere:

- Reference designator.
- Categoria.
- Valore.
- Quantità.
- Nome commerciale.
- Produttore, se noto.
- Package.
- Footprint.
- Tolleranza.
- Potenza nominale.
- Tensione nominale.
- Modello SPICE.
- Datasheet.
- Eventuali componenti alternativi.
- Stato di disponibilità nel catalogo locale.

Raggruppa i componenti identici.

Mantieni separate le alternative elettricamente compatibili da quelle fisicamente intercambiabili.

Supporta esportazione:

- CSV.
- JSON.
- PDF.
- Markdown.

Non inventare prezzi, disponibilità commerciali o equivalenze tra componenti.

## 20. Esportazione del progetto fisico

Implementa:

- Esportazione breadboard in PNG.
- Esportazione breadboard in SVG.
- Esportazione perfboard in PNG e SVG.
- Esportazione stripboard in PNG e SVG.
- Esportazione lato componenti.
- Esportazione lato saldature.
- Esportazione lato rame.
- Esportazione mappa delle interruzioni.
- Esportazione mappa dei jumper.
- Esportazione della netlist fisica.
- Esportazione della BOM.
- Esportazione delle istruzioni di montaggio.
- Esportazione PDF del progetto completo.
- Esportazione in scala 1:1, quando applicabile.
- Riferimenti dimensionali per verificare la scala di stampa.

Il documento finale deve poter essere utilizzato come riferimento durante il montaggio al banco di lavoro.

## 21. Integrazione MCP

Estendi il server MCP con strumenti dedicati alla prototipazione fisica.

Implementa almeno:

```text
list_board_types
get_board_definition
list_physical_packages
get_component_footprint
get_component_pinout
create_physical_layout
generate_breadboard_layout
generate_perfboard_layout
generate_stripboard_layout
place_component
move_component
rotate_component
lock_component_position
unlock_component_position
connect_physical_pins
add_jumper
remove_jumper
add_track_cut
remove_track_cut
get_board_connectivity
extract_physical_netlist
validate_physical_layout
compare_physical_and_schematic
optimize_board_layout
highlight_physical_component
highlight_board_holes
highlight_copper_strip
set_potentiometer_position
enable_live_simulation
get_power_consumption
get_component_dissipation
generate_assembly_instructions
generate_bill_of_materials
export_physical_layout
```

Tutte le operazioni devono utilizzare lo stesso backend e le stesse revisioni condivise con Flutter.

L'agente AI deve poter:

- Progettare un circuito.
- Simularlo.
- Scegliere una tecnologia costruttiva.
- Generare il layout.
- Verificare la compatibilità dei componenti.
- Posizionare gli elementi.
- Ottimizzare il routing.
- Individuare errori.
- Generare istruzioni di montaggio.
- Mostrare il risultato nell'interfaccia grafica.

Non consentire all'agente di dichiarare valido un montaggio senza eseguire il Physical Connectivity Engine.

## 22. Estensione della Presentation Mode

Integra le rappresentazioni fisiche nella modalità didattica.

Supporta:

- Passaggio sincronizzato tra schema e breadboard.
- Passaggio tra breadboard e perfboard.
- Passaggio tra breadboard e stripboard.
- Evidenziazione dello stesso componente in tutte le viste.
- Visualizzazione dei terminali.
- Visualizzazione delle connessioni interne della breadboard.
- Visualizzazione delle piste di rame.
- Animazioni del montaggio.
- Evidenziazione delle interruzioni.
- Visualizzazione dei nodi elettrici.
- Sovrapposizione dei risultati scientifici.
- Visualizzazione delle forme d'onda.
- Modifica interattiva dei valori.
- Modifica dei potenziometri.
- Confronto tra configurazioni.
- Esportazione di immagini ad alta risoluzione.

Permetti di selezionare un transistor nello schema e identificarlo immediatamente sulla basetta fisica.

Permetti di selezionare un foro della breadboard e identificare il corrispondente nodo elettrico.

Utilizza colori, etichette e annotazioni coerenti.

## 23. Preparazione per la progettazione PCB

Predisponi il sistema per una futura integrazione con la progettazione PCB.

Mantieni compatibili le astrazioni relative a:

- Package.
- Footprint.
- Pad.
- Net.
- Placement.
- Routing.
- Copper layer.
- Board outline.
- Design rules.
- Component metadata.

Prevedi la possibilità futura di esportare o integrare progetti con KiCad.

Non implementare un sistema completo di PCB manufacturing nella versione iniziale.

Non dichiarare compatibilità con Gerber, KiCad o altri formati finché non è stata effettivamente implementata e verificata.

## 24. Validazione automatica

Aggiungi test specifici per:

- Gruppi di contatti della breadboard.
- Separazione centrale.
- Rail segmentati.
- Fori occupati.
- Componenti sovrapposti.
- Compatibilità dei package.
- Ordine dei terminali.
- Orientamento dei transistor.
- Polarità dei condensatori.
- Connettività delle perfboard.
- Connettività delle stripboard.
- Interruzioni delle piste.
- Jumper.
- Collegamenti esterni.
- Viste specchiate.
- Equivalenza topologica.
- Identificazione dei cortocircuiti.
- Identificazione delle connessioni mancanti.
- Sincronizzazione delle viste.
- Modifica dei parametri.
- Aggiornamento delle simulazioni.
- Calcolo della potenza.
- Calcolo dell'energia.
- Generazione della BOM.
- Generazione delle istruzioni di assemblaggio.

Includi test negativi introducendo intenzionalmente errori di montaggio.

Verifica che il programma individui correttamente gli errori.

## 25. Test end-to-end obbligatori

Implementa e verifica i seguenti scenari.

### Test A — Filtro RC

- Creare lo schema elettrico.
- Eseguire la simulazione.
- Generare il layout breadboard.
- Generare il layout perfboard.
- Generare il layout stripboard.
- Verificare l'equivalenza elettrica.
- Modificare R1 da 10 kΩ a 20 kΩ dalla breadboard.
- Verificare l'aggiornamento dello schema.
- Verificare la variazione della frequenza di taglio da circa 159,15 Hz a 79,58 Hz.

### Test B — Amplificatore BJT

- Creare un amplificatore a emettitore comune.
- Utilizzare un transistor con modello e piedinatura documentati.
- Generare la breadboard.
- Verificare il collegamento dei terminali.
- Simulare la polarizzazione.
- Misurare il consumo.
- Modificare la resistenza di collettore.
- Aggiornare le analisi.
- Sostituire il transistor con un modello alternativo documentato.
- Verificare eventuali differenze di piedinatura.

### Test C — Diode Clipper

- Creare un circuito di clipping.
- Generare il montaggio fisico.
- Verificare l'orientamento dei diodi.
- Eseguire l'analisi transitoria.
- Calcolare la THD.
- Sostituire i diodi con modelli documentati alternativi.
- Confrontare i risultati.

### Test D — Fuzz Face

- Creare un circuito con topologia documentata.
- Utilizzare transistor con modelli disponibili.
- Generare il layout breadboard.
- Generare il layout stripboard.
- Inserire i potenziometri.
- Collegare jack e alimentazione.
- Verificare la topologia.
- Simulare il comportamento dinamico.
- Misurare la distorsione.
- Generare la BOM.
- Generare le istruzioni di assemblaggio.

### Test E — Potenziometro

- Collegare un potenziometro lineare.
- Modificare la posizione della manopola.
- Verificare le resistenze equivalenti.
- Verificare la funzione di trasferimento.
- Ripetere utilizzando un modello logaritmico documentato.
- Verificare la corretta rappresentazione dei terminali.

### Test F — Errore di montaggio

- Introdurre intenzionalmente un jumper errato.
- Verificare l'identificazione del cortocircuito.
- Rimuovere il jumper.
- Verificare il ripristino dell'equivalenza topologica.
- Introdurre una track cut mancante.
- Verificare il rilevamento dell'errore.
- Correggere l'interruzione.
- Verificare nuovamente la topologia.

### Test G — Circuito valvolare virtuale

- Caricare un modello valvolare documentato.
- Verificare la simulazione SPICE.
- Visualizzare il package e lo zoccolo.
- Verificare la piedinatura.
- Verificare che un layout fisico non appropriato per le tensioni operative venga bloccato o esplicitamente escluso dalla generazione.

## 26. Aggiornamento della roadmap

Aggiungi le seguenti fasi alla roadmap esistente.

### PHASE 11 — Physical Component Library

- Package.
- Pin mapping.
- Footprint.
- Renderer vettoriale.
- Componenti fisici.
- Datasheet.

### PHASE 12 — Breadboard Editor

- Board definitions.
- Posizionamento.
- Fori.
- Rail.
- Jumper.
- Connettività.
- Validazione.

### PHASE 13 — Live Interactive Laboratory

- Live component inspector.
- Slider.
- Potenziometri.
- Simulazioni automatiche.
- Power analysis.
- Energy analysis.
- Confronto scientifico.

### PHASE 14 — Perfboard Editor

- Piazzole isolate.
- Collegamenti punto-punto.
- Saldature.
- Vista superiore.
- Vista inferiore.
- Generazione automatica.

### PHASE 15 — Stripboard Editor

- Piste parallele.
- Track cuts.
- Jumper.
- Routing.
- Ottimizzazione.
- Validazione.

### PHASE 16 — Automatic Physical Layout

- Automatic placement.
- Automatic routing.
- Vincoli geometrici.
- Ottimizzazione.
- Equivalenza elettrica.

### PHASE 17 — Assembly and Manufacturing

- Assembly Mode.
- BOM.
- Wiring list.
- Esportazione.
- Istruzioni di montaggio.
- Documentazione.

### PHASE 18 — Physical AI Integration

- MCP.
- Generazione automatica dei layout.
- Verifica delle connessioni.
- Controllo completo mediante agenti AI.

### PHASE 19 — Final Integration and Validation

- Sincronizzazione delle rappresentazioni.
- Test end-to-end.
- Validazione scientifica.
- Validazione fisica.
- Ottimizzazione.
- Build desktop.
- Documentazione finale.

La numerazione può essere adattata alla roadmap esistente, mantenendo le dipendenze logiche.

## 27. Istruzioni operative finali

Integra questa estensione nell'obiettivo permanente del progetto.

Non interrompere lo sviluppo precedente e non sostituire il motore scientifico già implementato.

Completa innanzitutto il core di simulazione e l'editor schematico funzionante, quindi procedi con i moduli fisici secondo le dipendenze della roadmap.

La generazione automatica deve essere implementata progressivamente, dopo aver verificato il posizionamento manuale e il motore di connettività.

Per ogni funzionalità:

1. Implementa il modello dati.
2. Implementa la logica backend.
3. Implementa i test.
4. Implementa l'interfaccia Flutter.
5. Verifica il comportamento reale.
6. Integra gli strumenti MCP.
7. Aggiorna la documentazione.
8. Correggi eventuali regressioni.
9. Prosegui con la funzionalità successiva.

Non utilizzare mock come sostituti delle simulazioni o delle verifiche fisiche.

Non dichiarare un layout assemblabile senza aver verificato almeno la connettività, la piedinatura, la compatibilità geometrica e i vincoli fisici supportati.

Dichiara esplicitamente eventuali limitazioni relative a tolleranze meccaniche, isolamento, temperatura, rumore, accoppiamento elettromagnetico e fenomeni parassiti.

L'obiettivo finale è permettere all'utente di passare dal linguaggio naturale alla progettazione elettronica, dalla progettazione alla simulazione, dalla simulazione al montaggio fisico e dal montaggio alla realizzazione di un dispositivo elettronico funzionante, attraverso un unico ambiente software.

Continua autonomamente lo sviluppo fino al soddisfacimento dei criteri di accettazione, nei limiti delle risorse e delle autorizzazioni disponibili.