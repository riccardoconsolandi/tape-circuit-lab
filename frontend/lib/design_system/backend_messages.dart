/// Italian for the backend's own messages. The API stays in English so that
/// clients and logs keep stable text; identifiers and numbers pass unchanged.
/// A message without a translation is shown as the backend wrote it.
String backendText(String locale, String message) {
  if (!locale.startsWith('it')) return message;
  final text = message.trim().replaceFirst(RegExp(r'^Bad state: '), '');
  final fixed = _fixed[text] ?? _fixed[text.replaceFirst(RegExp(r'\.$'), '')];
  if (fixed != null) return fixed;
  for (final (pattern, build) in _patterns) {
    final match = pattern.firstMatch(text);
    if (match != null) {
      return build([
        for (var i = 1; i <= match.groupCount; i++) match.group(i) ?? '',
      ]);
    }
  }
  return message;
}

/// Human-readable names for the SI operating points requested by the library.
String libraryValueText(String locale, String key) {
  if (locale.startsWith('it')) return backendText(locale, key);
  return switch (key) {
    'vf' => 'Forward voltage VF (V)',
    'if_A' => 'Forward current IF (A)',
    'breakdown_voltage' => 'Reverse breakdown voltage (V)',
    'breakdown_current' => 'Reverse test current (A)',
    'hfe' => 'Current gain hFE',
    'hfe_current' => 'Collector current for hFE (A)',
    'hfe_vce' => 'VCE magnitude for hFE (V)',
    'vbe' => 'Forward-active VBE magnitude (V)',
    'vbe_current' => 'Collector current for VBE (A)',
    'vbe_vce' => 'VCE magnitude for VBE (V)',
    'idss' => 'Zero-gate-bias drain current IDSS (A)',
    'vgs_off' => 'Cutoff VGS magnitude (V)',
    'cutoff_current' => 'Drain current at cutoff (A)',
    'vgs_th' => 'Threshold VGS magnitude at the test current (V)',
    'output_headroom_high' => 'Output headroom from the positive rail (V)',
    'output_headroom_low' => 'Output headroom from the negative rail (V)',
    'open_loop_gain' => 'Open-loop gain (V/V)',
    'gbw' => 'Gain–bandwidth product (Hz)',
    'slew_rate' => 'Slew rate (V/s)',
    'gfs' => 'Transconductance (S)',
    'gfs_current' => 'Drain current for transconductance (A)',
    'threshold_current' => 'Drain current for threshold (A)',
    'vds' => 'Drain–source voltage magnitude (V)',
    _ => key,
  };
}

/// Joined reasons are translated one by one.
String _each(String reasons, String separator) => [
  for (final reason in reasons.split(separator)) backendText('it', reason),
].join(separator);

/// Netlist errors name the offending line.
String _line(String where) => where.replaceFirst(RegExp(r'^Line '), 'Riga ');

