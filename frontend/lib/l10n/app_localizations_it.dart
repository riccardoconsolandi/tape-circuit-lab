// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get externalAnalysisTitle => 'Analisi AI';

  @override
  String get externalAnalysisFailed => 'Analisi non riuscita';

  @override
  String get externalAnalysisDetails => 'Dettagli del risultato';

  @override
  String get schematic => 'Schema';

  @override
  String get breadboard => 'Breadboard';

  @override
  String get perfboard => 'Millefori';

  @override
  String get stripboard => 'Basetta a piste';

  @override
  String get signalLab => 'Laboratorio segnali';

  @override
  String get language => 'Lingua';

  @override
  String get systemDefault => 'Impostazione di sistema';

  @override
  String get italian => 'Italiano';

  @override
  String get english => 'English';

  @override
  String get select => 'Seleziona';

  @override
  String get wire => 'Collegamento';

  @override
  String get ground => 'Massa';

  @override
  String get resistor => 'Resistore';

  @override
  String get capacitor => 'Condensatore';

  @override
  String get inductor => 'Induttore';

  @override
  String get voltageSource => 'Generatore di tensione';

  @override
  String get currentSource => 'Generatore di corrente';

  @override
  String get diode => 'Diodo';

  @override
  String get transistor => 'Transistor';

  @override
  String get potentiometer => 'Potenziometro';

  @override
  String get operationalAmplifier => 'Amplificatore operazionale';

  @override
  String get switchComponent => 'Interruttore';

  @override
  String get connector => 'Connettore';

  @override
  String get transformer => 'Trasformatore';

  @override
  String get guideR =>
      'Resistore\nLimita la corrente e converte energia elettrica in calore.\nPer un resistore lineare ideale: V = R·I; potenza assorbita P = V·I.';

  @override
  String get guideC =>
      'Condensatore\nImmagazzina energia nel campo elettrico e può accoppiare o filtrare segnali.\nPer capacità costante: i = C·dv/dt; energia E = ½C·V².';

  @override
  String get guideL =>
      'Induttore\nImmagazzina energia nel campo magnetico e si oppone alle variazioni di corrente.\nPer induttanza costante: v = L·di/dt; energia E = ½L·I².';

  @override
  String get guideV =>
      'Generatore di tensione\nImpone una tensione fra i terminali. Una sorgente ideale non ha limite di corrente; un alimentatore reale sì.';

  @override
  String get guideI =>
      'Generatore di corrente\nImpone una corrente nei terminali. Una sorgente ideale non ha limite di tensione disponibile; una reale sì.';

  @override
  String get guideD =>
      'Diodo\nUna giunzione a semiconduttore conduce in modo asimmetrico e può raddrizzare o limitare segnali. La corrente dipende in modo non lineare da tensione, temperatura e modello.';

  @override
  String get guideQ =>
      'Transistor BJT\nPuò amplificare o funzionare da interruttore. La corrente di collettore dipende dalla tensione base-emettitore e dalla regione di funzionamento; il guadagno non è universale.';

  @override
  String get guideJ =>
      'JFET\nUn transistor a effetto di campo controlla la corrente nel canale tramite la tensione gate-source. Il comportamento dipende dalla polarizzazione e dal modello.';

  @override
  String get guideM =>
      'MOSFET\nUn transistor a effetto di campo controlla la corrente nel canale tramite la tensione di gate. La soglia non indica la piena conduzione: contano modello e limiti nominali.';

  @override
  String get guideP =>
      'Potenziometro\nUn partitore resistivo regolabile. Con un carico collegato, l’uscita dipende sia dalla resistenza sia dal circuito.';

  @override
  String get guideW =>
      'LM3914, pilota per barra di LED\nDieci LED si accendono a passi uguali di tensione, a barra o a punto singolo. TI non lo produce più: controlla dove trovarlo.';

  @override
  String get guideU =>
      'Amplificatore operazionale\nAmplifica la differenza tra gli ingressi, spesso con retroazione. I modelli ideali trascurano limiti come alimentazione, banda e corrente d’uscita.';

  @override
  String get guideA =>
      'Operazionale doppio alimentato\nAmplificatore con collegamenti di alimentazione espliciti. Comportamento e limiti dipendono da modello e alimentazione.';

  @override
  String get guideS =>
      'Interruttore\nCambia la connessione fra i terminali. I modelli idealizzati possono trascurare resistenza di contatto, rimbalzo e limiti nominali.';

  @override
  String get guideK =>
      'Connettore\nDefinisce terminali elettrici esterni. Prima del montaggio verifica piedinatura e valori nominali.';

  @override
  String get guideF =>
      'Trasformatore\nAvvolgimenti accoppiati trasferiscono energia attraverso il flusso magnetico. La tensione indotta segue la legge di Faraday; i modelli possono trascurare saturazione e perdite.';

  @override
  String get guideT =>
      'Triodo\nUna valvola usa la tensione di griglia per controllare la corrente di placca. Il modello dipende dalla polarizzazione; i circuiti reali possono avere tensioni pericolose.';

  @override
  String get guideH =>
      'Valvola multisezione\nModello virtuale di valvola a più terminali. Verifica ipotesi e piedinatura; i circuiti reali possono avere tensioni pericolose.';

  @override
  String get guideX =>
      'Sottocircuito\nBlocco circuitale riutilizzabile. Comportamento, terminali e limiti dipendono dal modello scelto.';

  @override
  String get paletteHint =>
      'Sosta su un elemento per scoprirne funzione e principi.';

  @override
  String get newAction => 'Nuovo';

  @override
  String get saveAction => 'Salva';

  @override
  String get openAction => 'Apri';

  @override
  String get modelsAction => 'Modelli';

  @override
  String get undoAction => 'Annulla';

  @override
  String get redoAction => 'Ripeti';

  @override
  String get presentAction => 'Presenta';

  @override
  String get exitAction => 'Esci';

  @override
  String get annotateAction => 'Annota';

  @override
  String get examplesMenu => 'Esempi';

  @override
  String get helpTitle => 'Guida iniziale';

  @override
  String get helpSearch => 'Cerca nella guida';

  @override
  String get helpNoResults => 'Nessun argomento trovato';

  @override
  String get helpStartTitle => 'Creare, aprire e salvare un progetto';

  @override
  String get helpStartBody =>
      'File → Nuovo svuota il disegno ed Esempi carica un circuito pronto: entrambi sostituiscono la bozza corrente e Annulla la riporta indietro. Home elenca i progetti salvati e i primi esempi.\nSalva crea un’istantanea con nome (lettere, cifre, - e _). File → Apri le elenca. Se il nome è già usato, l’app chiede conferma prima di sostituire la copia; Salva con nome… parte da un nome vuoto.\nLa bozza corrente è conservata automaticamente, anche dopo la chiusura.';

  @override
  String get helpEditTitle =>
      'Inserire, selezionare, spostare e ruotare componenti';

  @override
  String get helpEditBody =>
      'In Schema apri una finestrella a sinistra e scegli un componente, oppure premi la sua lettera: R resistore, C condensatore, L induttore, V e I generatori, D diodo, Q transistor e così via; ogni lettera è scritta nell’elenco. Il simbolo segue il mouse e ogni clic ne inserisce uno. Spazio o ⌘R lo ruota. Esc o il tasto destro lo posa.\nCon Seleziona, fai clic su un componente per ispezionarlo e trascinalo per spostarlo. Trascina nel vuoto per selezionare un’area, ⌘A seleziona tutto: poi trascina un componente per spostarli tutti. Spazio o ⌘R ruota la selezione, Canc la elimina. Maiusc+clic aggiunge o toglie un componente.\nLa rotella o due dita che si allargano ingrandiscono nel punto del puntatore; due dita o il trascinamento col tasto destro spostano il foglio. ⌘0 adatta il circuito; gli stessi comandi sono in basso a destra.\nSpostare il disegno non cambia mai i collegamenti elettrici.';

  @override
  String get helpSimulationTitle => 'Punto di lavoro';

  @override
  String get helpSimulationBody =>
      'OP calcola tensioni e correnti continue a regime, con condensatori aperti e induttori in corto. Con i transistor parti da qui: se la polarizzazione è sbagliata, lo sarà ogni altra analisi.\nLa legge di Ohm V = R·I e la potenza P = V·I legano i numeri.\nI risultati compaiono sullo schema accanto ai nodi, con la regione di ogni transistor: attiva, saturazione o interdizione. Nel pannello delle analisi, Curve del dispositivo disegna le caratteristiche di uscita di un componente con la retta di carico imposta dal resto del circuito. La retta trascura la corrente di base.';

  @override
  String get helpAudioTitle => 'Importare, simulare e confrontare audio';

  @override
  String get helpAudioBody =>
      'Apri Laboratorio segnali → Audio. Scegli la sorgente e la tensione di picco corrispondente al fondo scala, poi Carica e simula un WAV. Si elaborano fino a 48.000 campioni, non in tempo reale.\nPuoi scegliere la resistenza della sorgente, il sovracampionamento (più punti, meno aliasing, più attesa) e la frequenza del WAV prodotto.\nRiproduci originale ed elaborato per confrontarli: l’A/B usa un unico guadagno, quindi la differenza di livello è reale. Dopo una modifica al circuito usa Risimula WAV: il risultato precedente non è più attuale. Il volume di ascolto non è la tensione simulata; parti basso.';

  @override
  String get helpPhysicalTitle =>
      'Costruire su breadboard, millefori, basetta a piste o scheda a torrette';

  @override
  String get helpPhysicalBody =>
      'Scegli la basetta, poi Genera, oppure Nuova e posiziona i componenti a mano con Piazza. Trascina per spostare; Ruota, Blocca e Contenitore sono nella barra. Su una basetta a piste, Aggiungi taglio interrompe una pista tra due fori.\nPer circuiti a valvole e ad alta tensione usa la scheda a torrette: i componenti vanno tra le torrette, valvole e trasformatori sul telaio. In Opzioni c’è la distanza minima tra reti, da prendere dalla norma applicabile.\nVerifica confronta il rame con lo schema e trova corti e collegamenti mancanti. OP come cablato simula ciò che la basetta collega davvero.\nControlla sempre piedinatura, polarità e valori nominali sul componente reale. Il programma non certifica la sicurezza dei circuiti di rete o ad alta tensione.';

  @override
  String get helpAiTitle => 'Collegare un client AI o MCP';

  @override
  String get helpAiBody =>
      'L’accesso esterno resta spento finché non lo attivi con Accesso esterno nella riga delle aree. Scegli Leggere e simulare, oppure consenti anche le modifiche, poi copia la voce per Codex o Claude nella configurazione del client.\nIl client lavora sul progetto aperto qui: le sue modifiche compaiono in questa finestra e Annulla le ripristina. Se modificate entrambi, la richiesta più vecchia è rifiutata. Disattivare l’accesso lo revoca subito. Salva prima di far modificare un client e controlla i suoi risultati.';

  @override
  String get exampleMore => 'Altri esempi…';

  @override
  String get exampleRc => 'Filtro RC passa-basso';

  @override
  String get exampleDivider => 'Partitore di tensione';

  @override
  String get exampleHighpass => 'Filtro RC passa-alto';

  @override
  String get exampleBjt => 'Amplificatore a transistor';

  @override
  String get exampleClip => 'Clipping a diodi';

  @override
  String get exampleFuzz => 'Stadio fuzz';

  @override
  String get exampleOpamp => 'Operazionale non invertente';

  @override
  String get examplePot => 'Potenziometro';

  @override
  String get boardMenu => 'Basetta';

  @override
  String get viewMenu => 'Vista';

  @override
  String get setupMenu => 'Configurazione';

  @override
  String get analysisHeading => 'Analisi';

  @override
  String get optionsAction => 'Opzioni';

  @override
  String get runAction => 'Esegui';

  @override
  String get inspectorHint =>
      'Seleziona un componente per modificarlo. Trascinalo per spostarlo, oppure trascina nel vuoto per selezionare un’area. Clicca un pin per misurare, un collegamento per selezionarlo.';

  @override
  String get guideSelect =>
      'Seleziona e ispeziona un componente. Trascinalo per cambiarne la posizione senza modificare i collegamenti elettrici.';

  @override
  String get guideWire =>
      'Collega due terminali allo stesso nodo elettrico. La legge di Kirchhoff delle correnti afferma che la somma algebrica delle correnti in un nodo è zero.';

  @override
  String get guideGround =>
      'Nodo di riferimento per le tensioni del circuito. Scegliere un riferimento non realizza di per sé la messa a terra di protezione e non rende sicuro un circuito.';

  @override
  String get guideOp =>
      'Punto di lavoro: calcola tensioni e correnti continue per i modelli e le condizioni di polarizzazione scelti.';

  @override
  String get guideAc =>
      'Analisi AC: calcola la risposta in frequenza per piccoli segnali intorno al punto di lavoro. Non è un’analisi della distorsione a grande segnale.';

  @override
  String get guideTran =>
      'Analisi transitoria: segue tensioni e correnti nel tempo, usando i modelli del circuito e lo stimolo specificato.';

  @override
  String get labTitle => 'Laboratorio segnali ed esportazione';

  @override
  String get labAnalysis => 'Analisi';

  @override
  String get labAudio => 'Audio';

  @override
  String get labExport => 'Esporta';

  @override
  String get labFrequency => 'Frequenza sinusoidale';

  @override
  String get labAmplitude => 'Picco / fondo scala';

  @override
  String get labTone2 => 'Secondo tono';

  @override
  String get labOffset => 'Offset continuo';

  @override
  String get labSettling => 'Cicli di assestamento';

  @override
  String get labWav =>
      'Elaborazione offline, fino a 48.000 campioni. A e B vengono riprodotti con lo stesso guadagno.';

  @override
  String get labStartFrame => 'Campione iniziale';

  @override
  String get labLength => 'Lunghezza';

  @override
  String get labRemoveDc => 'Rimuovi continua dal segnale elaborato';

  @override
  String get labLoad => 'Carica e simula';

  @override
  String get labResimulate => 'Risimula WAV';

  @override
  String get labClose => 'Chiudi';

  @override
  String get labCancelJob => 'Annulla simulazione';

  @override
  String get labDrive => 'Generatore';

  @override
  String get labLoop => 'Ripeti';

  @override
  String get labVolume => 'Volume';

  @override
  String get labStop => 'Ferma';

  @override
  String get labPause => 'Pausa';

  @override
  String get labResume => 'Riprendi';

  @override
  String get validateAction => 'Verifica';

  @override
  String get importZip => 'Importa ZIP';

  @override
  String get exportZip => 'Esporta ZIP';

  @override
  String get exportZipResults => 'Esporta ZIP + risultati';

  @override
  String get exportFolder => 'Cartella di esportazione…';

  @override
  String get askSave => 'Chiedi dove salvare';

  @override
  String get importJson => 'Importa JSON';

  @override
  String get copyJson => 'Copia JSON';

  @override
  String get recoverAction => 'Recupera';

  @override
  String get clearWav => 'Rimuovi WAV salvato';

  @override
  String get splitToggle => 'Attiva/disattiva vista affiancata';

  @override
  String get dedicatedWindow => 'Apri finestra dedicata';

  @override
  String get liveSettings => 'Impostazioni Live';

  @override
  String get resetZoom => 'Reimposta zoom';

  @override
  String get fitWindow => 'Adatta alla finestra';

  @override
  String get toggleLibrary => 'Mostra/nascondi libreria';

  @override
  String get toggleInspector => 'Mostra/nascondi proprietà';

  @override
  String get acRange => 'Intervallo AC';

  @override
  String get transientSource => 'Sorgente transitoria';

  @override
  String get rotateAction => 'Ruota';

  @override
  String get duplicateAction => 'Duplica';

  @override
  String get deleteAction => 'Elimina';

  @override
  String get importModel => 'Importa modello';

  @override
  String get packagePinout => 'Contenitore e piedinatura';

  @override
  String get toleranceRatings => 'Tolleranza e valori nominali';

  @override
  String get modelCatalog => 'Catalogo dei modelli';

  @override
  String get reducedDcTeachingSets => 'Modelli didattici DC semplificati · NPN';

  @override
  String get modelCatalogDisclaimer =>
      'Non sono disponibili modelli del produttore verificati o validazioni sperimentali. Gli altri dispositivi integrati usano modelli ideali o generici.';

  @override
  String get unavailableModels => 'Modelli non disponibili';

  @override
  String get changeTubeTerminalMap => 'Modifica la piedinatura della valvola';

  @override
  String get tubeTerminalMapWarning =>
      'La nuova valvola ha una piedinatura diversa. Sarà scollegata per consentire nuovi collegamenti. Annulla ripristina il tipo e i collegamenti precedenti.';

  @override
  String get changeType => 'Cambia tipo';

  @override
  String probeAction(String terminal) {
    return 'Sonda $terminal';
  }

  @override
  String get probeMeasuring => 'Misura in corso…';

  @override
  String get probeFailed => 'Misura non riuscita';

  @override
  String get probeNoData => 'Nessuna misura';

  @override
  String get probeNoInput => 'Guadagno non disponibile: ingresso non rilevato';

  @override
  String get probeNoSignal =>
      'Nessun segnale su questo nodo: il guadagno è zero';

  @override
  String get probeTimeView => 'Vista nel tempo';

  @override
  String get probeFrequencyView => 'Vista in frequenza';

  @override
  String probeReference(String node) {
    return 'Rispetto a: $node ▾';
  }

  @override
  String probeReferenceSource(String node) {
    return 'sorgente ($node)';
  }

  @override
  String get probeReferenceHelp =>
      'Nodo con cui si confronta l\'uscita. A pilotare il circuito resta la sorgente.';

  @override
  String get probeReferencePick => 'Clicca nello schema…';

  @override
  String get probeReferencePicking => 'Clicca un nodo nello schema';

  @override
  String probeReferenceFlat(String node) {
    return 'Il nodo $node non ha quasi segnale: scegline un altro.';
  }

  @override
  String get probeReferenceGone =>
      'Quel nodo non esiste più: scegline un altro.';

  @override
  String get probeGround => 'La massa non può essere misurata';

  @override
  String get probeNoSource =>
      'Nessuna sorgente di stimolo da usare come ingresso';

  @override
  String get probeSourceUnavailable =>
      'La sorgente di stimolo configurata non è disponibile';

  @override
  String get probeDifferentialUnsupported =>
      'L\'ingresso differenziale della sorgente non è ancora supportato';

  @override
  String get probeSourceGround => 'Il nodo positivo del generatore è a massa';

  @override
  String probeRcLowPass(String parts) {
    return 'Possibile passa-basso RC ($parts)';
  }

  @override
  String get boardSelectHint => 'Seleziona un componente o ispeziona un foro.';

  @override
  String get boardChanged =>
      'Circuito modificato • seleziona un componente o ispeziona un foro.';

  @override
  String get boardWorking => 'Elaborazione…';

  @override
  String get boardUpdated =>
      'Aggiornato • esegui Verifica per controllare questa revisione';

  @override
  String get boardUnpowered =>
      'Solo continuità a circuito non alimentato • nessuna certificazione di sicurezza';

  @override
  String get boardChooseFirst => 'Scegli prima un componente';

  @override
  String get boardSaveCancelled => 'Salvataggio annullato';

  @override
  String get boardNoIssues =>
      'Nessun problema rilevato. Controlla contenitore e valori nominali reali prima dell\'uso.';

  @override
  String get boardCancel => 'Annulla';

  @override
  String get boardClose => 'Chiudi';

  @override
  String get boardApply => 'Applica';

  @override
  String get boardOptionsPrompt =>
      'Opzioni basetta • applicate con Nuova o Genera';

  @override
  String get boardExport => 'Esporta';

  @override
  String get boardNew => 'Nuova';

  @override
  String get boardUseOptions => 'Usa le opzioni';

  @override
  String get boardReplaceTitle => 'Sostituire il layout?';

  @override
  String get boardReplaceBody =>
      'Posizioni e collegamenti attuali saranno cancellati.';

  @override
  String get boardOptions => 'Opzioni';

  @override
  String get boardPackages => 'Contenitori';

  @override
  String get boardShow3d => 'Mostra 3D';

  @override
  String get boardHide3d => 'Nascondi 3D';

  @override
  String get boardValidate => 'Verifica';

  @override
  String get boardInspect => 'Ispeziona';

  @override
  String get boardPan => 'Sposta vista';

  @override
  String get boardPlace => 'Piazza';

  @override
  String get boardAddJumper => 'Aggiungi ponticello';

  @override
  String get boardRemoveJumper => 'Rimuovi ponticello';

  @override
  String get boardAddSolder => 'Aggiungi saldatura';

  @override
  String get boardRemoveSolder => 'Rimuovi saldatura';

  @override
  String get boardAddCut => 'Aggiungi taglio';

  @override
  String get boardAreaTitle => 'Area occupata';

  @override
  String get boardAreaOverlay =>
      'Contorno indicativo · non è un piano di taglio';

  @override
  String get boardAreaHide => 'Nascondi contorno';

  @override
  String get boardAreaEmpty =>
      'Non ci sono terminali posizionati, fili, saldature o tagli da misurare.';

  @override
  String get boardAreaHoles => 'Estensione occupata (colonne × righe)';

  @override
  String get boardAreaCentres => 'Distanza tra i centri dei fori estremi';

  @override
  String get boardAreaEnvelope => 'Ingombro indicativo inclusi i componenti';

  @override
  String get boardAreaMargin => 'Margine indicativo ai bordi';

  @override
  String get boardAreaUnknown => 'Dimensioni esterne o sconosciute';

  @override
  String get boardAreaExceeds =>
      'L\'ingombro stimato supera i bordi della basetta attuale.';

  @override
  String get boardAreaDisclaimer =>
      'Solo una stima: verifica dimensioni reali, percorso dei fili, continuità del rame, margini e tolleranze del materiale prima del taglio. Il layout non è stato modificato né certificato.';

  @override
  String get boardRemoveCut => 'Rimuovi taglio';

  @override
  String get boardTop => 'Sopra';

  @override
  String get boardBottom => 'Sotto';

  @override
  String get boardCopper => 'Rame';

  @override
  String get boardPart => 'Componente';

  @override
  String get boardPackage => 'Contenitore';

  @override
  String get boardRotate => 'Ruota';

  @override
  String get boardLock => 'Blocca';

  @override
  String get boardUnlock => 'Sblocca';

  @override
  String get boardSpan => 'Passo terminali';

  @override
  String get boardUnplace => 'Rimuovi';

  @override
  String get boardPinout => 'Piedinatura';

  @override
  String get boardOptimize => 'Ottimizza';

  @override
  String get boardAssembly => 'Montaggio';

  @override
  String get boardEndGuide => 'Chiudi guida';

  @override
  String get boardAsWired => 'OP come cablato';

  @override
  String get boardCircuitEdit => 'Modifica schema';

  @override
  String get boardAdoptTitle => 'Adottare i collegamenti fisici?';

  @override
  String get boardAdoptBody =>
      'Sostituisce i collegamenti dello schema con questo layout. Le sole modifiche al layout non cambiano mai lo schema.';

  @override
  String get boardResetView => 'Ripristina vista';

  @override
  String get boardBack => 'Indietro';

  @override
  String get boardDone => 'Fatto';

  @override
  String get boardReopen => 'Riapri';

  @override
  String get boardNext => 'Avanti';

  @override
  String get boardExpand => 'Ingrandisci la basetta';

  @override
  String get boardEmpty =>
      'Crea una basetta o genera un layout.\nControlla contenitore, polarità e valori nominali prima del montaggio.';

  @override
  String get boardInfo => 'Info';

  @override
  String get boardPhysicalValidation => 'Verifica fisica';

  @override
  String get boardAsWiredTitle => 'Come cablato • punto di lavoro';

  @override
  String get boardUnchecked => 'Non verificata';

  @override
  String get boardNeedsAttention => 'Layout da controllare';

  @override
  String get boardConnectivityValid => 'Connettività valida';

  @override
  String get boardConnectivityUnchecked => 'Connettività non verificata';

  @override
  String get boardRatings => 'Valori nominali';

  @override
  String get boardAssemblyVerified => 'Montaggio verificato';

  @override
  String get boardAssemblyUnverified => 'Montaggio non verificato';

  @override
  String get boardRunValidate => 'Esegui Verifica per controllare il layout.';

  @override
  String get boardComponents => 'componenti';

  @override
  String get boardSolderLayer => 'saldature';

  @override
  String get boardCopperLayer => 'rame';

  @override
  String get boardCutsLayer => 'tagli';

  @override
  String get boardJumpersLayer => 'ponticelli';

  @override
  String get boardBomLayer => 'distinta';

  @override
  String get boardProjectLayer => 'progetto';

  @override
  String get boardAssemblyLayer => 'montaggio';

  @override
  String get boardWiringLayer => 'cablaggio';

  @override
  String boardGenerate(String board) {
    return 'Genera layout $board';
  }

  @override
  String boardTool(String tool) {
    return 'Strumento • $tool';
  }

  @override
  String boardFromHole(String hole) {
    return 'Da $hole • seleziona il secondo foro';
  }

  @override
  String boardClickHole(String part) {
    return 'Fai clic su un foro per $part';
  }

  @override
  String boardPackageChosen(String part, String package) {
    return '$part: $package. Fai clic su un foro o genera il layout.';
  }

  @override
  String boardSaved(String name) {
    return 'Salvato $name';
  }

  @override
  String boardPending(String settings) {
    return 'Basetta in preparazione • $settings';
  }

  @override
  String boardProgress(String done, String total, String step, String text) {
    return '$done/$total completati • Passo $step/$total  $text';
  }

  @override
  String get boardRatingScreened => 'controllati';

  @override
  String get boardRatingNotRated => 'non valutati';

  @override
  String get boardRatingNotRun => 'non eseguiti';

  @override
  String probeRcHighPass(String parts) {
    return 'Possibile passa-alto RC ($parts)';
  }

  @override
  String probeDivider(String parts) {
    return 'Possibile partitore resistivo ($parts)';
  }

  @override
  String probeClipper(String parts) {
    return 'Possibile rete di clipping a diodi ($parts)';
  }

  @override
  String probeInverting(String parts) {
    return 'Possibile amplificatore invertente ($parts)';
  }

  @override
  String probeNonInverting(String parts) {
    return 'Possibile amplificatore non invertente ($parts)';
  }

  @override
  String probeBuffer(String parts) {
    return 'Possibile buffer ($parts)';
  }

  @override
  String probeCommonEmitter(String parts) {
    return 'Possibile stadio a emettitore comune ($parts)';
  }

  @override
  String probeFollower(String parts) {
    return 'Possibile inseguitore di emettitore ($parts)';
  }

  @override
  String get theme => 'Tema';

  @override
  String get themeLight => 'Chiaro';

  @override
  String get themeDark => 'Scuro';

  @override
  String get uiMode => 'Modalità';

  @override
  String get uiBeginner => 'Base';

  @override
  String get uiExpert => 'Esperto';

  @override
  String get beginnerPick =>
      'Seleziona un componente per capire cosa fa e a cosa è collegato.';

  @override
  String beginnerValue(String value) {
    return 'Valore: $value';
  }

  @override
  String beginnerConnection(String terminal, String node, String others) {
    return 'Terminale $terminal → nodo $node, con $others';
  }

  @override
  String beginnerAlone(String terminal, String node) {
    return 'Terminale $terminal → nodo $node, nient\'altro collegato';
  }

  @override
  String get beginnerVoltages => 'Tensioni';

  @override
  String get beginnerVoltagesHint =>
      'Tensione a riposo di ogni nodo (punto di lavoro DC).';

  @override
  String get beginnerCurrents => 'Correnti e consumo';

  @override
  String get beginnerCurrentsHint =>
      'Correnti e potenza nel punto di lavoro DC.';

  @override
  String get beginnerResponse => 'Risposta in frequenza';

  @override
  String get beginnerResponseHint =>
      'Quanto passa ogni frequenza, e con quale fase (AC).';

  @override
  String get beginnerTime => 'Segnale nel tempo';

  @override
  String get beginnerTimeHint =>
      'La forma d\'onda al nodo scelto (transitorio).';

  @override
  String get beginnerSound => 'Suono e distorsione';

  @override
  String get beginnerSoundHint =>
      'Spettro, THD e ascolto nel laboratorio segnali.';

  @override
  String get beginnerAssembly =>
      'Per costruirlo apri Breadboard, Millefori o Basetta a piste e segui i passi di montaggio. Controlla prima i valori nominali.';

  @override
  String get uiCancel => 'Annulla';

  @override
  String get uiApply => 'Applica';

  @override
  String get uiClose => 'Chiudi';

  @override
  String get uiStop => 'Interrompi';

  @override
  String get uiHide => 'Nascondi';

  @override
  String get uiClear => 'Svuota';

  @override
  String get uiFlipH => 'Specchia orizz.';

  @override
  String get uiFlipV => 'Specchia vert.';

  @override
  String get uiGang => 'Accoppia';

  @override
  String get uiPreferred => 'Valori normalizzati';

  @override
  String get uiType => 'Tipo';

  @override
  String get uiTubeType => 'Tipo di valvola (virtuale)';

  @override
  String get uiLabExport => 'Laboratorio / Esporta';

  @override
  String get realConditions => 'Condizioni reali';

  @override
  String get realConditionsHelp =>
      'Ronzio, rete, collegamenti e rumore dei componenti, impostati in Ronzio e masse. TRAN, AC, spettro e rumore mostrano i disturbi; le altre analisi usano l’alimentazione reale. Ogni risultato dice che cosa è stato applicato.';

  @override
  String get conditionSupply => 'alimentazione di rete reale';

  @override
  String conditionsApplied(String list) {
    return 'Condizioni reali applicate: $list.';
  }

  @override
  String conditionsIgnored(String list) {
    return 'Non applicate a questa analisi: $list.';
  }

  @override
  String get conditionsNone =>
      'Condizioni reali: nessuna agisce su questa analisi.';

  @override
  String get realSettings => 'Regola condizioni reali…';

  @override
  String get conditionsNoHum =>
      'Con queste impostazioni il ronzio è zero: non ci sono alimentazione di rete, cavi vicini né trasformatori.';

  @override
  String get realIdeal => 'ideale';

  @override
  String get realReal => 'reale';

  @override
  String get humMarksClose => 'Nascondi i punti di ronzio';

  @override
  String get uiHum => 'Ronzio e masse…';

  @override
  String get uiCopyNetlist => 'Copia netlist';

  @override
  String get uiCopyRows => 'Copia dati';

  @override
  String get uiCopyLog => 'Copia registro';

  @override
  String get uiFreezeA => 'Fissa A';

  @override
  String get uiClearRef => 'Rimuovi riferimento';

  @override
  String get uiPinTrace => 'Fissa traccia';

  @override
  String get uiEnlargeResults => 'Ingrandisci';

  @override
  String get uiRestoreResults => 'Riduci';

  @override
  String get uiReady => 'Pronto';

  @override
  String get uiWorking => 'Elaborazione…';

  @override
  String get uiSaved => 'Salvato';

  @override
  String get uiConnecting => 'Connessione…';

  @override
  String uiApplyTo(String id) {
    return 'Applica a $id';
  }

  @override
  String uiPartsSelected(String count) {
    return '$count componenti selezionati';
  }

  @override
  String uiSwitch(String state) {
    return 'Interruttore $state';
  }

  @override
  String get uiLiveTitle => 'Simulazione dal vivo';

  @override
  String get uiLiveHint =>
      'Prima le analisi rapide. I cursori applicano al rilascio. L\'audio riusa la sorgente associata al circuito.';

  @override
  String uiDebounce(String ms) {
    return 'Ritardo di aggiornamento  $ms ms';
  }

  @override
  String get uiOpTitle => 'Punto di lavoro • corrente entrante nel terminale';

  @override
  String get uiAbsorbed => 'Potenza assorbita';

  @override
  String get ui3dNotice =>
      'Vista 3D • posizioni a lato e percorsi dei fili sono indicativi';

  @override
  String get ui3dReset => 'Ripristina vista';

  @override
  String get ui3dFocus => 'Centra selezione';

  @override
  String get ui3dChoose => 'Scegli una vista della basetta';

  @override
  String get ui3dView => 'Vista';

  @override
  String get ui3dProjection => 'Proiezione';

  @override
  String get ui3dOrthographic => 'Ortogonale';

  @override
  String get ui3dPerspective => 'Prospettica';

  @override
  String get ui3dIsometric => 'Isometrica';

  @override
  String get ui3dTop => 'Sopra';

  @override
  String get ui3dBottom => 'Sotto';

  @override
  String get ui3dFront => 'Fronte';

  @override
  String get ui3dBack => 'Retro';

  @override
  String get ui3dLeft => 'Sinistra';

  @override
  String get ui3dRight => 'Destra';

  @override
  String ui3dJumper(String from, String to) {
    return 'Ponticello: $from → $to';
  }

  @override
  String get layoutDesign => 'Disposizione: progetto del circuito';

  @override
  String get layoutAnalysis => 'Disposizione: analisi scientifica';

  @override
  String get layoutAudio => 'Disposizione: elaborazione audio';

  @override
  String get layoutAssembly => 'Disposizione: montaggio fisico';

  @override
  String get layoutPresentation => 'Disposizione: presentazione';

  @override
  String get layoutReset => 'Ripristina disposizione';

  @override
  String get ui3dMode => 'Modalità';

  @override
  String get ui3dModeTip => 'Scegli come disegnare i corpi dei componenti';

  @override
  String get ui3dModeNormal => 'Normale';

  @override
  String get ui3dModeXray => 'Raggi X';

  @override
  String get ui3dModeWiring => 'Cablaggio';

  @override
  String get ui3dModeFocus => 'Focus componente';

  @override
  String stepPrepare(String board, String pitch) {
    return 'Prepara la basetta ($board) con l\'alimentazione scollegata. Controlla passo $pitch mm, gruppi di contatti, alloggiamento dei terminali, polarità e valori nominali. La connettività non è una certificazione di sicurezza.';
  }

  @override
  String stepWarning(String detail) {
    return 'Controlla prima dell\'installazione. $detail';
  }

  @override
  String stepCut(String a, String z) {
    return 'Interrompi il rame tra $a e $z. Verifica l\'isolamento prima di collegare.';
  }

  @override
  String get stepActionInsert => 'Inserisci';

  @override
  String get stepActionWire => 'Collega all\'esterno';

  @override
  String stepTerminal(
    String number,
    String label,
    String terminal,
    String hole,
  ) {
    return '$number $label ($terminal) a $hole';
  }

  @override
  String stepInsert(
    String action,
    String id,
    String value,
    String units,
    String name,
    String rotation,
    String orientation,
    String terminals,
    String polarity,
  ) {
    return '$action $id $value $units · $name · $rotation°. $orientation. $terminals. $polarity Controlla ogni terminale.';
  }

  @override
  String stepSolder(String id, String holes) {
    return 'Salda $id su $holes. Controlla che non ci siano ponti.';
  }

  @override
  String get stepJoinSolder => 'Unisci con saldatura';

  @override
  String get stepJoinJumper => 'Inserisci un ponticello isolato';

  @override
  String get stepSolderEndpoints => 'Salda le estremità. ';

  @override
  String stepJoin(String action, String a, String z, String endpoints) {
    return '$action da $a a $z. ${endpoints}Controlla la continuità.';
  }

  @override
  String stepContinuity(String holes) {
    return 'Con l\'alimentazione scollegata controlla la continuità tra $holes.';
  }

  @override
  String stepBridges(String holes) {
    return 'Controlla che non ci siano ponti involontari tra reti distinte rappresentate da $holes. Tieni conto dei percorsi attraverso i componenti. Verifica in modo indipendente prima di alimentare.';
  }

  @override
  String get ui3dModePinout => 'Piedinatura';

  @override
  String get workflowGuide => 'Guida di lavoro';

  @override
  String get workflowDesign => 'Progetta';

  @override
  String get workflowSimulate => 'Simula';

  @override
  String get workflowListen => 'Ascolta';

  @override
  String get workflowPrototype => 'Prototipa';

  @override
  String get workflowValidate => 'Valida';

  @override
  String get workflowBuild => 'Costruisci';

  @override
  String get workflowShow => 'Mostra guida di lavoro';

  @override
  String get workflowHide => 'Nascondi guida di lavoro';

  @override
  String get cutTitle => 'Dimensioni e taglio';

  @override
  String get cutMargin => 'Margine attorno a fori e corpi';

  @override
  String get cutTolerance => 'Materiale in più per lato tagliato';

  @override
  String get cutInvalidNumber =>
      'Inserisci un margine da 0 a 50 mm e un sovrametallo da 0 a 10 mm.';

  @override
  String get cutFinished => 'Basetta finita';

  @override
  String get cutHoles => 'fori';

  @override
  String get cutRough => 'Taglio grezzo, prima di rifinire';

  @override
  String get cutEdgeDistance => 'Dal centro del foro estremo al bordo';

  @override
  String get cutSides => 'Lati da tagliare';

  @override
  String get cutNone => 'Nessuno, la basetta ha già queste dimensioni';

  @override
  String get cutLeft => 'sinistra';

  @override
  String get cutRight => 'destra';

  @override
  String get cutTop => 'sopra';

  @override
  String get cutBottom => 'sotto';

  @override
  String get cutMissingDimensions =>
      'Dimensioni del corpo sconosciute, non incluse';

  @override
  String get cutExternalParts => 'Componenti esterni alla basetta, non inclusi';

  @override
  String get cutWirePaths => 'Percorso dei fili esterni non definito';

  @override
  String get cutIndicative =>
      'Dimensioni indicative, misura il componente reale';

  @override
  String get cutOverlap => 'Corpi sovrapposti';

  @override
  String get cutJumperCrosses => 'Ponticello che attraversa un corpo';

  @override
  String get cutMarginLimited => 'Il margine richiesto non c’è sul lato';

  @override
  String get cutBeyondEdge => 'Un corpo supera il bordo sul lato';

  @override
  String get cutNotValid =>
      'Il layout non supera la verifica: correggilo prima di tagliare';

  @override
  String get cutDisclaimer =>
      'I tagli cadono a metà tra due file di fori. È una stima dalla geometria salvata, non una certificazione: misura prima basetta, componenti e spessore della lama.';

  @override
  String get cutShow => 'Mostra contorno';

  @override
  String get cutOutline => 'Taglio proposto';

  @override
  String get cutApply => 'Ridimensiona la basetta…';

  @override
  String get cutConfirmAction => 'Conferma ridimensionamento';

  @override
  String get cutConfirm =>
      'Si tolgono solo righe e colonne vuote. Componenti, collegamenti, tagli delle piste e reti restano, ma i fori sono rinominati da A1 e il montaggio riparte da capo. Annulla ripristina la basetta.';

  @override
  String get cutApplied => 'Basetta ridimensionata • Annulla la ripristina';

  @override
  String get cutOccupiedRows => 'Righe occupate';

  @override
  String get cutCompatible => 'Formati compatibili (punti)';

  @override
  String get cutNoPreset => 'Nessuno dei formati predefiniti';

  @override
  String get cutBreadboardNote =>
      'Una breadboard non si taglia mai: scegli un formato compatibile. Il layout non è stato modificato.';

  @override
  String get cutLayer => 'piano di taglio';

  @override
  String get areaSection => 'Aree';

  @override
  String get areaTitle => 'Area dello schema';

  @override
  String get areaNew => 'Nuova area';

  @override
  String get areaEdit => 'Modifica';

  @override
  String get areaDelete => 'Elimina';

  @override
  String get areaFit => 'Adatta alla selezione';

  @override
  String get areaName => 'Nome';

  @override
  String get areaColour => 'Colore';

  @override
  String get areaBorder => 'Bordo';

  @override
  String get areaSave => 'Salva';

  @override
  String get areaBlue => 'Blu';

  @override
  String get areaGreen => 'Verde';

  @override
  String get areaViolet => 'Viola';

  @override
  String get areaPink => 'Rosa';

  @override
  String get areaAmber => 'Ambra';

  @override
  String get areaRed => 'Rosso';

  @override
  String get areaGrey => 'Grigio';

  @override
  String get areaThin => 'Sottile';

  @override
  String get areaThick => 'Spesso';

  @override
  String get areaDashed => 'Tratteggiato';

  @override
  String get accessMenu => 'Accesso esterno';

  @override
  String get accessWorking => 'L’AI sta ancora lavorando';

  @override
  String get accessTitle => 'Accesso esterno per client AI e MCP';

  @override
  String get accessOn => 'Accesso esterno attivo';

  @override
  String get accessOff => 'Accesso esterno disattivato';

  @override
  String get accessOffDetail => 'Solo questa finestra può usare il progetto';

  @override
  String get accessPermission => 'Cosa può fare il client';

  @override
  String get accessRead => 'Leggere e simulare';

  @override
  String get accessEdit => 'Anche modificare il progetto';

  @override
  String get accessReadDetail =>
      'Il client può leggere il circuito, eseguire analisi e chiedere verifica, distinta ed esportazioni. Non può modificare nulla.';

  @override
  String get accessEditDetail =>
      'Il client può anche modificare, sostituire o aprire progetti. Ogni modifica è una revisione che puoi annullare.';

  @override
  String get accessSetup => 'Collegare un client';

  @override
  String get accessSetupDetail =>
      'Aggiungi una di queste voci alla configurazione del client, poi riavvialo. Qui non serve né compare alcuna password.';

  @override
  String get accessCopy => 'Copia';

  @override
  String get accessCopied => 'Copiato';

  @override
  String accessActivity(String count) {
    return 'Richieste esterne: $count';
  }

  @override
  String get accessLimits =>
      'L’accesso funziona solo su questo Mac, riceve una nuova credenziale a ogni attivazione e termina quando lo disattivi o esci. Disattivarlo ferma anche le analisi avviate dal client. Non è una barriera contro altri programmi eseguiti dal tuo stesso utente, che possono leggere i tuoi file.';

  @override
  String get helpRecoverTitle =>
      'Annullare, recuperare, importare ed esportare';

  @override
  String get helpRecoverBody =>
      'Annulla e Ripeti scorrono le modifiche, comprese quelle di un client esterno. File → Recupera elenca le revisioni precedenti, mostra in che cosa ciascuna differisce dal circuito attuale e ne ripristina una come nuova, quindi non si perde nulla.\nFile → Esporta ZIP scrive un progetto trasportabile; Esporta ZIP + risultati aggiunge netlist e tabelle con somme di controllo. File → Importa ZIP o Importa JSON sostituisce la bozza.\nFile → Cartella di esportazione… indica dove salvare i file.';

  @override
  String get helpFindTitle => 'Dove trovare i comandi';

  @override
  String get helpFindBody =>
      'La barra in alto contiene i comandi del progetto. La riga sotto passa tra Home, Schema, Simulazione, le tre basette, Montaggio, Accesso esterno e Laboratorio segnali. L’elenco a sinistra contiene i componenti; il pannello a destra mostra il componente selezionato e le analisi.\nVista mostra o nasconde i pannelli e cambia la disposizione. Modalità → Base mostra meno comandi sullo stesso progetto; Esperto li mostra tutti. Sosta col puntatore su un componente o un pulsante per una spiegazione.';

  @override
  String get helpNodesTitle => 'Collegare nodi e massa';

  @override
  String get helpNodesBody =>
      'Scegli Collegamento (W) e fai clic su due terminali, oppure trascina dall’uno all’altro: diventano lo stesso nodo, cioè la stessa tensione. Collegamento resta attivo per il successivo, e può anche partire da un filo già disegnato o finirci sopra. Con Seleziona, fai clic su un tratto di filo e premi Canc per togliere solo quello. Per la legge di Kirchhoff delle correnti, le correnti che entrano in un nodo si annullano.\nOgni circuito ha bisogno di GND, il nodo 0: è il riferimento da cui si misurano le tensioni, non la terra di protezione.\nLa topologia è quali terminali condividono un nodo; la posizione sul foglio non conta. File → Verifica trova massa mancante e nodi flottanti.\nIl controllo elenca insieme errori, avvisi e informazioni; Mostra seleziona il componente.';

  @override
  String get helpValuesTitle => 'Valori, unità e parametri dei modelli';

  @override
  String get helpValuesBody =>
      'Seleziona un componente e modifica il valore. Sono accettati 10k, 4.7k, 100n e 1u; m è milli e Meg è mega.\nDiodi, transistor e altri dispositivi hanno anche un modello, che ne decide il comportamento. Simulazione → Modelli elenca quelli inclusi: sono modelli didattici ridotti o generici, non dati verificati del produttore. Importa modello legge i file .lib, .mod, .cir, .spice e .sub, elenca i modelli adatti al componente e ignora ogni altra direttiva SPICE. Aggiungi datasheet annota nome e impronta del PDF accanto alla fonte; il file resta dov’è.\nLe voci Zener, LED, Schottky, germanio, PNP e comparatore usano parametri generici illustrativi. Con Famiglia di curve confronti più valori, o più modelli, dello stesso componente.';

  @override
  String get helpFrequencyTitle => 'Risposta in frequenza';

  @override
  String get helpFrequencyBody =>
      'Scegli il nodo di uscita, poi AC. Il guadagno è uscita divisa ingresso: in dB è 20·log10(guadagno), e −3 dB è circa 0,707. La fase è l’angolo tra i due.\nPer un filtro RC ideale il taglio è 1/(2πRC). AC considera il circuito lineare intorno al punto di lavoro, quindi non mostra mai distorsione. Simulazione → Intervallo AC cambia i limiti.';

  @override
  String get helpWavesTitle => 'Forme d’onda, FFT e distorsione';

  @override
  String get helpWavesBody =>
      'TRAN segue le tensioni nel tempo. Simulazione → Sorgente transitoria sceglie gradino, sinusoide, quadra o triangolare.\nIn Laboratorio segnali, FFT scompone il segnale periodico in armoniche. La THD è la radice della somma dei quadrati delle armoniche da 2 a 10 divisa per la fondamentale: può superare il 100 % quando le armoniche insieme superano la fondamentale, come in un fuzz. Aumenta i Cicli di assestamento finché il risultato non cambia più. IMD usa due toni.\nCi sono anche impulso, rampa ed elenco di punti. Le misure comprendono tempo di transizione 10–90 %, sovraelongazione e pendenza massima. In Laboratorio segnali scegli finestra, numero di armoniche, banda della THD+N e spettro di potenza. H(s) simbolica fornisce anche poli, zeri, impedenza di ingresso ed equazioni ai nodi per circuiti con R, L, C e una sorgente di tensione.';

  @override
  String get helpPowerTitle => 'Potenza ed energia';

  @override
  String get helpPowerBody =>
      'La potenza mostra media e picco di ogni componente: positiva se assorbita, negativa se erogata. In un circuito completo la somma è zero, entro l’errore numerico.\nL’energia è l’integrale della potenza nel tempo. Un condensatore immagazzina ½·C·V² e un induttore ½·L·I²; i resistori la trasformano in calore. I componenti reali richiedono anche un margine per la temperatura.';

  @override
  String get helpLiveTitle => 'Analisi Live e confronto A/B';

  @override
  String get helpLiveBody =>
      'Simulazione → Impostazioni Live sceglie le analisi da ripetere dopo ogni modifica. Una nuova modifica annulla l’esecuzione in corso, e i risultati di una revisione precedente non sono mai mostrati come attuali.\nFissa A conserva la curva attuale mentre cambi il circuito. Fissa traccia sovrappone un riferimento al grafico.';

  @override
  String get helpProbeTitle => 'Smart Probe';

  @override
  String get helpProbeBody =>
      'Seleziona un componente in Schema e premi Sonda nell’inspector: c’è un pulsante per ogni terminale. Il riquadro mostra tensione, guadagno o forma d’onda calcolati da ngspice per la revisione corrente; si può spostare, ridimensionare e passare tra frequenza e tempo. Aprine più di uno per confrontare i nodi.\nEtichette come “Possibile passa-basso” derivano solo dai collegamenti: sono indizi. Nessuna etichetta significa blocco non riconosciuto.';

  @override
  String get helpCutTitle => 'Misurare e tagliare la basetta';

  @override
  String get helpCutBody =>
      'Su millefori o basetta a piste, Dimensioni e taglio mostra i fori occupati, la distanza tra i centri dei fori estremi, la misura finita con il margine e quella grezza con il sovrametallo. Cambiare i numeri aggiorna solo l’anteprima.\nRidimensiona la basetta chiede conferma, toglie solo righe e colonne vuote e si può annullare. Esporta il piano in PDF e controlla sulla carta la barra da 10 mm. È una stima. Una breadboard non si taglia mai.';

  @override
  String get helpAssemblyTitle => 'Montaggio guidato e vista 3D';

  @override
  String get helpAssemblyBody =>
      'Quando il layout è valido, Montaggio elenca un passo alla volta: segna Fatto per proseguire. Lavora senza alimentazione e controlla la continuità dove richiesto.\nMostra 3D apre la basetta accanto alla pianta: trascina per ruotare, col tasto destro per spostare, scorri per lo zoom. Selezionare un componente in una vista lo seleziona nell’altra, e il passo corrente è evidenziato. I corpi usano le misure del catalogo quando note, altrimenti forme indicative col bordo ambra. Modalità mostra rame, cablaggio, una rete o la vista esplosa; le possibili interferenze sono elencate sopra la scena e valgono quanto le misure.';

  @override
  String get helpTruthTitle => 'Simulazione, approssimazione e misura reale';

  @override
  String get helpTruthBody =>
      'I valori simulati sono calcolati da ngspice a partire dai modelli: valgono quanto i modelli. I valori approssimati, come amplificatori ideali o dimensioni indicative, sono segnalati. I valori reali vengono solo da uno strumento sul circuito finito.\nTolleranze, temperatura, disturbi e cablaggio rendono diverso un circuito reale. Niente qui certifica la sicurezza elettrica.';

  @override
  String ui3dNotReal(String parts) {
    return 'Dimensioni non reali, controlla il manuale del produttore: $parts';
  }

  @override
  String ui3dSizes(String documented, String indicative, String unknown) {
    return 'Dimensioni dei corpi: $documented documentate · $indicative indicative · $unknown sconosciute';
  }

  @override
  String get ui3dInterference => 'Possibile interferenza';

  @override
  String get ui3dModeCopper => 'Rame';

  @override
  String get ui3dModeNet => 'Evidenzia rete';

  @override
  String get ui3dModeExploded => 'Vista esplosa';

  @override
  String get boardExpand3d => 'Solo 3D';

  @override
  String get boardShrink3d => '2D e 3D';

  @override
  String get accessStatusRead => 'Accesso esterno: lettura';

  @override
  String get accessStatusEdit => 'Accesso esterno: modifica';

  @override
  String get navHome => 'Home';

  @override
  String get navSimulation => 'Simulazione';

  @override
  String get navAssembly => 'Montaggio';

  @override
  String get homeProject => 'Progetto';

  @override
  String get homeContinue => 'Continua con il progetto aperto';

  @override
  String get homeSaved => 'Progetti salvati';

  @override
  String get homeNoProjects =>
      'Nessun progetto salvato. Usa Salva per conservarne uno qui.';

  @override
  String homeMoreProjects(String count) {
    return 'E altri $count: usa Apri.';
  }

  @override
  String get homeExamples => 'Impara con un esempio';

  @override
  String get homeHelp => 'Aiuto e impostazioni';

  @override
  String get newConfirm => 'Iniziare un nuovo circuito?';

  @override
  String get newConfirmText =>
      'Il circuito aperto viene sostituito da uno vuoto. Annulla lo ripristina; Salva lo conserva come progetto.';

  @override
  String get openChoose => 'Apri un progetto salvato';

  @override
  String get recoverChoose => 'Recupera una revisione precedente';

  @override
  String recoverItem(String number) {
    return 'Revisione $number';
  }

  @override
  String get recoverNone => 'Nessuna revisione precedente salvata.';

  @override
  String get settingsMenu => 'Impostazioni';

  @override
  String get simulationMenu => 'Simulazione';

  @override
  String get askSaveName => 'Salva il progetto';

  @override
  String get statusRerun => 'Circuito modificato • ripeti l’analisi';

  @override
  String get statusRetry => 'Il circuito è cambiato nel frattempo. Riprova.';

  @override
  String statusNet(String net) {
    return 'Rete $net';
  }

  @override
  String get plotZoomIn => 'Ingrandisci';

  @override
  String get plotZoomOut => 'Riduci';

  @override
  String get plotFit => 'Mostra tutto (scala automatica)';

  @override
  String get plotClearCursors => 'Togli i cursori';

  @override
  String get plotCursorHint =>
      'Fai clic per posizionare i cursori A e B • scorri per lo zoom, ⇧ scorri per la scala verticale • trascina per spostarti';

  @override
  String plotColour(String name) {
    return 'Colore di $name';
  }

  @override
  String plotTrace(String name) {
    return 'Mostra o nascondi $name';
  }

  @override
  String get statusExportAsk => 'Le esportazioni chiedono dove salvare';

  @override
  String get statusNoEngine => 'ngspice non disponibile';

  @override
  String statusSamples(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count campioni',
      one: '1 campione',
    );
    return 'ngspice • $_temp0';
  }

  @override
  String statusExtracted(String board, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count campioni',
      one: '1 campione',
    );
    return 'Simulato dalla basetta ($board) • $_temp0';
  }

  @override
  String statusExported(String name) {
    return 'Esportato $name';
  }

  @override
  String statusExportFolder(String path) {
    return 'Le esportazioni vanno in $path';
  }

  @override
  String statusTopology(String count) {
    return 'Topologia valida • $count nodi';
  }

  @override
  String statusLiveRunning(String mode) {
    return 'Live • $mode in corso';
  }

  @override
  String statusLiveFailed(String mode) {
    return 'Live • $mode non riuscita';
  }

  @override
  String statusLiveCached(String mode, String count) {
    return 'Live • $mode • $count campioni • dalla cache';
  }

  @override
  String statusLiveDone(String mode, String count, String ms) {
    return 'Live • $mode • $count campioni • $ms ms';
  }

  @override
  String get uiPause => 'Pausa';

  @override
  String get uiPlayTransient => 'Riproduci transitorio';

  @override
  String get assemblyNeedsBoard =>
      'Genera prima un layout valido: i passi di montaggio vengono da lì.';

  @override
  String get askValue => 'Valore SI · 10k, 100n, 1Meg · M significa milli';

  @override
  String get askPosition => 'Frazione del cursore • 0 … 1';

  @override
  String get askModel => 'Nome del modello o scheda SPICE .model';

  @override
  String get askProvenance => 'Fonte / licenza del modello';

  @override
  String get askNet => 'Nome della rete • 0 per la massa';

  @override
  String get askNote => 'Annotazione o equazione';

  @override
  String get askModelSource => 'Fonte, licenza e versione di questo modello';

  @override
  String get fieldValue => 'Valore';

  @override
  String get fieldPosition => 'Cursore';

  @override
  String get fieldModel => 'Modello';

  @override
  String get fieldProvenance => 'Fonte';

  @override
  String get fieldTurnsRatio => 'Rapporto spire';

  @override
  String get fieldCoupling => 'Accoppiamento';

  @override
  String get fieldPrimary => 'Resistenza primario';

  @override
  String get fieldSecondary => 'Resistenza secondario';

  @override
  String get fieldHeater => 'Resistenza filamento';

  @override
  String get ratingsTitle => 'tolleranza e limiti nominali';

  @override
  String get ratingsHelp =>
      'Lascia vuoto un limite che non conosci: la verifica lo segnalerà come ignoto. Usa i valori del datasheet del tuo componente.';

  @override
  String get ratingsTolerance => 'Tolleranza';

  @override
  String get ratingsPower => 'Potenza massima';

  @override
  String get ratingsVoltage => 'Tensione massima';

  @override
  String get ratingsCurrent => 'Corrente massima';

  @override
  String get ratingsInvalid =>
      'Scrivi un numero positivo, per esempio 250m o 0,25';

  @override
  String get checkNotRun => 'Premi Verifica per controllare la basetta.';

  @override
  String get checkProblems => 'Problemi da correggere';

  @override
  String get checkNominal => 'Valori nominali, calcolati da ngspice a riposo';

  @override
  String checkSpan(String value) {
    return 'Tensione massima tra due nodi: $value';
  }

  @override
  String checkVoltage(String value) {
    return 'fino a $value ai suoi capi';
  }

  @override
  String checkCurrent(String value) {
    return 'picco $value';
  }

  @override
  String checkPower(String value) {
    return 'dissipa $value';
  }

  @override
  String get checkScope =>
      'Non comprende transitori, temperatura, declassamento e i tuoi componenti reali.';

  @override
  String get checkBench => 'Da controllare al banco';

  @override
  String checkIndicative(String parts) {
    return '$parts: dimensioni e polarità indicative, confrontale con il componente reale.';
  }

  @override
  String get packageDocumented => 'Documentato da un datasheet';

  @override
  String get packageUnverified => 'Non verificato: non si può montare';

  @override
  String get packageTemplate =>
      'Forma indicativa: confrontala con il componente reale';

  @override
  String packagesHidden(int count, String needs) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count contenitori nascosti: non adatti a questo circuito. Servono $needs',
      one: '1 contenitore nascosto: non adatto a questo circuito. Serve $needs',
    );
    return '$_temp0';
  }

  @override
  String packagesHiddenTransformer(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count contenitori nascosti: non adatti per rapporto spire o corrente continua nel primario',
      one:
          '1 contenitore nascosto: non adatto per rapporto spire o corrente continua nel primario',
    );
    return '$_temp0';
  }

  @override
  String packagesHiddenValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count contenitori nascosti: non esistono per questo valore',
      one: '1 contenitore nascosto: non esiste per questo valore',
    );
    return '$_temp0';
  }

  @override
  String packageTemperature(String low, String high) {
    return 'Temperatura: da $low a $high °C';
  }

  @override
  String packageBody(String size) {
    return 'Corpo: $size mm';
  }

  @override
  String get packageNoBody => 'Dimensioni del corpo: sconosciute';

  @override
  String get packagePins => 'Terminali';

  @override
  String get packagePolarity => 'Polarità';

  @override
  String get packageOrientation => 'Orientamento';

  @override
  String get packageLimits => 'Limiti nominali';

  @override
  String get packageNoLimits => 'Limiti nominali: sconosciuti';

  @override
  String get packageSource => 'Fonte';

  @override
  String boardContacts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count contatti',
      one: '1 contatto',
    );
    return '$_temp0';
  }

  @override
  String get exampleRl => 'Filtro RL';

  @override
  String get exampleRlc => 'Risonanza RLC';

  @override
  String get examplePnp => 'Stadio a transistor PNP';

  @override
  String get exampleTube => 'Stadio a triodo (virtuale)';

  @override
  String get exampleJfet => 'Stadio a JFET';

  @override
  String get exampleMosfet => 'Stadio a MOSFET';

  @override
  String get exampleIdealOpamp => 'Operazionale ideale';

  @override
  String get exampleFeedbackFuzz => 'Fuzz con retroazione';

  @override
  String get exampleTubeScreamer => 'Tube Screamer, percorso audio';

  @override
  String get exampleTubeScreamerPowered =>
      'Tube Screamer, operazionale alimentato';

  @override
  String get exampleOhm => 'Legge di Ohm';

  @override
  String get exampleDiode => 'Curva del diodo';

  @override
  String get exampleHalfwave => 'Raddrizzatore a semionda';

  @override
  String get exampleFullwave => 'Raddrizzatore a ponte';

  @override
  String get exampleActiveLpf => 'Passa-basso attivo';

  @override
  String get exampleActiveHpf => 'Passa-alto attivo';

  @override
  String get exampleDifferential => 'Amplificatore differenziale';

  @override
  String get exampleBuffer => 'Buffer a guadagno unitario';

  @override
  String get exampleCommonCollector => 'Inseguitore di emettitore';

  @override
  String get exampleCommonBase => 'Base comune';

  @override
  String get exampleTreble => 'Treble booster';

  @override
  String get examplePickup => 'Pickup magnetico';

  @override
  String get exampleCathodeFollower => 'Inseguitore catodico (virtuale)';

  @override
  String get exampleTubeClip => 'Saturazione del triodo (virtuale)';

  @override
  String get exampleAsymmetric => 'Clipping asimmetrico';

  @override
  String get exampleOverdrive => 'Overdrive in retroazione';

  @override
  String get exampleInverting => 'Amplificatore invertente';

  @override
  String get exampleSallenKey => 'Passa-basso Sallen-Key';

  @override
  String get exampleTone => 'Controllo di tono';

  @override
  String get exampleTwinT => 'Notch a doppio T';

  @override
  String get exampleWien => 'Rete di Wien';

  @override
  String get boardJumper => 'Ponticello';

  @override
  String get askGang => 'Gruppo di comandi accoppiati';

  @override
  String askOptions(String mode) {
    return '$mode · opzioni';
  }

  @override
  String get errModelSize => 'Il file di modelli supera 1 MB.';

  @override
  String get errModelSource => 'La fonte del modello è obbligatoria.';

  @override
  String get errLabStale =>
      'Il circuito è cambiato mentre Laboratorio segnali era aperto. Riaprilo prima di salvare l’audio.';

  @override
  String get errLabNoWav => 'Carica prima un WAV in Laboratorio segnali';

  @override
  String get anOp => 'Punto di lavoro';

  @override
  String get anDc => 'Sweep in continua';

  @override
  String get anNoise => 'Rumore';

  @override
  String get anParameter => 'Sweep di un parametro';

  @override
  String get anTemperature => 'Sweep di temperatura';

  @override
  String get anImpedance => 'Impedenza d’ingresso';

  @override
  String get anCurrent => 'Corrente del generatore';

  @override
  String get anDelay => 'Ritardo di gruppo';

  @override
  String get anSensitivity => 'Sensibilità';

  @override
  String labIntro(String source, String probe, String revision) {
    return 'Generatore $source • sonda $probe • revisione $revision';
  }

  @override
  String get labUnavailable => 'non disponibile';

  @override
  String labSaved(String name) {
    return 'Salvato $name';
  }

  @override
  String get labCancelled => 'Annullato';

  @override
  String get labOpenPanel => 'Apri prima il pannello';

  @override
  String get labClosed => 'Chiuso';

  @override
  String get labStale =>
      'Circuito modificato. Riapri questo pannello prima di simulare ancora.';

  @override
  String labAudioDone(String rate, String frames, String peak, String gain) {
    return '$rate Hz • $frames campioni • picco $peak dopo il filtro antialias • guadagno di ascolto $gain';
  }

  @override
  String get labImdNote =>
      'metodo CCIF, somma quadratica dei prodotti di 2° e 3° ordine';

  @override
  String labDrift(String percent) {
    return 'Deriva tra cicli $percent% · non a regime: aumenta i cicli di assestamento.';
  }

  @override
  String get labPeak => 'V di picco';

  @override
  String get labSymbolic => 'H(s) simbolica';

  @override
  String get labDry => 'A · Originale';

  @override
  String get labWet => 'B · Elaborato';

  @override
  String get labPlayingDry => 'Riproduzione avviata: originale';

  @override
  String get labPlayingWet => 'Riproduzione avviata: elaborato';

  @override
  String labPlayingOld(String revision, String now) {
    return 'dalla revisione $revision; il circuito ora è alla revisione $now. Riapri il pannello per aggiornare.';
  }

  @override
  String get labPaused => 'In pausa';

  @override
  String get labPlaying => 'In riproduzione';

  @override
  String get labStopped => 'Fermato';

  @override
  String get labRawWav => 'WAV in volt';

  @override
  String get labWetWav => 'WAV elaborato';

  @override
  String get labCircuitJson => 'Circuito JSON';

  @override
  String get labSchematicPng => 'Schema PNG';

  @override
  String get labSchematicSvg => 'Schema SVG';

  @override
  String get labPlotPng => 'Grafico PNG';

  @override
  String get labPlotSvg => 'Grafico SVG';

  @override
  String get labDataCsv => 'Dati CSV';

  @override
  String get labReportJson => 'Rapporto JSON';

  @override
  String get labMix => 'somma';

  @override
  String get labLeft => 'sinistro';

  @override
  String get labRight => 'destro';

  @override
  String ui3dWireThrough(String wire, String part) {
    return 'ponticello $wire su $part';
  }

  @override
  String get optLog => 'Logaritmica';

  @override
  String get optLinear => 'Lineare';

  @override
  String get optStep => 'Gradino';

  @override
  String get optSine => 'Sinusoide';

  @override
  String get optSquare => 'Onda quadra';

  @override
  String get optTriangle => 'Onda triangolare';

  @override
  String get optPulse => 'Impulso singolo';

  @override
  String get optRamp => 'Rampa';

  @override
  String get optPoints => 'Elenco di punti';

  @override
  String get optMetricOp => 'Tensione continua';

  @override
  String get optMetricGain => 'Guadagno a una frequenza';

  @override
  String get optMetricCutoff => 'Frequenza di taglio superiore';

  @override
  String get optFamilyAc => 'Risposta in frequenza';

  @override
  String get optFamilyDc => 'Sweep in continua';

  @override
  String get optFamilyTran => 'Analisi transitoria';

  @override
  String get optSource => 'Sorgente di ingresso';

  @override
  String get optScale => 'Scala delle frequenze';

  @override
  String get optStart => 'Inizio';

  @override
  String get optStop => 'Fine';

  @override
  String get optCount => 'Numero di punti';

  @override
  String get optDecade => 'Punti per decade';

  @override
  String get optWaveform => 'Forma d’onda';

  @override
  String get optPointList => 'Tempi e tensioni';

  @override
  String get optAmplitude => 'Ampiezza';

  @override
  String get optOffset => 'Componente continua';

  @override
  String get optFrequency => 'Frequenza';

  @override
  String get optDelay => 'Ritardo';

  @override
  String get optRise => 'Durata del fronte';

  @override
  String get optWidth => 'Durata dell’impulso';

  @override
  String get optDuration => 'Durata';

  @override
  String get optMaxStep => 'Passo temporale massimo';

  @override
  String get optPart => 'Componente';

  @override
  String get optParts => 'Componenti (nessuno: tutti)';

  @override
  String get optMetric => 'Grandezza misurata';

  @override
  String get optFrom => 'Valore minimo';

  @override
  String get optTo => 'Valore massimo';

  @override
  String get optTolerance => 'Tolleranza (0,05 = 5%)';

  @override
  String get optRandom => 'Prove casuali';

  @override
  String get optWorst => 'Caso peggiore (i due estremi)';

  @override
  String get optUniform => 'Uniforme';

  @override
  String get optNormal => 'Normale, tagliata alla tolleranza';

  @override
  String get optGaussian => 'Gaussiana, 3 sigma = tolleranza';

  @override
  String get optMethod => 'Metodo';

  @override
  String get optDistribution => 'Distribuzione';

  @override
  String get optSeed => 'Seme casuale';

  @override
  String get optDelta => 'Variazione relativa';

  @override
  String get optLow => 'Limite inferiore';

  @override
  String get optHigh => 'Limite superiore';

  @override
  String get optValues => 'Valori o modelli';

  @override
  String get optFamilyAnalysis => 'Analisi';

  @override
  String get optControl => 'Correnti di base (A) o tensioni di gate (V)';

  @override
  String get optAutomatic => 'Automatica';

  @override
  String get optDefault => 'automatico';

  @override
  String get optInvalid => 'Inserisci un valore valido';

  @override
  String get optNoPart => 'Il circuito non contiene un componente adatto.';

  @override
  String get optNone => 'Questa analisi non ha opzioni.';

  @override
  String get optSuffixHelp =>
      'Puoi scrivere 10k, 2,5m, 1u, 1Meg. m vale milli, Meg vale mega.';

  @override
  String get optPointsHelp =>
      'Coppie separate da punto e virgola, per esempio: 0 0; 1m 5; 2m 0';

  @override
  String get optValuesHelp =>
      'Da 2 a 12, separati da virgole, per esempio 1k, 4.7k, 10k. Qui usa il punto decimale. Per diodi e transistor puoi elencare i nomi dei modelli.';

  @override
  String get anZout => 'Impedenza di uscita';

  @override
  String get anFamily => 'Famiglia di curve';

  @override
  String get anCurves => 'Curve del dispositivo';

  @override
  String get ercTitle => 'Controllo elettrico';

  @override
  String get ercError => 'Errore';

  @override
  String get ercWarning => 'Avviso';

  @override
  String get ercInfo => 'Informazione';

  @override
  String get ercEmpty => 'Il circuito non contiene componenti.';

  @override
  String get ercNoGround => 'Nessun terminale è collegato a massa (nodo 0).';

  @override
  String get ercNoSource => 'Manca una sorgente di tensione o di corrente.';

  @override
  String ercPartShorted(String parts, String nets) {
    return '$parts: tutti i terminali sono sul nodo $nets.';
  }

  @override
  String ercGenericModel(String parts) {
    return '$parts usa un modello generico, non un componente commerciale.';
  }

  @override
  String ercIdealLoop(String parts, String nets) {
    return '$parts chiude un anello di sorgenti di tensione ideali o induttori ($nets). Aggiungi una piccola resistenza in serie.';
  }

  @override
  String ercLooseTerminal(String parts, String nets) {
    return '$parts: il nodo $nets non ha altri collegamenti.';
  }

  @override
  String ercNoDcPath(String nets, String parts) {
    return 'Nessun percorso in continua verso massa da: $nets ($parts).';
  }

  @override
  String ercNearlyShorted(String parts, String amps) {
    return '$parts: resistenza molto bassa ai capi di una sorgente, circa $amps.';
  }

  @override
  String ercShow(String part) {
    return 'Mostra $part';
  }

  @override
  String get ercScope =>
      'Il controllo riguarda solo lo schema. Non dice nulla sulla sicurezza di un montaggio reale.';

  @override
  String get ercClean => 'Controllo elettrico: nessuna segnalazione';

  @override
  String opRegion(String region) {
    return 'Regione: $region';
  }

  @override
  String get regionActive => 'attiva';

  @override
  String get regionSaturation => 'saturazione';

  @override
  String get regionCutoff => 'interdizione';

  @override
  String get regionReverse => 'inversa';

  @override
  String get plotLoadLine => 'Retta di carico e punto di lavoro';

  @override
  String get genericParameters => 'Parametri generici illustrativi';

  @override
  String get variantZener => 'Diodo Zener 5,1 V';

  @override
  String get variantLed => 'LED rosso';

  @override
  String get variantSchottky => 'Diodo Schottky';

  @override
  String get variantGermanium => 'Diodo al germanio';

  @override
  String get variantGePnp => 'PNP al germanio';

  @override
  String get variantPnp => 'PNP generico';

  @override
  String get variantRotary => 'Selettore rotativo';

  @override
  String get variantElectrolytic => 'Condensatore polarizzato (elettrolitico)';

  @override
  String get capacitorPolarized => 'Polarizzato: + e −';

  @override
  String get capacitorNonPolar => 'Non polarizzato';

  @override
  String get capacitorSwap => 'Inverti + e −';

  @override
  String ercReversePolarity(String parts, String volts) {
    return '$parts: condensatore polarizzato montato al contrario ($volts dal + al −). Inverti + e −.';
  }

  @override
  String get libraryGeneric => 'Componente generico';

  @override
  String get libraryGenericAction => 'Torna al generico';

  @override
  String libraryCurrent(String name) {
    return 'Componente attuale · $name';
  }

  @override
  String get libraryManufacturer => 'Produttore';

  @override
  String get libraryAllManufacturers => 'Tutti i produttori';

  @override
  String get libraryManage => 'I miei componenti';

  @override
  String get libraryPrevious => 'Modelli precedenti';

  @override
  String get libraryNext => 'Modelli successivi';

  @override
  String get libraryNoMatches => 'Nessun modello corrispondente';

  @override
  String get libraryRetry => 'Riprova la ricerca';

  @override
  String get libraryCharacteristics => 'Caratteristiche elettriche';

  @override
  String get libraryOperatingConditions =>
      'Condizioni di funzionamento raccomandate';

  @override
  String get libraryRatings => 'Limiti massimi assoluti';

  @override
  String get libraryMinimum => 'min';

  @override
  String get libraryTypical => 'tip';

  @override
  String get libraryMaximum => 'max';

  @override
  String get librarySearchHint => 'Sigla o famiglia';

  @override
  String get librarySearchLabel => 'Cerca modelli';

  @override
  String get librarySpecifications => 'Specifiche';

  @override
  String get libraryCopyDatasheet => 'Copia il link alla scheda tecnica';

  @override
  String get libraryDatasheet => 'Scheda tecnica';

  @override
  String get helpLibraryModels =>
      'Scegli un tipo generico dalla palette a sinistra. Seleziona il componente posizionato e usa Libreria componenti nel pannello a destra per filtrare per produttore o cercare un modello compatibile. Torna al generico rimuove il collegamento. In I miei componenti puoi creare o rimuovere le tue schede.';

  @override
  String get libraryButton => 'Libreria componenti…';

  @override
  String libraryLinked(String name) {
    return 'Componente di libreria: $name. Non validato su un pezzo reale.';
  }

  @override
  String get libraryTitle => 'Libreria componenti';

  @override
  String get libraryHelp =>
      'Dati letti dai datasheet o inseriti da te. Nessuno è validato su un pezzo reale.';

  @override
  String get librarySearchTab => 'Cerca';

  @override
  String get libraryOwnTab => 'Nuovo, mio';

  @override
  String get librarySave => 'Salva e usa';

  @override
  String get libraryQuery => 'Sigla, costruttore o famiglia';

  @override
  String libraryCount(int shown, int total) {
    return '$shown di $total mostrati';
  }

  @override
  String get libraryOwn => 'Tuo';

  @override
  String get libraryWithModel => 'Con una scheda di simulazione propria';

  @override
  String get libraryWithoutModel => 'Simulato con un modello generico';

  @override
  String get libraryConsultOnly => 'Solo da consultare';

  @override
  String get libraryEstimates => 'Ha valori stimati o sconosciuti';

  @override
  String get libraryRemove => 'Rimuovi dai miei componenti';

  @override
  String get libraryName => 'Nome';

  @override
  String get libraryEstimated => 'Questi numeri sono stime';

  @override
  String get libraryOwnHelp =>
      'Inserisci quello che sai, in volt, ampere, ohm, henry o farad (per esempio 2.2e-6). Lascia vuoto il resto.';

  @override
  String get libraryLink => 'Collega trasformatore';

  @override
  String get libraryNeedsValues => 'Servono valori noti';

  @override
  String get libraryTransformerLimits =>
      'La simulazione non include saturazione, isteresi e perdite del nucleo.';

  @override
  String get libraryTransformerValuesHelp =>
      'Inserisci valori noti per il collegamento degli avvolgimenti a cui si riferisce il rapporto di spire. Usa la resistenza complessiva di ogni lato collegato.';

  @override
  String get libraryPrimaryInductance => 'Induttanza primaria (H)';

  @override
  String get libraryTurnsRatio => 'Rapporto di spire (Ns/Np, adimensionale)';

  @override
  String get libraryPrimaryResistance =>
      'Resistenza dell’avvolgimento primario (Ω)';

  @override
  String get librarySecondaryResistance =>
      'Resistenza dell’avvolgimento secondario (Ω)';

  @override
  String libraryPositiveNumber(String field) {
    return 'Per $field serve un numero positivo.';
  }

  @override
  String libraryNotNumber(String field) {
    return '$field: non è un numero';
  }

  @override
  String get libraryBodyHelp =>
      'Con le misure questo componente ha un corpo suo sulle basette e in 3D. Lasciale vuote per usarne uno standard.';

  @override
  String get libraryShape => 'Forma';

  @override
  String get libraryLength => 'Lunghezza (mm)';

  @override
  String get libraryWidth => 'Larghezza (mm)';

  @override
  String get libraryHeight => 'Altezza (mm)';

  @override
  String get libraryPitch => 'Passo dei piedini (mm)';

  @override
  String get libraryPins => 'Piedini 1, 2, 3';

  @override
  String get libraryWire => 'Fuori basetta, collegato con fili';

  @override
  String get libraryThreeSides => 'Inserisci tutte e tre le misure, o nessuna';

  @override
  String get variantSingleOpAmp => 'Operazionale singolo';

  @override
  String get variantQuadOpAmp => 'Operazionale quadruplo';

  @override
  String get variantComparator =>
      'Comparatore (doppio operazionale, anello aperto)';

  @override
  String get variantGuide =>
      'Modello generico illustrativo. Non descrive un componente commerciale.';

  @override
  String get labWindow => 'Finestra';

  @override
  String get labHarmonics => 'Armoniche';

  @override
  String get labBand => 'Banda THD+N';

  @override
  String get labPower => 'Spettro di potenza';

  @override
  String get labPoles => 'Poli';

  @override
  String get labZeros => 'Zeri';

  @override
  String get labInputZ => 'Impedenza di ingresso';

  @override
  String get labNodal => 'Equazioni ai nodi';

  @override
  String get labNoRoots => 'nessuno';

  @override
  String get helpPlotTitle => 'Leggere e ingrandire un grafico';

  @override
  String get helpPlotBody =>
      'I pulsanti sopra il grafico ingrandiscono, riducono e adattano. La rotella ingrandisce nel punto del puntatore, Maiusc con la rotella agisce in verticale; se il grafico è ingrandito, trascinalo per spostarlo.\nFai clic sul grafico per il cursore A e ancora per B: la riga mostra i valori, la differenza e, per i tempi, la frequenza corrispondente 1/Δt. X e Y passano da lineare a logaritmico dove ha senso. Fai clic sul nome di una traccia per nasconderla, sul punto per cambiarne il colore.\nNulla di questo cambia i dati: i cursori leggono i campioni calcolati da ngspice.';

  @override
  String get labDescription =>
      'Pilota il circuito con un segnale di prova o un file WAV, poi misura, ascolta ed esporta.';

  @override
  String get labTypeGroup => 'Tipo di analisi';

  @override
  String get labFftHelp => 'Spettro e armoniche di una sinusoide';

  @override
  String get labImdHelp => 'Prodotti generati da due toni';

  @override
  String get labSymbolicHelp => 'Funzione di trasferimento, poli e zeri';

  @override
  String get labSymbolicNote =>
      'Questa analisi lavora sulle formule e non richiede un segnale. Il circuito deve avere un solo generatore di tensione collegato a massa e soltanto resistori, induttori e condensatori, fino a 5 nodi e 8 componenti.';

  @override
  String get labSourceGroup => 'Configurazione della sorgente';

  @override
  String get labSignalGroup => 'Parametri del segnale';

  @override
  String get labProcessingGroup => 'Parametri di elaborazione';

  @override
  String get labAdvancedGroup => 'Impostazioni avanzate';

  @override
  String get labAdvancedHelp =>
      'Offset continuo, armoniche, banda del rumore e scala dello spettro';

  @override
  String get labTone1 => 'Primo tono';

  @override
  String get labCycles => 'cicli';

  @override
  String get labSamples => 'campioni';

  @override
  String get labFullBand => 'intera';

  @override
  String get labScale => 'Scala dello spettro';

  @override
  String get labScaleAmplitude => 'Ampiezza';

  @override
  String get labScalePower => 'Potenza';

  @override
  String get labRun => 'Esegui analisi';

  @override
  String get labRunning => 'Simulazione in corso…';

  @override
  String get labDone => 'Analisi completata';

  @override
  String get labResult => 'Risultato';

  @override
  String get labInteger => 'Inserisci un numero intero';

  @override
  String labRange(String low, String high) {
    return 'Valori ammessi: da $low a $high';
  }

  @override
  String get labToneOrder => 'Il secondo tono deve essere più alto del primo';

  @override
  String get labTipSource =>
      'Il generatore di tensione sostituito dal segnale di prova. Gli altri mantengono il loro valore.';

  @override
  String get labTipAmplitude =>
      'Valore di picco del segnale, non efficace. Una sinusoide da 1 V di picco vale 0,707 V efficaci. Per un file WAV è la tensione di un campione a fondo scala.';

  @override
  String get labTipOffset =>
      'Tensione costante sommata al segnale. Sposta il punto di lavoro di un circuito accoppiato in continua.';

  @override
  String get labTipTones =>
      'Numeri interi. Il rapporto tra il secondo tono e il massimo comune divisore dei due non può superare 64: 1000 e 1100 Hz vanno bene.';

  @override
  String get labTipSettling =>
      'Periodi simulati e scartati prima della misura, perché i condensatori vadano a regime. Se il risultato segnala una deriva, aumentali.';

  @override
  String get labTipWindow =>
      'Pesatura applicata ai campioni prima della FFT. Hann va bene quasi sempre; flat top legge meglio le ampiezze; rettangolare richiede un segnale a regime.';

  @override
  String get labTipHarmonics =>
      'Quanti multipli della fondamentale entrano nella THD, contando la fondamentale stessa.';

  @override
  String get labTipBand =>
      'Limite superiore per la THD+N. Va da 2 a 256 volte la frequenza della sinusoide. Lascialo vuoto per usare tutta la banda.';

  @override
  String get labTipScale =>
      'Ampiezza mostra i volt di picco. Potenza mostra i volt efficaci al quadrato. La THD non cambia.';

  @override
  String get labFileGroup => 'Tratto del file';

  @override
  String get labChannel => 'Canale';

  @override
  String get labTipRemoveDc =>
      'Riguarda solo l’ascolto. Il WAV in volt conserva la componente continua.';

  @override
  String get labListenGroup => 'Ascolta e confronta';

  @override
  String get labNoAudio =>
      'Carica un file WAV mono o stereo, da 8 a 192 kHz. Il circuito viene simulato con quel segnale, poi qui puoi confrontare il suono originale e quello elaborato.';

  @override
  String get labSaveAudio => 'Salva l’audio';

  @override
  String get labRawWavHelp => 'Tensioni simulate, virgola mobile a 64 bit';

  @override
  String get labWetWavHelp => 'Lo stesso suono che senti con B, 24 bit';

  @override
  String get labExportCircuit => 'Circuito';

  @override
  String get labExportResult => 'Risultato mostrato nel grafico';

  @override
  String get labNoResult =>
      'Esegui una simulazione per esportarne grafico e dati.';

  @override
  String get labCircuitJsonHelp => 'Tutto il progetto, si può riaprire';

  @override
  String get labImageHelp => 'Immagine per documenti';

  @override
  String get labVectorHelp => 'Disegno vettoriale, nitido a ogni dimensione';

  @override
  String get labCsvHelp => 'Numeri del grafico, una riga per punto';

  @override
  String get labNetlistHelp => 'Il file dato a ngspice';

  @override
  String get labReportHelp => 'Circuito e risultato insieme';

  @override
  String get optGroupSignal => 'Segnale';

  @override
  String get optGroupRange => 'Calcolo';

  @override
  String get optGroupMeasure => 'Misura';

  @override
  String get optHelp =>
      'I valori sono salvati con il progetto e valgono dalla prossima esecuzione.';

  @override
  String get ercHelp =>
      'Problemi trovati nello schema, a partire dai più gravi.';

  @override
  String get accessHelp =>
      'Permetti a un client AI su questo Mac di leggere o modificare il progetto aperto.';

  @override
  String get accessConnection => 'Connessione';

  @override
  String get accessLimitsTitle => 'Limiti';

  @override
  String get cutHelp =>
      'Stima dalla disposizione di questa revisione. Nulla cambia finché non confermi.';

  @override
  String get cutParameters => 'Margini';

  @override
  String get cutSizes => 'Misure';

  @override
  String get cutWarnings => 'Da controllare';

  @override
  String get cutWorking => 'Calcolo della proposta…';

  @override
  String get helpIntro =>
      'Come usare l’app, dal primo circuito alla basetta. Leggere non modifica il progetto.';

  @override
  String get boardOptionsTitle => 'Opzioni della basetta';

  @override
  String get boardOptionsHelp =>
      'Applicate la prossima volta che scegli Nuova o Genera. La basetta attuale non cambia. Se lasci vuota una misura, Genera passa a una basetta più grande, o ne affianca altre, quando i componenti non ci stanno.';

  @override
  String get boardOptSize => 'Contatti';

  @override
  String get boardOptCopies => 'Basette affiancate';

  @override
  String get boardOptSplit => 'Linee di alimentazione interrotte a metà';

  @override
  String get boardOptSplitHelp =>
      'Su molte breadboard lunghe le linee non sono continue.';

  @override
  String get boardOptRows => 'Righe di fori';

  @override
  String get boardOptCols => 'Colonne di fori';

  @override
  String get boardOptPitch => 'Passo dei fori';

  @override
  String get boardOptDirection => 'Direzione delle piste';

  @override
  String get boardOptHorizontal => 'Orizzontale';

  @override
  String get boardOptVertical => 'Verticale';

  @override
  String get liveModes => 'Analisi da aggiornare';

  @override
  String get liveDelay => 'Attesa dopo una modifica';

  @override
  String get liveDelayHelp =>
      'Tempo senza modifiche prima che parta la simulazione.';

  @override
  String get catalogHelp =>
      'Parametri usati dalla simulazione e loro provenienza.';

  @override
  String get pinoutHelp =>
      'Dati di montaggio registrati per questo contenitore.';

  @override
  String get anPower => 'Potenza';

  @override
  String get anEnergy => 'Energia';

  @override
  String get anHeadroom => 'Escursione disponibile';

  @override
  String get anAudio => 'Audio WAV';

  @override
  String optSpice(String command) {
    return 'Comando SPICE: $command';
  }

  @override
  String get optAdvanced => 'Opzioni avanzate';

  @override
  String get optAdvancedHelp =>
      'I valori automatici vanno bene per la maggior parte dei circuiti.';

  @override
  String get labPreviewTitle => 'Anteprima teorica';

  @override
  String get labPreviewHelp => 'Calcolata dai parametri, non simulata.';

  @override
  String get labPreviewFile => 'Dal file WAV e dal fondo scala, non simulata.';

  @override
  String get labPreviewInvalid => 'Correggi i valori per vedere l’anteprima.';

  @override
  String get labPreviewNoWave => 'Questa analisi non usa un segnale.';

  @override
  String get labPreviewNoFile =>
      'Il segnale compare qui dopo aver caricato un file WAV.';

  @override
  String get labPreviewUnread =>
      'L’anteprima di questo formato WAV non è disponibile. La simulazione non dipende da questa.';

  @override
  String get labQRange => 'Minimo / massimo';

  @override
  String get labQPp => 'Picco-picco';

  @override
  String get labQRms => 'Efficace, senza continua';

  @override
  String get labQRmsTotal => 'Efficace, con continua';

  @override
  String get labQPeriod => 'Periodo';

  @override
  String get labQBeat => 'Periodo di ripetizione';

  @override
  String get labQTime => 'Tempo simulato';

  @override
  String get labQResolution => 'Risoluzione FFT';

  @override
  String get labQRate => 'Frequenza di campionamento';

  @override
  String get labQDuration => 'Durata';

  @override
  String get labQDc => 'Valore medio';

  @override
  String labResultTitle(String revision) {
    return 'Risultato della simulazione · revisione $revision';
  }

  @override
  String get labResultNone =>
      'Ancora nessun risultato. Esegui l’analisi per simulare il circuito con ngspice.';

  @override
  String get labResultStale => 'Calcolato con altri parametri';

  @override
  String labHarmonicRow(String n) {
    return 'Armonica $n';
  }

  @override
  String get labFundamental => 'Fondamentale, picco';

  @override
  String get liveModesHelp =>
      'L’audio richiede un WAV già caricato nel Laboratorio segnali.';

  @override
  String get catalogParameters => 'Parametri SPICE';

  @override
  String get helpChapters => 'Argomenti';

  @override
  String get labPeakAfter => 'Picco d’uscita, dopo il filtro';

  @override
  String get labSymbolicMethod =>
      'Calcolata dalle equazioni del circuito e confrontata con un’analisi AC di ngspice.';

  @override
  String get labAdvancedImdHelp => 'Offset continuo';

  @override
  String get sideProbe => 'Nodo misurato';

  @override
  String get optWarmup => 'Cicli di assestamento';

  @override
  String get optWindowShort => 'Finestra';

  @override
  String get optHarmonicCount => 'Armoniche';

  @override
  String get optBandShort => 'Banda del rumore';

  @override
  String get optSecondTone => 'Secondo tono';

  @override
  String get accessNoRequests =>
      'Nessun client si è collegato dall’ultima attivazione.';

  @override
  String get hazardTitle => 'PERICOLO: tensioni potenzialmente letali';

  @override
  String get hazardReasonTube => 'Il circuito contiene valvole';

  @override
  String get hazardReasonMains => 'È collegato alla rete elettrica';

  @override
  String get hazardReasonVoltage => 'Le tensioni superano 24 V';

  @override
  String get hazardLive =>
      'Non toccare e non lavorare sul circuito alimentato. Le misure sotto tensione spettano a persone qualificate, con strumenti e puntali adatti, usando una sola mano.';

  @override
  String get hazardCapacitors =>
      'I condensatori restano carichi anche da spento: scaricali con una resistenza e verifica con il tester prima di toccare.';

  @override
  String get hazardSupply =>
      'Con la rete: isolamento certificato, fusibile e telaio metallico collegato a terra.';

  @override
  String get hazardBoards =>
      'Niente breadboard: questi circuiti si saldano su schede adatte alla loro tensione e corrente (torrette o circuito stampato con distanze adeguate). Millefori e basette a piste comuni non lo sono.';

  @override
  String get hazardParts =>
      'Controlla sul datasheet piedinatura, tensioni e potenze di valvole, condensatori e resistenze.';

  @override
  String get hazardLimits =>
      'La simulazione e il controllo dei collegamenti non dimostrano che il montaggio sia sicuro.';

  @override
  String get ui3dOffBoard => 'fuori basetta';

  @override
  String get labSnrNone => 'Nessun residuo misurabile';

  @override
  String get fieldParallel => 'Dispositivi in parallelo';

  @override
  String powerHeading(String revision) {
    return 'Potenza ed energia · Rev $revision';
  }

  @override
  String get powerMean => 'Potenza media';

  @override
  String get powerPeak => 'Potenza di picco';

  @override
  String get powerEnergy => 'Energia';

  @override
  String get powerPeakV => 'Tensione di picco';

  @override
  String get powerPeakA => 'Corrente di picco';

  @override
  String get powerRmsA => 'Corrente efficace';

  @override
  String powerPeakPin(String pin) {
    return 'Corrente di picco, $pin';
  }

  @override
  String get powerStored => 'Energia immagazzinata alla fine';

  @override
  String get powerStoredDelta => 'Variazione di energia immagazzinata';

  @override
  String get powerDissipated => 'Energia dissipata';

  @override
  String get probeFull => 'Sono già aperte sei sonde. Chiudine una.';

  @override
  String get drawFailed =>
      'Non è stato possibile disegnare questa parte della finestra. Il progetto non è cambiato. Seleziona altro o riapri l\'app.';

  @override
  String probeFeedbackPair(String parts) {
    return 'Possibile coppia di transistor retroazionata ($parts)';
  }

  @override
  String get probeSuggestTime =>
      'Suggerimento basato solo sui collegamenti. La vista in frequenza vale per piccoli segnali e non mostra il clipping: usa la vista nel tempo.';

  @override
  String get probeSuggestFrequency =>
      'Suggerimento basato solo sui collegamenti. La curva è la risposta calcolata da ngspice per questo circuito.';

  @override
  String get packageSearch => 'Cerca per nome, produttore o limite';

  @override
  String get packageCatalogHelp =>
      'I componenti reali citano la scheda tecnica; i modelli generici hanno misure indicative.';

  @override
  String packageCount(String count, String total) {
    return '$count di $total';
  }

  @override
  String get packageNone => 'Nessun contenitore corrisponde alla ricerca.';

  @override
  String get packageUse => 'Usa';

  @override
  String get packageDetails => 'Dettagli';

  @override
  String packageChooseFor(String id) {
    return 'Contenitore per $id';
  }

  @override
  String get packageInUse => 'In uso';

  @override
  String get guideY =>
      'Altoparlante\nModellato con la sua impedenza elettrica: resistenza e induttanza della bobina, più la risonanza meccanica. I valori descrivono l’altoparlante in aria libera, senza cassa. In quello reale la resistenza aumenta con il calore.';

  @override
  String get guideG =>
      'Microfono\nIl valore è la pressione sonora in pascal: 1 Pa corrisponde a 94 dB SPL. In AC il guadagno è in V/Pa e nel transitorio 1 V di ampiezza equivale a 1 Pa. I microfoni dinamici e a condensatore usano la numerazione XLR: 1 schermo, 2 caldo, 3 freddo. Il condensatore richiede phantom a 48 V, la capsula electret una resistenza di alimentazione.';

  @override
  String get guideN =>
      'Strumento di misura\nCollega voltmetro e VU meter in parallelo, l’amperometro in serie. Il valore è la resistenza interna, che carica il circuito come in uno strumento reale. 0 VU corrisponde a +4 dBu, 1,228 V RMS in sinusoide. Il movimento dell’ago non è modellato.';

  @override
  String get groupPassive => 'Passivi';

  @override
  String get groupSources => 'Sorgenti';

  @override
  String get groupAmplifiers => 'Operazionali e blocchi';

  @override
  String get groupConnections => 'Connettori e interruttori';

  @override
  String get groupMeters => 'Strumenti';

  @override
  String get variantRectifier => 'Diodo raddrizzatore';

  @override
  String get variantVaricap => 'Diodo varicap';

  @override
  String get variantSubwoofer => 'Subwoofer 12″';

  @override
  String get variantHeadphone => 'Cuffia 32 Ω';

  @override
  String get variantCondenser => 'Microfono a condensatore';

  @override
  String get variantElectret => 'Capsula electret';

  @override
  String get variantJackStereo => 'Jack stereo 6,35 mm';

  @override
  String get variantJackMini => 'Jack stereo 3,5 mm';

  @override
  String get variantXlr => 'Connettore XLR';

  @override
  String get typeTs => 'Jack 6,35 mm mono (TS)';

  @override
  String get typeTrs => 'Jack 6,35 mm stereo o bilanciato (TRS)';

  @override
  String get typeMiniTs => 'Jack 3,5 mm mono (TS)';

  @override
  String get typeMiniTrs => 'Jack 3,5 mm stereo (TRS)';

  @override
  String get typeMiniTrrs => 'Jack 3,5 mm cuffia con microfono (TRRS)';

  @override
  String get typeXlr => 'XLR a 3 poli, bilanciato';

  @override
  String get typeVoltmeter => 'Voltmetro';

  @override
  String get typeAmmeter => 'Amperometro';

  @override
  String get typeVu => 'VU meter';

  @override
  String get meterMean => 'Lettura media';

  @override
  String get meterRms => 'Lettura RMS';

  @override
  String get catalogSpeakers => 'Altoparlanti';

  @override
  String get catalogMicrophones => 'Microfoni';

  @override
  String get exampleSpeakerImpedance => 'Impedenza di un altoparlante';

  @override
  String get exampleCrossover => 'Crossover a due vie';

  @override
  String get exampleDynamicMic => 'Microfono dinamico, preamp bilanciato';

  @override
  String get examplePhantomMic => 'Microfono a condensatore, phantom 48 V';

  @override
  String get exampleElectretMic => 'Capsula electret';

  @override
  String get exampleLedMeter => 'LED con voltmetro e amperometro';

  @override
  String get exampleMainsPreamp => 'Preamplificatore a rete o batteria';

  @override
  String get exampleTubeAmp => 'Amplificatore a due valvole';

  @override
  String get exampleGermaniumFuzz => 'Fuzz al germanio, stile Fuzz Face';

  @override
  String get exampleBigMuff => 'Fuzz con sustain, stile Big Muff';

  @override
  String get exampleRat => 'Distorsore, stile Rat';

  @override
  String get exampleBaxandall => 'Controllo di toni Baxandall';

  @override
  String get exampleTriodeLoadLine => 'Retta di carico del triodo';

  @override
  String get exampleSingleEnded => 'Stadio finale a valvola single-ended';

  @override
  String ercBalancedTied(String parts, String nets) {
    return '$parts: caldo e freddo sono sullo stesso nodo $nets, quindi il segnale bilanciato si annulla.';
  }

  @override
  String ercBalancedGrounded(String parts) {
    return '$parts: un filo di segnale è collegato allo schermo. Il collegamento è sbilanciato e perde la reiezione dei disturbi. Va bene solo se voluto, mai con uscite senza trasformatore o con phantom.';
  }

  @override
  String ercShieldOpen(String parts, String nets) {
    return '$parts: il pin 1 (schermo) è su $nets, non a massa.';
  }

  @override
  String ercNoPhantom(String parts) {
    return '$parts: manca l’alimentazione phantom a 48 V sui pin 2 e 3. Usa due resistenze uguali da 6,81 kΩ verso 48 V.';
  }

  @override
  String ercPhantomUnequal(String parts) {
    return '$parts: le due resistenze phantom differiscono di oltre l’1 %, e la reiezione dei disturbi peggiora.';
  }

  @override
  String ercNoBias(String parts, String nets) {
    return '$parts: la capsula electret non ha una resistenza di alimentazione su $nets.';
  }

  @override
  String ercLedUnlimited(String parts) {
    return '$parts: LED collegato direttamente a un generatore di tensione. Aggiungi una resistenza in serie.';
  }

  @override
  String get tutStart => 'Tutorial';

  @override
  String get tutStartHome => 'Tutorial guidato';

  @override
  String get tutExit => 'Chiudi il tutorial';

  @override
  String get tutNext => 'Avanti';

  @override
  String get tutSkip => 'Salta';

  @override
  String get tutBack => 'Indietro';

  @override
  String get tutFinish => 'Fine';

  @override
  String get tutDone => '✓ Fatto';

  @override
  String get tutWaiting => 'Tocca a te…';

  @override
  String get tutAlready => '✓ Già fatto';

  @override
  String get tutChapterBuild => '1 · Costruire il circuito';

  @override
  String get tutChapterAnalyze => '2 · Analizzarlo';

  @override
  String get tutChapterBoard => '3 · Basetta, 3D e montaggio';

  @override
  String get tutChapterMore => '4 · Esempi, audio, sonde e salvataggio';

  @override
  String get tutChapterHum => '5 · Rumore, ronzio, rete e batteria';

  @override
  String get tutMainsExampleTitle => 'Un circuito alimentato dalla rete';

  @override
  String get tutMainsExampleText =>
      'Per studiare il ronzio serve un circuito con l’alimentazione. In «Esempi» scegli «Preamplificatore a rete o batteria» oppure «Amplificatore a due valvole». In entrambi, a destra V2 rappresenta l’avvolgimento del trasformatore, quattro diodi raddrizzano e i condensatori livellano; a sinistra c’è l’amplificatore.';

  @override
  String get tutOpenHumTitle => 'Apri la finestra del ronzio';

  @override
  String get tutOpenHumText =>
      'Apri il menu «Simulazione» e scegli «Ronzio e masse…». Lì parte una seconda guida che spiega ogni impostazione. Quando hai finito chiudi quella finestra: il tutorial riprende da qui.';

  @override
  String get tutRealTitle => 'Condizioni reali';

  @override
  String get tutRealText =>
      'Attiva «Condizioni reali», accanto al titolo Analisi. Da ora le analisi usano anche la rete, i fili e i difetti che hai impostato nella finestra del ronzio.';

  @override
  String get tutRealTranTitle => 'Ideale e reale insieme';

  @override
  String get tutRealTranText =>
      'Premi TRAN. Se si apre la finestra del ronzio, manca ancora un risultato: attiva V2, calcola e chiudila.';

  @override
  String get tutRealPlotTitle => 'Leggere la differenza';

  @override
  String get tutRealPlotText =>
      'In verde il circuito ideale, in arancione quello reale. La distanza tra le due curve viene dai difetti che hai attivato. Spegnine qualcuno nella finestra del ronzio e premi di nuovo TRAN per vedere quali contano. Disattiva «Condizioni reali» per tornare all’analisi normale.';

  @override
  String tutProgress(int step, int total) {
    return 'Passo $step di $total';
  }

  @override
  String get tutWelcomeTitle => 'Tutorial guidato';

  @override
  String get tutWelcomeText =>
      'Costruiamo insieme un filtro, lo analizziamo e lo portiamo sulla basetta. Fai tu le azioni sulla finestra vera: quando le fai, il tutorial va avanti da solo. Puoi sempre saltare un passo, spostare questa scheda trascinando il titolo o chiuderla.\n\nPremi Avanti per partire dall’inizio, oppure scegli un capitolo: se sul foglio non c’è il circuito adatto, carico un esempio (Annulla lo toglie).';

  @override
  String get tutNewTitle => 'Foglio vuoto';

  @override
  String get tutNewText =>
      'Apri il menu File e scegli Nuovo. Se l’app chiede conferma, conferma: con Annulla puoi sempre riavere il circuito di prima.';

  @override
  String get tutPickSourceTitle => '1. Il generatore';

  @override
  String get tutPickSourceText =>
      'A sinistra c’è la libreria dei componenti. Ogni circuito ha bisogno di qualcosa che lo alimenti: clicca «Generatore di tensione».';

  @override
  String get tutPlaceSourceTitle => 'Mettilo sul foglio';

  @override
  String get tutPlaceSourceText =>
      'Clicca nel punto illuminato, a sinistra del foglio. Il simbolo segue il mouse e ogni clic ne inserisce un altro: qui ne basta uno.';

  @override
  String get tutPickResistorTitle => '2. La resistenza';

  @override
  String get tutPickResistorText =>
      'Adesso scegli «Resistore» in Passivi, oppure premi la lettera R. Nelle altre finestrelle trovi diodi, transistor, valvole, altoparlanti e microfoni: si inseriscono tutti allo stesso modo.';

  @override
  String get tutPlaceResistorTitle => 'Mettila sul foglio';

  @override
  String get tutPlaceResistorText =>
      'Clicca nel punto illuminato, in alto al centro. La resistenza va bene orizzontale.';

  @override
  String get tutPickCapacitorTitle => '3. Il condensatore';

  @override
  String get tutPickCapacitorText =>
      'Scegli «Condensatore». Resistenza e condensatore insieme formano un filtro passa-basso: lascia passare i suoni gravi e attenua gli acuti.';

  @override
  String get tutPlaceCapacitorTitle => 'Mettilo sul foglio';

  @override
  String get tutPlaceCapacitorText =>
      'Clicca nel punto illuminato, a destra e più in basso della resistenza.';

  @override
  String get tutWireInputTitle => '4. Primo filo';

  @override
  String get tutWireInputText =>
      'Clicca «Collegamento». Poi clicca il pallino in alto del generatore (il +) e dopo il pallino sinistro della resistenza: la luce ti indica quale. I due punti diventano lo stesso nodo.';

  @override
  String get tutWireOutputTitle => 'Secondo filo';

  @override
  String get tutWireOutputText =>
      'Con «Collegamento» ancora attivo, clicca il pallino destro della resistenza e poi il pallino in alto del condensatore. Questo punto sarà l’uscita del filtro.';

  @override
  String get tutGroundSourceTitle => '5. La massa';

  @override
  String get tutGroundSourceText =>
      'Ogni circuito ha un riferimento a 0 volt, la massa. Clicca «GND» nella libreria e poi il pallino in basso del generatore.';

  @override
  String get tutGroundCapacitorTitle => 'Massa anche qui';

  @override
  String get tutGroundCapacitorText =>
      'Con «GND» attivo clicca il pallino in basso del condensatore. Il circuito è completo.';

  @override
  String get tutValueTitle => '6. Cambia un valore';

  @override
  String get tutValueText =>
      'Clicca «Seleziona» in alto a sinistra, poi la resistenza. A destra compaiono le sue proprietà: trascina il cursore illuminato, oppure premi «Valore», appena sopra, e scrivi 10000. Va bene anche un doppio clic sul componente.';

  @override
  String get tutOutputTitle => '7. Dove misurare';

  @override
  String get tutOutputText =>
      'Con «Seleziona» attivo, clicca il punto tra resistenza e condensatore. In alto a destra, «Nodo misurato» deve indicare quel nodo: puoi anche sceglierlo dall’elenco.';

  @override
  String get tutOpTitle => '8. Punto di lavoro';

  @override
  String get tutOpText =>
      'Premi OP e poi Esegui. Calcola le tensioni a riposo, in continua: qui l’uscita vale quanto il generatore, perché il condensatore non lascia passare corrente continua.';

  @override
  String get tutAcTitle => '9. Risposta in frequenza';

  @override
  String get tutAcText =>
      'Premi AC e poi Esegui. Il programma prova il circuito a tutte le frequenze.';

  @override
  String get tutReadPlotTitle => 'Leggere il grafico';

  @override
  String get tutReadPlotText =>
      'La curva verde è il guadagno in decibel, quella arancione la fase. A sinistra i bassi, a destra gli acuti: la curva verde scende verso destra, quindi è un passa-basso. Il punto in cui perde 3 dB è la frequenza di taglio. Un clic sul grafico mette un cursore per leggere i valori, la rotella ingrandisce.';

  @override
  String get tutPinTitle => '10. Confrontare due versioni';

  @override
  String get tutPinText =>
      'Premi «Fissa traccia» in basso: la curva attuale resta in grigio come riferimento.';

  @override
  String get tutCompareValueTitle => 'Cambia la resistenza';

  @override
  String get tutCompareValueText =>
      'Seleziona di nuovo la resistenza e cambia il suo valore, per esempio con il cursore.';

  @override
  String get tutCompareAcTitle => 'Rifai l’analisi';

  @override
  String get tutCompareAcText =>
      'Premi AC un’altra volta e poi Esegui: vedi insieme la curva nuova e quella di prima.';

  @override
  String get tutTranTitle => '11. Il segnale nel tempo';

  @override
  String get tutTranText =>
      'Premi TRAN e poi Esegui: mostra le tensioni istante per istante, come un oscilloscopio. Qui vedi il condensatore che si carica quando il generatore si accende. Gli altri riquadri sono le altre analisi: passaci sopra col puntatore per leggere cosa fanno.';

  @override
  String get tutUndoTitle => '12. Annullare';

  @override
  String get tutUndoText =>
      'Premi Annulla: torna il valore di prima. Ripeti fa il contrario. Puoi sperimentare senza paura di rompere nulla.';

  @override
  String get tutBreadboardTitle => '13. Dallo schema alla basetta';

  @override
  String get tutBreadboardText =>
      'Clicca «Breadboard»: è la basetta senza saldature. Accanto ci sono «Millefori» e «Basetta a piste», per i montaggi saldati.';

  @override
  String get tutGenerateTitle => '14. Disporre i componenti';

  @override
  String get tutGenerateText =>
      'Premi «Genera layout Breadboard»: il programma mette i componenti nei fori e aggiunge i ponticelli. Puoi poi trascinarli a mano: se rompi un collegamento, compare un avviso.';

  @override
  String get tutShow3dTitle => '15. Vederlo in 3D';

  @override
  String get tutShow3dText =>
      'Premi «Mostra 3D». Trascina per ruotare, usa + e − per avvicinarti; con «Modalità» vedi i raggi X, i soli fili o la vista esplosa. Poi premi Avanti.';

  @override
  String get tutAssemblyTitle => '16. Montaggio passo passo';

  @override
  String get tutAssemblyText =>
      'Clicca «Montaggio»: il programma elenca cosa fare, un passo alla volta. Premi «Fatto» e «Avanti» man mano che monti davvero.';

  @override
  String get tutExamplesTitle => 'Esempi pronti';

  @override
  String get tutExamplesText =>
      'Nel menu «Esempi» ci sono circuiti già fatti: filtri, amplificatori, pedali per chitarra, valvole, altoparlanti e microfoni. Sono il modo migliore per imparare: aprine uno e premi AC.';

  @override
  String get tutLabTitle => 'Laboratorio segnali';

  @override
  String get tutLabText =>
      'Apri «Laboratorio segnali»: spettro e distorsione (FFT e THD), ascolto di un file WAV passato nel circuito ed esportazione. La finestra spiega ogni campo; chiudila per tornare al tutorial.';

  @override
  String get tutProbesTitle => 'Sonde volanti';

  @override
  String get tutProbesText =>
      'Sullo «Schema» seleziona un componente e premi uno dei pulsanti «Sonda»: si apre un piccolo riquadro sullo schema che misura quel punto e si aggiorna quando cambi il circuito.';

  @override
  String get tutSaveTitle => 'Salvare';

  @override
  String get tutSaveText =>
      '«Salva» conserva una copia con un nome. La bozza corrente è salvata da sola, anche se chiudi l’app. Dal menu File esporti schema, progetto e archivio ZIP.';

  @override
  String get tutSettingsTitle => 'Lingua, tema e modalità';

  @override
  String get tutSettingsText =>
      'Qui scegli la lingua e il tema. «Modalità» passa a Principiante, che spiega ogni componente e offre le analisi a parole, o a Esperto.';

  @override
  String get tutEndTitle => 'Ora tocca a te';

  @override
  String get tutEndText =>
      'Hai visto tutto il percorso: schema, analisi, basetta, montaggio. Puoi rifare il tutorial quando vuoi con il pulsante «Tutorial» in alto. Per i dettagli c’è la «Guida iniziale» nella Home.';

  @override
  String get tutTurnSourceTitle => 'Ruotalo';

  @override
  String get tutTurnSourceText =>
      'Premi Esc, o clicca «Seleziona», per posare lo strumento. Il generatore è orizzontale: mettilo in piedi con ⌘R, con la barra spaziatrice o con il pulsante «Ruota» a destra (se non è selezionato, cliccalo prima). Il + deve stare in alto.';

  @override
  String get tutTurnCapacitorTitle => 'Ruota anche questo';

  @override
  String get tutTurnCapacitorText =>
      'Premi Esc, poi con il condensatore selezionato premi ⌘R (o «Ruota»), così va dall’uscita verso il basso.';

  @override
  String get turretboard => 'Scheda a torrette';

  @override
  String get navTurrets => 'Torrette';

  @override
  String get boardTurretOptionsHelp =>
      'I campi vuoti li sceglie il programma. File, distanze e misure valgono la prossima volta che scegli Nuova o Genera. La distanza minima controlla anche la scheda attuale.';

  @override
  String get boardOptTurretPitch => 'Distanza tra le torrette di una fila';

  @override
  String get boardOptTurretSize => 'Diametro delle torrette';

  @override
  String get boardOptTurretRows => 'File di torrette';

  @override
  String get boardOptTurretCols => 'Torrette per fila';

  @override
  String get boardOptTurretGap => 'Distanza tra le file, in passi';

  @override
  String get boardOptClearance => 'Distanza minima tra reti diverse';

  @override
  String get boardOptClearanceHelp =>
      'Misurata tra i bordi delle torrette. Prendila dalla norma applicabile: il programma non suggerisce un valore.';

  @override
  String get boardOptAutomatic => 'Automatico';

  @override
  String get boardOptNotChecked => 'Non controllata';

  @override
  String get boardDrillLayer => 'dima di foratura';

  @override
  String stepTurrets(String count, String width, String height) {
    return 'Taglia una lastra isolante di $width × $height mm e fissa $count torrette con la dima di foratura. Lavora con l’alimentazione scollegata. La connettività non è una certificazione di sicurezza.';
  }

  @override
  String stepUnder(String a, String z) {
    return 'Passa un filo isolato sotto la scheda da $a a $z. Salda le estremità. Controlla la continuità.';
  }

  @override
  String get stepChassis =>
      'Fissa la scheda su distanziali isolanti e collega il telaio metallico alla terra di protezione. Controlla che nulla sotto la scheda tocchi il telaio.';

  @override
  String get ui3dTurretNotice =>
      'Vista 3D • posizioni sul telaio e percorsi dei fili indicativi';

  @override
  String get groupDiodes => 'Diodi';

  @override
  String get groupTransistors => 'Transistor';

  @override
  String get groupTubes => 'Valvole';

  @override
  String get groupSpeakers => 'Altoparlanti e cuffie';

  @override
  String get groupMicrophones => 'Microfoni';

  @override
  String get sheetSelectAll => 'Seleziona tutto (⌘A)';

  @override
  String get sheetZoomIn => 'Ingrandisci (⌘+)';

  @override
  String get sheetZoomOut => 'Rimpicciolisci (⌘−)';

  @override
  String get sheetFit => 'Adatta il circuito (⌘0)';

  @override
  String get hintSelect =>
      'Seleziona: trascina nel vuoto per selezionare un’area, trascina un componente per spostarlo';

  @override
  String get hintWire =>
      'Collegamento: clicca due terminali, poi altri due. Esc per finire';

  @override
  String get hintGround =>
      'GND: clicca ogni terminale da mettere a massa. Esc per finire';

  @override
  String hintPlace(String part) {
    return '$part: ogni clic ne inserisce uno. Spazio ruota, Esc per finire';
  }

  @override
  String wirePicked(String net) {
    return 'Collegamento, rete $net';
  }

  @override
  String get wirePickedGround => 'Collegamento a massa';

  @override
  String get wirePickedHelp =>
      'Elimina toglie solo questo tratto. Il resto della rete resta collegato.';

  @override
  String get labLevelMatch => 'Pari volume';

  @override
  String get labTipLevelMatch =>
      'Abbassa il più forte dei due, così si confrontano allo stesso livello RMS. I file esportati non cambiano.';

  @override
  String get netlistTitle => 'Importa netlist SPICE';

  @override
  String get netlistHelp =>
      'I componenti sostituiscono il foglio attuale; con Annulla torna quello di prima. Le direttive nel testo non vengono mai eseguite.';

  @override
  String get netlistField => 'Netlist (la prima riga è il titolo)';

  @override
  String get netlistImport => 'Importa';

  @override
  String netlistImported(String count) {
    return 'Componenti importati: $count';
  }

  @override
  String netlistRenamed(String list) {
    return 'Rinominati: $list';
  }

  @override
  String get netlistCheck => 'Tralasciato o da controllare';

  @override
  String get menuImportNetlist => 'Importa netlist SPICE…';

  @override
  String get menuAutoLayout => 'Disponi lo schema';

  @override
  String get menuSheet => 'Impostazioni foglio…';

  @override
  String get sheetTitle => 'Impostazioni del foglio';

  @override
  String get sheetGrid => 'Passo della griglia';

  @override
  String get sheetWire => 'Spessore dei fili';

  @override
  String get sheetThin => 'Sottile';

  @override
  String get sheetMedium => 'Medio';

  @override
  String get sheetThick => 'Spesso';

  @override
  String get sheetText => 'Dimensione di note e annotazioni';

  @override
  String get sheetNormal => 'Normale';

  @override
  String get sheetLarge => 'Grande';

  @override
  String get sheetHuge => 'Molto grande';

  @override
  String get toolSupply => 'Alimentazione (VCC)';

  @override
  String get toolTestPoint => 'Punto di prova';

  @override
  String get toolText => 'Testo';

  @override
  String get hintSupply =>
      'Fai clic su un terminale o su un filo per chiamare la sua rete vcc.';

  @override
  String get hintTestPoint =>
      'Fai clic su un terminale per aggiungere o togliere un punto di prova.';

  @override
  String get hintText =>
      'Fai clic su un punto vuoto per scrivere, o su un’annotazione per cambiarla.';

  @override
  String get errSupplyGround => 'La massa non può essere un’alimentazione.';

  @override
  String get annotationTitle => 'Annotazione';

  @override
  String get annotationHelp =>
      'Lascia il testo vuoto per togliere l’annotazione.';

  @override
  String get annotationField => 'Testo';

  @override
  String get annotationOk => 'Applica';

  @override
  String get agentNoPlot =>
      'Nessun risultato da mostrare: esegui prima un’analisi.';

  @override
  String get hintHighlight =>
      'Evidenziato su richiesta di un assistente. Esc toglie l’evidenziazione.';

  @override
  String get saveAsAction => 'Salva con nome…';

  @override
  String saveOver(String name) {
    return 'Sostituire il progetto salvato $name?';
  }

  @override
  String get saveOverText =>
      'Esiste già un progetto con questo nome. La copia salvata viene sostituita dal circuito sul foglio. Non si può annullare.';

  @override
  String get saveOverConfirm => 'Sostituisci';

  @override
  String get revisionHelp =>
      'Che cosa cambia tornando a questa dal circuito attuale.';

  @override
  String get revisionRestore => 'Recupera';

  @override
  String get revisionSame => 'Nessuna differenza dal circuito attuale.';

  @override
  String revisionAdded(String parts) {
    return 'Torna: $parts';
  }

  @override
  String revisionRemoved(String parts) {
    return 'Viene tolto: $parts';
  }

  @override
  String revisionMoved(String parts) {
    return 'Spostati sul foglio: $parts';
  }

  @override
  String revisionValue(String part, String before, String after) {
    return '$part: $before → $after';
  }

  @override
  String revisionWires(String part) {
    return '$part: cambiano i collegamenti';
  }

  @override
  String revisionOther(String part) {
    return '$part: cambiano altre impostazioni';
  }

  @override
  String get revisionNotes => 'Cambiano le note';

  @override
  String get revisionBoards => 'Cambiano le basette';

  @override
  String get revisionAudio => 'Cambia il WAV salvato';

  @override
  String get revisionSettings => 'Cambiano le impostazioni di analisi';

  @override
  String get addDatasheet => 'Aggiungi datasheet';

  @override
  String get modelFileInclude => 'Il file ne include un altro. Sceglilo ora';

  @override
  String get askPinOrder =>
      'Ordine dei terminali (ogni pin del modello una volta)';

  @override
  String get modelFileNone =>
      'In questo file non c’è un modello per questo tipo di componente.';

  @override
  String get modelFileChoose => 'Scegli un modello';

  @override
  String modelFileChooseSome(String count) {
    return 'Scegli un modello ($count di questo tipo non sono utilizzabili)';
  }

  @override
  String get labOversampling => 'Sovracampionamento';

  @override
  String get labTipOversampling =>
      'Punti calcolati per ogni campione del WAV. Più punti riducono l’aliasing della distorsione e richiedono più tempo. Con 4× fino a 48.000 campioni, con 8× fino a 24.000.';

  @override
  String get labOutputRate => 'Frequenza d’uscita';

  @override
  String get labSameRate => 'Come il WAV';

  @override
  String get labSourceOhms => 'Resistenza della sorgente';

  @override
  String get labTipSourceOhms =>
      'Resistenza in serie fra il segnale e il circuito. 0 è una sorgente ideale; un pickup per chitarra ha diversi kΩ più la sua induttanza, da disegnare nello schema.';

  @override
  String get labTimeEquation => 'Equazione differenziale';

  @override
  String get consoleTitle => 'Console di simulazione';

  @override
  String consoleRun(String revision, String mode, String probe) {
    return 'Revisione $revision · $mode · sonda $probe';
  }

  @override
  String get consoleLog => 'Registro di ngspice';

  @override
  String get consoleNetlist => 'Netlist inviata a ngspice';

  @override
  String consoleFailed(String revision) {
    return 'Esecuzione fallita, revisione $revision';
  }

  @override
  String get consoleEmpty =>
      'Nessuna simulazione eseguita. Avvia un’analisi e riapri la console.';

  @override
  String consoleTail(String shown, String total) {
    return 'Ultime $shown righe di $total; Copia le prende tutte.';
  }

  @override
  String get levelIdeal => 'Livello 1 · modello ideale o illustrativo';

  @override
  String get levelDocumented => 'Livello 2 · fonte documentata';

  @override
  String get levelDeclared =>
      'Livello 2 · fonte dichiarata da te, non verificata';

  @override
  String get levelNone =>
      'Nessun modello qui è di livello 3: servirebbe il confronto con misure del componente vero.';

  @override
  String get infoButton => 'Informazioni';

  @override
  String get infoButtonHelp =>
      'Teoria, formule, tipi e uso di questo componente';

  @override
  String infoSubtitle(String part) {
    return '$part · breve lezione in parole semplici';
  }

  @override
  String get infoTheory => 'Teoria';

  @override
  String get infoFormulas => 'Formule';

  @override
  String get infoTypes => 'Tipi';

  @override
  String get infoUse => 'Uso';

  @override
  String get infoThisOne => 'Quello nel tuo circuito';

  @override
  String infoFamily(String name) {
    return 'La famiglia: $name';
  }

  @override
  String get infoPicture => 'Per immaginarlo';

  @override
  String get infoUsedFor => 'A che cosa serve';

  @override
  String get infoCare => 'A che cosa fare attenzione';

  @override
  String infoGraphNote(String formula) {
    return 'Disegnato con $formula. Non è una simulazione del tuo circuito.';
  }

  @override
  String get anSpectrum => 'Spettro';

  @override
  String get guideSpectrum =>
      'Spettro: il segnale con le sue armoniche e, sotto, il rumore dei componenti. Con Condizioni reali attive, anche il ronzio della rete e dei collegamenti.';

  @override
  String get optSignalPeak => 'Ampiezza del segnale (picco)';

  @override
  String get optSignalFrequency => 'Frequenza del segnale';

  @override
  String get lineSignal => 'Segnale';

  @override
  String get lineHarmonic => 'Armonica';

  @override
  String get lineHarmonics => 'Armoniche';

  @override
  String get lineHum => 'Ronzio';

  @override
  String get noiseWho => 'Chi fa rumore';

  @override
  String noiseSilent(String parts) {
    return 'Nel modello non fanno rumore: $parts. Un pezzo reale ne aggiunge.';
  }

  @override
  String get noiseNoHum =>
      'Senza ronzio: per aggiungerlo attiva Condizioni reali.';

  @override
  String get tutNoiseTitle => 'Il segnale e ciò che sta sotto';

  @override
  String get tutNoiseText =>
      'Premi FFT, il riquadro «Spettro». La riga bianca è il segnale, quelle azzurre sono le armoniche: nascono quando il circuito deforma l’onda. La curva verde in basso è il rumore di resistori e transistor, che c’è sempre. Le righe rosa sono il ronzio, a 50 o 60 Hz e multipli.';

  @override
  String get tutNoiseReadTitle => 'Quanto è pulito?';

  @override
  String get tutNoiseReadText =>
      'In Risultati, «Segnale su rumore» dice di quanto il segnale supera il rumore: 60 dB vuol dire mille volte. «Segnale su rumore e ronzio» conta anche il ronzio: se è molto più basso, lavora su alimentazione e fili; se i due numeri sono vicini, lavora sui componenti. «Chi fa rumore» li elenca, dal più rumoroso.';

  @override
  String get tutNoiseAcTitle => 'Il filtro e i suoi disturbi';

  @override
  String get tutNoiseAcText =>
      'Premi AC. La curva è la risposta del circuito: il ronzio si somma al segnale e non la piega. In rosa, sotto, vedi quanto sono forti rumore e ronzio rispetto al segnale. Dove si avvicinano alla curva, li sentiresti.';

  @override
  String get beginnerSpectrumHint =>
      'Il segnale, le sue armoniche e il rumore sotto.';

  @override
  String get scopeOpen => 'Oscilloscopio dal vivo';

  @override
  String get scopeTitle => 'Oscilloscopio';

  @override
  String get scopeGenerator => 'Generatore';

  @override
  String get scopeNote => 'Nota musicale';

  @override
  String get scopeTwoTones => 'Due sinusoidi';

  @override
  String get scopeReal => 'Rumore e ronzio';

  @override
  String get scopeOwnScale => 'Scala propria per ogni traccia';

  @override
  String get scopeLong => 'Mostra 50 ms';

  @override
  String get scopeUpdating => 'aggiorno…';

  @override
  String get scopeIn => 'Ingresso';

  @override
  String get scopeOut => 'Uscita';

  @override
  String get scopeInPeak => 'Ingresso picco-picco';

  @override
  String get scopeOutPeak => 'Uscita picco-picco';

  @override
  String get scopeGain => 'Guadagno';

  @override
  String get scopeSnr => 'Segnale su rumore';

  @override
  String get scopeSnrHum => 'Segnale su rumore e ronzio';

  @override
  String get scopeSpectrum => 'Spettro';

  @override
  String get scopeNoSource =>
      'Aggiungi un generatore di tensione o un microfono: è il generatore.';

  @override
  String get scopeUnsettled =>
      'L’onda non è del tutto stabile: fra un periodo e l’altro restano piccole differenze.';

  @override
  String get tutScopeTitle => 'L’oscilloscopio dal vivo';

  @override
  String get tutScopeText =>
      'Premi «Oscilloscopio dal vivo». In azzurro c’è l’ingresso, in verde l’uscita nel nodo misurato. Muovi Frequenza e Ampiezza, oppure scegli un’onda quadra, una nota o due sinusoidi: ngspice ricalcola a ogni movimento e il disegno ti segue. Cambia il nodo misurato o il valore di un componente e guarda come reagisce.';

  @override
  String get infoLimits =>
      'Una breve introduzione: per un pezzo reale vale il datasheet.';

  @override
  String get sideExplore => 'Esplora';

  @override
  String get sideComponent => 'Componente';

  @override
  String get sideSelection => 'Selezione';

  @override
  String get sideWire => 'Filo';

  @override
  String get sideResults => 'Risultati';

  @override
  String get sideNoResult =>
      'Ancora nessun risultato per questa revisione. Avvia un’analisi qui sopra.';

  @override
  String get sideEdit => 'Modifica';

  @override
  String get sideProperties => 'Proprietà';

  @override
  String get sideTerminals => 'Terminali e nodi collegati';

  @override
  String get sideMeasure => 'Misura sullo schema';

  @override
  String get sideModel => 'Modello';

  @override
  String get sideRealPart => 'Pezzo reale';

  @override
  String get sideHoles => 'Fori sulla basetta';

  @override
  String get sideQuick => 'Regolazione rapida, da un decimo a dieci volte';

  @override
  String get sideKnob => 'Posizione della manopola';

  @override
  String get sideOpen => 'Mostra il risultato di';

  @override
  String get sideCopy => 'Copia i dati';

  @override
  String barRevision(String rev) {
    return 'Revisione $rev';
  }

  @override
  String get barRevisionHelp =>
      'Ogni modifica al progetto crea una nuova revisione. Annulla torna alla precedente.';

  @override
  String get barTool => 'Strumento';

  @override
  String get barToolHelp => 'Lo strumento attivo e che cosa fa ora un clic';

  @override
  String get barStatus => 'Stato';

  @override
  String get barStatusHelp => 'L’ultima operazione del programma';

  @override
  String get barEngine => 'Simulatore';

  @override
  String get barEngineHelp => 'Il programma che risolve il circuito';

  @override
  String get libraryIncompleteTitle => 'Servono altri valori';

  @override
  String libraryMissing(String values) {
    return 'Manca: $values';
  }

  @override
  String get groupDigital => 'Logica e sensori';

  @override
  String get variantLogic => 'Circuito logico';

  @override
  String get variantAnalogSwitch => 'Interruttore analogico';

  @override
  String get variantOptocoupler => 'Optoaccoppiatore';

  @override
  String get variantTemperatureSensor => 'Sensore di temperatura';

  @override
  String get variantCable => 'Cavo';

  @override
  String get fieldCableMetres => 'Lunghezza (m)';

  @override
  String get fieldTemperature => 'Temperatura (°C)';

  @override
  String get variantAnalogComparator => 'Comparatore integrato';

  @override
  String get variantOta => 'Amplificatore a transconduttanza';

  @override
  String get variantVca => 'Amplificatore controllato in tensione';

  @override
  String get variantAnalogMultiplier => 'Moltiplicatore analogico';

  @override
  String get variantCompandor => 'Compressore-espansore';

  @override
  String get variantAudioPowerAmp => 'Amplificatore audio di potenza';

  @override
  String get variantAnalogTimer => 'Temporizzatore integrato';

  @override
  String get variantAnalogOscillator => 'Generatore di forme d’onda / PLL';

  @override
  String get variantBbd => 'Ritardo a linea BBD';

  @override
  String get variantBbdClock => 'Generatore di clock a due fasi';

  @override
  String get variantDigitalDelay => 'Ritardo digitale integrato';

  @override
  String get fieldBbdFrequency => 'Frequenza di clock (Hz)';

  @override
  String get fieldDigitalDelay => 'Ritardo (ms)';

  @override
  String get imageStale => 'non aggiornata: il circuito è cambiato';

  @override
  String get variantDynamic => 'Microfono dinamico';

  @override
  String get toolArea => 'Area';

  @override
  String get areaDraw => 'Disegna un’area';

  @override
  String get hintArea =>
      'Trascina sul foglio per disegnare un’area, poi dalle un nome e un colore.';

  @override
  String get areaHelp =>
      'Trascina il bordo o il titolo per spostare l’area con quello che contiene (con Opzione solo la cornice). L’angolo in basso a destra la ridimensiona. Doppio clic per nome e colore.';

  @override
  String get saveNameRule =>
      'Solo lettere, cifre, - e _, al massimo 48, senza spazi.';

  @override
  String get saveNameLabel => 'Nome del progetto';

  @override
  String get saveFileIn => 'File del progetto';

  @override
  String get saveChangeFolder => 'Cambia cartella…';

  @override
  String get saveFailed => 'Salvataggio non riuscito';

  @override
  String saveFileOver(String name) {
    return 'Sostituire il file $name.zip?';
  }

  @override
  String get saveFileOverText =>
      'Nella cartella scelta esiste già un file con questo nome. Non si può annullare.';

  @override
  String get quitTitle => 'Salvare il progetto prima di chiudere?';

  @override
  String quitTitleNamed(String name) {
    return 'Salvare le modifiche a $name?';
  }

  @override
  String get quitTextNew =>
      'Questo circuito non è ancora un progetto salvato. Puoi crearne uno con un nome e una cartella. Se non salvi resta solo come bozza, che si perde aprendo o creando un altro progetto.';

  @override
  String get quitText =>
      'Se non salvi, le modifiche restano solo nella bozza, che si perde aprendo o creando un altro progetto.';

  @override
  String get quitCreate => 'Crea progetto…';

  @override
  String get quitDiscard => 'Non salvare';

  @override
  String get quitUnknown => 'Impossibile controllare il salvataggio';

  @override
  String get quitUnknownText =>
      'Il motore non risponde. Chiudendo, il lavoro non salvato come progetto potrebbe andare perso.';

  @override
  String get quitAnyway => 'Chiudi comunque';

  @override
  String get tipOp => 'Tensioni e correnti continue a riposo, senza segnale.';

  @override
  String get tipAc =>
      'Guadagno e fase al variare della frequenza, per piccoli segnali.';

  @override
  String get tipTran =>
      'La tensione istante per istante, come un oscilloscopio.';

  @override
  String get tipSpectrum =>
      'Il segnale, le sue armoniche e il rumore, frequenza per frequenza.';

  @override
  String get tipOpDetails =>
      'Il punto a riposo con corrente, potenza e zona di lavoro di ogni componente.';

  @override
  String get tipCompression =>
      'Livello d’uscita contro livello d’ingresso: soglia e rapporto di un compressore.';

  @override
  String get tipDc => 'L’uscita mentre un generatore varia in continua.';

  @override
  String get tipNoise =>
      'Il rumore dei componenti all’uscita, frequenza per frequenza.';

  @override
  String get tipParameter =>
      'Come cambia un risultato variando il valore di un componente.';

  @override
  String get tipTemperature => 'Come cambia l’uscita con la temperatura.';

  @override
  String get tipMonte =>
      'Monte Carlo: l’effetto delle tolleranze dei componenti.';

  @override
  String get tipImpedance =>
      'L’impedenza che vede il generatore, frequenza per frequenza.';

  @override
  String get tipCurrent => 'La corrente del generatore istante per istante.';

  @override
  String get tipDelay =>
      'Ritardo di gruppo: quanto impiega ogni frequenza ad attraversare il circuito.';

  @override
  String get tipSensitivity => 'Quali componenti pesano di più sul risultato.';

  @override
  String get tipZout => 'L’impedenza di uscita, frequenza per frequenza.';

  @override
  String get tipFamily =>
      'Più curve insieme, una per ogni valore di un componente.';

  @override
  String get tipCurves =>
      'Le curve caratteristiche di un diodo, transistor o valvola.';

  @override
  String get optMissing => 'Inserisci un valore';

  @override
  String get optAmplitudeNeeded =>
      'Il generatore è a 0 V: scrivi l’ampiezza del segnale, per esempio 1';

  @override
  String get optAmplitudeProposed =>
      'Il generatore è a 0 V: ti propongo un segnale di prova di 1 V. Cambialo se serve.';

  @override
  String get optHelpRun => 'Quello che cambi qui viene salvato nel progetto.';
}
