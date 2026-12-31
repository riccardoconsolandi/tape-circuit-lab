# Installare TAPE Circuit Lab

[English](INSTALL.md)

| Il tuo computer | Può usare la versione 1.2? |
|---|---|
| Mac con Apple Silicon (M1 o successivo), macOS 12.3 o successivo | Sì |
| Mac con processore Intel | No |
| Windows | [Non ancora](#windows) |

Sul Mac, menu Apple → **Informazioni su questo Mac** mostra il chip e la versione di macOS. Il requisito minimo viene dai binari inclusi. Le verifiche di questo pacchetto sono state eseguite su macOS 27.0.1.

## Mac

L’app include Python 3.13, ngspice e le librerie necessarie. Non serve installare altro.

### 1. Scarica l'app

1. Apri l'[ultima release](../../../releases/latest). Se GitHub risponde *404*, accedi con un account che può vedere questo repository.
2. Sotto **Assets** scarica il file il cui nome finisce con `macOS-arm64.zip`. **Source code** non è l'app.
3. Fai doppio clic sullo zip, poi sposta **TAPE Circuit Lab** in **Applicazioni**.

### 2. Aprila la prima volta

L'app non è notarizzata da Apple, quindi macOS può bloccarla.

1. Fai doppio clic sull'app. Se compare un avviso, chiudilo senza spostare l'app nel Cestino.
2. Apri **Impostazioni di Sistema → Privacy e sicurezza** e scorri fino al messaggio su TAPE Circuit Lab.
   Su macOS Monterey, vai in **Preferenze di Sistema → Sicurezza e Privacy → Generali**.
3. Premi **Apri comunque** e conferma. Serve solo una volta.

Se macOS chiede l’accesso a un disco o a una cartella, consentilo: la finestra si apre solo dopo.

Fallo solo con una copia scaricata da questo repository.

### 3. Controlla che funzioni

1. Scegli **Esempi → Filtro RC passa-basso**.
2. Premi **AC**: compare una curva che scende verso le alte frequenze.
3. Premi **Tutorial** per iniziare guidato. **Lingua** passa dall'italiano all'inglese.

### Se qualcosa non va

| Cosa vedi | Cosa fare |
|---|---|
| *TAPE Circuit Lab could not start* | Estrai di nuovo lo zip della release e verifica la versione di macOS. |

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
