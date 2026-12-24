# Ronzio, masse, telai e distanze

Stato (23 dicembre 2026): le tappe **1** (masse, telai e terra), **2** (cavi),
**3** (trasformatori e rete reale) e **4** (confronto guidato) hanno il motore di
calcolo e la finestra **Ronzio e masse**. La tappa 5
(confronto con misure vere) è **facoltativa e futura**: per ora il programma resta
nella simulazione. Il capitolo 5 del tutorial e il pulsante **Guida** della
finestra spiegano ogni impostazione su due esempi pronti.
Nasce dall'osservazione di un tecnico che lavora ad alta tensione: il
ronzio dipende da come sono collegati i telai tra loro, a massa e a terra, e
dalle distanze tra trasformatori, telai e cavi.

## Perché oggi il programma non lo vede

- La massa è un unico punto ideale (nodo `0`): ogni filo di massa ha resistenza
  zero, quindi stella, barra o collegamenti a caso danno lo stesso risultato.
- Massa del segnale, telaio e terra di protezione non sono distinti.
- Posizioni e lunghezze servono al montaggio, non entrano nella simulazione.
- In una simulazione nel tempo varia una sola sorgente: rete e segnale non
  possono essere presenti insieme.

## Tre cose diverse che si chiamano "massa"

| Nome | Che cos'è | Regola |
|---|---|---|
| Massa del segnale | ritorno delle correnti del circuito, fatta di fili veri | ogni tratto ha resistenza e induttanza |
| Telaio | contenitore metallico, schermo | non si usa come filo di ritorno; un solo punto di unione con la massa, di norma vicino all'ingresso |
| Terra di protezione (PE) | conduttore di sicurezza della rete | **sempre** collegata al telaio metallico, con una vite dedicata |

Il ronzio si combatte tra massa del segnale e telaio, mai togliendo la terra.

## Da dove arriva il ronzio

| Causa | Che cosa conta | Modello |
|---|---|---|
| 1. Impedenza comune | impulsi di ricarica del condensatore di livellamento che passano in un filo di massa usato anche dal segnale | ogni tratto di filo: R = ρ·lunghezza/sezione, più induttanza |
| 2. Anello di massa | due percorsi di massa: più punti a telaio, oppure due apparecchi a terra uniti da un cavo | differenza di potenziale tra le terre, resistenza dello schermo, tensione indotta nell'area dell'anello |
| 3. Campo dei trasformatori | distanza, orientamento, area dell'anello che lo raccoglie | dipolo magnetico: tensione = 2πf·B·area; B cala con il cubo della distanza |
| 4. Capacità tra cavi | filamenti, rete e anodi vicino a fili di griglia | capacità tra fili paralleli; conta l'impedenza del nodo che riceve |
| 5. Corrente dei filamenti | coppia intrecciata o aperta, distanza dalla griglia | induttanza mutua tra i due anelli |
| 6. Ondulazione dell'alimentazione | filtro, carico, reiezione dello stadio | simulazione nel tempo con la rete attiva |

Le cause 1 e 6 producono soprattutto 100 Hz e multipli (raddrizzatore a onda
intera, rete a 50 Hz); le cause 3, 4 e 5 soprattutto 50 Hz. La frequenza aiuta
quindi a riconoscere la causa.

## Prove già fatte sui modelli

Circuiti minimi risolti con ngspice. Sono esempi, non previsioni per un
apparecchio reale.

| Caso | Risultato |
|---|---|
| Corrente di ricarica (picco 0,52 A) che attraversa 5 cm di filo da 0,5 mm² tra ingresso e catodo | 298 µV di picco a 100 Hz sull'ingresso |
| Stessi componenti e stesso filo, ma anello del raddrizzatore chiuso sul condensatore | sotto 0,01 µV |
| Due apparecchi a terra, 50 mV tra le terre, 0,1 Ω sui conduttori di terra, 3 m di cavo con schermo da 47,6 Ω/km | 29 mV sull'ingresso |
| Come sopra, con 10 Ω tra massa del segnale e telaio (terra sempre collegata) | 0,7 mV |
| Filo a 6,3 V, 50 Hz, parallelo per 10 cm a un filo di griglia, a 10 mm | 0,86 mV su 470 kΩ; 0,018 mV su 10 kΩ |
| Campo di 10 µT a 10 cm su un anello di 50 × 20 mm | 2,9 µV; a 20 cm 0,39 µV (−18 dB) |
| Lo stesso trasformatore ruotato di 90° | si annulla, nel caso ideale di simmetria perfetta |
| Coppia di filamenti non intrecciata a 1,5 A, a 5 mm da un anello di 10 mm lungo 10 cm | 2,0 µV; 10,4 µV con un filo solo |

