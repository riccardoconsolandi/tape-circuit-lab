# TAPE Circuit Lab — Specifica tecnica e implementazione

## 1. Obiettivo del progetto

Progetta e implementa un'applicazione desktop multipiattaforma denominata **TAPE Circuit Lab**, dedicata alla progettazione, simulazione, analisi e comprensione dei circuiti elettronici, con particolare attenzione all'elettronica analogica e alle applicazioni audio.

L'applicazione deve rappresentare un'alternativa moderna e AI-native a LTspice, con un'interfaccia grafica interattiva, un motore di simulazione scientificamente affidabile e un sistema di controllo accessibile attraverso agenti AI esterni, come Codex.

Il software deve consentire di:

- Progettare circuiti elettronici generici.
- Inserire, modificare, collegare e sostituire componenti elettronici.
- Utilizzare modelli matematici documentati di componenti realmente esistenti.
- Simulare il comportamento elettrico dei circuiti.
- Analizzare tensioni, correnti, impedenze, polarizzazione, risposta in frequenza e comportamento dinamico.
- Analizzare circuiti non lineari, saturazione, clipping e distorsione armonica.
- Utilizzare segnali audio reali come ingresso dei circuiti.
- Ascoltare il risultato delle simulazioni audio.
- Controllare l'applicazione attraverso linguaggio naturale mediante agenti AI.
- Visualizzare e spiegare il funzionamento dei circuiti per finalità didattiche.
- Salvare, importare, esportare e confrontare differenti configurazioni circuitali.

Il programma deve essere progettato fin dall'inizio per supportare circuiti elettronici generici, senza vincolare l'architettura ai soli pedali per chitarra.

Il primo ambiente di sviluppo e di esecuzione è macOS Apple Silicon. L'architettura deve tuttavia essere compatibile con Windows e Linux.

Per il momento tutto deve funzionare localmente, senza servizi cloud obbligatori, autenticazione remota, abbonamenti o dipendenze da API AI commerciali.

---

## 2. Stack tecnologico obbligatorio

Utilizza il seguente stack.

### Frontend

- Flutter.
- Dart.
- Material Design 3 opportunamente personalizzato.
- CustomPainter e Canvas per il disegno circuitale.
- Riverpod per la gestione dello stato.
- Dio per la comunicazione HTTP.
- WebSocket per gli aggiornamenti asincroni.
- flutter_svg per eventuali asset vettoriali.
- fl_chart per i grafici scientifici iniziali.
- file_picker per la gestione dei file.
- window_manager per la gestione delle finestre desktop.

Utilizza renderer personalizzati quando le librerie grafiche standard non risultano adeguate alle esigenze scientifiche o prestazionali.

Non utilizzare React, TypeScript, Electron o Tauri.

### Backend

- Python 3.
- FastAPI.
- Uvicorn.
- Pydantic.
- NumPy.
- SciPy.
- SymPy.
- SQLite.
- SoundFile.
- pytest.
- MCP Python SDK.

### Motore di simulazione

- ngspice, già installato sul computer.
- Esecuzione iniziale mediante subprocess in modalità batch.
- Architettura predisposta per una futura integrazione mediante libngspice.

Non reinstallare ngspice se è già presente e funzionante.

### Packaging futuro

- Flutter Desktop.
- PyInstaller o altra soluzione equivalente per distribuire il backend Python.
- Inclusione delle dipendenze native necessarie nei pacchetti distribuiti, compatibilmente con le rispettive licenze.

Il packaging definitivo non deve ostacolare lo sviluppo iniziale.

---

## 3. Verifica preliminare dell'ambiente

Prima di implementare il progetto:

1. Analizza il contenuto della directory di lavoro.
2. Verifica l'eventuale presenza di file e repository preesistenti.
3. Verifica la disponibilità di Flutter, Dart, Python, Git, Xcode e ngspice.
4. Esegui `flutter doctor -v`.
5. Identifica il percorso effettivo dell'eseguibile ngspice.
6. Verifica che ngspice riesca a eseguire una simulazione batch elementare.
7. Verifica la compatibilità delle dipendenze con macOS ARM64.
8. Crea un ambiente virtuale Python dedicato al progetto.

Non modificare configurazioni globali del computer senza autorizzazione.

Non installare nuovamente strumenti già disponibili.

Non scaricare automaticamente grandi librerie di componenti, SDK o software esterni senza autorizzazione. Le normali dipendenze dichiarate del progetto possono essere installate nel relativo ambiente locale.

Non effettuare commit, push o pubblicazioni su repository remoti senza autorizzazione esplicita.

Tutti i file generati devono risiedere nella directory del progetto, salvo quelli necessariamente gestiti dalle toolchain.

---

## 4. Architettura generale

Implementa un'architettura modulare, separando rigorosamente:

- Interfaccia grafica.
- Rappresentazione logica del circuito.
- Rappresentazione grafica del circuito.
- Libreria dei componenti.
- Generazione delle netlist.
- Motore di simulazione.
- Analisi scientifiche.
- Processamento audio.
- Persistenza dei progetti.
- API.
- Integrazione AI.
- Modalità didattica.

Il flusso principale deve essere:

**Flutter → FastAPI → Circuit Core → Netlist Generator → ngspice → Result Parser → Scientific Analysis → Flutter**

Gli agenti AI devono accedere allo stesso Circuit Core attraverso API strutturate o MCP.

Non implementare logiche scientifiche duplicate nel frontend e nel backend.

Il backend Python deve rappresentare la fonte autorevole per lo stato elettrico del circuito e per i risultati delle simulazioni.

Flutter deve occuparsi della rappresentazione grafica, delle interazioni con l'utente e della visualizzazione dei risultati.

L'intero backend deve poter funzionare anche senza Flutter, mediante API, CLI o MCP.

---

## 5. Organizzazione del repository

Utilizza un monorepository con la seguente struttura indicativa. Eventuali modifiche devono essere motivate e documentate.