final _patterns = <(RegExp, String Function(List<String>))>[
  (
    RegExp(r'^Some models make no noise: (.+)$'),
    (g) => 'Nel modello non fanno rumore: ${g[0]}. Un pezzo reale ne aggiunge.',
  ),
  (
    RegExp(r'^V\((.+)\) is an open switch contact with nothing connected.*$'),
    (g) =>
        'V(${g[0]}) è un contatto aperto del commutatore, senza niente collegato: la sua curva non significa nulla. Scegli un altro punto di misura.',
  ),
  (
    RegExp(r'^Cannot write (.+?): (.+)$'),
    (g) => 'Impossibile scrivere ${g[0]}: ${g[1]}',
  ),
  (
    RegExp(r'^(.+): delay setting must be between (.+) and (.+)$'),
    (g) => '${g[0]}: imposta il ritardo o il clock tra ${g[1]} e ${g[2]}',
  ),
  (
    RegExp(r'^Not modelled: (.+)$'),
    (g) => 'Non modellati: ${_each(g[0], "; ")}',
  ),
  (
    RegExp(r'^Unexpected model values: (.+)$'),
    (g) => 'Valori non richiesti: ${_each(g[0], ", ")}',
  ),
  (
    RegExp(r'^Invalid model value: (.+)$'),
    (g) => 'Valore non valido: ${backendText("it", g[0])}',
  ),
  (
    RegExp(r'^generic model: the record lacks (.+)$'),
    (g) => 'Modello generico: nella scheda mancano ${g[0]}',
  ),
  (
    RegExp(
      r'^Fitted to curves read from the datasheet graph; verified only for (.*)$',
    ),
    (g) =>
        'Adattato alle curve del grafico della scheda tecnica. Intervallo verificato: ${g[0]}',
  ),
  (
    RegExp(r'^Missing transformer values: (.+)$'),
    (g) => 'Mancano valori per il trasformatore: ${_each(g[0], ', ')}',
  ),
  (
    RegExp(r'^Transformer values already available from the record: (.+)$'),
    (g) => 'Valori già disponibili nella scheda: ${_each(g[0], ', ')}',
  ),
  (
    RegExp(r'^Unknown transformer values: (.+)$'),
    (g) => 'Valori del trasformatore sconosciuti: ${g[0]}',
  ),
  (
    RegExp(r'^Transformer value must be a positive finite number: (.+)$'),
    (g) => 'Serve un numero positivo e finito per ${backendText('it', g[0])}',
  ),
  (
    RegExp(
      r'^(primary_ohms|secondary_ohms): calculated for (\d+) windings in (series|parallel)$',
    ),
    (g) =>
        '${backendText('it', g[0])}: calcolata per ${g[1]} avvolgimenti in ${g[2] == 'series' ? 'serie' : 'parallelo'}',
  ),
  (RegExp(r'^failed (.+)$'), (g) => 'Non riuscito: ${backendText('it', g[0])}'),
  (
    RegExp(r'^step is limited to (\S+) characters$'),
    (g) => 'Il passo può avere al massimo ${g[0]} caratteri',
  ),
  (
    RegExp(r'^There is no (\w+) yet: make one first$'),
    (g) => 'Non c’è ancora una basetta ${g[0]}: creane prima una',
  ),
  (
    RegExp(r'^Unknown view\. Use one of: (.+)$'),
    (g) => 'Vista sconosciuta. Usa una tra: ${g[0]}',
  ),
  (RegExp(r'^Topics: (.+)$'), (g) => 'Argomenti: ${g[0]}'),
  (
    RegExp(r'^Expected the job of a (\S+) simulation$'),
    (g) => 'Serve il job di una simulazione ${g[0]}',
  ),
  (
    RegExp(r'^That model is for a (\S+) part$'),
    (g) => 'Quel modello è per un componente di tipo ${g[0]}',
  ),
  (
    RegExp(
      r'^(\S+): no datasheet body for this value, its size is an estimate\. Measure the part$',
    ),
    (g) =>
        '${g[0]}: nessun datasheet per questo valore, la misura è una stima. Misura il componente',
  ),
  (
    RegExp(r'^(\S+) has no terminal (\S+)$'),
    (g) => '${g[0]} non ha il terminale ${g[1]}',
  ),
  (
    RegExp(
      r'^(.+): (\S+) stimulus of (\S+) not imported\. Set it in the analysis setup$',
    ),
    (g) =>
        '${_line(g[0])}: lo stimolo ${g[1]} di ${g[2]} non è stato importato. Impostalo nelle opzioni dell’analisi',
  ),
  (
    RegExp(r'^(.+): (\S+) not run\. Choose the analysis in the app$'),
    (g) => '${_line(g[0])}: ${g[1]} non eseguita. Scegli l’analisi nell’app',
  ),
  (
    RegExp(r'^(.+): "(.+)" means femtofarads in SPICE, not farads$'),
    (g) => '${_line(g[0])}: in SPICE "${g[1]}" indica femtofarad, non farad',
  ),
  (
    RegExp(r'^Ground wiring, (.+): (.+)$'),
    (g) => 'Fili di massa, ${g[0]}: ${g[1]}',
  ),
  (
    RegExp(r'^(.+): a mains supply must be a voltage source of the circuit$'),
    (g) =>
        '${g[0]}: l\'alimentazione di rete deve essere un generatore di tensione del circuito',
  ),
  (
    RegExp(
      r'^Danger: metal chassis (.+) has no protective earth\. Connect it before looking for hum$',
    ),
    (g) =>
        'Pericolo: il telaio metallico ${g[0]} non ha la terra di protezione. Collegala prima di cercare il ronzio',
  ),
  (
    RegExp(
      r'^Cable to (.+): (.+) is not a terminal with a signal or a supply$',
    ),
    (g) =>
        'Tratto verso ${g[0]}: ${g[1]} non è un terminale con un segnale o un\'alimentazione',
  ),
  (
    RegExp(r'^Cable to (.+): describe the heater supply first$'),
    (g) =>
        'Tratto verso ${g[0]}: descrivi prima l\'alimentazione dei filamenti',
  ),
  (
    RegExp(r'^Board hum, (.+): (.+)$'),
    (g) => 'Ronzio della scheda, campo ${g[0]}: valore non valido (${g[1]})',
  ),
  (
    RegExp(r'^Loop at (.+): this is not a terminal with a signal or a supply$'),
    (g) =>
        'Anello su ${g[0]}: non è un terminale con un segnale o un’alimentazione',
  ),
  (
    RegExp(r'^(.+): the loop is inside a transformer$'),
    (g) => 'Anello su ${g[0]}: si trova dentro un trasformatore',
  ),
  (
    RegExp(r'^Adaptive output exceeds (.+) rows\. Shorten the transient\.$'),
    (g) => 'Oltre ${g[0]} righe: accorcia il transitorio',
  ),
  (
    RegExp(r'^ngspice timeout \((.+) s\)$'),
    (g) => 'ngspice ha superato il tempo massimo (${g[0]} s)',
  ),
  (
    RegExp(r'^Correct this board first: (.+)$'),
    (g) => 'Prima correggi questa scheda: ${g[0]}',
  ),
  (
    RegExp(r'^Cable to (.+): both wires belong to the same net$'),
    (g) => 'Tratto verso ${g[0]}: i due fili appartengono allo stesso nodo',
  ),
  (
    RegExp(r'^Cable to (.+): unknown ground point$'),
    (g) => 'Tratto verso ${g[0]}: punto di massa sconosciuto',
  ),
  (
    RegExp(r'^Cable to (.+): give both the chassis and the height above it$'),
    (g) =>
        'Tratto verso ${g[0]}: indica sia il telaio sia l\'altezza dal telaio',
  ),
  (
    RegExp(r'^Cable to (.+): the height needs a metal chassis$'),
    (g) => 'Tratto verso ${g[0]}: l\'altezza richiede un telaio metallico',
  ),
  (
    RegExp(r'^Cable to (.+): the wires would touch$'),
    (g) => 'Tratto verso ${g[0]}: i fili si toccherebbero',
  ),
  (
    RegExp(r'^Not a ground terminal: (.+)$'),
    (g) => 'Non è un terminale di massa: ${g[0]}',
  ),
  (
    RegExp(r'^(\S+) must be a number in (\S+?)\.\.(\S+)$'),
    (v) => '${v[0]} deve essere un numero tra ${v[1]} e ${v[2]}',
  ),
  (
    RegExp(r'^Choose a ground point for: (.+)$'),
    (g) => 'Scegli un punto di massa per: ${g[0]}',
  ),
  (
    RegExp(r'^No ground wire reaches: (.+)$'),
    (g) => 'Nessun filo di massa arriva a: ${g[0]}',
  ),
  (
    RegExp(
      r'^(.+): this macro has an internal ground, which cannot be placed$',
    ),
    (g) =>
        '${g[0]}: questo sottocircuito ha una massa interna, che non si può collocare',
  ),
  (
    RegExp(r'^(.+): voltage between earths not entered$'),
    (g) => '${g[0]}: tensione tra le terre non inserita, causa non calcolata',
  ),
  (
    RegExp(r'^(.+): leakage current not entered$'),
    (g) => '${g[0]}: corrente di dispersione non inserita, causa non calcolata',
  ),
  (
    RegExp(r'^(.+)\.ref: ground point assumed at the output$'),
    (g) => '${g[0]}: massa interna dell\'operazionale supposta all\'uscita',
  ),
  (
    RegExp(r'^(.+): invalid number "(.+)"$'),
    (g) => '${_line(g[0])}: numero non valido "${g[1]}"',
  ),
  (
    RegExp(r'^(.+): unsupported scale or unit "(.+)"$'),
    (g) => '${_line(g[0])}: scala o unità non supportata in "${g[1]}"',
  ),
  (
    RegExp(r'^(.+): value out of range$'),
    (g) => '${_line(g[0])}: valore fuori intervallo',
  ),
  (
    RegExp(r'^Netlist has more than (\S+) lines$'),
    (g) => 'La netlist ha più di ${g[0]} righe',
  ),
  (
    RegExp(r'^Netlist exceeds (\S+) bytes$'),
    (g) => 'La netlist supera ${g[0]} byte',
  ),
  (
    RegExp(r'^Line (\S+): continuation without a previous line$'),
    (g) => 'Riga ${g[0]}: continuazione senza una riga precedente',
  ),
  (
    RegExp(r'^Unsupported node name "(.+)": use letters, digits and _$'),
    (g) => 'Nome di nodo non supportato "${g[0]}": usa lettere, cifre e _',
  ),
  (
    RegExp(r'^(.+): expected \.model NAME TYPE\(key=value \.\.\.\)$'),
    (g) => '${_line(g[0])}: serve .model NOME TIPO(chiave=valore …)',
  ),
  (
    RegExp(r'^(.+): unsupported model syntax$'),
    (g) => '${_line(g[0])}: sintassi del modello non supportata',
  ),
  (
    RegExp(r'^(.+): element "(.+)" is not supported\. Supported: (.+)$'),
    (g) =>
        '${_line(g[0])}: l’elemento "${g[1]}" non è supportato. Sono ammessi: ${g[2]}',
  ),
  (RegExp(r'^(.+): missing nodes$'), (g) => '${_line(g[0])}: mancano dei nodi'),
  (
    RegExp(r'^(.+): unsupported source fields "(.*)"$'),
    (g) => '${_line(g[0])}: campi della sorgente non supportati "${g[1]}"',
  ),
  (
    RegExp(r'^(.+): expected a model name and an optional area$'),
    (g) => '${_line(g[0])}: servono il nome del modello e, se vuoi, l’area',
  ),
  (
    RegExp(r'^(.+): model "(.+)" has no \.model line in the netlist$'),
    (g) =>
        '${_line(g[0])}: il modello "${g[1]}" non ha una riga .model nella netlist',
  ),
  (
    RegExp(r'^(.+): expected one value and no other fields$'),
    (g) => '${_line(g[0])}: serve un solo valore, senza altri campi',
  ),
  (
    RegExp(r'^(.+): model "(.+)" is defined twice$'),
    (g) => '${_line(g[0])}: il modello "${g[1]}" è definito due volte',
  ),
  (
    RegExp(r'^(.+): directive (\S+) is not supported$'),
    (g) => '${_line(g[0])}: la direttiva ${g[1]} non è supportata',
  ),
  (
    RegExp(r'^(.+): "(.+)" is used twice$'),
    (g) => '${_line(g[0])}: "${g[1]}" è usato due volte',
  ),
  (
    RegExp(r'^(.+): only a MOSFET with bulk tied to source is supported$'),
    (g) =>
        '${_line(g[0])}: è ammesso solo un MOSFET con il substrato collegato alla source',
  ),
  (
    RegExp(r'^(.+): the output of a controlled source must return to ground$'),
    (g) =>
        '${_line(g[0])}: l’uscita di una sorgente controllata deve tornare a massa',
  ),
  (
    RegExp(r'^Line (\S+): (.+)$'),
    (g) => 'Riga ${g[0]}: ${backendText('it', g[1])}',
  ),
  (
    RegExp(r'^(\S+): unknown loudspeaker\. Use a catalog name or (.+)$'),
    (g) =>
        '${g[0]}: altoparlante sconosciuto. Usa un nome del catalogo oppure ${g[1]}',
  ),
  (
    RegExp(r'^(\S+): unknown microphone\. Use a catalog name, (.+) or (.+)$'),
    (g) =>
        '${g[0]}: microfono sconosciuto. Usa un nome del catalogo, ${g[1]} oppure ${g[2]}',
  ),
  (
    RegExp(r'^(\S+): expected the parameters (.+)$'),
    (g) => '${g[0]}: servono i parametri ${g[1]}',
  ),
  (
    RegExp(r'^(\S+): (\S+) must be within (\S+) and (\S+)$'),
    (g) => '${g[0]}: ${g[1]} deve essere tra ${g[2]} e ${g[3]}',
  ),
  (
    RegExp(r'^(\S+): a loudspeaker has value 1$'),
    (g) => '${g[0]}: il valore di un altoparlante è sempre 1',
  ),
  (
    RegExp(r'^(\S+): sound pressure must be >0 and <=1000 Pa$'),
    (g) =>
        '${g[0]}: la pressione sonora deve essere maggiore di 0 e al massimo 1000 Pa',
  ),
  (
    RegExp(r'^(\S+): expected voltmeter, ammeter or vu$'),
    (g) => '${g[0]}: scegli voltmetro, amperometro o VU meter',
  ),
  (
    RegExp(r'^(\S+): meter resistance must be >0 and <=1 Tohm$'),
    (g) =>
        '${g[0]}: la resistenza dello strumento deve essere maggiore di 0 e al massimo 1 TΩ',
  ),
  (
    RegExp(r'^(\S+): expected a known connector with value 1$'),
    (g) => '${g[0]}: tipo di connettore sconosciuto',
  ),
  (
    RegExp(r'^Average current from (\S+) A$'),
    (g) => 'Corrente media da ${g[0]}, A',
  ),
  (
    RegExp(
      r'^(\S+): unavailable or incompatible package (\S+)\. No verified physical package exists for this ideal op amp .*$',
      dotAll: true,
    ),
    (g) =>
        '${g[0]}: l’operazionale ideale non ha i pin di alimentazione, quindi si può solo simulare. Per montarlo usa il doppio operazionale A con modello TL072',
  ),
  (
    RegExp(
      r'^(\S+): unavailable or incompatible package (\S+)\. No verified physical package exists .*$',
      dotAll: true,
    ),
    (g) =>
        '${g[0]}: nessun contenitore reale verificato per questa parte ideale. Si può solo simulare',
  ),
  (
    RegExp(
      r'^(\S+): unavailable or incompatible package (\S+)\. Choose a package for this part: (.+?)\.?$',
      dotAll: true,
    ),
    (g) =>
        '${g[0]}: contenitore ${g[1]} non disponibile o incompatibile. Contenitori adatti: ${g[2].replaceFirstMapped(RegExp(r', and (\d+) more$'), (m) => ' e altri ${m[1]}')}',
  ),
  (
    RegExp(
      r'^ngspice did not converge\. Try a smaller maximum step, check ideal parts and floating nodes\.\s*(.*)$',
      dotAll: true,
    ),
    (g) =>
        'ngspice non converge. Prova un passo massimo più piccolo e controlla componenti ideali e nodi isolati. ${g[0].replaceFirst('Trouble at node', 'Problema al nodo')}',
  ),
  (
    RegExp(
      r'^ngspice did not converge on a DC operating point, so no result is shown\. Check ideal parts, feedback loops and floating nodes\.( An oscillator.*)?$',
    ),
    (g) =>
        'ngspice non trova il punto di riposo in continua, quindi non viene mostrato alcun risultato. Controlla componenti ideali, anelli di reazione e nodi isolati.${g[0].isEmpty ? '' : ' Un oscillatore, per esempio un 555 astabile, non ha un punto di riposo: usa l’analisi nel tempo.'}',
  ),
  (
    RegExp(r'^ngspice could not run this circuit: (.*)$', dotAll: true),
    (g) =>
        'ngspice non riesce a eseguire questo circuito. Dettaglio tecnico: ${g[0].replaceFirst('Trouble at node', 'Problema al nodo')}',
  ),
  (
    RegExp(r'^Nothing to (\S+)$', dotAll: true),
    (g) => g[0] == 'undo' ? 'Nulla da annullare' : 'Nulla da ripetere',
  ),
  (
    RegExp(r'^Ground node (\S+) cannot be measured by ngspice$', dotAll: true),
    (g) => 'Il nodo di massa ${g[0]} non si può misurare',
  ),
  (
    RegExp(r'^Unknown (\S+) node (\S+)$', dotAll: true),
    (g) => 'Nodo sconosciuto: ${g[1]}',
  ),
  (
    RegExp(r'^Invalid (\S+) node$', dotAll: true),
    (g) => 'Nodo non valido: ${g[0]}',
  ),
  (
    RegExp(r'^Inconsistent explicit footprint (.+)$', dotAll: true),
    (g) => 'Ingombro non coerente: ${g[0]}',
  ),
  (
    RegExp(r'^Inconsistent pinout (.+)$', dotAll: true),
    (g) => 'Piedinatura non coerente: ${g[0]}',
  ),
  (
    RegExp(r'^Reserved sensor net (.+)$', dotAll: true),
    (g) => 'Il nome di nodo ${g[0]} è riservato alle misure',
  ),
  (
    RegExp(r'^Model type not supported: (.+)$'),
    (g) => 'Tipo di modello non supportato: ${g[0]}',
  ),
  (
    RegExp(r'^Model file holds more than (.+) models$'),
    (g) => 'Il file contiene più di ${g[0]} modelli',
  ),
  (
    RegExp(r'^Unsupported or duplicate model parameter: (.+)$', dotAll: true),
    (g) => 'Parametro del modello non supportato o duplicato: ${g[0]}',
  ),
  (
    RegExp(
      r'^(\S+): DIP must straddle the central breadboard groove$',
      dotAll: true,
    ),
    (g) => '${g[0]}: il DIP va a cavallo del solco centrale della breadboard',
  ),
  (
    RegExp(r'^(\S+): PNP model cannot use an NPN device$', dotAll: true),
    (g) => '${g[0]}: un modello PNP non può usare un dispositivo NPN',
  ),
  (
    RegExp(
      r'^(\S+): contact resistance must be >0 and <=1 Mohm$',
      dotAll: true,
    ),
    (g) =>
        '${g[0]}: la resistenza di contatto deve essere maggiore di 0 e al massimo 1 MΩ',
  ),
  (
    RegExp(r'^(\S+): expected dual-triode or pentode$', dotAll: true),
    (g) => '${g[0]}: serve un doppio triodo o un pentodo',
  ),
  (
    RegExp(
      r'^(\S+): expected generic coupled-inductor transformer$',
      dotAll: true,
    ),
    (g) => '${g[0]}: serve il trasformatore generico a induttori accoppiati',
  ),
  (
    RegExp(
      r'^Component record, (\S+): min, typ and max out of order$',
      dotAll: true,
    ),
    (g) => 'Scheda, ${g[0]}: min, typ e max non sono in ordine',
  ),
  (
    RegExp(r'^Component record, (\S+): unknown source id$', dotAll: true),
    (g) => 'Scheda, ${g[0]}: fonte non presente nella scheda',
  ),
  (
    RegExp(r'^Component record, (.+?): (.*)$', dotAll: true),
    (g) => 'Scheda, campo ${g[0]} non valido: ${g[1]}',
  ),
  (
    RegExp(r'^That component is for a (\S+) part$', dotAll: true),
    (g) => 'Quel componente è per una parte di tipo ${g[0]}',
  ),
  (
    RegExp(
      r'^(\S+): package (\S+) has another pinout than the library component$',
      dotAll: true,
    ),
    (g) =>
        '${g[0]}: il contenitore ${g[1]} ha una piedinatura diversa dal componente di libreria',
  ),
  (
    RegExp(
      r'^A component of your own has origin user or ai_mcp$',
      dotAll: true,
    ),
    (g) => 'Un componente tuo ha origine user o ai_mcp',
  ),
  (
    RegExp(
      r'^A component record is one JSON object of at most 64000 characters$',
      dotAll: true,
    ),
    (g) => 'Una scheda è un solo oggetto JSON di al massimo 64000 caratteri',
  ),
  (
    RegExp(
      r'^That id belongs to the shipped library\. Choose another$',
      dotAll: true,
    ),
    (g) =>
        'Quel nome appartiene alla libreria del programma. Scegline un altro',
  ),
  (
    RegExp(r'^The library of your own components is full$', dotAll: true),
    (g) => 'La libreria dei tuoi componenti è piena',
  ),
  (
    RegExp(r'^Only a component of your own can be removed$', dotAll: true),
    (g) => 'Si può rimuovere solo un componente tuo',
  ),
  (
    RegExp(r'^Unknown library component$', dotAll: true),
    (g) => 'Componente di libreria sconosciuto',
  ),
  (
    RegExp(r'^That component has no such model$', dotAll: true),
    (g) => 'Quel componente non ha questo modello',
  ),
  (
    RegExp(r'^Component record: a capacitor needs "polarized"$', dotAll: true),
    (g) => 'Scheda: un condensatore richiede "polarized"',
  ),
  (
    RegExp(r'^Component record: a transistor needs "subtype"$', dotAll: true),
    (g) => 'Scheda: un transistor richiede "subtype"',
  ),
  (
    RegExp(r'^(\S+): only a capacitor can be polarized$', dotAll: true),
    (g) => '${g[0]}: solo un condensatore può essere polarizzato',
  ),
  (
    RegExp(
      r'^(\S+): expected dual-opamp, single-opamp, quad-opamp or tl072$',
      dotAll: true,
    ),
    (g) =>
        '${g[0]}: il modello deve essere dual-opamp, single-opamp, quad-opamp o tl072',
  ),
  (
    RegExp(
      r'^That component holds (.+?) amplifiers: choose a part of the same type$',
      dotAll: true,
    ),
    (g) =>
        'Quel componente contiene ${g[0]} operazionali: scegli una parte dello stesso tipo',
  ),
  (
    RegExp(
      r'^(\S+): expected spst, spdt, dpdt, 3pdt, rotary4, rotary6 or rotary12$',
      dotAll: true,
    ),
    (g) =>
        '${g[0]}: il tipo deve essere SPST, SPDT, DPDT, 3PDT o un selettore a 4, 6 o 12 posizioni',
  ),
  (
    RegExp(
      r'^(\S+): expected a cable length between 0 and 1000 metres$',
      dotAll: true,
    ),
    (g) => '${g[0]}: serve una lunghezza del cavo tra 0 e 1000 metri',
  ),
  (
    RegExp(
      r'^(\S+): expected a temperature between -55 and 150 degrees$',
      dotAll: true,
    ),
    (g) => '${g[0]}: serve una temperatura tra -55 e 150 gradi',
  ),
  (
    RegExp(
      r'^(\S+): expected a known integrated circuit with value 1$',
      dotAll: true,
    ),
    (g) => '${g[0]}: serve un integrato conosciuto, con valore 1',
  ),
  (
    RegExp(r'^A line reads a file or holds quotes: not accepted$'),
    (g) => 'Una riga legge un file o contiene virgolette: non è accettata',
  ),
  (
    RegExp(r'^A subcircuit uses itself$'),
    (g) => 'Un sottocircuito richiama se stesso',
  ),
  (
    RegExp(
      r'^Expected one self-contained subcircuit: import it from its file$',
    ),
    (g) => 'Serve un sottocircuito completo: importalo dal suo file',
  ),
  (
    RegExp(r'^Model file has too many lines$'),
    (g) => 'Il file del modello ha troppe righe',
  ),
  (
    RegExp(r'^Optional pins and text parameters are not supported$'),
    (g) => 'Pin opzionali e parametri di testo non sono supportati',
  ),
  (RegExp(r'^Subcircuit without pins$'), (g) => 'Sottocircuito senza pin'),
  (RegExp(r'^Subcircuit without \.ends$'), (g) => 'Sottocircuito senza .ends'),
  (
    RegExp(r'^Subcircuits nested too deeply$'),
    (g) => 'Sottocircuiti annidati troppo in profondità',
  ),
  (
    RegExp(r'^The model and what it uses are too large$'),
    (g) => 'Il modello con quello che usa è troppo grande',
  ),
  (
    RegExp(r'^This model file is encrypted or protected: it cannot be used$'),
    (g) => 'Il file è cifrato o protetto: non si può usare',
  ),
  (
    RegExp(r'^Unbalanced parentheses in an expression$'),
    (g) => 'Parentesi non bilanciate in un’espressione',
  ),
  (RegExp(r'^Unreadable TABLE source$'), (g) => 'Generatore TABLE illeggibile'),
  (
    RegExp(r'^Unreadable or AKO \.model line$'),
    (g) => 'Riga .model illeggibile o di tipo AKO',
  ),
  (
    RegExp(r'^A subcircuit needs 1 to (\S+) different pins$', dotAll: true),
    (g) => 'Un sottocircuito deve avere da 1 a ${g[0]} pin diversi',
  ),
  (
    RegExp(r'^Element not supported: (.+)$', dotAll: true),
    (g) => 'Elemento non supportato: ${g[0]}',
  ),
  (
    RegExp(r'^Missing \.model for (\S+)$', dotAll: true),
    (g) => 'Manca il .model di ${g[0]}',
  ),
  (
    RegExp(r'^Missing subcircuit: (.+)$', dotAll: true),
    (g) => 'Sottocircuito mancante: ${g[0]}',
  ),
  (
    RegExp(r'^The pin order must hold each pin once: (.+)$', dotAll: true),
    (g) => 'L’ordine deve contenere ogni pin una volta: ${g[0]}',
  ),
  (
    RegExp(
      r'^This model has (\S+) pins: the part needs as many$',
      dotAll: true,
    ),
    (g) => 'Il modello ha ${g[0]} pin: il componente ne richiede altrettanti',
  ),
  (
    RegExp(r'^Unreadable name: (.+)$', dotAll: true),
    (g) => 'Nome illeggibile: ${g[0]}',
  ),
  (
    RegExp(r'^Unreadable number: (.+)$', dotAll: true),
    (g) => 'Numero illeggibile: ${g[0]}',
  ),
  (
    RegExp(r'^(\S+) expects (\S+) arguments$', dotAll: true),
    (g) => '${g[0]} richiede ${g[1]} argomenti',
  ),
  (
    RegExp(r'^ngspice does not accept it: (.+)$', dotAll: true),
    (g) => 'ngspice non lo accetta: ${g[0]}',
  ),
  (
    RegExp(r'^This record can only be consulted: it lacks (.+)$', dotAll: true),
    (g) => 'Questa scheda si può solo consultare: manca ${_each(g[0], ', ')}',
  ),
  (
    RegExp(r'^That valve needs a (\S+) part: choose that tube type first$'),
    (g) => 'La valvola richiede un componente ${g[0]}: scegli prima quel tipo',
  ),
  (
    RegExp(r'^(\S+): expected (.+) with values in range$', dotAll: true),
    (g) => '${g[0]}: serve ${g[1]} con valori nei limiti',
  ),
  (
    RegExp(r'^Choose method random or worst$'),
    (g) => 'Scegli il metodo: casuale o caso peggiore',
  ),
  (
    RegExp(r'^Distributions: (.+)$', dotAll: true),
    (g) => 'Distribuzioni: ${g[0]}',
  ),
  (
    RegExp(r'^(\S+): this number cannot be varied$', dotAll: true),
    (g) => '${g[0]}: questo numero non si può far variare',
  ),
  (
    RegExp(r'^(\S+): the model does not give (?:vto and beta|this number)$'),
    (g) => '${g[0]}: il modello non riporta questo numero',
  ),
  (
    RegExp(r'^(\S+): empirical needs 2 to 1000 measured values$'),
    (g) => '${g[0]}: servono da 2 a 1000 valori misurati',
  ),
  (
    RegExp(r'^(\S+): expected a span between 0 and (\S+)$'),
    (g) => '${g[0]}: l’ampiezza deve stare tra 0 e ${g[1]}',
  ),
  (
    RegExp(r'^Worst case covers at most 6 numbers: 64 combinations$'),
    (g) => 'Il caso peggiore copre al massimo 6 numeri: 64 combinazioni',
  ),
  (
    RegExp(
      r'^That component is the (\S+): place that integrated circuit first$',
      dotAll: true,
    ),
    (g) => 'Quel componente è il ${g[0]}: inserisci prima quell’integrato',
  ),
  (
    RegExp(
      r'^(\S+): generic pentode requires suppressor tied to cathode$',
      dotAll: true,
    ),
    (g) =>
        '${g[0]}: nel pentodo generico la griglia di soppressione va collegata al catodo',
  ),
  (
    RegExp(r'^(\S+): incompatible contact variant for (.+)$', dotAll: true),
    (g) => '${g[0]}: variante dei contatti incompatibile con ${g[1]}',
  ),
  (
    RegExp(r'^(\S+): incorrect or noncontiguous terminals$', dotAll: true),
    (g) => '${g[0]}: terminali errati o non consecutivi',
  ),
  (
    RegExp(r'^(\S+): invalid package terminal map$', dotAll: true),
    (g) => '${g[0]}: corrispondenza dei piedini non valida',
  ),
  (
    RegExp(r'^(\S+): lead span out of bounds$', dotAll: true),
    (g) => '${g[0]}: distanza tra i terminali fuori dai limiti',
  ),
  (
    RegExp(r'^(\S+): negative peak current$', dotAll: true),
    (g) => '${g[0]}: corrente di picco negativa',
  ),
  (
    RegExp(r'^(\S+): non-finite rating measurement$', dotAll: true),
    (g) => '${g[0]}: misura non valida per il controllo dei limiti',
  ),
  (
    RegExp(
      r'^(\S+): package pinout changed, reselect the transistor and reroute$',
      dotAll: true,
    ),
    (g) =>
        '${g[0]}: la piedinatura del contenitore è cambiata. Riseleziona il transistor e rifai i collegamenti',
  ),
  (
    RegExp(r'^(\S+): pitch mismatch$', dotAll: true),
    (g) => '${g[0]}: il passo non corrisponde a quello della basetta',
  ),
  (
    RegExp(
      r'^(\S+): value not offered by package (\S+)\. Choose another package$',
    ),
    (g) =>
        '${g[0]}: il contenitore ${g[1]} non esiste per questo valore. Scegline un altro',
  ),
  (
    RegExp(
      r'^(\S+): no datasheet rating for these voltages or this power\. Choose a documented part$',
    ),
    (g) =>
        '${g[0]}: nessun limite da datasheet per queste tensioni o potenze. Scegli un componente documentato',
  ),
  (
    RegExp(
      r'^(\S+): rated (\S+) V, this circuit calls for (\S+) V\. Choose a documented part$',
    ),
    (g) =>
        '${g[0]}: regge ${g[1]} V, questo circuito chiede ${g[2]} V. Scegli un componente documentato',
  ),
  (
    RegExp(
      r'^There is no (solder joint|track cut|\S+) between (\S+) and (\S+)\. Choose its two ends$',
    ),
    (g) =>
        'Non c’è ${g[0] == 'jumper'
            ? 'un ponticello'
            : g[0] == 'track cut'
            ? 'un taglio'
            : 'un ponte di stagno'} tra ${g[1]} e ${g[2]}. Scegli i suoi due estremi',
  ),
  (
    RegExp(
      r'^(\S+): resistance is not a documented ordering value for (.+)$',
      dotAll: true,
    ),
    (g) =>
        '${g[0]}: la resistenza non è tra i valori ordinabili documentati per ${g[1]}',
  ),
  (
    RegExp(r'^(\S+): supply terminals must be distinct$', dotAll: true),
    (g) => '${g[0]}: i terminali di alimentazione devono essere diversi',
  ),
  (
    RegExp(r'^(\S+): terminal outside usable area$', dotAll: true),
    (g) => '${g[0]}: un terminale cade fuori dall’area utile',
  ),
  (
    RegExp(r'^Missing or unknown field: (.+)$'),
    (g) => 'Campo mancante o sconosciuto: ${g[0]}',
  ),
  (
    RegExp(r'^(\S+): connector current and dissipation unmodelled; .*$'),
    (g) =>
        '${g[0]}: corrente e dissipazione del connettore non sono modellate, quindi i limiti non si possono verificare',
  ),
  (
    RegExp(r'^(\S+) peak_(V|A|W) exceeds entered (\S+) (volts|amps|watts)$'),
    (g) => '${g[0]}: picco oltre il limite inserito di ${g[2]} ${g[1]}',
  ),
  (
    RegExp(r'^(\S+): connector current is unmodelled; .*$'),
    (g) =>
        '${g[0]}: la corrente del connettore non è modellata; verifica al banco i conduttori esterni',
  ),
  (
    RegExp(r'^(\S+): ideal behavioral amplifier .*$'),
    (g) =>
        '${g[0]}: con un amplificatore ideale le correnti di uscita e alimentazione non indicano la potenza reale',
  ),
  (
    RegExp(r'^Routing failed\. (.+)$', dotAll: true),
    (g) => 'Collegamento automatico non riuscito. ${_each(g[0], ' / ')}',
  ),
  (
    RegExp(r'^Assembly blocked\. (.+)$', dotAll: true),
    (g) => 'Montaggio bloccato. ${_each(g[0], '; ')}',
  ),
  (
    RegExp(
      r'^Correct geometry and place all terminals before extraction\. (.+)$',
      dotAll: true,
    ),
    (g) =>
        'Correggi la geometria e posiziona tutti i terminali. ${_each(g[0], '; ')}',
  ),
  (
    RegExp(r'^Cannot place (\S+)\. Check available space and pitch\. (.+)$'),
    (g) =>
        'Impossibile posizionare ${g[0]}: controlla spazio e passo. ${backendText('it', g[1])}',
  ),
  (
    RegExp(r'^Missing ground or floating DC nodes: (.+)$'),
    (g) => 'Manca la massa o ci sono nodi flottanti in continua: ${g[0]}',
  ),
  (
    RegExp(r'^Locked pins shorted at (.+)$'),
    (g) => 'Pin bloccati in corto su ${g[0]}',
  ),
  (
    RegExp(r'^No free contact for (.+)$'),
    (g) => 'Nessun contatto libero per ${g[0]}',
  ),
  (
    RegExp(r'^Unknown drive source (.+)$'),
    (g) => 'Sorgente sconosciuta: ${g[0]}',
  ),
  (
    RegExp(r'^Nothing to (\S+)$'),
    (g) => g[0] == 'undo' ? 'Nulla da annullare' : 'Nulla da ripetere',
  ),
  (
    RegExp(
      r'^(\S+): the body needs (\S+) mm between turret centres, not (\S+) mm$',
    ),
    (g) =>
        '${g[0]}: il corpo richiede ${g[1]} mm tra i centri delle torrette, non ${g[2]} mm',
  ),
  (
    RegExp(r'^(\S+): the body covers turret (\S+), which is in use$'),
    (g) => '${g[0]}: il corpo copre la torretta ${g[1]}, che è in uso',
  ),
  (
    RegExp(
      r'^(\S+): more than three leads do not fit between turrets. Mount this part on a perfboard$',
    ),
    (g) =>
        '${g[0]}: più di tre terminali non stanno tra le torrette. Monta questo componente su una millefori',
  ),
  (
    RegExp(
      r'^Turrets (\S+) and (\S+) on different nets are (\S+) mm apart, below the (\S+) mm entered$',
    ),
    (g) =>
        'Le torrette ${g[0]} e ${g[1]}, su reti diverse, distano ${g[2]} mm: meno dei ${g[3]} mm inseriti',
  ),
  (
    RegExp(r'^(.+) must be (\S+–\S+) mm$'),
    (g) =>
        '${switch (g[0]) {
          'Turret pitch' => 'Distanza tra torrette',
          'Turret diameter' => 'Diametro delle torrette',
          'Minimum turret distance' => 'Distanza minima tra torrette',
          final other => other,
        }}: valore ammesso ${g[1]} mm',
  ),
  (RegExp(r'^Duplicate (.+)$'), (g) => 'Duplicato: ${g[0]}'),
  (
    RegExp(r'^(\S+): loop of ideal voltage sources or inductors$'),
    (g) => '${g[0]}: anello di generatori di tensione ideali o induttori',
  ),
  (RegExp(r'^(\S+): shorted terminals$'), (g) => '${g[0]}: terminali in corto'),
  (
    RegExp(r'^(\S+): unknown package$'),
    (g) => '${g[0]}: contenitore sconosciuto',
  ),
  (
    RegExp(r'^(\S+): incompatible package (.+)$'),
    (g) => '${g[0]}: contenitore incompatibile ${g[1]}',
  ),
  (
    RegExp(r'^(\S+): incompatible SPICE polarity for (.+)$'),
    (g) => '${g[0]}: polarità SPICE incompatibile con ${g[1]}',
  ),
  (
    RegExp(r'^(\S+): nominal reverse bias (\S+) V on polarized capacitor$'),
    (g) =>
        '${g[0]}: tensione inversa nominale ${g[1]} V su condensatore polarizzato',
  ),
  (
    RegExp(r'^(\S+): nominal (.+) (\S+) exceeds rating (\S+)$'),
    (g) => '${g[0]}: ${g[1]} nominale ${g[2]} oltre il limite ${g[3]}',
  ),
  (
    RegExp(r'^Hazard: nominal node voltage span (\S+) V exceeds 24 V$'),
    (g) => 'Pericolo: l’escursione nominale di ${g[0]} V supera 24 V',
  ),
  (
    RegExp(r'^Hazard: the source magnitudes add up to (\S+) V, above 24 V$'),
    (g) => 'Pericolo: i generatori sommano ${g[0]} V, oltre 24 V',
  ),
  (
    RegExp(
      r'^(\S+): socket pinout and dimensions unverified, check the datasheet$',
    ),
    (g) =>
        '${g[0]}: piedinatura dello zoccolo e dimensioni non verificate, controlla il datasheet',
  ),
  (
    RegExp(
      r'^Power analysis of this circuit is limited to (\S+) requested steps$',
    ),
    (g) =>
        'Per questo circuito la misura di potenza è limitata a ${g[0]} passi: riduci la durata o aumenta il passo massimo',
  ),
  (
    RegExp(r'^Maximum (\S+) pads\. Breadboard needs two equal banks$'),
    (g) => 'Al massimo ${g[0]} fori. La breadboard richiede due metà uguali',
  ),
  (
    RegExp(r'^A project holds at most (\S+) components$'),
    (g) => 'Un progetto contiene al massimo ${g[0]} componenti',
  ),
  (
    RegExp(r'^Expected integer between (\S+) and (\S+)$'),
    (g) => 'Serve un intero tra ${g[0]} e ${g[1]}',
  ),
  (
    RegExp(r'^(\w+) must be between 0 and (\S+) mm$'),
    (g) => '${g[0]} deve essere tra 0 e ${g[1]} mm',
  ),
  (
    RegExp(r'^Unnecessary jumper (.+)–(.+)$'),
    (g) => 'Ponticello superfluo ${g[0]}–${g[1]}',
  ),
  (RegExp(r'^Unknown terminal (.+)$'), (g) => 'Terminale sconosciuto ${g[0]}'),
  (
    RegExp(r'^(\S+): supply polarity reversed or zero$'),
    (g) => '${g[0]}: alimentazione invertita o nulla',
  ),
  (
    RegExp(
      r'^(\S+): nominal supply voltage (\S+) V below documented operating minimum (\S+) V$',
    ),
    (g) =>
        '${g[0]}: alimentazione nominale ${g[1]} V sotto il minimo documentato di ${g[2]} V',
  ),
  (
    RegExp(
      r'^(\S+): generic powered amplifier model lacks vendor electrical fidelity$',
    ),
    (g) =>
        '${g[0]}: modello generico di amplificatore, non fedele a quello del costruttore',
  ),
  (
    RegExp(
      r'^(\S+): nominal peak terminal current screened; transient stresses require review$',
    ),
    (g) =>
        '${g[0]}: corrente di picco nominale controllata; i transitori vanno verificati',
  ),
  (
    RegExp(r'^Hazard: (\S+) winding-ratio voltage estimate exceeds 24 V$'),
    (g) =>
        'Pericolo: la tensione stimata dal rapporto spire di ${g[0]} supera 24 V',
  ),
  (
    RegExp(r'^(\S+): no corresponding schematic part$'),
    (g) => '${g[0]}: manca il componente nello schema',
  ),
  (
    RegExp(r'^(\S+): pinout, polarity or orientation inconsistent$'),
    (g) => '${g[0]}: piedinatura, polarità o orientamento non coerenti',
  ),
  (
    RegExp(
      r'^(\S+): verify both winding AC and transient voltages, insulation and real isolation independently$',
    ),
    (g) =>
        '${g[0]}: verifica a parte tensioni alternate e transitorie degli avvolgimenti, isolamento e separazione',
  ),
  (
    RegExp(
      r'^(\S+): template dimensions and polarity require bench verification$',
    ),
    (g) => '${g[0]}: dimensioni e polarità indicative, da verificare al banco',
  ),
  (RegExp(r'^(\S+) overlaps (\S+)$'), (g) => '${g[0]} si sovrappone a ${g[1]}'),
  (
    RegExp(r'^Short between (.+)$'),
    (g) => 'Corto tra ${g[0].replaceFirst(' at ', ' su ')}',
  ),
  (
    RegExp(r'^Missing connection on (.+)$'),
    (g) =>
        'Collegamento mancante su ${g[0].replaceFirst(' between ', ' tra ')}',
  ),
  (
    RegExp(r'^Disconnected terminal (.+)$'),
    (g) => 'Terminale scollegato ${g[0]}',
  ),
  (
    RegExp(r'^Occupied or excluded hole (.+)$'),
    (g) => 'Foro occupato o escluso ${g[0]}',
  ),
  (
    RegExp(r'^No free jumper contact for (.+)$'),
    (g) => 'Nessun contatto libero per il ponticello su ${g[0]}',
  ),
  (
    RegExp(r'^Unknown board hole or placed terminal (.+)$'),
    (g) => 'Foro o terminale posizionato sconosciuto ${g[0]}',
  ),
  // Last: a refused request names the field, then the reason.
  (
    RegExp(r'^([a-z_][a-z0-9_.]*): (.+)$'),
    (g) => '${g[0]}: ${backendText('it', g[1])}',
  ),
];