Le righe su anello di massa e capacità coincidono con la formula chiusa. Le righe
sui campi sono integrali numerici, non simulazioni ngspice; la formula del dipolo
puntiforme differisce del 2 % a 20 cm e del 29 % a 5 cm, quindi da vicino serve
l'integrale sull'anello.

## Che cosa deve conoscere il programma

**Schema:** resta com'è. Il nodo `0` viene diviso in tratti fisici solo nella
simulazione del ronzio.

**Assieme (nuovo):**

- Uno o più telai: misure, materiale, collegamento alla terra e tra loro.
- Posizione e rotazione sul telaio di trasformatori, valvole, induttanze, prese.
  Oggi quelle del 3D sono decorative: diventano dati modificabili.
- Punti di massa e fili tra di essi: lunghezza e sezione.
- Punto o punti di unione massa–telaio: diretto, resistenza con condensatore, o
  nessuno.
- Cavi: percorso, sezione, distanza dal telaio, intrecciato o schermato, e a
  quale estremo è collegato lo schermo.
- Rete: tensione, 50 o 60 Hz.
- Altri apparecchi collegati: con o senza terra, cavo di collegamento, tensione
  tra le terre.

**Dati che il programma non può inventare:** campo disperso del trasformatore a
una distanza nota, tensione tra le terre, resistenza degli schermi. Senza il
campo, il programma confronta due disposizioni in dB ma non dà microvolt. Senza
gli altri dati, dice che la causa non è stata calcolata: non la conta come zero.

## Calcolo

1. Simulazione nel tempo con la rete attiva, fino a regime: correnti e tensioni
   a 50, 100, 150 Hz e multipli.
2. Si aggiungono alla netlist gli elementi parassiti: R e L dei tratti di massa,
   capacità tra cavi, induttanze mutue, tensioni indotte.
3. Si calcola il ronzio all'uscita con ingresso chiuso sulla sua sorgente.
4. Si ripete togliendo una causa alla volta, per dire quanto pesa ciascuna. Le
   cause si sommano con la loro fase: possono anche compensarsi in parte.

**Risultato:** ronzio all'uscita in mV e in dB rispetto al segnale, spettro,
classifica delle cause, tratto di filo o coppia di oggetti responsabile. Poi il
confronto "prima e dopo" quando si sposta un trasformatore, si cambia il punto di
massa o si intreccia un cavo, con i collegamenti critici evidenziati nel 3D.

## Sicurezza

- Un telaio metallico alimentato dalla rete senza terra è un errore bloccante,
  mai un suggerimento, anche se il ronzio calcolato scende.
- Il programma propone solo modifiche tra massa del segnale e telaio. Il
  collegamento deve reggere la corrente di guasto secondo la norma applicabile:
  una sola resistenza da 10 Ω non basta a dimostrarlo.
- Allontanare i cavi per il ronzio non sostituisce le distanze di isolamento.
- L'avviso di pericolo resta.

## Limiti da dichiarare

- Telaio in acciaio, lamierini saturi e correnti parassite deviano il campo:
  il dipolo in aria è una stima. L'incertezza va misurata su un montaggio reale
  prima di dichiararla.
- Il modello è più affidabile nel confronto tra due disposizioni che nel valore
  assoluto.
- Non comprende disturbi radio, scariche, valvole microfoniche né saldature
  difettose.

## Tappa 1: che cosa fa il programma

- Tiene accese insieme rete e segnale. Il ronzio si misura a segnale spento, dopo
  che due finestre consecutive di 10 periodi coincidono.