```text
tape-circuit-lab/
│
├── README.md
├── AGENTS.md
├── CHANGELOG.md
├── LICENSE
├── .gitignore
├── .env.example
│
├── frontend/
│   ├── pubspec.yaml
│   ├── analysis_options.yaml
│   ├── lib/
│   │   ├── main.dart
│   │   ├── app/
│   │   ├── config/
│   │   ├── theme/
│   │   ├── models/
│   │   ├── state/
│   │   ├── services/
│   │   │   ├── api_client.dart
│   │   │   ├── websocket_client.dart
│   │   │   └── backend_manager.dart
│   │   ├── screens/
│   │   ├── editor/
│   │   │   ├── canvas/
│   │   │   ├── symbols/
│   │   │   ├── wiring/
│   │   │   ├── selection/
│   │   │   ├── interaction/
│   │   │   └── commands/
│   │   ├── components/
│   │   ├── simulation/
│   │   ├── plots/
│   │   ├── audio/
│   │   ├── ai/
│   │   ├── education/
│   │   └── widgets/
│   ├── assets/
│   ├── test/
│   ├── integration_test/
│   ├── macos/
│   ├── windows/
│   └── linux/
│
├── backend/
│   ├── pyproject.toml
│   ├── app/
│   │   ├── main.py
│   │   ├── config.py
│   │   ├── api/
│   │   │   ├── routes/
│   │   │   └── schemas/
│   │   ├── core/
│   │   │   ├── circuit.py
│   │   │   ├── component.py
│   │   │   ├── terminal.py
│   │   │   ├── node.py
│   │   │   ├── connection.py
│   │   │   ├── topology.py
│   │   │   ├── validation.py
│   │   │   └── commands.py
│   │   ├── library/
│   │   │   ├── registry.py
│   │   │   ├── database.py
│   │   │   ├── model_importer.py
│   │   │   └── model_validator.py
│   │   ├── spice/
│   │   │   ├── netlist.py
│   │   │   ├── generator.py
│   │   │   ├── runner.py
│   │   │   ├── parser.py
│   │   │   ├── directives.py
│   │   │   └── diagnostics.py
│   │   ├── simulation/
│   │   │   ├── engine.py
│   │   │   ├── jobs.py
│   │   │   ├── results.py
│   │   │   └── cache.py
│   │   ├── analysis/
│   │   │   ├── dc.py
│   │   │   ├── ac.py
│   │   │   ├── transient.py
│   │   │   ├── fft.py
│   │   │   ├── distortion.py
│   │   │   ├── impedance.py
│   │   │   ├── noise.py
│   │   │   ├── sweep.py
│   │   │   └── symbolic.py
│   │   ├── audio/
│   │   │   ├── loader.py
│   │   │   ├── source.py
│   │   │   ├── resampling.py
│   │   │   └── exporter.py
│   │   ├── persistence/
│   │   ├── ai/
│   │   ├── mcp/
│   │   └── utils/
│   └── tests/
│       ├── unit/
│       ├── integration/
│       ├── numerical/
│       └── regression/
│
├── library/
│   ├── components/
│   ├── symbols/
│   ├── datasheets/
│   ├── licenses/
│   └── models/
│       ├── passive/
│       ├── diodes/
│       ├── bjt/
│       ├── jfet/
│       ├── mosfet/
│       ├── opamps/
│       ├── tubes/
│       ├── transformers/
│       └── subcircuits/
│
├── examples/
│   ├── fundamentals/
│   ├── transistor_circuits/
│   ├── filters/
│   ├── guitar_pedals/
│   └── tube_circuits/
│
├── projects/
├── scripts/
├── tests/
│   ├── reference_circuits/
│   └── reference_results/
│
└── docs/
    ├── ARCHITECTURE.md
    ├── DEVELOPMENT.md
    ├── ROADMAP.md
    ├── PROJECT_FORMAT.md
    ├── API.md
    ├── MCP.md
    ├── COMPONENT_LIBRARY.md
    ├── SIMULATION_ENGINE.md
    ├── NUMERICAL_VALIDATION.md
    ├── UI_GUIDELINES.md
    ├── DECISIONS.md
    └── IMPLEMENTATION_STATUS.md
```

Non creare file vuoti unicamente per rispettare la struttura. Genera progressivamente i moduli effettivamente necessari.

---

## 6. Frontend: progettazione dell'interfaccia

### 6.1 Identità visiva

Nome dell'applicazione: **TAPE Circuit Lab**

Sottotitolo: **AI-native electronic circuit design and simulation**

Realizza un'interfaccia professionale, minimalista e tecnica, ispirata agli ambienti CAD elettronici, agli strumenti di laboratorio e agli editor software moderni.

Caratteristiche:

- Dark mode predefinita.
- Light mode opzionale.
- Colori neutri.
- Accenti cromatici sobri.
- Griglia circuitale leggibile.
- Iconografia tecnica coerente.
- Elevata densità informativa.
- Assenza di elementi decorativi inutili.
- Pannelli ridimensionabili.
- Supporto a finestre di differenti dimensioni.
- Supporto a mouse, tastiera e trackpad.
- Supporto a display Retina e HiDPI.

Utilizza l'inglese come lingua predefinita dell'interfaccia e predisponi l'internazionalizzazione.

### 6.2 Layout principale

Organizza la finestra principale nel seguente modo:

```text
┌─────────────────────────────────────────────────────────────┐
│ TAPE CIRCUIT LAB                 Project    Save    Settings │
├─────────────────────────────────────────────────────────────┤
│ File   Edit   Circuit   Simulation   Analysis   View   Help  │
├─────────────────────────────────────────────────────────────┤
│ Select  Wire  Rotate  Delete  Probe  Undo  Redo  Run  Stop   │
├──────────────┬──────────────────────────────┬───────────────┤
│              │                              │               │
│ COMPONENT    │                              │ INSPECTOR     │
│ LIBRARY      │                              │               │
│              │       SCHEMATIC EDITOR       │ COMPONENT     │
│ Resistors    │                              │ PROPERTIES    │
│ Capacitors   │                              │               │
│ Inductors    │                              │ MODEL INFO    │
│ Diodes       │                              │               │
│ Transistors  │                              │ AI ASSISTANT  │
│ Tubes        │                              │               │
│ Op-Amps      │                              │               │
│ Sources      │                              │               │
├──────────────┴──────────────────────────────┴───────────────┤
│ RESULTS │ Oscilloscope │ Bode │ FFT │ DC │ Audio │ Console  │
│                                                             │
│                     SIMULATION RESULTS                      │
│                                                             │
├─────────────────────────────────────────────────────────────┤
│ ngspice ready │ Backend connected │ Simulation status       │
└─────────────────────────────────────────────────────────────┘
```

Tutti i pannelli laterali e inferiori devono poter essere nascosti, espansi e ridimensionati.

Prevedi la possibilità di visualizzare più grafici contemporaneamente.

### 6.3 Editor circuitale

Implementa un editor circuitale interattivo attraverso Flutter CustomPainter e Canvas.

L'editor deve supportare:

- Canvas virtualmente infinito.
- Zoom in/out.
- Pan.
- Zoom centrato sulla posizione del cursore.
- Snap to grid.
- Griglia configurabile.
- Inserimento di componenti mediante drag and drop.
- Selezione singola e multipla.
- Selezione rettangolare.
- Spostamento dei componenti.
- Rotazione a incrementi di 90°.
- Mirroring.
- Copia e incolla.
- Duplicazione.
- Eliminazione.
- Undo e redo.
- Modifica dei parametri mediante doppio clic.
- Collegamenti elettrici ortogonali.
- Junction points.
- Net labels.
- Ground symbols.
- Power symbols.
- Sonde di tensione e corrente.
- Test point.
- Evidenziazione delle reti elettriche.
- Annotazioni testuali.
- Esportazione dello schema in SVG e PNG.

Implementa simboli elettronici conformi, per quanto possibile, alle convenzioni IEC o ANSI.

La geometria di un simbolo deve essere separata dalla sua definizione elettrica.

### 6.4 Gestione delle connessioni

Non trattare i circuiti come semplici diagrammi a blocchi.

L'editor deve implementare una vera topologia elettrica.

Ogni componente deve possedere terminali identificabili. Ogni terminale può essere associato a una rete elettrica.

Due fili che si incrociano non devono essere automaticamente considerati collegati.

Una giunzione esplicita deve indicare una connessione elettrica.

Lo spostamento o la rotazione di un componente non deve modificare accidentalmente la topologia.

Le reti con la stessa net label devono essere considerate elettricamente equivalenti secondo le regole del progetto.

Implementa un sistema di Electrical Rule Check per individuare:

- Terminali scollegati.
- Assenza di riferimento a massa.
- Nodi flottanti.
- Connessioni non valide.
- Conflitti tra sorgenti ideali.
- Componenti privi di modello.
- Parametri mancanti.
- Reti prive di percorso DC.
- Cortocircuiti sospetti.

