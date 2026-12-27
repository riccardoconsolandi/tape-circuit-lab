# Installare TAPE Circuit Lab

[English](INSTALL.md)

| Il tuo computer | Può usare la versione 1.1? |
|---|---|
| Mac con Apple Silicon (M1 o successivo), macOS 14 o successivo | Sì |
| Mac con processore Intel | No |
| Windows | [Non ancora](#windows) |

Sul Mac, menu Apple → **Informazioni su questo Mac** mostra il chip e la versione di macOS. L'app è stata provata solo su macOS 27.

## Mac

Servono circa 200 MB per l'app, più lo spazio dei due programmi qui sotto.

### 1. Installa Python 3.13 e ngspice

L'app li usa per i calcoli e non li contiene. Il modo più semplice è [Homebrew](https://brew.sh): installalo seguendo
la sua pagina, poi apri **Terminale** ed esegui

```bash
brew install python@3.13 ngspice
```

Controlla che rispondano entrambi:

```bash
/opt/homebrew/bin/python3.13 --version
```

```bash
/opt/homebrew/bin/ngspice --version
```

Python deve essere 3.13: un'altra versione non funziona. ngspice è stato provato nella versione 47.

### 2. Scarica l'app

1. Apri l'[ultima release](../../../releases/latest). Se GitHub risponde *404*, accedi con un account che può vedere questo repository.
2. Sotto **Assets** scarica il file il cui nome finisce con `macOS-arm64.zip`. **Source code** non è l'app.
3. Fai doppio clic sullo zip, poi sposta **TAPE Circuit Lab** in **Applicazioni**.

### 3. Aprila la prima volta

L'app non è autenticata da Apple, quindi macOS può bloccarla.

1. Fai doppio clic sull'app. Se compare un avviso, chiudilo senza spostare l'app nel Cestino.
2. Apri **Impostazioni di Sistema → Privacy e sicurezza** e scorri fino al messaggio su TAPE Circuit Lab.
3. Premi **Apri comunque** e conferma. Serve solo una volta.

Fallo solo con una copia scaricata da questo repository.

### 4. Controlla che funzioni

1. Scegli **Esempi → Filtro RC passa-basso**.
2. Premi **AC**: compare una curva che scende verso le alte frequenze.
3. Premi **Tutorial** per iniziare guidato. **Lingua** passa dall'italiano all'inglese.

### Se qualcosa non va

| Cosa vedi | Cosa fare |
|---|---|
| *TAPE Circuit Lab could not start* | Manca Python 3.13 o ngspice: ripeti il passo 1 |
| L'app si apre ma nessuna analisi funziona | Controlla che ngspice risponda nel Terminale |
| ngspice è installato altrove | L'app lo cerca in `/opt/homebrew/bin`; Homebrew lo mette lì |
| *Python 3.13 was not found* | `brew install python@3.13`, anche se c'è già un altro Python |

### Aggiornare e rimuovere

- **Aggiornare:** chiudi l'app e sostituiscila con quella nuova. I progetti non sono dentro l'app.
- **I tuoi dati:** `~/Library/Application Support/TAPE Circuit Lab`. Copia quella cartella per averne una riserva.
- **Rimuovere:** sposta l'app nel Cestino. Cancella la cartella dei dati solo se non vuoi più i tuoi progetti.

## Windows

**Una versione per Windows non esiste ancora, quindi non c'è nulla da installare.** Lo zip della release contiene un'app
per Mac e su Windows non si apre. La cartella `frontend/windows` è il modello vuoto di Flutter, non un programma funzionante.

Cosa puoi fare oggi:

- usare un Mac con Apple Silicon e seguire i passi qui sopra;
- leggere la [guida d'uso](USER_MANUAL.md), in inglese, per vedere cosa fa il programma;
- aprire i circuiti in [`examples/teaching`](../examples/teaching), che sono semplici file JSON.

Cosa manca per averla: un programma di avvio al posto di quello per macOS, i pacchetti Windows delle librerie Python,
l'editor Flutter costruito e adattato per Windows, e tutti i test superati lì. Questa guida avrà i suoi passi quando esisterà.

## Costruirla dai sorgenti

Vedi [Getting started](../README.md#build-from-source) nel README.