- Prende i fili di massa dalla scheda a torrette o dalla millefori (linea retta,
  sezione scelta dall'utente), oppure confronta stella e catena.
- Separa ondulazione dell'alimentazione, fili condivisi e anello di terra. Le tre
  parti, sommate con la fase, danno il totale. Prova a togliere uno alla volta i
  sedici fili con la caduta maggiore.
- Dichiara il proprio errore numerico e non accusa una causa che non lo supera
  di tre volte.
- Rifiuta un telaio metallico alimentato dalla rete senza terra.

Approssimazioni: telaio senza resistenza interna, induttanza del filo diritto
senza il ritorno, giunzioni e saldature senza resistenza, tensione tra le terre
sinusoidale. Breadboard e stripboard non sono lette qui: le loro piste entrano nel
calcolo delle posizioni, più sotto.

## Tappa 2: che cosa fa il programma

- Si indica un tratto in cui il filo che arriva a un terminale corre accanto ai
  filamenti o a un altro filo del circuito: lunghezza, distanza, ritorno,
  eventuale altezza dal telaio e schermo.
- **Capacità:** matrice completa tra i due fili e i due ritorni, con il telaio
  come piano metallico. Entra nella netlist: conta quindi l'impedenza vera del
  nodo che riceve.
- **Tensione indotta:** induttanza mutua tra i due anelli, con la lunghezza
  finita. Per i filamenti si usa la corrente indicata, per un filo del circuito
  la corrente simulata, impulsi compresi.
- Coppia intrecciata, presa centrale, due resistenze da 100 Ω, un filo a massa.
- Il risultato aggiunge le due cause alla classifica e indica il ronzio totale
  senza ciascun tratto.

| Verifica | Scarto |
|---|---|
| Capacità di due fili, formula esatta | 0,05 % a 25 raggi di distanza, 1,5 % a 6 raggi, 12 % a 3 raggi |
| Capacità di quattro fili, calcolo numerico indipendente, con e senza telaio | fino al 5 % |
| Induttanza mutua, formula per fili finiti e flusso calcolato a parte | sotto 0,001 % |
| Coppia intrecciata, doppio integrale diretto | sotto 0,01 % |
| Tensione su un nodo da 320 kΩ, conto a mano | sotto 0,5 % |

Esempio: amplificatore a due valvole con sorgente da 47 kΩ, filo della prima
griglia affiancato per 10 cm a 10 mm.

| Accanto alla griglia | Ronzio in uscita |
|---|---|
| nessun filo | 2,29 mV |
| filamenti con un filo a massa | 2,48 mV |
| filamenti con presa centrale, intrecciati | 2,29 mV |
| filo dell'avvolgimento a 200 V | 31,8 mV |
| lo stesso, con cavo schermato | 2,29 mV |

Approssimazioni: fili diritti, paralleli, alla stessa altezza e in aria.
L'isolante aumenta la capacità e non è compreso. Lo schermo è perfetto e
collegato a un solo estremo. Un tratto non influisce sugli altri. La reazione sul
filo che disturba è trascurata.

## Posizioni sulla scheda: che cosa fa il programma

- Legge le posizioni vere di componenti, piste, ponticelli e fili su breadboard,
  millefori, stripboard e scheda a torrette.
- Calcola tre effetti: capacità tra tutti i nodi, resistenza del rame, tensione
  indotta tra i percorsi di corrente. Le tensioni e le correnti di rete e la
  risposta del circuito vengono da ngspice.
- Elenca le coppie di nodi troppo vicine, dalla più dannosa.
- Cerca posizioni migliori: sposta, ruota e scambia i componenti, rifà i
  collegamenti e scarta ogni scheda non valida. I componenti bloccati non si
  muovono. La scheda a torrette può allungarsi, se l'utente lo permette.
- La ricerca abbassa il **caso peggiore**, cioè i disturbi sommati senza
  compensazioni. Un minimo dovuto a due disturbi che si annullano non reggerebbe
  su un montaggio vero.
- Un'AI collegata usa gli stessi comandi: `hum_board` e `apply_layout`
  ([MCP.md](MCP.md)).

| Verifica | Scarto |
|---|---|
| Circuito lineare, ogni filo scritto in ngspice con tutti gli accoppiamenti, quattro schede | fino allo 0,25 % |
| Amplificatore a due valvole, capacità, simulazione nel tempo | 0,5 % millefori, 2,2 % torrette |
| Capacità tra due fili, formula esatta | entro il 2 % |

La prima verifica controlla il metodo rapido, non la geometria: usa le stesse
matrici di capacità e induttanza.

Esempio: stesso amplificatore, sorgente da 47 kΩ. La sola alimentazione dà
2,29 mV. Ricerca di 10 secondi.

| Scheda | Ronzio prima | Ronzio dopo | Caso peggiore, prima → dopo |
|---|---|---|---|
| Millefori | 7,14 mV | 2,29 mV | 9,06 → 0,24 mV |
| Stripboard | 20,5 mV | 2,28 mV | 33,8 → 0,64 mV |
| Torrette, più lunga | 5,42 mV | 2,28 mV | 37,3 → 0,64 mV |

Il "prima" è la disposizione automatica, che non tiene conto del ronzio. Il
risultato cambia con la durata della ricerca e non è il minimo assoluto.

Approssimazioni: fili diritti, in aria; nessun materiale isolante né supporto
della scheda. Su una breadboard la capacità vera è maggiore. I componenti sul
telaio e i loro fili non sono compresi. La ricerca
non sostituisce il controllo delle distanze di isolamento.

## Tappa 3: trasformatori, rete reale e interruttori

**Rete.** Un circuito a 9 V con batteria e uno collegato alla rete di casa sono
casi diversi. Si sceglie batteria o rete, poi l'impianto:

| Impianto | Nominale | Qualità "disturbata" |
|---|---|---|
| Italia ed Europa | 230 V, 50 Hz | +10 %, distorsione 7,8 % |
| USA e Canada | 120 V, 60 Hz | +5 %, distorsione 7,8 % |

La qualità "domestica" ha tensione nominale, distorsione del 3 % e lieve
fluttuazione. Sono **esempi** entro i limiti pubblicati, non la misura di un
impianto. Limiti usati: EN 50160 (±10 %, distorsione totale sotto l'8 %, 3ª 5 %,
5ª 6 %, 7ª 5 %, 9ª 1,5 %, 11ª 3,5 %, 13ª 3 %), ANSI C84.1 (114–126 V), IEEE 519
(5 % per armonica, 8 % totale). Le armoniche appiattiscono la cresta, come fanno
i raddrizzatori delle case. Si può aggiungere un tono estraneo.

**Trasformatori.** Ognuno è una spira in aria con posizione, asse e raggio. La sua
forza viene da **un valore misurato** sull'asse: il programma non lo inventa.
Senza misura il risultato vale per 1 µT e serve solo ai confronti. Il campo
induce una tensione negli anelli indicati e, sulla scheda, in tutti i
collegamenti. Il risultato dice quale direzione dell'asse disturba meno.

**Interruttori.** "Considera le condizioni reali" attiva o esclude tutto. Ogni
effetto ha poi il proprio interruttore. Nel pannello di analisi, "Condizioni
reali" fa disegnare a TRAN l'uscita ideale e quella reale insieme.

| Verifica | Scarto |
|---|---|
| Potenziale della spira, integrali ellittici | fino allo 0,2 % |
| Flusso in un anello, integrale di linea e di superficie | 0,1 % |
| Distanza doppia, legge del cubo | 2 % |
| Anello in un partitore, conto a mano | 0,1 % |
| Quattro schede in un campo, ogni collegamento scritto in ngspice | 0,5 % |

Approssimazioni: niente telaio in acciaio, schermi o correnti parassite; il campo
segue la tensione di rete e non gli impulsi di corrente del raddrizzatore. Non
sono compresi disturbi radio, scariche e picchi. Il tono estraneo viene spostato
sulla riga più vicina che si distingue dalle armoniche, con uno scarto di pochi
hertz. Tono e fluttuazione non entrano nella ricerca delle posizioni.

## Tappa 4: confronto guidato

- **Che cosa cambiare.** Il programma prova in simulazione ogni correzione
  possibile, una alla volta: massa a stella, fili di massa da 2,5 mm², 10 Ω e
  100 nF tra massa e telaio, filamenti intrecciati o con presa centrale, cavo
  schermato o più lontano, trasformatore ruotato o spostato di 100 mm,
  condensatore di filtro doppio.
- **Le migliori insieme.** Aggiunge le correzioni utili una dopo l'altra e tiene
  solo quelle che abbassano ancora il ronzio di oltre il 2 %. Se la riduzione
  viene in parte da cause che si compensano, lo dice.
- **Prima e dopo.** Ogni causa mostra i due valori. Il confronto resta fermo
  finché l'utente non ne sceglie un altro.
- **Nel 3D.** Arancione dove il ronzio entra, rosso da dove arriva; i
  trasformatori compaiono nella posizione inserita.
- La terra di protezione non viene mai modificata. Il condensatore resta un
  suggerimento, perché cambia lo schema e i picchi nel raddrizzatore.

| Verifica | Scarto |
|---|---|
| Stella, fili più grossi e condensatore, contro modifiche fatte a mano | 0,1 % |
| Opzioni proposte, ricalcolate da capo | 0,1 % |
| Condensatore doppio, metà ondulazione | entro il 6 % |
| 10 Ω tra massa e telaio, partitore a mano | entro il 10 % |

Esempio, amplificatore a due valvole:

| Situazione | Correzione scelta | Ronzio prima | Dopo |
|---|---|---|---|
| Due apparecchi a terra, 20 mV tra le terre | 10 Ω tra massa e telaio | 217 mV | 7,6 mV |
| Filo di griglia accanto a un avvolgimento a 200 V | cavo schermato | 3,00 mV | 2,29 mV |

Le correzioni provate sono solo quelle su cose già descritte nella finestra. La
ricerca non prova tutte le combinazioni. Le posizioni sulla scheda hanno la loro
ricerca separata.

## Tappe

| Tappa | Contenuto | Accettata quando |
|---|---|---|
| 1. Masse, telai e terra | rete sempre attiva, tratti di massa, telai, unione massa–telaio, più apparecchi (cause 1, 2 senza campo, 6) | ngspice coincide con le soluzioni a mano; stella e barra danno valori diversi e giustificati; telaio senza terra bloccato |
| 2. Cavi | percorsi, capacità, filamenti, schermi (4, 5) | coincide con le formule dei fili paralleli e con un integrale indipendente |
| 3. Trasformatori | posizione, rotazione, campo (3 e parte della 2) | andamento con distanza e angolo contro integrale indipendente |
| 4. Confronto guidato | classifica delle cause, prima e dopo, evidenza nel 3D | prova nell'app su un amplificatore completo |
| 5. Taratura (facoltativa, futura) | confronto con misure su un apparecchio vero | scarto misurato e scritto nei limiti |

La tappa 1 viene per prima: riguarda l'osservazione principale del tecnico,
richiede solo lunghezze e sezioni dei fili e vale anche a bassa tensione, su
tutte le basette. Dal campo dei trasformatori non si può partire senza prima
avere posizioni vere sul telaio.

## Fonti

- Merlin Blencowe, *Designing Valve Guitar Amplifiers*, cap. 14 "Layout and
  Grounding", <http://www.valvewizard.co.uk/Grounding.pdf>: anello del
  raddrizzatore come blocco chiuso, telaio non usato come massa, unione unica
  vicino all'ingresso, terra di protezione separata, assi dei trasformatori a
  90°, filamenti intrecciati.
- Rob Maher, *Principles of Audio System Grounding and Signal Integrity*, Montana
  State University,
  <https://nios.montana.edu/rmaher/eele217_fl19/Grounding%20for%20audio.pdf>:
  la terra di protezione non si toglie mai; resistenza degli schermi (Belden
  8451: 47,6 Ω/km).
- EN 50160, caratteristiche generali: Siemens, *Influence of modern technology on
  harmonics in the distribution grid*, tabella 1. Limiti per armonica: nota tecnica
  Schneider Electric PM8000 e A. Eberle, *Study on Harmonics and Quality of Power
  in Western Europe*
- ANSI C84.1, tensioni di servizio: LADWP, *Power quality standards and guidelines*,
  <https://ladwp.com/who-we-are/power-system/power-quality/standards-guidelines>
- IEEE 519-2022, tabella 1, da fonte secondaria:
  <https://powerquality.blog/2023/06/01/power-quality-ieee-519-2022/>