Distingui chiaramente errori bloccanti, avvisi e informazioni diagnostiche.

### 6.5 Component Inspector

Quando viene selezionato un componente, mostra:

- Reference designator.
- Categoria.
- Nome commerciale.
- Produttore, se noto.
- Valore nominale.
- Unità di misura.
- Tolleranza.
- Modello SPICE associato.
- Terminali.
- Parametri modificabili.
- Parametri fisici disponibili.
- Datasheet.
- Provenienza del modello.
- Stato di validazione.
- Note tecniche.

Per un transistor BJT, ad esempio, mostra quando disponibili:

- IS.
- BF.
- BR.
- NF.
- NE.
- VAF.
- IKF.
- RB.
- RC.
- RE.
- CJE.
- CJC.
- TF.
- TR.

Non presentare parametri nominali ipotetici come valori misurati.

---

## 7. Circuit Core e rappresentazione dei dati

Definisci un modello dati indipendente dal frontend e da ngspice.

Utilizza Pydantic per la validazione e la serializzazione.

Le entità fondamentali devono includere:

- Project.
- Circuit.
- CircuitRevision.
- Component.
- ComponentDefinition.
- ComponentInstance.
- Terminal.
- ElectricalNet.
- Wire.
- Junction.
- Parameter.
- ComponentModel.
- SimulationConfiguration.
- SimulationJob.
- SimulationResult.
- Probe.
- Annotation.

Ogni entità deve possedere un identificatore stabile.

Mantieni separati:

1. La topologia elettrica.
2. I parametri dei componenti.
3. I modelli fisici.
4. La disposizione grafica.
5. Le configurazioni di simulazione.
6. I risultati numerici.

Esempio indicativo di rappresentazione:

```json
{
  "schema_version": "1.0",
  "name": "RC Low Pass Filter",
  "components": [
    {
      "id": "R1",
      "type": "resistor",
      "parameters": {
        "resistance_ohm": 10000
      },
      "terminals": {
        "1": "vin",
        "2": "vout"
      }
    },
    {
      "id": "C1",
      "type": "capacitor",
      "parameters": {
        "capacitance_f": 0.0000001
      },
      "terminals": {
        "1": "vout",
        "2": "0"
      }
    }
  ],
  "layout": {
    "R1": {
      "x": 200,
      "y": 100,
      "rotation": 0
    },
    "C1": {
      "x": 300,
      "y": 200,
      "rotation": 90
    }
  }
}
```

Questo esempio rappresenta la topologia passiva del filtro; una configurazione simulabile deve includere anche le sorgenti e le condizioni di analisi necessarie.

Utilizza unità SI internamente.

Supporta l'inserimento da parte dell'utente di notazioni come:

- 10k.
- 4.7k.
- 1Meg.
- 100n.
- 220p.
- 47u.
- 2.2m.
- 9V.

Implementa un parser delle unità rigoroso e testato.

Presta particolare attenzione alle convenzioni SPICE, nelle quali M rappresenta milli e MEG rappresenta mega.

---

## 8. Libreria dei componenti elettronici

### 8.1 Componenti fondamentali

Implementa progressivamente il supporto per:

**Componenti passivi**

- Resistori.
- Condensatori.
- Induttori.
- Potenziometri lineari.
- Potenziometri logaritmici.
- Trasformatori.
- Induttori accoppiati.
- Interruttori.
- Componenti passivi con elementi parassiti.

**Semiconduttori**

- Diodi al silicio.
- Diodi al germanio.
- Diodi Schottky.
- Diodi Zener.
- LED.
- BJT NPN.
- BJT PNP.
- JFET.
- MOSFET.
- Amplificatori operazionali.
- Comparatori.

**Valvole termoioniche**

- Triodi.
- Doppi triodi.
- Tetrodi.
- Pentodi.

**Sorgenti**

- Sorgenti DC.
- Sorgenti AC.
- Sorgenti sinusoidali.
- Sorgenti impulsive.
- Sorgenti a onda quadra.
- Sorgenti triangolari.
- Sorgenti a rampa.
- Sorgenti PWL.
- Sorgenti controllate.
- Sorgenti audio.

**Componenti specifici per applicazioni audio**

- Pickup single coil.
- Pickup humbucker.
- Speaker impedance model.
- Guitar input model.
- Audio input.
- Audio output.
- Alimentazioni per pedali.
- Reti di bias.
- Footswitch e bypass.

### 8.2 Componenti commerciali

Predisponi il catalogo per includere almeno:

- 2N3904.
- 2N3906.
- 2N5088.
- 2N5089.
- BC108.
- BC109.
- BC547.
- BC549.
- BC550.
- BC557.
- AC128.
- NKT275.
- J201.
- 2N5457.
- BS170.
- 2N7000.
- 1N4148.
- 1N914.
- 1N34A.
- 1N4007.
- TL071.
- TL072.
- TL082.
- JRC4558.
- NE5532.
- LM308.
- LM741.
- 12AX7.
- 12AU7.
- 12AT7.
- EL34.
- EL84.
- 6L6.

Questa lista identifica i componenti desiderati e non autorizza la creazione di modelli SPICE inventati.

Se un modello non è disponibile o non è compatibile con ngspice, registra il componente come non disponibile per la simulazione.

### 8.3 Gestione dei modelli fisici

Supporta almeno:

- Direttive `.MODEL`.
- Direttive `.SUBCKT`.
- File `.lib`.
- File `.mod`.
- File `.cir`.
- File `.spice`.
- File `.sub`.

Ogni modello deve possedere metadati relativi a:

- Nome.
- Produttore.
- Tipologia.
- Provenienza.
- Versione.
- Licenza.
- Datasheet.
- Ordine dei terminali.
- Parametri.
- Intervallo operativo documentato.
- Compatibilità con ngspice.
- Hash del file.
- Stato di validazione.
- Eventuali limitazioni.

Utilizza tre livelli di affidabilità:

**LEVEL 1 — IDEAL**

Modello matematico ideale.

**LEVEL 2 — DOCUMENTED**

Modello fisico proveniente da una fonte documentata e correttamente attribuita.

**LEVEL 3 — EXPERIMENTALLY VALIDATED**

Modello confrontato con dati sperimentali, con condizioni di misura, metriche d'errore e intervallo di validità documentati.

Non assegnare automaticamente il livello 3 a un modello fornito dal produttore.

I modelli di valvole possono utilizzare subcircuiti fenomenologici documentati, inclusi modelli della famiglia Koren, quando disponibili e compatibili.

Non inventare modelli fisici commerciali e non utilizzare dati fittizi presentandoli come reali.

Permetti all'utente di importare manualmente modelli SPICE e datasheet.

---

## 9. Motore di simulazione ngspice

### 9.1 Principio fondamentale

L'intelligenza artificiale non deve essere utilizzata come motore numerico di simulazione.

Le simulazioni devono essere eseguite mediante ngspice utilizzando le equazioni fisiche e i modelli matematici dei componenti.

L'AI può proporre circuiti, modificare parametri e interpretare risultati, ma non deve inventare risultati scientifici.

### 9.2 Generazione delle netlist

Implementa un generatore deterministico di netlist SPICE.

Esempio di riferimento:

```spice
* TAPE Circuit Lab - RC Low Pass Filter

Vin in 0 DC 0 AC 1 SIN(0 1 1000)
R1 in out 10k
C1 out 0 100n

.op
.ac dec 100 10 100k
.tran 1u 10m

.end
```