const _fixed = <String, String>{
  "Comparator with separate collector and emitter. Typical loaded output levels and response time. Balance, strobe, offset and out-of-range input behaviour are omitted.":
      "Comparatore con collettore ed emettitore separati. Riproduce i livelli tipici sotto carico e il tempo di risposta. Restano esclusi bilanciamento, strobe, offset e ingressi fuori intervallo.",
  "RC timing and FSK with open-collector sync. Connect the amplitude resistor to half supply. Leave WAVE1 and WAVE2 open for triangle or connect them for sine. AM, symmetry trim and distortion are omitted. The timing capacitor carries a normalized ramp.":
      "Temporizzazione RC e FSK con sincronismo a collettore aperto. Collega la resistenza di ampiezza a metà alimentazione. Lascia WAVE1 e WAVE2 aperti per la triangolare o collegali per la sinusoide. Restano esclusi AM, taratura della simmetria e distorsione. Sul condensatore di temporizzazione la rampa è normalizzata.",
  "CD4046B rail-level PLL with both phase comparators and an R1/C1 VCO fitted at 5 V. Leave R2 open. Timing capacitor voltage is normalized. Input AC bias, DEMOD, ZENER and supply-dependent VCO calibration are omitted.":
      "PLL CD4046B con ingressi digitali ai livelli di alimentazione, entrambi i comparatori di fase e VCO R1/C1 calibrato a 5 V. Lascia R2 aperto. La tensione sul condensatore di temporizzazione è normalizzata. Restano esclusi polarizzazione dell’ingresso in alternata, DEMOD, ZENER e variazione del VCO con l’alimentazione.",
  "External feedback and AC-coupled input. Bandwidth fitted to the 40 dB datasheet test. Output swing and drive are reduced models at the datasheet test load. Crossover distortion, stability with reactive loads, safe operating area, heat and protection behaviour are omitted.":
      "Retroazione esterna e ingresso accoppiato in alternata. La banda è calibrata sulla prova a 40 dB della scheda tecnica. Escursione e corrente d’uscita sono approssimate al carico di prova. Restano esclusi distorsione d’incrocio, stabilità con carichi reattivi, area operativa sicura, effetti termici e protezioni.",
  "Open collector; use an external pull-up. Delay and output drive approximate the specified test conditions. No offset distribution, temperature effects or out-of-range input behaviour.":
      "Collettore aperto. Serve una resistenza di pull-up esterna. Il ritardo e la pilotabilità approssimano le condizioni di prova. Restano esclusi distribuzione dell’offset, temperatura e ingressi fuori intervallo.",
  "Push-pull comparator with hysteresis and finite output drive. Timing approximates the datasheet test conditions. No offset distribution, temperature effects or input protection.":
      "Comparatore push-pull con isteresi e pilotabilità finita. I tempi approssimano le condizioni di prova della scheda tecnica. Restano esclusi distribuzione dell’offset, temperatura e protezione degli ingressi.",
  "Four-quadrant multiplier with a 10 V nominal scale, finite bandwidth and output swing. No multiplier errors, temperature effects or output noise.":
      "Moltiplicatore a quattro quadranti con fattore di scala nominale di 10 V, banda ed escursione d’uscita finite. Restano esclusi errori di moltiplicazione, temperatura e rumore d’uscita.",
  "Current-mode VCA; terminate each output at a virtual ground within its compliance. Class AB gain law only; MODE, temperature, distortion and noise are not modelled.":
      "VCA in corrente. Termina ogni uscita a massa virtuale entro i limiti di tensione. Il guadagno segue la legge in classe AB. Restano esclusi MODE, temperatura, distorsione e rumore.",
  "Bias-controlled transconductance with a current limit and nominal bandwidth. Offsets, temperature effects and detailed bias and diode characteristics are omitted.":
      "Transconduttanza controllata dalla corrente di polarizzazione, con limite di corrente e banda nominale. Restano esclusi offset, temperatura e dettagli di polarizzazione e dei diodi.",
  "Bias-controlled transconductance with a current limit and nominal bandwidth. Offsets, temperature effects and detailed bias and diode characteristics are omitted. The separate linearizing diode ports are omitted.":
      "Transconduttanza controllata dalla corrente di polarizzazione, con limite di corrente e banda nominale. Restano esclusi offset, temperatura e ingressi dei diodi di linearizzazione.",
  "Full-wave averaging, external envelope capacitor and a linear current gain cell. Trim, noise, recovery from overload and op-amp frequency response are omitted.":
      "Raddrizzamento a onda intera, condensatore d’inviluppo esterno e cella di guadagno lineare in corrente. Restano esclusi taratura, rumore, recupero dal sovraccarico e risposta in frequenza dell’operazionale.",
  "Continuous-time small-signal delay at the clock frequency set in the inspector. Connect the rated supply and use external filtering. Clock and gate-bias pins do not drive the delay. Clock feedthrough, bias transfer, modulation, distortion and noise are omitted.":
      "Ritardo a tempo continuo per piccoli segnali alla frequenza di clock impostata nell’ispettore. Collega l’alimentazione nominale e usa filtri esterni. Il modello usa la frequenza impostata al posto di CP1, CP2 e VGG. Restano esclusi passaggio del clock, trasferimento della polarizzazione, modulazione, distorsione e rumore.",
  "Nominal fixed delay in milliseconds from LPF1IN to LPF2OUT. Use external filters. Internal op-amps, clock and power-on behaviour, VCO modulation, quantization, distortion and noise are omitted.":
      "Ritardo fisso nominale in millisecondi da LPF1IN a LPF2OUT. Usa filtri esterni. Restano esclusi operazionali interni, clock, accensione, modulazione del VCO, quantizzazione, distorsione e rumore.",
  "External excitation only. Apply a rail-to-rail waveform to pin 7; CP1 and CP2 are complementary at half its frequency. Leave the external RC oscillator pins open. VGG follows the supply. Timing skew and dynamic supply current are omitted.":
      "Eccitazione esterna. Applica al pin 7 un segnale tra le tensioni di alimentazione. CP1 e CP2 sono complementari a metà frequenza. Lascia aperti i pin della rete RC. VGG segue l’alimentazione. Restano esclusi lo sfasamento residuo e la corrente dinamica.",
  "External RA, RB and timing capacitor set frequency and duty cycle. Square requires a pull-up. Triangle and sine are reduced waveforms; distortion trim, temperature effects and noise are omitted.":
      "RA, RB e il condensatore esterno determinano frequenza e ciclo utile. L’uscita quadra richiede un pull-up. Le uscite triangolare e sinusoidale sono approssimate. Restano esclusi taratura della distorsione, temperatura e rumore.",
  "RC timing, control voltage, reset and discharge with nominal output loading. Supply spikes, temperature effects and timing tolerance are omitted.":
      "Temporizzazione RC, tensione di controllo, reset e scarica con carico d’uscita nominale. Restano esclusi picchi di alimentazione, temperatura e tolleranza dei tempi.",
  "Dual transconductance amplifier: output current = Iabc x tanh(v / 52 mV). The linearizing diodes, input current and bandwidth are not modelled.":
      "Doppio amplificatore a transconduttanza. La corrente d’uscita è Iabc × tanh(v / 52 mV). Restano esclusi diodi di linearizzazione, corrente d’ingresso e banda.",
  "Current-in, current-out VCA with 6.1 mV/dB control. Noise, symmetry trim, distortion and changes with temperature are omitted.":
      "VCA con ingresso e uscita in corrente e controllo di 6,1 mV/dB. Restano esclusi rumore, taratura della simmetria, distorsione ed effetti della temperatura.",
  "Averaged stereo Class-D bridge output with mute and shutdown. Simulates audio-band differential gain and loaded swing. Switching ripple, EMI and protection behaviour are omitted.":
      "Modello medio dell’uscita stereo a ponte in classe D con mute e spegnimento. Simula guadagno differenziale in banda audio ed escursione sotto carico. Restano esclusi residui della commutazione, EMI e protezioni.",
  "LM386N-1. The network between GAIN1 and GAIN8 controls gain. Output swing and drive are reduced models at the datasheet test load. Crossover distortion, stability with reactive loads, safe operating area, heat and protection behaviour are omitted.":
      "LM386N-1. La rete tra GAIN1 e GAIN8 determina il guadagno. Escursione e corrente d’uscita sono approssimate al carico di prova della scheda tecnica. Restano esclusi distorsione d’incrocio, stabilità con carichi reattivi, area operativa sicura, effetti termici e protezioni.",
  "LM380N with fixed gain and midrail bypass. Output swing and drive are reduced models at the datasheet test load. Crossover distortion, stability with reactive loads, safe operating area, heat and protection behaviour are omitted.":
      "LM380N con guadagno fisso e bypass a metà alimentazione. Escursione e corrente d’uscita sono approssimate al carico di prova della scheda tecnica. Restano esclusi distorsione d’incrocio, stabilità con carichi reattivi, area operativa sicura, effetti termici e protezioni.",
  "External feedback sets the voltage gain. Output swing and drive are reduced models at the datasheet test load. Crossover distortion, stability with reactive loads, safe operating area, heat and protection behaviour are omitted.":
      "La retroazione esterna determina il guadagno in tensione. Escursione e corrente d’uscita sono approssimate al carico di prova della scheda tecnica. Restano esclusi distorsione d’incrocio, stabilità con carichi reattivi, area operativa sicura, effetti termici e protezioni.",
  "External feedback and current-controlled mute. Output swing and drive are reduced models at the datasheet test load. Crossover distortion, stability with reactive loads, safe operating area, heat and protection behaviour are omitted.":
      "Retroazione esterna e mute controllato in corrente. Escursione e corrente d’uscita sono approssimate al carico di prova della scheda tecnica. Restano esclusi distorsione d’incrocio, stabilità con carichi reattivi, area operativa sicura, effetti termici e protezioni.",
  "Class-AB bridge output with fixed differential gain. Output swing and drive are reduced models at the datasheet test load. Crossover distortion, stability with reactive loads, safe operating area, heat and protection behaviour are omitted.":
      "Uscita a ponte in classe AB con guadagno differenziale fisso. Escursione e corrente d’uscita sono approssimate al carico di prova della scheda tecnica. Restano esclusi distorsione d’incrocio, stabilità con carichi reattivi, area operativa sicura, effetti termici e protezioni.",
  "16-pin stereo model at 6 V. Bridge-mode behaviour is omitted. Output swing and drive are reduced models at the datasheet test load. Crossover distortion, stability with reactive loads, safe operating area, heat and protection behaviour are omitted.":
      "Modello stereo a 16 pin, con alimentazione di 6 V. La configurazione a ponte resta esclusa. Escursione e corrente d’uscita sono approssimate al carico di prova della scheda tecnica. Restano esclusi distorsione d’incrocio, stabilità con carichi reattivi, area operativa sicura, effetti termici e protezioni.",
  "External feedback and AC-coupled input. The model is quasi-static. Output swing and drive are reduced models at the datasheet test load. Crossover distortion, stability with reactive loads, safe operating area, heat and protection behaviour are omitted.":
      "Retroazione esterna e ingresso accoppiato in alternata. Modello quasi statico. Escursione e corrente d’uscita sono approssimate al carico di prova della scheda tecnica. Restano esclusi distorsione d’incrocio, stabilità con carichi reattivi, area operativa sicura, effetti termici e protezioni.",
  "Single-device audio model with external feedback, mute and standby thresholds. Bootstrap, clip reporting, parallel mode and frequency response are omitted. Output swing and drive are reduced models at the datasheet test load. Crossover distortion, stability with reactive loads, safe operating area, heat and protection behaviour are omitted.":
      "Modello del singolo amplificatore con retroazione esterna, mute e standby. Restano esclusi bootstrap, segnalazione del clipping, funzionamento in parallelo e risposta in frequenza. Escursione e corrente d’uscita sono approssimate al carico di prova della scheda tecnica. Restano esclusi distorsione d’incrocio, stabilità con carichi reattivi, area operativa sicura, effetti termici e protezioni.",
  "External feedback sets the voltage gain. Output swing and drive are reduced models at the datasheet test load. Crossover distortion, stability with reactive loads, safe operating area, heat and protection behaviour are omitted. The model is quasi-static; bandwidth and slew are omitted.":
      "La retroazione esterna determina il guadagno in tensione. Escursione e corrente d’uscita sono approssimate al carico di prova della scheda tecnica. Restano esclusi distorsione d’incrocio, stabilità con carichi reattivi, area operativa sicura, effetti termici e protezioni. Nel modello quasi statico restano escluse banda e velocità di variazione.",
  "support for its 20 terminals and RMS detector":
      "il supporto dei 20 terminali e del rilevatore RMS",
  "support for its 28 terminals and power-stage model":
      "il supporto dei 28 terminali e un modello dello stadio di potenza",
  "support for its 32 terminals and power-stage model":
      "il supporto dei 32 terminali e un modello dello stadio di potenza",
  "support for its 44 terminals and power-stage model":
      "il supporto dei 44 terminali e un modello dello stadio di potenza",
  "a verified package pinout for this exact device":
      "una piedinatura verificata per questo esatto componente",
  "verified external clock division and VGG data":
      "dati verificati per la divisione del clock esterno e per VGG",
  'built-in model, not validated against a real part':
      'Modello incluso, non validato su un componente reale',
  'library card, not validated against a real part':
      'Scheda di simulazione della libreria, non validata su un componente reale',
  'model from library numbers, not validated against a real part':
      'Modello ricavato dai dati della libreria, non validato su un componente reale',
  'model derived from datasheet typicals, not validated against a real part':
      'Modello ricavato dai valori tipici della scheda tecnica, non validato su un componente reale',
  'model derived from the record and the values you entered, not validated against a real part':
      'Modello ricavato dalla scheda e dai valori inseriti, non validato su un componente reale',
  'model derived from the numbers you entered, not validated against a real part':
      'Modello ricavato dai valori inseriti, non validato su un componente reale',
  'generic model: this component has no simulation card':
      'Modello generico: il componente non ha una scheda di simulazione',
  'the values of the part': 'Valori del componente',
  'value': 'induttanza primaria',
  'turns_ratio': 'rapporto di spire',
  'primary_ohms': 'resistenza del primario',
  'secondary_ohms': 'resistenza del secondario',
  'Enter known values at the documented test conditions.':
      'Inserisci valori noti alle condizioni di prova documentate.',
  'This part uses its saved model. Link the record again to use its values.':
      'Il componente usa il modello salvato. Collega di nuovo la scheda per applicarne i valori.',
  'noise': 'rumore',
  'supply': 'corrente di alimentazione',
  'ohms': 'impedenza di uscita',
  'limit': 'limite di corrente di uscita',
  'load': 'carico di prova',
  'Link values require a library record':
      'Per inserire valori serve una scheda di libreria',
  'vf': 'Tensione diretta VF (V)',
  'if_A': 'Corrente diretta IF (A)',
  'breakdown_voltage': 'Tensione di rottura inversa (V)',
  'breakdown_current': 'Corrente di prova inversa (A)',
  'hfe': 'Guadagno in corrente hFE',
  'hfe_current': 'Corrente di collettore per hFE (A)',
  'hfe_vce': 'Modulo di VCE per hFE (V)',
  'vbe': 'Modulo di VBE in regione attiva (V)',
  'vbe_current': 'Corrente di collettore per VBE (A)',
  'vbe_vce': 'Modulo di VCE per VBE (V)',
  'idss': 'Corrente IDSS a VGS = 0 (A)',
  'vgs_off': 'Modulo di VGS di interdizione (V)',
  'cutoff_current': 'Corrente di drain all’interdizione (A)',
  'vgs_th': 'Modulo della soglia VGS alla corrente di prova (V)',
  'output_headroom_high': 'Margine di uscita dal rail positivo (V)',
  'output_headroom_low': 'Margine di uscita dal rail negativo (V)',
  'open_loop_gain': 'Guadagno ad anello aperto (V/V)',
  'gbw': 'Prodotto guadagno-banda (Hz)',
  'slew_rate': 'Slew rate (V/s)',
  'gfs': 'Transconduttanza (S)',
  'gfs_current': 'Corrente di drain per la transconduttanza (A)',
  'threshold_current': 'Corrente di drain per la soglia (A)',
  'vds': 'Modulo di VDS (V)',
  'a model for the complete dual diode':
      'un modello per il doppio diodo completo',
  'a model for the Darlington topology':
      'un modello per la topologia Darlington',
  'a powered current-feedback amplifier model':
      'un modello alimentato per amplificatori a retroazione di corrente',
  'a supported fit to its operating points':
      'un modello compatibile con i punti di lavoro',
  'a supported transistor polarity': 'una polarità del transistor supportata',
  'a figure out of range': 'un valore entro l’intervallo supportato',
  'headroom uses the guaranteed output swing at the stated supply':
      'Il margine usa l’escursione di uscita garantita all’alimentazione indicata',
  'reverse leakage and recovery waveform':
      'corrente inversa e forma d’onda del recupero',
  'forward voltage': 'tensione diretta',
  'avalanche': 'valanga',
  'base-emitter saturation voltage': 'tensione di saturazione base-emettitore',
  'collector-emitter saturation voltage':
      'tensione di saturazione collettore-emettitore',
  'gate leakage and breakdown': 'corrente di dispersione e rottura del gate',
  'body effect, breakdown and switching times':
      'effetto body, rottura e tempi di commutazione',
  'input offset and bias current':
      'offset e corrente di polarizzazione in ingresso',
  'input common-mode range': 'intervallo di modo comune in ingresso',
  'distortion and 1/f noise': 'distorsione e rumore 1/f',
  'Linear coupled-inductor transformer. Core saturation, hysteresis and core losses are not simulated':
      'Trasformatore lineare a induttori accoppiati. La simulazione non include saturazione, isteresi e perdite del nucleo',
  'Compare two results of the same analysis and probe':
      'Confronta due risultati della stessa analisi sullo stesso nodo',
  'Expected a finished job': 'Serve un job terminato',
  'Project name already used': 'Nome di progetto già usato',
  'The folder of a project is chosen in the editor':
      'La cartella di un progetto si sceglie nell’app',
  'Expected the full path of a folder':
      'Serve il percorso completo di una cartella',
  'File already exists in that folder. Confirm to replace it':
      'Nella cartella esiste già questo file: conferma per sostituirlo',
  'That net exists. Use connect_terminals to join it':
      'Quel nodo esiste già. Per unirlo usa connect_terminals',
  'That terminal is not connected to anything':
      'Quel terminale non è collegato a nulla',
  'This record can only be consulted: it lacks a verified model in this program':
      'Questa scheda si può solo consultare: il programma non dispone di un modello verificato',
  'This record can only be consulted: it lacks a screen-grid model for the fitted plate curves':
      'Questa scheda si può solo consultare: manca un modello della griglia schermo per le curve anodiche interpolate',
  'a screen-grid model for the fitted plate curves':
      'un modello della griglia schermo per le curve anodiche interpolate',
  'a verified model in this program': 'un modello verificato nel programma',
  'The file does not hold exactly one model of that name':
      'Il file non contiene un solo modello con quel nome',
  'The two results do not overlap': 'I due risultati non si sovrappongono',
  'These results have no comparable rows':
      'Questi risultati non hanno righe confrontabili',
  'Unknown component definition': 'Definizione di componente sconosciuta',
  'Unknown parameter. Terminals are changed with connect and disconnect':
      'Parametro sconosciuto. I terminali si cambiano con connect e disconnect',
  'Use add_ground for ground': 'Per la massa usa add_ground',
  'Revision conflict. Refresh and retry':
      'Conflitto di revisione: il progetto è cambiato. Riprova.',
  'External access is read-only': 'L’accesso esterno è in sola lettura',
  'ngspice unavailable': 'ngspice non disponibile',
  'All simulation slots busy': 'Troppe simulazioni in corso: attendi o annulla',
  'Simulation cancelled': 'Simulazione annullata',
  'cancelled': 'Annullato',
  'done': 'Completato',
  'running': 'In corso',
  'failed': 'Non riuscito',
  'Unknown or expired job': 'Simulazione sconosciuta o scaduta',
  'Unknown project': 'Progetto sconosciuto',
  'Unknown revision': 'Revisione sconosciuta',
  'Unknown component': 'Componente sconosciuto',
  'Unknown example': 'Esempio sconosciuto',
  'Unknown net': 'Rete sconosciuta',
  'Expected the text of a model file': 'Serve il testo di un file di modelli',
  'Model file exceeds 1 MB': 'Il file di modelli supera 1 MB',
  'No .model or .subckt in this file':
      'In questo file non ci sono blocchi .model o .subckt',
  'Only subcircuits with three terminals are supported':
      'Sono ammessi solo sottocircuiti a tre terminali',
  'Unreadable .model line': 'Riga .model non leggibile',
  'Subcircuit without .ends': 'Sottocircuito senza .ends',
  'Choose oversampling 2, 4 or 8': 'Scegli un sovracampionamento di 2, 4 o 8',
  'Too many samples at this oversampling. Shorten the WAV segment':
      'Troppi campioni con questo sovracampionamento. Accorcia il tratto di WAV',
  'Choose an output rate from the list':
      'Scegli una frequenza d’uscita dall’elenco',
  'Use a source resistance from 0 to 10 Mohm':
      'Usa una resistenza di sorgente da 0 a 10 MΩ',
  'Reserved net wav_source': 'Il nome di nodo wav_source è riservato',
  'Project name already used. Confirm to replace the saved copy':
      'Nome già usato: conferma per sostituire la copia salvata',
  'Invalid project name. Use letters, digits, - and _, at most 48':
      'Nome non valido: usa lettere, cifre, trattino e trattino basso, al massimo 48',
  'Invalid component value': 'Valore del componente non valido',
  'Component values must be positive':
      'I valori dei componenti devono essere positivi',
  'Value outside numerical range': 'Valore fuori dall’intervallo numerico',
  'Invalid scale or incompatible unit. M means milli. Use Meg for mega':
      'Scala o unità non valida. M significa milli: usa Meg per mega.',
  'Expected a number with optional SPICE scale and SI unit':
      'Serve un numero, con eventuale scala SPICE e unità SI',
  'Unknown model or missing source. Use .model NAME TYPE(key=value ...) with provenance':
      'Modello sconosciuto o senza fonte. Usa .model NOME TIPO(chiave=valore …) e indica la provenienza',
  'This part does not accept a model':
      'Questo componente non accetta un modello',
  'Empty model': 'Modello vuoto',
  'Circuit has no stimulus source':
      'Il circuito non ha una sorgente di segnale',
  'Select a circuit with a voltage source first':
      'Scegli prima un circuito con un generatore di tensione',
  'Select a voltage drive source': 'Scegli un generatore di tensione',
  'Unknown voltage drive source': 'Generatore di tensione sconosciuto',
  'Choose an output node': 'Scegli un nodo di uscita',
  'Choose 2–121 input levels': 'Scegli da 2 a 121 livelli di ingresso',
  'Choose a connected voltage source':
      'Scegli un generatore di tensione collegato',
  'Choose a wider frequency range':
      'Scegli un intervallo di frequenze più ampio',
  'Choose an increasing frequency range and 2–24 frequencies':
      'Scegli un intervallo di frequenze crescente e da 2 a 24 frequenze',
  'Choose single, overlay or 3d transfer view':
      'Scegli la vista singola, sovrapposta o 3D',
  'Choose up to five distinct frequencies':
      'Scegli al massimo cinque frequenze diverse',
  'No connected voltage source': 'Nessun generatore di tensione collegato',
  'Settling limit must permit two checkpoints and at least 32 periods':
      'Il limite di assestamento deve permettere due controlli e almeno 32 periodi',
  'ngspice did not converge to the requested stop time':
      'ngspice non è arrivato al tempo richiesto',
  'Start dynamic transfer as a background job':
      'Avvia la curva di compressione come calcolo in background',
  'Expected named PNG images': 'Sono attese immagini PNG con un nome valido',
  'Too many archive members': 'Troppi file nell’archivio',
  'Project images are too large for one archive':
      'Le immagini del progetto sono troppo grandi per un solo archivio',
  'ngspice reserves the net names all, allv and alli. Rename the net':
      'ngspice riserva i nomi di rete all, allv e alli. Rinomina la rete',
  'ngspice needed a looser convergence test (0.5 %) to solve this circuit':
      'Per risolvere questo circuito ngspice ha dovuto usare un criterio di convergenza più largo (0,5 %)',
  'The DC operating point was not found directly: the run starts from an approximate one. Check the first part of the trace':
      'Il punto di lavoro non è stato trovato direttamente: l’analisi parte da un punto approssimato. Controlla la prima parte della traccia',
  'ngspice added 1 pF of stray capacitance to every node to follow the fast switching of this circuit':
      'Per seguire le commutazioni rapide di questo circuito ngspice ha aggiunto 1 pF di capacità parassita a ogni nodo',
  'Ratings were not checked: the DC operating point of this circuit takes too long to find. Check the voltage and power of every part before assembly':
      'Valori massimi non controllati: trovare il punto di lavoro di questo circuito richiede troppo tempo. Controlla tensione e potenza di ogni componente prima del montaggio',
  'Ratings were not checked: the simulator found no DC operating point. Check the voltage and power of every part before assembly':
      'I limiti dei componenti non sono stati controllati: il simulatore non trova un punto di riposo. Controlla tensione e potenza di ogni componente prima di montare',
  'Choose a component to vary': 'Scegli un componente da variare',
  'Invalid probe': 'Nodo di misura non valido',
  'harmonics go from 2 to 20': 'Le armoniche vanno da 2 a 20',
  'Add the transformer whose field reaches the loop':
      'Aggiungi il trasformatore il cui campo raggiunge l’anello',
  'A transformer overlaps the board: check its position':
      'Un trasformatore si sovrappone alla scheda: controlla la posizione',
  'A direction needs a length above zero':
      'Una direzione deve avere una lunghezza maggiore di zero',
  'Transformer field not entered: the result is for 1 µT at the stated distance':
      'Campo del trasformatore non inserito: il risultato vale per 1 µT alla distanza indicata',
  'Choose which sources are the mains supply first':
      'Prima scegli quali generatori rappresentano la rete',
  'This job has no board to apply':
      'Questo calcolo non contiene una scheda da applicare',
  'Fundamental below 1 pV': 'Fondamentale sotto 1 pV: THD non definita',
  'Tones below 1 pV': 'Toni sotto 1 pV',
  'Use 1–384 settling cycles': 'Usa da 1 a 384 cicli di assestamento',
  'Use 10 Hz to 100 kHz': 'Usa da 10 Hz a 100 kHz',
  'Use 0–100 V peak': 'Usa da 0 a 100 V di picco',
  'Use 0–100 V peak and ±500 V offset':
      'Usa da 0 a 100 V di picco e offset entro ±500 V',
  'Use integer tones 10 Hz <= f1 < f2 <= 100 kHz':
      'Usa toni interi con 10 Hz ≤ f1 < f2 ≤ 100 kHz',
  'Generate this board first, or enter the ground wires by hand':
      'Genera prima questa basetta, oppure inserisci a mano i fili di massa',
  'The signal needs a source that is not the mains':
      'Il segnale richiede un generatore diverso dalla rete',
  'Choose the ground point the output is measured from':
      'Scegli il punto di massa da cui si misura l\'uscita',
  'A chassis connection names an unknown point or chassis':
      'Un collegamento al telaio indica un punto o un telaio sconosciuto',
  'Connect the chassis under a cable to ground or earth first':
      'Collega prima a massa o a terra il telaio sotto il cavo',
  'The hum had not settled: slow supply filters need a longer simulation':
      'Il ronzio non si era ancora stabilizzato: i filtri lenti richiedono una simulazione più lunga',
  'Use one grounded voltage input and RLC only, ≤5 nodes and ≤8 parts':
      'H(s) richiede un solo generatore riferito a massa e soli R, L, C: al massimo 5 nodi e 8 componenti',
  'No falling cutoff in the selected frequency sweep':
      'Nessun taglio in discesa nell’intervallo scelto',
  'Expected mono or stereo WAV, 8–192 kHz':
      'Serve un WAV mono o stereo, da 8 a 192 kHz',
  'WAV exceeds the 5 MB limit or is empty':
      'WAV vuoto o oltre il limite di 5 MB',
  'WAV exceeds the 5 MB limit': 'WAV oltre il limite di 5 MB',
  'Invalid WAV source': 'WAV non valido',
  'Invalid WAV range': 'Intervallo WAV non valido',
  'No attached WAV source': 'Nessun WAV allegato',
  'Provide a WAV source': 'Serve un WAV',
  'Missing WAV source. Import its complete ZIP archive or attach it again':
      'WAV mancante. Importa l’archivio ZIP completo o allegalo di nuovo.',
  'Invalid TAPE archive': 'Archivio TAPE non valido',
  'Archive hash mismatch':
      'L’archivio non corrisponde alla sua somma di controllo',
  'Archive too large': 'Archivio troppo grande',
  'Create a board first': 'Crea prima una basetta',
  'Place parts before cutting the board':
      'Posiziona i componenti prima di tagliare la basetta',
  'The board already has the proposed size':
      'La basetta ha già le dimensioni proposte',
  'Cut proposal out of date. Ask for a new one':
      'Proposta di taglio superata: calcolane una nuova',
  'The cut would change a connection. Nothing was modified':
      'Il taglio cambierebbe un collegamento. Nulla è stato modificato',
  'Confirm the board cut': 'Conferma il taglio della basetta',
  'A breadboard is never cut. Choose a compatible size instead':
      'Una breadboard non si taglia mai: scegli un formato compatibile',
  'No cut to export. Place parts on a perfboard or stripboard first':
      'Nessun taglio da esportare: posiziona prima i componenti su millefori o basetta a piste',
  'Cut must lie between adjacent holes on one strip':
      'Il taglio deve stare tra due fori vicini della stessa pista',
  'Expected two distinct board holes': 'Servono due fori diversi della basetta',
  'Position is locked': 'La posizione è bloccata',
  'Routing already active': 'Collegamento automatico già in corso',
  'Routing cancelled': 'Collegamento automatico annullato',
  'Routing time limit reached':
      'Tempo massimo del collegamento automatico raggiunto',
  'insufficient space': 'spazio insufficiente',
  'No solder links on a breadboard': 'Su una breadboard non si salda',
  'Unknown placement hole': 'Foro sconosciuto',
  'The jumper endpoints are already connected':
      'Le estremità del ponticello sono già collegate',
  'Empty schematic': 'Schema vuoto',
  'The local engine is not responding. Accepted changes are saved: quit and reopen TAPE Circuit Lab':
      'Il motore locale non risponde. Le modifiche accettate sono salvate: chiudi e riapri TAPE Circuit Lab.',
  'Bias taken with each mains winding at its peak: the average supply is slightly lower':
      'Punto di riposo calcolato con gli avvolgimenti di rete al picco: l’alimentazione media è un po’ più bassa',
  'Choose sine, square, triangle, note or two tones':
      'Scegli sinusoide, quadra, triangolare, nota o due sinusoidi',
  'Use 10 Hz to 20 kHz': 'Usa una frequenza da 10 Hz a 20 kHz',
  'Expected the hum settings': 'Impostazioni del ronzio non valide',
  'Component noise needs a voltage source: it is not in this trace':
      'Il rumore dei componenti richiede un generatore di tensione: in questa traccia non c’è',
  'Set the signal amplitude': 'Imposta l’ampiezza del segnale',
  'Set the signal amplitude: the disturbances are compared with it':
      'Imposta l’ampiezza del segnale: i disturbi si confrontano con quella',
  'Use a signal amplitude from 0 to 1000':
      'L’ampiezza del segnale va da 0 a 1000',
  'Use a signal frequency from 1 Hz to 1 MHz':
      'La frequenza del segnale va da 1 Hz a 1 MHz',
  'The signal had not settled: harmonics are approximate':
      'Il segnale non si era ancora stabilizzato: le armoniche sono approssimate',
  'Hz → dBV, noise in 1 Hz bands': 'Hz → dBV, rumore in bande di 1 Hz',
  'Signal at the output V rms': 'Segnale in uscita, V rms',
  'Noise in the audio band V rms': 'Rumore nella banda audio, V rms',
  'Hum V rms': 'Ronzio, V rms',
  'Harmonics V rms': 'Armoniche, V rms',
  'Signal to noise dB': 'Segnale su rumore, dB',
  'Signal to noise and hum dB': 'Segnale su rumore e ronzio, dB',
  'Signal to everything else dB': 'Segnale su tutto il resto, dB',
  'Noise referred to the input V rms': 'Rumore riportato all’ingresso, V rms',
  'Integrated noise V rms': 'Rumore integrato, V rms',
  'Mean': 'Valore medio',
  'Peak to peak': 'Picco-picco',
  'Maximum rise rate per s': 'Massima rapidità di salita, al s',
  'Maximum fall rate per s': 'Massima rapidità di discesa, al s',
  'Transition 10–90 % s': 'Transizione 10–90 %, s',
  'Overshoot %': 'Sovraelongazione %',
  'Time within 1 % of the maximum %': 'Tempo entro l’1 % dal massimo %',
  'Time within 1 % of the minimum %': 'Tempo entro l’1 % dal minimo %',
  'Curve families support ac, dc and tran':
      'Le famiglie di curve supportano risposta in frequenza, sweep in continua e transitorio',
  'Enter 2–12 values or models': 'Inserisci da 2 a 12 valori o modelli',
  'Enter 1–12 control values': 'Inserisci da 1 a 12 valori di controllo',
  'Enter low and high voltage bounds':
      'Inserisci un limite inferiore e uno superiore di tensione',
  'Choose a diode, transistor or triode':
      'Scegli un diodo, un transistor o un triodo',
  'The event must start and end before the stop time':
      'L’evento deve iniziare e finire prima del tempo finale',
  'Enter 2–1000 time and voltage pairs':
      'Inserisci da 2 a 1000 coppie di tempo e tensione',
  'Times must increase from zero and voltages must be finite':
      'I tempi devono crescere da zero e le tensioni devono essere finite',
  'Use 2–100 harmonics': 'Usa da 2 a 100 armoniche',
  'The band must reach from the second harmonic up to 256 times the tone':
      'La banda deve andare dalla seconda armonica a 256 volte la frequenza del tono',
  'Lower half-power vs peak Hz': 'Metà potenza inferiore rispetto al picco, Hz',
  'Upper half-power vs peak Hz': 'Metà potenza superiore rispetto al picco, Hz',
  'Half-power bandwidth Hz': 'Banda a metà potenza, Hz',
  'Ideal controlled source output power; input and supply behavior are not modelled':
      'Potenza di uscita di un generatore controllato ideale: ingresso e alimentazione non sono modellati',
  'Generic behavioral amplifier; not a vendor power model':
      'Amplificatore comportamentale generico, non un modello di potenza del produttore',
  'Connector has no internal conducting model':
      'Il connettore non ha un modello di conduzione interno',
  'drive port': 'porta di ingresso',
  'Trial → V': 'Prova → V',
  'Component → relative sensitivity': 'Componente → sensibilità relativa',
  'Hz (log shifted by one bin) → V peak':
      'Hz (log spostato di un intervallo) → V picco',
  'Hz (log shifted by one bin) → V² rms':
      'Hz (log spostato di un intervallo) → V² efficaci',
  'Drift between cycles': 'Deriva tra cicli',
  'Peak V': 'Picco, V',
  'DC component V': 'Componente continua, V',
  'Average supplied power W': 'Potenza media fornita, W',
  'Average absorbed power W': 'Potenza media assorbita, W',
  'Peak supplied power W': 'Picco di potenza fornita, W',
  'Supplied energy J': 'Energia fornita, J',
  'Power balance error W': 'Errore di bilancio, W',
  'Output RMS voltage V': 'Tensione efficace in uscita, V',
  'Output peak voltage V': 'Tensione di picco in uscita, V',
  'Crest factor': 'Fattore di cresta',
  'Efficiency (output / supplied)': 'Rendimento (uscita / fornita)',
  'Ideal battery life in hours': 'Durata ideale della batteria in ore',
  'Smallest margin to the limits V': 'Margine minimo dai limiti, V',
  'RMS V': 'Valore efficace, V',
  'RMS A': 'Valore efficace, A',
  'Largest value': 'Valore massimo',
  'At horizontal position': 'Alla posizione orizzontale',
  'Hazard: tube circuit. Anode supplies are usually high enough to kill':
      'Pericolo: circuito a valvole. Le tensioni anodiche di solito sono letali',
  'Hazard: mains-powered circuit. Use a certified isolated supply, a fuse and protective earth':
      'Pericolo: circuito alimentato dalla rete. Servono isolamento certificato, fusibile e terra di protezione',
  'Hazard: solder only, on a board rated for these voltages and currents. Common perfboard and stripboard are not rated: the layout shown is for study':
      'Pericolo: solo saldatura, su una scheda adatta a queste tensioni e correnti. Millefori e basette a piste comuni non lo sono: la disposizione mostrata è di studio',
  'Hazard: on a turret board, check insulation, clearances, wire ratings and the chassis earth against the applicable standard. This layout is not a safety certification':
      'Pericolo: su una scheda a torrette verifica isolamento, distanze, tensione dei fili e terra del telaio secondo la norma applicabile. Questa disposizione non certifica la sicurezza',
  'Turret spacing not checked: enter the minimum distance in the board options, taken from the applicable standard':
      'Distanza tra torrette non controllata: inserisci la distanza minima nelle opzioni della scheda, presa dalla norma applicabile',
  'The spacing check covers turret edges only: measure wires, leads, part bodies and the chassis yourself':
      'Il controllo della distanza riguarda solo i bordi delle torrette: misura tu fili, terminali, corpi dei componenti e telaio',
  'Part ratings could not be matched to this circuit: its simulation did not finish. Choose documented parts by hand':
      'Valori nominali dei componenti non confrontati con il circuito: la simulazione non è arrivata alla fine. Scegli a mano componenti documentati',
  'Turret diameter must be smaller than the pitch':
      'Il diametro delle torrette deve essere minore della loro distanza',
  'A turret board has no tracks: connect turrets with wires':
      'Una scheda a torrette non ha piste: collega le torrette con fili',
  'A turret board is made to size: use its drilling template':
      'Una scheda a torrette si costruisce su misura: usa la sua dima di foratura',
  'Chassis wires do not rotate. Drag a wire end to another turret':
      'I fili verso il telaio non si ruotano. Trascina un’estremità su un’altra torretta',
  'Choose a turret board first': 'Scegli prima una scheda a torrette',
  'Breadboard excluded for dangerous voltages. Solder on a board rated for the voltage and current of the circuit':
      'Breadboard esclusa per tensioni pericolose. Si salda su una scheda adatta alla tensione e alla corrente del circuito',
  'Verify the actual specimen, transient stress, insulation and thermal derating before assembly':
      'Prima del montaggio verifica il componente reale, i transitori, l’isolamento e il derating termico',
  'A breadboard has no copper side to draw':
      'Una breadboard non ha un lato rame da disegnare',
  'AC metric frequency must be within 1 µHz–1 THz':
      'La frequenza della misura AC deve essere tra 1 µHz e 1 THz',
  'Adaptive output exceeds 1000000 voltage samples':
      'La simulazione produce più di 1.000.000 di campioni: riduci durata o nodi',
  'Analysis settings exceed size limit':
      'Le impostazioni di analisi superano la dimensione massima',
  'Archive expanded size exceeds limit':
      'L’archivio estratto supera la dimensione massima',
  'Archive member too large': 'Un file dell’archivio è troppo grande',
  'Archive results support op, ac and tran':
      'L’archivio accetta solo risultati OP, AC e transitori',
  'Attach audio through the audio source workflow':
      'Aggiungi l’audio dal Laboratorio segnali',
  'Audio data without attachment':
      'L’archivio contiene audio senza il relativo collegamento',
  'Board definition and stored geometry disagree':
      'La definizione della basetta non corrisponde alla geometria salvata',
  'Breadboard presets are 170, 400 and 830 points':
      'I formati breadboard sono 170, 400 e 830 punti',
  'Cancelled': 'Annullato',
  'Choose 1–16 distinct transient voltage probes':
      'Scegli da 1 a 16 nodi diversi da misurare',
  'Choose 1–20 component tolerances':
      'Scegli da 1 a 20 tolleranze di componenti',
  'Choose 1–20 distinct component references':
      'Scegli da 1 a 20 componenti diversi',
  'Choose PDF for multipage output': 'Per più pagine scegli il formato PDF',
  'Choose a discharging voltage supply and positive capacity':
      'Scegli un’alimentazione che eroga corrente e una capacità positiva',
  'Choose a resistive load and positive net input power':
      'Scegli un carico resistivo e una potenza d’ingresso netta positiva',
  'Choose amplitude or power spectrum':
      'Scegli lo spettro di ampiezza o di potenza',
  'Choose hann, blackman, flattop or rectangular window':
      'Scegli una finestra Hann, Blackman, flat-top o rettangolare',
  'Choose known components to vary': 'Scegli componenti presenti nel circuito',
  'Choose metric op, ac_gain or cutoff_hz':
      'Scegli come misura punto di lavoro, guadagno AC o frequenza di taglio',
  'Curves were not solved on the same points':
      'Le curve non sono state calcolate sugli stessi punti',
  'Drawing too large for PNG': 'Il disegno è troppo grande per il formato PNG',
  'Enter finite control values': 'Inserisci valori di controllo validi',
  'Expected .subckt name pin1 pin2 pin3 and 1–64 elements':
      'Serve «.subckt nome pin1 pin2 pin3» con 1–64 elementi',
  'Expected a fractional tolerance between 0 and 1':
      'La tolleranza deve essere una frazione tra 0 e 1',
  'Expected at least 16 finite WAV samples within ±1':
      'Servono almeno 16 campioni WAV validi entro ±1',
  'Expected at most six probe panels':
      'Puoi aprire al massimo sei riquadri di misura',
  'Expected circuit.json': 'Nell’archivio manca circuit.json',
  'Expected finite amplitude and DC offset':
      'Inserisci ampiezza e offset continuo validi',
  'Expected fractional tolerance between 0 and 1':
      'La tolleranza deve essere una frazione tra 0 e 1',
  'Expected increasing range and 2–5001 points':
      'Serve un intervallo crescente con 2–5001 punti',
  'Expected integer random seed':
      'Il seme casuale deve essere un numero intero',
  'Expected linear or log frequency scale':
      'La scala delle frequenze deve essere lineare o logaritmica',
  'Expected linear, log or reverse-log':
      'La curva deve essere lineare, logaritmica o antilogaritmica',
  'Expected mutable component fields':
      'Questi campi del componente non si possono modificare',
  'Expected one operating point':
      'Il risultato non contiene un solo punto di lavoro',
  'Expected step, sine, square, triangle, pulse, ramp or points waveform':
      'Scegli una forma d’onda a gradino, sinusoide, quadra, triangolare, impulso, rampa o per punti',
  'Export folder not configured': 'Cartella di esportazione non impostata',
  'External access is off. Turn it on in TAPE Circuit Lab: External access, in the top bar':
      'L’accesso esterno è spento. Attivalo da «Accesso esterno» nella barra in alto',
  'Area names must be different': 'Le aree devono avere nomi diversi',
  'A new area needs parts, or x, y, width and height':
      'Una nuova area richiede dei componenti, oppure x, y, larghezza e altezza',
  'Unknown area': 'Area sconosciuta',
  'working must be true or false': 'working deve essere vero o falso',
  'External access mode must be read or edit':
      'L’accesso esterno può essere in lettura o in modifica',
  'Frequency step below floating-point resolution':
      'Il passo in frequenza è troppo piccolo per essere calcolato',
  'Group delay needs increasing frequencies':
      'Il ritardo di gruppo richiede frequenze crescenti',
  'Group delay undefined at a numerical transfer null':
      'Il ritardo di gruppo non è definito dove la risposta si annulla',
  'Incomplete DC sweep': 'Sweep in continua incompleto',
  'Incomplete archive manifest': 'L’elenco dell’archivio è incompleto',
  'Incomplete frequency sweep': 'Sweep in frequenza incompleto',
  'Incomplete linear frequency sweep': 'Sweep lineare in frequenza incompleto',
  'Incomplete or unordered transient':
      'Analisi transitoria incompleta o non ordinata',
  'Incomplete output impedance sweep':
      'Sweep dell’impedenza d’uscita incompleto',
  'Incomplete power transient': 'Analisi transitoria della potenza incompleta',
  'Incomplete transient': 'Analisi transitoria incompleta',
  'Inconsistent WAV attachment': 'Il file WAV allegato non è coerente',
  'Instrumented operating point differs from original solve':
      'Il punto di lavoro con gli strumenti di misura non coincide con quello originale',
  'Insufficient samples for the requested harmonics':
      'Campioni insufficienti per le armoniche richieste',
  'Invalid analysis': 'Analisi non valida',
  'Invalid analysis name': 'Nome di analisi non valido',
  'Invalid assembly index': 'Passo di montaggio non valido',
  'Invalid edge list': 'Elenco dei lati non valido',
  'Invalid external access file. Nothing sent':
      'File dell’accesso esterno non valido. Nessun dato inviato',
  'Invalid file name': 'Nome del file non valido',
  'Invalid highlighted holes': 'Fori evidenziati non validi',
  'Invalid input channel': 'Canale d’ingresso non valido',
  'Invalid input node': 'Nodo d’ingresso non valido',
  'Invalid internal node': 'Nodo interno non valido',
  'Invalid model parameter': 'Parametro del modello non valido',
  'Invalid net or terminal': 'Nodo o terminale non valido',
  'Invalid ngspice output': 'Risposta di ngspice non valida',
  'Invalid routing weight': 'Peso del collegamento automatico non valido',
  'Invalid strip direction': 'Direzione delle piste non valida',
  'Invalid subcircuit names': 'Nomi del sottocircuito non validi',
  'Invalid subcircuit pins or terminator':
      'Piedini o riga finale del sottocircuito non validi',
  'Invalid subcircuit value (use SI decimal or exponent)':
      'Valore del sottocircuito non valido (usa un numero decimale o esponenziale in unità SI)',
  'Maximum 100 trials': 'Al massimo 100 prove',
  'Mismatched board type': 'Il tipo di basetta non corrisponde',
  'Missing archive manifest': 'Nell’archivio manca l’elenco dei file',
  'Missing or duplicate component': 'Componente mancante o duplicato',
  'Missing or inconsistent archive WAV':
      'Il WAV dell’archivio manca o non è coerente',
  'Missing source': 'Manca un generatore',
  'No nonzero starting gain for falling cutoff':
      'Il guadagno iniziale è nullo: la frequenza di taglio non si può calcolare',
  'No routing operation for this revision':
      'Nessun collegamento automatico in corso per questa revisione',
  'Non-finite package geometry': 'Geometria del contenitore non valida',
  'Occupied area estimate is only available for cuttable boards':
      'L’area occupata si calcola solo per basette che si possono tagliare',
  'Occupied area estimate requires a single board':
      'L’area occupata si calcola su una sola basetta',
  'Only unique R, L, C and E elements accepted':
      'Sono ammessi solo elementi R, L, C ed E con nomi diversi',
  'Operating point details must be true or false':
      'L’opzione dei dettagli del punto di lavoro non è valida',
  'Pitch must be 0.5–10 mm': 'Il passo deve essere tra 0,5 e 10 mm',
  'Potentiometer position must be within 0..1':
      'La posizione del potenziometro deve essere tra 0 e 1',
  'Primary probe must be among transient probes':
      'Il nodo principale deve essere tra quelli misurati',
  'Project exceeds portable size limit':
      'Il progetto supera la dimensione massima per l’esportazione',
  'Project too large': 'Progetto troppo grande',
  'Provide subcircuit provenance and set value to 1':
      'Indica la provenienza del sottocircuito e imposta il valore a 1',
  'Provide the imported card source instead of the previous preset source':
      'Indica la fonte del modello importato, non quella del modello precedente',
  'Relative sensitivity requires a nonzero component value':
      'La sensibilità relativa richiede un valore diverso da zero',
  'Relative sensitivity undefined for zero nominal output':
      'La sensibilità relativa non è definita con uscita nominale nulla',
  'Relative tolerance requires a nonzero nominal component value':
      'La tolleranza relativa richiede un valore diverso da zero',
  'Reserved net imd_mid': 'Il nome di nodo imd_mid è riservato',
  'Rotation must be 0, 90, 180 or 270 degrees':
      'La rotazione deve essere 0, 90, 180 o 270 gradi',
  'Sensitivity beyond finite numeric range':
      'La sensibilità supera i valori calcolabili',
  'Specify unused holes as a list of IDs':
      'Indica i fori inutilizzati come elenco di sigle',
  'Step below floating-point resolution':
      'Il passo è troppo piccolo per essere calcolato',
  'Stop after the 1 µs delay and 1 ns rising edge':
      'La durata deve superare il ritardo di 1 µs e il fronte di 1 ns',
  'Stored WAV failed integrity check':
      'Il WAV salvato non supera il controllo di integrità',
  'Symbolic solution disagrees with AC':
      'La soluzione simbolica non coincide con l’analisi AC',
  'Temperature must be within -200..500 °C':
      'La temperatura deve essere tra −200 e 500 °C',
  'Tones must be within 1024 times their common spacing':
      'I toni devono stare entro 1024 volte la loro distanza comune',
  'Too many exports with the same name':
      'Troppi file esportati con lo stesso nome',
  'Transformer secondary inductance exceeds numerical range':
      'L’induttanza del secondario supera i valori calcolabili',
  'Transient request exceeds 500000 requested voltage samples':
      'L’analisi transitoria chiede più di 500.000 campioni: riduci durata o nodi',
  'Unexpected archive member': 'L’archivio contiene un file inatteso',
  'Unexpected ngspice column count':
      'Numero di colonne inatteso nella risposta di ngspice',
  'Unexpected ngspice deck structure':
      'Struttura inattesa della netlist di ngspice',
  'Malformed ngspice transfer output': 'Risposta di ngspice non leggibile',
  'Malformed transfer samples': 'Campioni della risposta non leggibili',
  'Unexpected operating point instrumentation columns':
      'Colonne inattese nei dettagli del punto di lavoro',
  'Unknown board': 'Basetta sconosciuta',
  'Unknown board technology': 'Tipo di basetta sconosciuto',
  'Unknown component tolerance option': 'Opzione di tolleranza sconosciuta',
  'Unknown lab experiment': 'Esperimento del laboratorio sconosciuto',
  'Unknown layout kind': 'Tipo di layout sconosciuto',
  'Unknown live analysis': 'Analisi live sconosciuta',
  'Unknown occupied hole': 'Foro occupato sconosciuto',
  'Unknown unused hole': 'Foro inutilizzato sconosciuto',
  'Unsafe external access file. Left untouched':
      'File dell’accesso esterno non sicuro. Non è stato modificato',
  'Unsafe external access file. Nothing sent':
      'File dell’accesso esterno non sicuro. Nessun dato inviato',
  'Unsupported drawing layer': 'Vista del disegno non supportata',
  'Unsupported export layer': 'Vista da esportare non supportata',
  'Unsupported format': 'Formato non supportato',
  'Unsupported format for this layer':
      'Formato non supportato per questa vista',
  'Unused external terminal':
      'Il sottocircuito ha un terminale esterno inutilizzato',
  'Use 1 ps ≤ maxstep ≤ stop ≤ 10 s and stop/maxstep ≤ 100000':
      'Usa 1 ps ≤ passo massimo ≤ durata ≤ 10 s, con al massimo 100.000 passi',
  'Use 1–2000 points per decade': 'Usa da 1 a 2000 punti per decade',
  'Use 1–96 settling cycles of the tone spacing':
      'Usa da 1 a 96 cicli di assestamento',
  'Use 2–100 Monte Carlo trials': 'Usa da 2 a 100 prove Monte Carlo',
  'Use 2–20000 linear sweep points':
      'Usa da 2 a 20.000 punti nello sweep lineare',
  'Use a fractional sensitivity delta between 1e-6 and 0.1':
      'La variazione per la sensibilità deve essere tra 1e-6 e 0,1',
  'Use a range spanning 1–20000 logarithmic intervals':
      'Usa un intervallo di 1–20.000 passi logaritmici',
  'Use increasing frequencies from 1 µHz to 1 THz':
      'Usa frequenze crescenti tra 1 µHz e 1 THz',
  'Use positive frequency and at least 16 steps per cycle':
      'Usa una frequenza positiva e almeno 16 passi per ciclo',
  'WAV digest mismatch': 'Il WAV non corrisponde a quello registrato',
  'input, output and reference nodes must be distinct':
      'I nodi d’ingresso, uscita e riferimento devono essere diversi',
  'ngspice failed': 'ngspice non ha completato il calcolo',
  'non-finite operating-point voltage':
      'Tensione del punto di lavoro non valida',
  'Expected netlist text': 'Serve il testo di una netlist',
  'The first line of a SPICE netlist is its title. Add a title line above the components':
      'La prima riga di una netlist SPICE è il titolo. Aggiungi una riga di titolo sopra i componenti',
  'No supported component in the netlist':
      'La netlist non contiene componenti supportati',
  'Probe node does not exist': 'Il nodo di misura non esiste',
  'Add or choose an input source for the signal path':
      'Aggiungi o scegli una sorgente d’ingresso per il percorso del segnale',
  'No signal path from the source to this net':
      'Non c’è un percorso del segnale dalla sorgente a questo nodo',
  'Expected boolean active': 'Serve un valore sì o no',
  'Give index and total together': 'Indica insieme numero e totale dei passi',
  'index and total need a step': 'Numero e totale richiedono un passo',
  'index must be from 1 to total, and total at most 99':
      'Il numero del passo va da 1 al totale, e il totale è al massimo 99',
  'step must be a short text': 'Il passo deve essere un testo breve',
  'The circuit changed after this job: run the analysis again':
      'Il circuito è cambiato dopo questo calcolo: ripeti l’analisi',
  'There is no board yet: make one first':
      'Non c’è ancora una basetta: creane prima una',
  'This analysis has no plot for the results panel':
      'Questa analisi non ha un grafico per il pannello dei risultati',
  'Confirm intentional topology change':
      'Conferma la modifica dei collegamenti',
};