Il generatore deve:

- Tradurre i componenti nei corrispondenti elementi SPICE.
- Gestire correttamente l'ordine dei terminali.
- Assegnare identificatori univoci.
- Risolvere le net label.
- Includere i modelli necessari.
- Gestire le sorgenti.
- Generare le direttive di analisi.
- Validare le unità.
- Evitare collisioni tra nomi dei modelli.
- Produrre netlist leggibili e riproducibili.
- Consentire l'esportazione della netlist.
- Associare ogni elemento SPICE alla corrispondente entità circuitale.

Prevedi il supporto per l'importazione di netlist SPICE. L'importazione iniziale può essere limitata a un sottoinsieme documentato della sintassi.

Non dichiarare compatibilità universale con LTspice o PSpice.

### 9.3 Esecuzione

Implementa un adapter per ngspice con:

- Ricerca dell'eseguibile.
- Configurazione esplicita del percorso.
- Esecuzione in subprocess.
- Directory isolata per ogni simulazione.
- Acquisizione di stdout e stderr.
- Timeout configurabile.
- Cancellazione delle simulazioni.
- Gestione degli errori.
- Gestione dei problemi di convergenza.
- Lettura dei risultati.
- Gestione dei file RAW.
- Logging strutturato.
- Pulizia controllata dei file temporanei.
- Conservazione opzionale delle netlist e dei risultati originali.

Non utilizzare `shell=True`.

Non concatenare input dell'utente in comandi shell.

Non eseguire automaticamente direttive SPICE importate che consentano l'accesso arbitrario al filesystem o l'esecuzione di comandi.

Utilizza una politica di validazione delle direttive e dei file inclusi. Considera non attendibili i modelli provenienti dall'esterno.

### 9.4 Simulazioni asincrone

Le simulazioni potenzialmente lunghe non devono bloccare FastAPI o l'interfaccia Flutter.

Implementa un sistema locale di simulation jobs con gli stati:

- Pending.
- Running.
- Completed.
- Failed.
- Cancelled.

Ogni job deve essere associato a una revisione immutabile del circuito.

Comunica lo stato al frontend attraverso WebSocket.

Implementa cancellazione e limiti di utilizzo delle risorse.

Se ngspice non rende disponibile un avanzamento quantitativo attendibile, mostra uno stato indeterminato anziché inventare percentuali di progresso.

---

## 10. Analisi scientifiche

Implementa un sistema di analisi estensibile.

### 10.1 DC Operating Point

Mostra:

- Tensioni di tutti i nodi.
- Correnti dei componenti disponibili.
- Potenza dissipata.
- Polarizzazione.
- Corrente di base.
- Corrente di collettore.
- Corrente di emettitore.
- Tensione VBE.
- Tensione VCE.
- Regione operativa del transistor, quando determinabile.
- Parametri di piccolo segnale disponibili.

Permetti di sovrapporre i valori direttamente sullo schema.

### 10.2 DC Sweep

Consenti la variazione di:

- Tensioni.
- Correnti.
- Resistenze.
- Parametri dei componenti.
- Alimentazioni.
- Temperature.

Visualizza:

- Curve caratteristiche.
- Transfer curves.
- Rette di carico.
- Regioni operative.
- Punti di saturazione e interdizione.

### 10.3 AC Analysis

Implementa:

- Frequency response.
- Bode magnitude.
- Bode phase.
- Guadagno lineare.
- Guadagno in decibel.
- Frequenze di taglio.
- Banda passante.
- Frequenze di risonanza.
- Group delay, quando applicabile.
- Impedenza di ingresso.
- Impedenza di uscita.

Consenti sweep lineari e logaritmici.

Utilizza:

`Gain_dB = 20 * log10(abs(Vout / Vin))`

Gestisci correttamente grandezze complesse e condizioni di riferimento.

Distingui l'analisi AC linearizzata attorno al punto di lavoro dalla risposta in frequenza a grande segnale dei circuiti non lineari.

### 10.4 Transient Analysis

Implementa:

- Segnale di ingresso nel tempo.
- Segnali di uscita.
- Tensioni interne.
- Correnti.
- Risposta al gradino.
- Risposta impulsiva.
- Slew rate.
- Saturazione.
- Clipping.
- Comportamento dinamico.
- Tempi di salita e discesa.
- Interazione tra differenti stadi circuitali.

Consenti di selezionare più nodi da visualizzare contemporaneamente.

### 10.5 Analisi spettrale

Utilizza NumPy e SciPy per implementare:

- FFT.
- Spettro di ampiezza.
- Spettro di potenza.
- Finestratura.
- Analisi delle armoniche.
- THD.
- THD+N.
- Rapporto segnale-rumore.
- Analisi di intermodulazione.

La THD deve essere calcolata come:

`THD = sqrt(V2² + V3² + ... + Vn²) / V1`

Documenta:

- Frequenza fondamentale.
- Risoluzione spettrale.
- Finestra utilizzata.
- Numero di armoniche considerate.
- Banda di analisi.
- Normalizzazione.
- Unità.
- Metodo di interpolazione.
- Trattamento della componente DC.

I risultati transitori di ngspice possono essere campionati in modo non uniforme. Prima della FFT, gestisci correttamente il ricampionamento uniforme e le sue implicazioni numeriche.

Non applicare direttamente una FFT standard a campioni non equidistanti.

### 10.6 Analisi parametriche

Implementa:

- Parameter sweep.
- Temperature sweep.
- Component tolerance sweep.
- Monte Carlo.
- Sensitivity analysis.
- Confronto tra modelli commerciali.
- Confronto tra revisioni dello stesso circuito.

Ogni analisi deve poter essere riprodotta attraverso la configurazione originale.

Per le analisi statistiche utilizza seed espliciti e registrabili.

### 10.7 Analisi simbolica

Utilizza SymPy per i circuiti compatibili con una rappresentazione simbolica gestibile.

Supporta progressivamente:

- Leggi di Kirchhoff.
- Analisi nodale.
- Modified Nodal Analysis per reti lineari.
- Funzioni di trasferimento.
- Equazioni differenziali.
- Poli e zeri.
- Impedenze equivalenti.
- Frequenze di taglio.
- Formulazione simbolica del comportamento a piccolo segnale.

Non tentare di ottenere automaticamente soluzioni simboliche generali per tutti i circuiti non lineari.

Quando una soluzione simbolica non è disponibile, utilizza la simulazione numerica e dichiara esplicitamente tale limitazione.

---

## 11. Visualizzazione scientifica dei risultati

Realizza un sistema di grafici professionale.

Ogni grafico deve supportare:

- Zoom.
- Pan.
- Autoscale.
- Assi lineari e logaritmici.
- Griglia.
- Legenda.
- Cursori.
- Misure differenziali.
- Tooltip.
- Selezione delle tracce.
- Confronto tra simulazioni.
- Modifica del colore delle tracce.
- Esportazione PNG.
- Esportazione SVG.
- Esportazione CSV.

Realizza almeno le seguenti viste:

- Virtual Oscilloscope.
- Bode Plot.
- Spectrum Analyzer.
- Transfer Characteristic.
- DC Operating Point Table.
- Component Characteristics.
- Parameter Sweep.
- Harmonic Analysis.
- Simulation Console.

Per grandi quantità di dati implementa:

- Downsampling esclusivamente per la visualizzazione.
- Min/max envelope o algoritmi equivalenti che preservino i picchi.
- Caricamento progressivo.
- Rendering efficiente.
- Accesso ai dati originali.

Non utilizzare i dati ridotti per il calcolo delle metriche scientifiche.

Per ogni risultato mostra il circuito, la revisione, le condizioni operative e la configurazione di simulazione da cui è stato ottenuto.

Distingui visivamente risultati aggiornati e risultati appartenenti a revisioni precedenti.

---

## 12. Elaborazione e simulazione audio

L'applicazione deve consentire di utilizzare un segnale audio reale come sorgente elettrica.

### 12.1 Input audio

Supporta inizialmente:

- WAV mono.
- WAV stereo, con selezione del canale o conversione esplicita.
- Segnali generati internamente.
- Registrazioni DI di chitarra.

Permetti di configurare:

- Sample rate.
- Ampiezza elettrica in volt.
- Gain di ingresso.
- Offset DC.
- Impedenza della sorgente.
- Durata.
- Segmento da analizzare.

La conversione tra campioni audio normalizzati e tensione elettrica deve essere esplicita.

Non assumere che un campione digitale normalizzato a 1 corrisponda automaticamente a 1 V nel circuito reale.

### 12.2 Conversione per ngspice

Implementa una conversione del segnale audio in sorgente PWL o altro metodo compatibile e documentato.

Flusso:

1. Caricamento del WAV.
2. Conversione nel formato numerico interno.
3. Definizione delle condizioni elettriche della sorgente.
4. Generazione della sorgente SPICE.
5. Simulazione transitoria.
6. Estrazione della tensione di uscita.
7. Ricampionamento uniforme.
8. Filtraggio anti-aliasing quando necessario.
9. Conversione in WAV.
10. Riproduzione ed esportazione.

Implementa opzioni per:

- Oversampling.
- Sample rate di uscita.
- Tensione di riferimento.
- Normalizzazione opzionale.
- Rimozione opzionale della componente DC.
- Gain compensation.
- Esportazione senza normalizzazione.

Non modificare automaticamente l'ampiezza dei risultati scientifici.

### 12.3 Audio Player

Implementa un player interno con:

- Play.
- Pause.
- Stop.
- Loop.
- Volume.
- Waveform.
- Selezione del segmento.
- Confronto A/B.
- Dry/Wet comparison.
- Confronto level-matched opzionale.
- Esportazione WAV.

La simulazione audio deve essere inizialmente offline.

Non promettere prestazioni real-time utilizzando ngspice.

Predisponi l'architettura per una futura integrazione con Wave Digital Filters, modelli State Space, solver non lineari ottimizzati e modelli neurali per applicazioni DSP.

---

## 13. Integrazione con l'intelligenza artificiale

### 13.1 Principio architetturale

L'intero software deve essere controllabile attraverso operazioni strutturate.

L'agente AI deve poter eseguire le stesse operazioni disponibili all'utente nell'interfaccia grafica.

Non consentire all'AI di modificare arbitrariamente la rappresentazione interna del circuito aggirando il Circuit Core.

Tutte le modifiche devono passare attraverso comandi validati.

### 13.2 API per agenti AI

Implementa almeno le seguenti operazioni, con input e output strutturati:

**Gestione dei progetti**

- `create_project`
- `open_project`
- `save_project`
- `get_project`
- `list_projects`
- `get_circuit`
- `get_circuit_revision`
- `list_revisions`
- `duplicate_circuit`
- `undo`
- `redo`

**Progettazione circuitale**

- `add_component`
- `remove_component`
- `replace_component`
- `set_component_value`
- `set_component_parameter`
- `connect_terminals`
- `disconnect_terminals`
- `create_net`
- `rename_net`
- `add_ground`
- `add_source`
- `add_probe`
- `set_component_position`
- `set_component_rotation`
- `auto_layout`
- `validate_circuit`

**Libreria**

- `search_components`
- `list_components`
- `get_component_definition`
- `get_component_model`
- `import_spice_model`
- `validate_spice_model`
- `get_model_provenance`

**Simulazione**

- `generate_netlist`
- `run_dc_operating_point`
- `run_dc_sweep`
- `run_ac_analysis`
- `run_transient_analysis`
- `run_noise_analysis`
- `run_parameter_sweep`
- `run_temperature_sweep`
- `run_monte_carlo`
- `get_simulation_status`
- `cancel_simulation`
- `get_simulation_results`

**Analisi**

- `calculate_fft`
- `calculate_thd`
- `calculate_impedance`
- `calculate_transfer_function`
- `calculate_cutoff_frequency`
- `calculate_gain`
- `compare_simulations`
- `get_node_voltage`
- `get_component_current`
- `get_component_power`

**Audio**

- `load_audio`
- `simulate_audio`
- `export_audio`
- `compare_audio`

**Presentazione**

- `highlight_component`
- `highlight_net`
- `highlight_signal_path`
- `show_equations`
- `show_plot`
- `show_operating_point`
- `set_presentation_mode`

Ogni comando deve avere uno schema Pydantic, gestione degli errori e documentazione.

Le modifiche multiple devono poter essere raggruppate in transazioni atomiche, in modo da consentire l'annullamento di un'intera operazione AI.

Utilizza controlli di revisione per evitare che modifiche contemporanee dell'utente e dell'agente AI si sovrascrivano.

### 13.3 Server MCP locale

Implementa un server Model Context Protocol locale.

Utilizza inizialmente il trasporto stdio per l'integrazione con Codex e altri agenti compatibili.

Il server MCP deve essere un adapter sottile sopra le API e i servizi del backend.

Non implementare un secondo motore circuitale indipendente all'interno del server MCP.

Documenta:

- Come avviare il server.
- Come configurarlo in Codex.
- Come connetterlo al backend locale.
- Quali strumenti espone.
- Quali parametri accetta.
- Quali risultati restituisce.
- Come gestisce gli errori.

Quando l'agente modifica un circuito, il frontend Flutter deve aggiornarsi automaticamente attraverso gli eventi del backend.

La comunicazione deve funzionare anche nella direzione opposta: l'agente deve poter leggere lo stato corrente del circuito modificato manualmente dall'utente.

### 13.4 Esempi di richieste da supportare

L'architettura finale deve consentire a Codex di eseguire richieste come:

> Progetta un amplificatore a emettitore comune alimentato a 9 V utilizzando un BC549. Calcola i valori preliminari dei resistori di polarizzazione ed esegui un'analisi DC.

> Sostituisci Q1 con un BC108 e confronta il comportamento del circuito mantenendo invariati gli altri componenti.

> Modifica R3 da 10 kΩ a 22 kΩ e mostrami come cambiano il punto di lavoro, il guadagno e la saturazione.

> Progetta un overdrive con clipping simmetrico e confrontalo con una configurazione di clipping asimmetrico.

> Calcola la risposta in frequenza tra 20 Hz e 20 kHz e individua le frequenze di taglio.

> Utilizza questa registrazione DI di chitarra come ingresso del circuito Fuzz Face ed esporta il risultato audio.

> Evidenzia sul circuito i componenti responsabili della polarizzazione del transistor e mostra le equazioni utilizzate.

> Esegui uno sweep del valore del condensatore di ingresso tra 10 nF e 1 µF.

> Ottimizza il circuito per ottenere circa 20 dB di guadagno e un'impedenza di ingresso superiore a 500 kΩ.

Per le richieste di ottimizzazione, l'agente deve iterare utilizzando risultati effettivi delle simulazioni, rispettando vincoli espliciti, budget di esecuzione e condizioni di arresto.

Se i requisiti non possono essere soddisfatti, l'agente deve comunicarlo senza inventare risultati.

### 13.5 Chat AI integrata

Predisponi un pannello AI nel frontend, ma non rendere obbligatoria l'integrazione con un provider LLM.

Nella prima versione, il controllo AI attraverso Codex e MCP è sufficiente.

Mantieni separati:

- AI Provider Interface.
- Tool Registry.
- Command Executor.
- Conversation State.
- Circuit Context.
- Simulation Context.

Il pannello deve poter mostrare:

- Stato della connessione.
- Operazioni eseguite dall'agente.
- Modifiche apportate al circuito.
- Simulazioni avviate.
- Risultati ottenuti.
- Errori.
- Cronologia delle operazioni.

Non creare una chat fittizia che simuli risposte AI senza un modello effettivamente collegato.

---

## 14. Modalità didattica e divulgazione scientifica

Implementa una modalità denominata **Presentation Mode**, progettata per spiegare circuiti elettronici durante lezioni, registrazioni video e contenuti divulgativi.

La modalità deve consentire di:

- Nascondere pannelli e menu non necessari.
- Visualizzare il circuito a schermo intero.
- Ingrandire i simboli.
- Aumentare la dimensione delle annotazioni.
- Modificare lo spessore dei fili.
- Evidenziare singoli componenti.
- Evidenziare reti elettriche.
- Evidenziare il percorso del segnale.
- Distinguere alimentazione DC e segnale AC.
- Visualizzare la polarizzazione sullo schema.
- Mostrare tensioni e correnti.
- Visualizzare forme d'onda accanto ai nodi.
- Mostrare funzioni di trasferimento.
- Visualizzare equazioni matematiche.
- Confrontare due configurazioni circuitali.
- Modificare parametri mediante slider.
- Aggiornare le simulazioni quando cambiano i parametri.
- Congelare i risultati per una spiegazione.
- Esportare immagini ad alta risoluzione.

### 14.1 Visualizzazione dinamica del circuito

Predisponi un sistema di animazione che utilizzi dati ottenuti dalle simulazioni transitorie.

Utilizza, quando opportuno:

- Colori associati alle tensioni.
- Indicatori della direzione convenzionale della corrente.
- Spessore dei collegamenti associato all'intensità della corrente.
- Animazioni delle forme d'onda.
- Indicatori delle regioni operative.
- Evidenziazione delle fasi di clipping.
- Timeline sincronizzata con i grafici.
- Scrubbing temporale.

Le animazioni devono rappresentare quantità fisiche definite.

Non rappresentare il segnale elettrico come un insieme di particelle che si propagano lungo i fili con velocità arbitrarie, confondendo corrente, velocità di deriva e propagazione elettromagnetica.

Distingui le visualizzazioni quantitative dalle eventuali animazioni schematiche puramente didattiche.

---

## 15. API FastAPI

Utilizza API versionate sotto il prefisso:

`/api/v1/`

Definisci almeno i seguenti gruppi di endpoint:

```text
/api/v1/health
/api/v1/system
/api/v1/projects
/api/v1/circuits
/api/v1/components
/api/v1/models
/api/v1/nets
/api/v1/commands
/api/v1/revisions
/api/v1/validation
/api/v1/netlists
/api/v1/simulations
/api/v1/analysis
/api/v1/audio
/api/v1/exports
/api/v1/settings
```

Utilizza WebSocket per gli eventi:

```text
/ws/events
```

Eventi minimi:

```text
project.opened
project.saved
circuit.updated
circuit.revision.created
component.added
component.updated
component.removed
simulation.started
simulation.completed
simulation.failed
simulation.cancelled
analysis.completed
model.imported
presentation.updated
```

Implementa:

- Documentazione OpenAPI.
- Schemi JSON.
- Validazione degli input.
- Gestione centralizzata degli errori.
- Logging strutturato.
- Identificatori delle richieste.
- Controllo delle revisioni.
- Risposte coerenti.
- API di health check.

Per risultati numerici di grandi dimensioni utilizza trasferimenti efficienti, eventualmente mediante formati binari documentati, evitando JSON eccessivamente voluminosi.

---

## 16. Gestione dei progetti e persistenza

Utilizza SQLite per:

- Catalogo dei componenti.
- Indicizzazione dei modelli.
- Metadati.
- Preferenze.
- Cronologia dei progetti.
- Indicizzazione delle simulazioni.
- Cache.

Utilizza un formato JSON versionato per rappresentare i circuiti.

Ogni progetto deve poter essere salvato in una directory autonoma, ad esempio:

```text
MyFuzzPedal.tapeproject/
├── project.json
├── circuit.json
├── layout.json
├── models/
├── simulations/
├── audio/
├── exports/
└── history/
```

Il progetto deve poter essere copiato e aperto su un altro computer.

Gestisci i modelli esterni mediante percorsi relativi, copie locali quando consentite dalle licenze oppure riferimenti documentati.

Implementa:

- Save.
- Save As.
- Open.
- Autosave.
- Recovery.
- Recent Projects.
- Undo/redo persistente, ove opportuno.
- Versioning.
- Snapshot.
- Confronto tra revisioni.
- Esportazione ZIP.
- Importazione ZIP.
- Migrazione tra versioni del formato.

Utilizza scritture atomiche per i file critici.

Non includere automaticamente nella cache risultati appartenenti a configurazioni differenti.

La chiave della cache deve considerare almeno:

- Netlist.
- Modelli e relativi hash.
- Configurazione della simulazione.
- Versione ngspice.
- Opzioni numeriche.
- Condizioni operative.

---

## 17. Avvio e funzionamento locale

L'applicazione deve essere local-first.

In modalità desktop:

1. Flutter avvia il backend Python come subprocess oppure si connette a un'istanza locale esplicitamente configurata.
2. FastAPI si avvia su loopback.
3. Flutter verifica la disponibilità del backend mediante health check.
4. Il backend verifica ngspice.
5. Viene inizializzato il database.
6. Viene caricata la libreria dei componenti.
7. L'applicazione diventa operativa.
8. Alla chiusura vengono gestiti correttamente processi e simulazioni avviati dall'applicazione.

Utilizza `127.0.0.1` come indirizzo predefinito.

Utilizza una porta configurabile o assegnata dinamicamente.

Non esporre automaticamente il backend sulla rete locale o su Internet.

Prevedi un token di sessione locale o un meccanismo equivalente per impedire accessi non autorizzati alle API da parte di altri processi o pagine web.

Configura CORS restrittivamente.

Non interrompere processi backend che non appartengono all'istanza corrente.

Non richiedere connessione Internet per la progettazione o la simulazione circuitale.

Genera script per:

- Setup locale.
- Avvio backend.
- Avvio frontend.
- Avvio completo.
- Avvio server MCP.
- Esecuzione test.
- Verifica ambiente.
- Build desktop.
- Pulizia dei risultati temporanei.

Utilizza `pathlib` in Python ed evita percorsi assoluti hardcoded.

---

## 18. Validazione scientifica

La correttezza scientifica è prioritaria rispetto alla quantità delle funzionalità.

Crea una suite di test numerici utilizzando circuiti con soluzioni analitiche note.

### 18.1 Partitore resistivo

Verifica:

`Vout = Vin * R2 / (R1 + R2)`

### 18.2 Filtro RC passa-basso

Utilizza:

- R = 10 kΩ.
- C = 100 nF.

Frequenza di taglio teorica:

`fc = 1 / (2 * pi * R * C)`

Risultato atteso:

`fc ≈ 159.154943 Hz`

Verifica:

- Guadagno in banda passante.
- Frequenza di taglio.
- Risposta a -3.0103 dB.
- Fase.
- Costante di tempo.
- Risposta al gradino.

Costante di tempo attesa:

`tau = R * C = 1 ms`

### 18.3 Filtro RC passa-alto

Verifica la funzione di trasferimento, la risposta in frequenza e la fase.

### 18.4 Circuito RL

Verifica la costante di tempo:

`tau = L / R`

### 18.5 Circuito RLC

Verifica la frequenza naturale non smorzata:

`f0 = 1 / (2 * pi * sqrt(L * C))`

Distingui tale frequenza dall'effettiva posizione del picco di risonanza, quando dipendente dallo smorzamento e dalla funzione di trasferimento.

### 18.6 Diodo

Verifica la coerenza con l'equazione del modello utilizzato, le condizioni operative e le curve caratteristiche.

### 18.7 Amplificatore a transistor

Verifica:

- Bilancio delle correnti.
- Punto di lavoro.
- Guadagno a piccolo segnale.
- Regioni operative.
- Saturazione.
- Coerenza con le condizioni di alimentazione.

### 18.8 Analisi armonica

Genera segnali di test con armoniche di ampiezza nota.

Verifica:

- FFT.
- Identificazione della fondamentale.
- Ampiezza delle armoniche.
- THD.
- Normalizzazione.
- Ricampionamento.
- Effetti della finestratura.

### 18.9 Criteri generali

Implementa:

- Unit test.
- Integration test.
- Regression test.
- Numerical accuracy test.
- API test.
- Flutter widget test.
- End-to-end test.
- MCP integration test.

Definisci tolleranze numeriche motivate per ogni test.

Non utilizzare un'unica tolleranza arbitraria per tutte le grandezze.

Conserva i risultati di riferimento e la configurazione utilizzata per generarli.

Distingui:

- Validazione dell'implementazione software.
- Validazione numerica del simulatore.
- Validazione del modello fisico.
- Validazione sperimentale di un circuito reale.

Non considerare il superamento di un test numerico come dimostrazione automatica di accuratezza sperimentale.

---

## 19. Circuiti dimostrativi

Crea progressivamente una libreria di esempi funzionanti.

### Livello 1 — Fondamenti

- Ohm's Law.
- Voltage Divider.
- RC Low Pass.
- RC High Pass.
- RL Circuit.
- RLC Resonance.
- Diode Characteristics.
- Half-Wave Rectifier.
- Full-Wave Rectifier.

### Livello 2 — Elettronica analogica

- Common Emitter Amplifier.
- Common Collector Amplifier.
- Common Base Amplifier.
- JFET Common Source.
- MOSFET Common Source.
- Op-Amp Inverting Amplifier.
- Op-Amp Non-Inverting Amplifier.
- Active Low Pass Filter.
- Active High Pass Filter.
- Differential Amplifier.
- Negative Feedback Circuit.

### Livello 3 — Elettronica audio

- Single Transistor Booster.
- Treble Booster.
- Silicon Fuzz Face.
- Germanium Fuzz Face.
- Diode Clipper.
- Symmetric Clipping.
- Asymmetric Clipping.
- Tube Screamer-style Overdrive.
- Distortion Circuit.
- Big Muff-style Fuzz.
- Rat-style Distortion.
- Passive Tone Control.
- Baxandall Tone Control.
- Guitar Pickup Model.

### Livello 4 — Elettronica valvolare

- 12AX7 Common Cathode Stage.
- Cathode Follower.
- Triode Load Line.
- Single-Ended Tube Stage.
- Tube Preamp.
- Tube Clipping Circuit.

Ogni circuito dimostrativo deve includere, quando disponibile:

- Schema.
- Componenti.
- Modelli.
- Netlist.
- Configurazioni di simulazione.
- Risultati di riferimento.
- Descrizione tecnica.
- Equazioni applicabili.
- Provenienza dello schema.
- Limitazioni.

Non presentare una topologia ispirata a un pedale commerciale come replica esatta dell'originale senza averne verificato la documentazione.

---

## 20. Prestazioni e qualità del codice

Mantieni il codice modulare, leggibile e mantenibile.

### Python

- Type hints.
- Pydantic.
- Docstring.
- Ruff.
- pytest.
- Logging strutturato.
- Dependency injection quando utile.
- Separazione tra domain logic e infrastruttura.
- Gestione esplicita delle eccezioni.

### Dart

- Strong typing.
- Null safety.
- Riverpod.
- Separazione tra UI, state e services.
- Widget riutilizzabili.
- Gestione corretta dei lifecycle.
- RepaintBoundary quando utile.
- Ottimizzazione dei repaint del canvas.
- Flutter analyze.
- Dart format.

### Requisiti generali

- Nessuna simulazione pesante sul thread UI.
- Nessuna dipendenza circolare tra moduli.
- Nessun percorso assoluto hardcoded.
- Nessun risultato scientifico inventato.
- Nessuna chiave API nel repository.
- Nessun download automatico non necessario.
- Nessuna telemetria.
- Nessun servizio cloud obbligatorio.
- Nessuna funzionalità dichiarata operativa se non implementata.
- Nessun mock presentato come risultato reale.

Utilizza commenti principalmente per spiegare decisioni architetturali e algoritmi non banali.

---

## 21. Roadmap di implementazione

L'implementazione deve essere incrementale. Al termine di ogni fase il software deve rimanere eseguibile.

### PHASE 00 — Project Bootstrap

- Verifica ambiente.
- Struttura repository.
- Flutter project.
- Python virtual environment.
- FastAPI.
- Configurazione dipendenze.
- Health check.
- Script di avvio.
- Documentazione iniziale.

### PHASE 01 — Scientific Core

- Modello dati circuitale.
- Componenti fondamentali.
- Nodi e terminali.
- Validazione topologica.
- Generatore netlist.
- Adapter ngspice.
- Parser dei risultati.
- Simulazione DC.
- Simulazione AC.
- Simulazione transitoria.
- Test numerici.

Obiettivo: simulare correttamente circuiti elementari senza utilizzare Flutter.

### PHASE 02 — Schematic Editor

- Layout principale.
- Component library.
- Canvas.
- Griglia.
- Inserimento componenti.
- Collegamenti.
- Selezione.
- Rotazione.
- Inspector.
- Undo/redo.
- Salvataggio progetti.

Obiettivo: creare manualmente un circuito funzionante dall'interfaccia grafica.

### PHASE 03 — Simulation Interface

- Configurazione simulazioni.
- Oscilloscopio.
- Bode Plot.
- DC Operating Point.
- Sonde.
- Visualizzazione risultati.
- Simulation jobs.
- Console.
- Esportazione dati.

Obiettivo: progettare, simulare e analizzare un circuito interamente da Flutter.

### PHASE 04 — Component Library

- Diodi.
- BJT.
- JFET.
- MOSFET.
- Subcircuiti.
- Modelli commerciali documentati.
- Importazione modelli.
- Database SQLite.
- Component Inspector avanzato.

### PHASE 05 — AI Integration

- Command API.
- Server MCP.
- Event synchronization.
- Revision control.
- Controllo mediante Codex.
- Modifiche transazionali.
- Lettura dei risultati scientifici.
- Ottimizzazione circuitale iterativa.
- AI activity panel.

Obiettivo: permettere a Codex di creare e modificare un circuito osservabile in tempo reale nell'applicazione Flutter.

### PHASE 06 — Advanced Scientific Analysis

- FFT.
- THD.
- Impedance analysis.
- Noise analysis.
- Parameter sweep.
- Temperature sweep.
- Monte Carlo.
- Symbolic analysis.
- Confronto tra simulazioni.

### PHASE 07 — Audio Simulation

- Importazione WAV.
- Sorgenti PWL.
- Simulazione audio offline.
- Ricampionamento.
- Audio Player.
- Dry/Wet comparison.
- Confronto A/B.
- Esportazione WAV.

### PHASE 08 — Presentation Mode

- Fullscreen schematic.
- Annotazioni.
- Evidenziazione dei componenti.
- Animazioni basate sui risultati.
- Equazioni.
- Controlli parametrici.
- Esportazione SVG e PNG.
- Strumenti didattici.

### PHASE 09 — Advanced Components

- Valvole.
- Trasformatori.
- Modelli di pickup.
- Speaker models.
- Modelli non ideali.
- Circuiti audio complessi.

### PHASE 10 — Optimization and Packaging

- Profiling.
- Ottimizzazione renderer.
- Ottimizzazione simulazioni.
- Gestione dataset numerici grandi.
- Eventuale integrazione libngspice.
- Packaging macOS.
- Packaging Windows.
- Packaging Linux.
- Test multipiattaforma.

---

## 22. Requisiti minimi della prima versione funzionante (MVP)

La prima versione effettivamente utilizzabile deve permettere di:

1. Avviare TAPE Circuit Lab su macOS.
2. Avviare automaticamente il backend locale.
3. Creare un nuovo progetto.
4. Inserire resistori, condensatori, induttori, sorgenti e massa.
5. Collegare i componenti mediante fili.
6. Modificare i valori dei componenti.
7. Salvare e riaprire il circuito.
8. Generare una netlist SPICE corretta.
9. Eseguire ngspice.
10. Visualizzare i risultati DC.
11. Visualizzare la risposta in frequenza.
12. Visualizzare la risposta transitoria.
13. Modificare un parametro e ripetere la simulazione.
14. Controllare il circuito attraverso API e MCP.
15. Visualizzare in Flutter le modifiche effettuate da Codex.
16. Superare i test numerici di riferimento.
17. Esportare schema, netlist e risultati.

Il test end-to-end principale deve essere il seguente:

- Creare un filtro RC passa-basso.
- Impostare R = 10 kΩ.
- Impostare C = 100 nF.
- Inserire una sorgente AC.
- Eseguire l'analisi AC.
- Visualizzare il diagramma di Bode.
- Verificare una frequenza di taglio di circa 159.15 Hz.
- Modificare R a 20 kΩ attraverso MCP.
- Aggiornare automaticamente lo schema Flutter.
- Ripetere la simulazione.
- Verificare una nuova frequenza di taglio di circa 79.58 Hz.
- Salvare il progetto.
- Riaprire il progetto.
- Verificare la riproducibilità dei risultati.

Tutte le simulazioni devono essere reali ed eseguite mediante ngspice.

---

## 23. Documentazione obbligatoria

Genera e mantieni aggiornati:

**README.md**

- Descrizione del progetto.
- Stack tecnologico.
- Prerequisiti.
- Setup.
- Avvio.
- Test.
- Configurazione MCP.

**AGENTS.md**

- Regole per gli agenti AI che lavorano sul repository.
- Organizzazione del codice.
- Vincoli scientifici.
- Convenzioni.
- Procedure di test.
- Regole per l'aggiunta di funzionalità.
- Divieto di utilizzare risultati simulati fittizi.

**ARCHITECTURE.md**

- Architettura generale.
- Flussi dei dati.
- Responsabilità dei moduli.
- Diagrammi.
- Interfacce.

**DECISIONS.md**

- Decisioni architetturali.
- Alternative considerate.
- Motivazioni.
- Trade-off.
- Limitazioni.

**ROADMAP.md**

- Fasi di implementazione.
- Dipendenze.
- Priorità.
- Criteri di completamento.

**IMPLEMENTATION_STATUS.md**

- Funzionalità implementate.
- Funzionalità parzialmente implementate.
- Funzionalità non implementate.
- Test superati.
- Test falliti.
- Problemi noti.
- Debito tecnico.
- Prossimi passi.

**NUMERICAL_VALIDATION.md**

- Circuiti di riferimento.
- Equazioni.
- Risultati attesi.
- Risultati ottenuti.
- Tolleranze.
- Errori numerici.
- Condizioni operative.

La documentazione tecnica e il codice devono essere in inglese.

---

## 24. Istruzioni operative finali per Codex

Agisci come senior software architect, senior Flutter developer, Python backend engineer, electronic circuit simulation engineer e DSP engineer.

Non limitarti a descrivere il progetto o a proporre pseudocodice.

Devi implementare concretamente il software all'interno della directory di lavoro.

Procedi nel seguente ordine:

1. Analizza l'ambiente di sviluppo.
2. Verifica gli strumenti già installati.
3. Definisci le dipendenze effettivamente necessarie.
4. Documenta le decisioni architetturali.
5. Crea la struttura iniziale del repository.
6. Implementa il Circuit Core.
7. Implementa l'integrazione con ngspice.
8. Esegui i test numerici.
9. Implementa FastAPI.
10. Implementa l'applicazione Flutter.
11. Collega l'editor al backend.
12. Implementa le visualizzazioni scientifiche.
13. Implementa il server MCP.
14. Esegui il test end-to-end dell'MVP.
15. Correggi gli errori riscontrati.
16. Prosegui con le successive funzionalità della roadmap.
17. Aggiorna costantemente la documentazione.

Non cercare di implementare tutte le funzionalità contemporaneamente.

Completa e verifica ogni sottosistema prima di costruire quelli che dipendono da esso.

Non creare un'interfaccia apparentemente completa con pulsanti non funzionanti.

Le funzionalità non ancora implementate devono essere nascoste oppure chiaramente disabilitate.

Non utilizzare dati artificiali per simulare il funzionamento del motore scientifico.

Quando emergono problemi di convergenza, incompatibilità SPICE, limitazioni delle librerie o difficoltà architetturali, documentali e affrontali esplicitamente.

Prendi autonomamente le decisioni implementative minori, mantenendo i vincoli architetturali definiti in questa specifica.

Al termine di ogni sessione di sviluppo, indica:

- File creati.
- File modificati.
- Funzionalità implementate.
- Comandi eseguiti.
- Test superati.
- Test falliti.
- Risultati numerici effettivi.
- Problemi riscontrati.
- Decisioni architetturali.
- Limitazioni ancora presenti.
- Prossima fase da implementare.

**Priorità assolute del progetto:**

1. Correttezza fisica e matematica.
2. Riproducibilità scientifica.
3. Integrità della topologia elettrica.
4. Modularità architetturale.
5. Controllabilità attraverso agenti AI.
6. Qualità dell'interfaccia grafica.
7. Utilità per l'elettronica audio.
8. Utilità didattica.
9. Compatibilità multipiattaforma.
10. Estensibilità futura.

Inizia ora l'implementazione di TAPE Circuit Lab, partendo dalla PHASE 00 e procedendo verso un MVP realmente funzionante e scientificamente verificato.
