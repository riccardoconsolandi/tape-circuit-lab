import '../l10n/app_localizations.dart';

/// Localized catalog text. The catalog stays in English for API clients; text
/// without a translation is shown as written.
String packageText(AppLocalizations l, String english) =>
    l.localeName.startsWith('it')
    ? packageItalian[english] ?? english
    : english;

/// Name shown in menus; the catalog key stays the command value.
String packageName(AppLocalizations l, Map? package, String key) =>
    package?['name'] is String ? packageText(l, package!['name']) : key;

const _pinItalian = {
  'Emitter': 'Emettitore',
  'Collector': 'Collettore',
  'Collector-case': 'Collettore (involucro)',
  'Anode': 'Anodo',
  'Cathode': 'Catodo',
  'Wiper': 'Cursore',
  'End': 'Estremo',
  'Start': 'Inizio',
  'Grid': 'Griglia',
  'Plate': 'Placca',
  'Screen': 'Schermo',
  'Suppressor': 'Soppressore',
  'HeaterTap': 'Presa filamento',
  'Heater': 'Filamento',
  'Common': 'Comune',
  'Contact': 'Contatto',
  'Throw': 'Posizione',
  'Pole': 'Polo',
  'Return': 'Ritorno',
  'Signal': 'Segnale',
  'Output': 'Uscita',
  'PrimaryDot': 'Primario •',
  'PrimaryEnd': 'Primario',
  'SecondaryDot': 'Secondario •',
  'SecondaryEnd': 'Secondario',
  'Shield': 'Schermo',
  'Hot': 'Caldo',
  'Cold': 'Freddo',
  'Plus': 'Più',
  'Minus': 'Meno',
  'Centre': 'Centrale',
  'Shell': 'Guscio',
  'Ground': 'Massa',
};

/// Catalog pin label, such as `Emitter` or `Pole1_2_Common`, for people.
String pinText(AppLocalizations l, String label) {
  final italian = l.localeName.startsWith('it');
  if (italian && _pinItalian[label] != null) return _pinItalian[label]!;
  return label
      .split('_')
      .map(
        (word) => word.replaceFirstMapped(
          RegExp(r'^[A-Za-z]{3,}'),
          (m) => italian ? _pinItalian[m[0]] ?? m[0]! : m[0]!,
        ),
      )
      .join(' ');
}

/// Readable card of a package: provenance, size, terminals, limits and notes.
/// Anything the catalog does not state is reported as unknown, never guessed.
String packageCard(AppLocalizations l, Map package) {
  String? text(String key) {
    final value = package[key];
    return value is String && value.isNotEmpty ? packageText(l, value) : null;
  }

  final body = package['body_mm'];
  final ratings = package['ratings'];
  final pins = package['pins'];
  return [
    switch (package['verification_status']) {
      'documented' => l.packageDocumented,
      'unverified' => l.packageUnverified,
      _ => l.packageTemplate,
    },
    if (package['manufacturer'] is String)
      '${package['manufacturer']} ${package['commercial_name'] ?? ''}'.trim(),
    body is List && body.isNotEmpty
        ? l.packageBody(body.join(' × '))
        : l.packageNoBody,
    if (pins is List && pins.isNotEmpty)
      '${l.packagePins}\n${pins.map((p) => '• ${p['number']}: ${pinText(l, '${p['label']}')}').join('\n')}',
    if (text('polarity') case final s?) '${l.packagePolarity}: $s',
    if (text('orientation') case final s?) '${l.packageOrientation}: $s',
    if (package['temperature_C'] case [final num low, final num high])
      l.packageTemperature('$low', '$high'),
    ratings is Map && ratings.isNotEmpty
        ? '${l.packageLimits}\n${ratings.entries.map((e) => '• ${_limit(l, e.key, e.value)}').join('\n')}'
        : l.packageNoLimits,
    ?text('notes'),
    if (package['datasheet_reference'] is String)
      '${l.packageSource}: ${package['datasheet_reference']}',
  ].join('\n\n');
}

/// One line for lists: size and limits, or that the size is not documented.
String packageSummary(AppLocalizations l, Map package) {
  final body = package['body_mm'], ratings = package['ratings'];
  return [
    body is List && body.isNotEmpty
        ? '${body.join(' × ')} mm'
        : l.packageNoBody,
    if (ratings is Map)
      for (final e in ratings.entries) _limit(l, e.key, e.value),
  ].join(' · ');
}

/// `VCEO_V: 40` reads `VCEO: 40 V`; unknown keys are shown as stored.
String _limit(AppLocalizations l, Object? key, Object? value) {
  if (key == 'audio_power_W') {
    return '${packageText(l, 'Audio power')}: $value W';
  }
  if (key == 'PD_W_at_TA25') return 'PD (TA = 25 °C): $value W';
  if (key == 'PD_W_at_TC25') return 'PD (TC = 25 °C): $value W';
  final match = RegExp(r'^(.+)_([VAW])$').firstMatch('$key');
  return match == null || value is List
      ? '$key: $value'
      : '${packageText(l, match[1]!.replaceAll('_', ' '))}: $value ${match[2]}';
}

const packageItalian = {
  'Pin order from the datasheet. Illustrative board footprint and body.':
      'Piedinatura da scheda tecnica. Impronta e corpo indicativi.',
  'Documented body and pin order. Board geometry is a fixture.':
      'Corpo e piedinatura documentati. Geometria di appoggio indicativa.',
  'Datasheet pin order on an illustrative through-hole adapter.':
      'Piedinatura da scheda tecnica su un adattatore a fori passanti indicativo.',
  'Audio power': 'Potenza audio',
  'Unassigned': 'Non assegnato',
  'voltage': 'Tensione',
  'power': 'Potenza',
  'supply min': 'Alimentazione minima',
  'supply max': 'Alimentazione massima',
  'contact DC': 'Contatto, continua',
  'plate': 'Placca',
  'screen': 'Schermo',
  '3.5 mm TS external jack terminals': 'Jack TS 3,5 mm esterno',
  '3.5 mm TRS external jack terminals': 'Jack TRS 3,5 mm esterno',
  '3.5 mm TRRS external jack terminals': 'Jack TRRS 3,5 mm esterno',
  'No internal connection. Headset wiring CTIA: ring 2 is ground, sleeve is the microphone. OMTP swaps them.':
      'Nessun collegamento interno. Cuffie con microfono, schema CTIA: anello 2 a massa, manicotto al microfono. OMTP li scambia.',
  'XLR 3-pin external terminals': 'XLR a 3 poli esterno',
  'Pin numbers are moulded beside the contacts.':
      'I numeri sono stampati accanto ai contatti.',
  'RCA external terminals': 'RCA esterno',
  'Neutrik NC3FXX XLR cable connector':
      'Neutrik NC3FXX, connettore XLR da cavo',
  'Female cable connector. Datasheet: 16 A per contact, below 50 V, contact resistance up to 3 mΩ, up to 4 pF between contacts. These parasitics are not simulated.':
      'Connettore femmina da cavo. Datasheet: 16 A per contatto, meno di 50 V, resistenza di contatto fino a 3 mΩ, fino a 4 pF tra i contatti. Questi effetti non sono simulati.',
  'Same Sky SJ1-3523N 3.5 mm stereo jack':
      'Same Sky SJ1-3523N, jack stereo 3,5 mm',
  'Terminal numbers per datasheet: 1 sleeve, 2 tip, 3 ring.':
      'Numeri del datasheet: 1 manicotto, 2 punta, 3 anello.',
  'Its terminals do not fit a 2.54 mm grid: connect it with wires.':
      'I terminali non cadono sul passo 2,54 mm: collegalo con fili.',
  'Loudspeaker wires': 'Fili dell’altoparlante',
  'Plus at a. A positive voltage moves the cone outwards.':
      'Più su a. Una tensione positiva spinge il cono in fuori.',
  'Labelled wire-end allocation for a part outside the board.':
      'Terminali etichettati per un componente fuori dalla scheda.',
  'The speaker, its enclosure and the cable stay outside the board.':
      'Altoparlante, cassa e cavo restano fuori dalla scheda.',
  'Balanced microphone wires': 'Fili del microfono bilanciato',
  'XLR numbering: 1 shield, 2 hot, 3 cold.':
      'Numerazione XLR: 1 schermo, 2 caldo, 3 freddo.',
  'Electret capsule': 'Capsula electret',
  'The ground pad is connected to the metal case.':
      'La piazzola di massa è collegata all’involucro metallico.',
  'Keep the wires short and shielded.': 'Usa fili corti e schermati.',
  'Panel meter wires': 'Fili dello strumento da pannello',
  'The meter stays outside the board.':
      'Lo strumento resta fuori dalla scheda.',
  'Pin 1 at origin, increasing along +X':
      'Piedino 1 nel foro di origine, numerazione crescente verso destra',
  'Measure specimen and verify pin labels before use.':
      'Misura il componente e verifica i terminali prima dell’uso.',
  "3PDT contacts": "Contatti 3PDT",
  "3PDT external switch fixture": "Interruttore 3PDT esterno",
  "DPDT contacts": "Contatti DPDT",
  "DPDT external switch fixture": "Interruttore DPDT esterno",
  "SPDT contacts": "Contatti SPDT",
  "SPDT external switch fixture": "Deviatore SPDT esterno",
  "SPST contacts": "Contatti SPST",
  "SPST external switch fixture": "Interruttore SPST esterno",
  "APEM 6000 single-pole ON/OFF reference":
      "APEM 6000 unipolare ON/OFF, riferimento",
  "APEM 631H/2-6 external SPST": "APEM 631H/2-6 SPST esterno",
  "Alpha SF12020 DPDT latching external lugs":
      "Alpha SF12020 DPDT bistabile, terminali esterni",
  "Alpha SF12020 SPDT latching external lugs":
      "Alpha SF12020 SPDT bistabile, terminali esterni",
  "Alpha SF17020F 3PDT external lugs": "Alpha SF17020F 3PDT, terminali esterni",
  "Axial diode envelope": "Diodo assiale",
  "Axial inductor": "Induttore assiale",
  "Axial resistor envelope": "Resistore assiale",
  "Battery leads": "Fili della batteria",
  "Belton VT8-ST octal socket reference":
      "Zoccolo octal Belton VT8-ST, riferimento",
  "Belton VT9-ST-C Noval socket reference":
      "Zoccolo Noval Belton VT9-ST-C, riferimento",
  "Bourns PDB181-GTR single gang": "Bourns PDB181-GTR singolo",
  "Coupled windings external fixture": "Avvolgimenti accoppiati esterni",
  "DC feed": "Alimentazione continua",
  "Dual op amp DIP8 footprint": "Doppio operazionale DIP8",
  "Single op amp DIP8 footprint": "Operazionale singolo DIP8",
  "Quad op amp DIP14 footprint": "Operazionale quadruplo DIP14",
  "Standard single op amp pinout. Pins 1, 5 and 8 are offset or compensation pins on some parts: check the datasheet.":
      "Piedinatura standard dell’operazionale singolo. In alcuni componenti i piedini 1, 5 e 8 servono per offset o compensazione: controlla il datasheet.",
  "Standard quad op amp pinout. Body size is nominal.":
      "Piedinatura standard del quadruplo. Ingombro nominale.",
  "4N25 DIP6": "4N25 DIP6",
  "4N26 DIP6": "4N26 DIP6",
  "4N27 DIP6": "4N27 DIP6",
  "4N28 DIP6": "4N28 DIP6",
  "4N35 DIP6": "4N35 DIP6",
  "4N36 DIP6": "4N36 DIP6",
  "4N37 DIP6": "4N37 DIP6",
  "CD4001B DIP14": "CD4001B DIP14",
  "CD4002B DIP14": "CD4002B DIP14",
  "CD4011B DIP14": "CD4011B DIP14",
  "CD4012B DIP14": "CD4012B DIP14",
  "CD4013B DIP14": "CD4013B DIP14",
  "CD4017B DIP16": "CD4017B DIP16",
  "CD4020B DIP16": "CD4020B DIP16",
  "CD4023B DIP14": "CD4023B DIP14",
  "CD4024B DIP14": "CD4024B DIP14",
  "CD4025B DIP14": "CD4025B DIP14",
  "CD4040B DIP16": "CD4040B DIP16",
  "CD4049UB DIP16": "CD4049UB DIP16",
  "CD4050B DIP16": "CD4050B DIP16",
  "CD4051B DIP16": "CD4051B DIP16",
  "CD4052B DIP16": "CD4052B DIP16",
  "CD4053B DIP16": "CD4053B DIP16",
  "CD4066B DIP14": "CD4066B DIP14",
  "CD4069UB DIP14": "CD4069UB DIP14",
  "CD4070B DIP14": "CD4070B DIP14",
  "CD4071B DIP14": "CD4071B DIP14",
  "CD4072B DIP14": "CD4072B DIP14",
  "CD4073B DIP14": "CD4073B DIP14",
  "CD4075B DIP14": "CD4075B DIP14",
  "CD4077B DIP14": "CD4077B DIP14",
  "CD4081B DIP14": "CD4081B DIP14",
  "CD4082B DIP14": "CD4082B DIP14",
  "CD4093B DIP14": "CD4093B DIP14",
  "Cable leads": "Capi del cavo",
  "LM335 TO-92": "LM335 TO-92",
  "LM35 TO-92": "LM35 TO-92",
  "SN74HC00 DIP14": "SN74HC00 DIP14",
  "SN74HC02 DIP14": "SN74HC02 DIP14",
  "SN74HC04 DIP14": "SN74HC04 DIP14",
  "SN74HC08 DIP14": "SN74HC08 DIP14",
  "SN74HC10 DIP14": "SN74HC10 DIP14",
  "SN74HC125 DIP14": "SN74HC125 DIP14",
  "SN74HC138 DIP16": "SN74HC138 DIP16",
  "SN74HC139 DIP16": "SN74HC139 DIP16",
  "SN74HC14 DIP14": "SN74HC14 DIP14",
  "SN74HC157 DIP16": "SN74HC157 DIP16",
  "SN74HC164 DIP14": "SN74HC164 DIP14",
  "SN74HC32 DIP14": "SN74HC32 DIP14",
  "SN74HC595 DIP16": "SN74HC595 DIP16",
  "SN74HC74 DIP14": "SN74HC74 DIP14",
  "SN74HC86 DIP14": "SN74HC86 DIP14",
  "TMP235 TO-92": "TMP235 TO-92",
  "Four lead ends where the cable meets the board. The cable itself is off the board.":
      "Quattro capi dove il cavo arriva sulla scheda. Il cavo resta fuori dalla scheda.",
  "AD633": "AD633",
  "CA3080": "CA3080",
  "CA3280": "CA3280",
  "CD4046": "CD4046",
  "ICL8038": "ICL8038",
  "ICM7555": "ICM7555",
  "LM13600": "LM13600",
  "LM1875": "LM1875",
  "LM2901": "LM2901",
  "LM2903": "LM2903",
  "LM339": "LM339",
  "LM380": "LM380",
  "LM383": "LM383",
  "LM386": "LM386",
  "LM3875": "LM3875",
  "LM3886": "LM3886",
  "LM555": "LM555",
  "LMC555": "LMC555",
  "LMV331": "LMV331",
  "LMV393": "LMV393",
  "MCP6561": "MCP6561",
  "MCP6562": "MCP6562",
  "MN3005": "MN3005",
  "MN3007": "MN3007",
  "MN3101": "MN3101",
  "MN3102": "MN3102",
  "MN3207": "MN3207",
  "MPY634": "MPY634",
  "NE556": "NE556",
  "NE570": "NE570",
  "NE571": "NE571",
  "PAM8403": "PAM8403",
  "PT2399": "PT2399",
  "SA571": "SA571",
  "SSM2164": "SSM2164",
  "TDA2002": "TDA2002",
  "TDA2003": "TDA2003",
  "TDA2030": "TDA2030",
  "TDA2040": "TDA2040",
  "TDA2050": "TDA2050",
  "TDA2822": "TDA2822",
  "TDA7052": "TDA7052",
  "TDA7293": "TDA7293",
  "TDA7294": "TDA7294",
  "THAT2181": "THAT2181",
  "TLV1701": "TLV1701",
  "TLV1702": "TLV1702",
  "TLV1704": "TLV1704",
  "TLV3501": "TLV3501",
  "V2164": "V2164",
  "V3205": "V3205",
  "V3207": "V3207",
  "XR2206": "XR2206",
  "LM393 DIP": "LM393 DIP",
  "LM311 DIP": "LM311 DIP",
  "LM13700 DIP": "LM13700 DIP",
  "NE555 DIP": "NE555 DIP",
  "TLC555 DIP": "TLC555 DIP",
  "7805 TO-220": "7805 TO-220",
  "7812 TO-220": "7812 TO-220",
  "7815 TO-220": "7815 TO-220",
  "7824 TO-220": "7824 TO-220",
  "7905 TO-220": "7905 TO-220",
  "7912 TO-220": "7912 TO-220",
  "7915 TO-220": "7915 TO-220",
  "78L05 TO-92": "78L05 TO-92",
  "LM317 TO-220": "LM317 TO-220",
  "LM337 TO-220": "LM337 TO-220",
  "TL431 TO-92": "TL431 TO-92",
  "Pin order from the datasheet. Body size is nominal: measure the specimen.":
      "Piedinatura dal datasheet. Ingombro nominale: misura l’esemplare.",
  "Body from library measurements": "Corpo dalle misure della libreria",
  "Dimensions taken from the library record, not validated. Measure the specimen.":
      "Misure prese dalla scheda di libreria, non validate. Misura l’esemplare.",
  "onsemi PN2222A": "onsemi PN2222A",
  "Style 1, read from a university copy of the onsemi datasheet. The P2N2222A has the mirrored pinout. Reduced 2N2222 model is a proxy only.":
      "Stile 1, letto da una copia universitaria del datasheet onsemi. Il P2N2222A ha la piedinatura speculare. Il modello ridotto 2N2222 è solo un sostituto.",
  "LM3914 PDIP18": "LM3914 PDIP18",
  "THAT 2180 SIP8": "THAT 2180 SIP8",
  "Rotary selector, 4 positions": "Selettore rotativo, 4 posizioni",
  "Rotary selector, 6 positions": "Selettore rotativo, 6 posizioni",
  "Rotary selector, 12 positions": "Selettore rotativo, 12 posizioni",
  "TI marks the LM3914 as no longer in production; check the source of a specimen.":
      "TI indica l’LM3914 come fuori produzione: controlla la provenienza dell’esemplare.",
  "Pin order from the datasheet. Body dimensions are approximate: measure the specimen.":
      "Ordine dei pin dal datasheet. Le dimensioni del corpo sono indicative: misura l’esemplare.",
  "Labelled wire-end allocation, not mounting footprint. Identify common and positions by continuity.":
      "Assegnazione dei fili, non impronta di montaggio. Individua comune e posizioni con la continuità.",
  "Generic idealized contacts. Verify physical pinout, ratings and mounting of the exact specimen.":
      "Contatti generici idealizzati. Verifica piedinatura, portate e montaggio dell’esemplare.",
  "Dual potentiometer section": "Sezione di potenziometro doppio",
  "Fairchild 2N7000 formed leads": "Fairchild 2N7000, terminali piegati",
  "Generic pentode terminal reference":
      "Pentodo generico, riferimento dei terminali",
  "Ideal op amp interface": "Operazionale ideale",
  "Indicator LED": "LED di segnalazione",
  "Inline trimmer": "Trimmer in linea",
  "InterFET J201 formed leads": "InterFET J201, terminali piegati",
  "JJ ECC83S Noval section 1": "JJ ECC83S Noval, sezione 1",
  "JJ ECC83S full Noval reference": "JJ ECC83S Noval completa, riferimento",
  "Noval socket reference": "Zoccolo Noval, riferimento",
  "Octal socket reference": "Zoccolo octal, riferimento",
  "Panel potentiometer": "Potenziometro da pannello",
  "Radial ceramic": "Ceramico radiale",
  "Radial electrolytic": "Elettrolitico radiale",
  "Radial film": "Film radiale",
  "Signal pair": "Coppia di segnale",
  "Switchcraft 11 mono open jack": "Jack mono aperto Switchcraft 11",
  "Switchcraft L12B stereo open jack": "Jack stereo aperto Switchcraft L12B",
  "TI TL072 PDIP footprint reference": "TI TL072 PDIP, impronta",
  "TI TL072 PDIP reference": "TI TL072 PDIP, riferimento",
  "TRS breakout": "Uscita TRS",
  "TRS external jack terminals": "Jack TRS esterno",
  "TS external jack terminals": "Jack TS esterno",
  "TS jack": "Jack TS",
  "Taiwan Alpha SF12 DPDT reference": "Taiwan Alpha SF12 DPDT, riferimento",
  "Taiwan Alpha SF17020F 3PDT reference":
      "Taiwan Alpha SF17020F 3PDT, riferimento",
  "Three-wire header": "Connettore a tre fili",
  "Transformer winding pair": "Coppia di avvolgimenti",
  "Unassigned BJT": "BJT senza modello assegnato",
  "Unassigned JFET": "JFET senza modello assegnato",
  "Unassigned MOSFET": "MOSFET senza modello assegnato",
  "Unassigned metal can": "Contenitore metallico senza modello",
  "Vishay 1N4007 DO-41": "Vishay 1N4007 DO-41",
  "Vishay 1N4148 DO-35": "Vishay 1N4148 DO-35",
  "Vishay BAT41 DO-35": "Vishay BAT41 DO-35",
  "onsemi 2N3904 formed leads": "onsemi 2N3904, terminali piegati",
  "onsemi 2N3906 formed leads": "onsemi 2N3906, terminali piegati",
  "onsemi P2N2222A": "onsemi P2N2222A",
  "Consult Noval base diagram in datasheet":
      "Consulta lo schema dello zoccolo Noval nel datasheet",
  "Dots identify phase; wire-end allocation only. Verify winding identity, polarity, insulation, isolation and actual ratings before assembly.":
      "I punti indicano la fase; sono assegnati solo i capi dei fili. Prima del montaggio verifica avvolgimenti, polarità, isolamento, separazione e valori nominali reali.",
  "Identify tip and sleeve using continuity before wiring":
      "Prima di cablare individua punta e massa con il tester di continuità",
  "Identify tip, ring and sleeve with a continuity meter.":
      "Individua punta, anello e massa con il tester di continuità.",
  "Identify wiper by measurement. Zero connects wiper to start.":
      "Individua il cursore con una misura. A zero il cursore è collegato all’inizio.",
  "Labelled wire-end allocation, not mounting footprint. Identify common and throws by continuity.":
      "Sono assegnati i capi dei fili, non l’impronta di montaggio. Individua comune e contatti con il tester di continuità.",
  "Labelled wire-end allocation; identify terminals by continuity with plug.":
      "Sono assegnati i capi dei fili; individua i terminali con il tester di continuità e lo spinotto inserito.",
  "Marked face toward viewer, leads down, 1 at left":
      "Lato con la scritta verso chi guarda, terminali in basso, 1 a sinistra",
  "Numbered pads per IF35018 page 4; 1 at left in suggested footprint":
      "Piazzole numerate secondo IF35018 pagina 4; 1 a sinistra nell’impronta suggerita",
  "See Noval base diagram in datasheet":
      "Vedi lo schema dello zoccolo Noval nel datasheet",
  "See base diagram. Socket geometry unavailable.":
      "Vedi lo schema dello zoccolo. Geometria dello zoccolo non disponibile.",
  "Terminal 2 common; contact 1 or 3 per pole. Identify latched positions and pole identity by continuity.":
      "Terminale 2 comune; contatto 1 o 3 per ogni polo. Individua posizioni e poli con il tester di continuità.",
  "Terminal numbers per datasheet; verify rotation direction and taper":
      "Terminali numerati come nel datasheet; verifica verso di rotazione e curva",
  "Three poles, common center lugs. Identify both throws with a continuity meter. Board coordinates describe wire ends, not mechanical mounting.":
      "Tre poli, comuni al centro. Individua i due contatti con il tester di continuità. Le coordinate indicano i capi dei fili, non il fissaggio meccanico.",
  'Follow the holes listed': 'Segui i fori indicati',
  "Top view before turning the part: pin 1 upper left; numbers run counterclockwise":
      "Vista dall’alto prima di ruotare il componente: piedino 1 in alto a sinistra, numerazione antioraria",
  "Top view: pin 1 upper left; numbers run counterclockwise":
      "Vista dall’alto: piedino 1 in alto a sinistra, numerazione antioraria",
  "Use both solder lug contacts; identify on/off position by continuity.":
      "Usa entrambi i terminali a saldare; individua la posizione acceso/spento con il tester di continuità.",
  "Use key and manufacturer drawing, verify tube pin numbers from socket underside":
      "Usa la chiave e il disegno del costruttore; verifica i numeri dei piedini dal lato inferiore dello zoccolo",
  "Use missing pin gap and manufacturer drawing, verify tube pin numbers from socket underside":
      "Usa lo spazio del piedino mancante e il disegno del costruttore; verifica i numeri dei piedini dal lato inferiore dello zoccolo",
  "Case 135AR. Use formed leads, verify fit at 2.54 mm. Electrical model is reduced.":
      "Contenitore 135AR. Usa terminali piegati e verifica l’inserimento a 2,54 mm. Il modello elettrico è ridotto.",
  "Case 29 style 17. Formed leads required for 2.54 mm mounting. Reduced 2N2222 model is a proxy only.":
      "Contenitore 29, stile 17. Servono terminali piegati per il passo 2,54 mm. Il modello 2N2222 ridotto è solo un sostituto.",
  "DO-35 envelope. Confirm lead bends and thermal limits.":
      "Ingombro DO-35. Verifica pieghe dei terminali e limiti termici.",
  "DO-35 envelope. Confirm lead bends and thermal limits. Ratings assume electrodes held at ambient temperature.":
      "Ingombro DO-35. Verifica pieghe dei terminali e limiti termici. I valori nominali presuppongono elettrodi a temperatura ambiente.",
  "Documented pinout, virtual only. Ideal triode maps pins 1-3. No heater or second section in SPICE.":
      "Piedinatura documentata, solo virtuale. Il triodo ideale usa i piedini 1-3. In SPICE non ci sono filamento né seconda sezione.",
  "External three-wire fixture. Select exact ordered resistance, taper and power rating; no enclosure/shaft clearance validation. Conservative audio-taper full-track absolute limits for all variants; partial-track loading requires independent verification.":
      "Componente esterno a tre fili. Scegli resistenza, curva e potenza esatte; ingombri di scatola e albero non sono verificati. Per tutte le varianti valgono i limiti prudenziali della curva audio a pista intera; il carico su una parte della pista va verificato a parte.",
  "Fairchild Rev 2.10 only; modern package variants can differ. Formed leads required. Generic NMOS model.":
      "Vale solo per Fairchild Rev 2.10; le varianti moderne possono differire. Servono terminali piegati. Modello NMOS generico.",
  "Formed leads or verify 2.54 mm fit. Physical identity only. Generic PNP model is not a vendor model.":
      "Usa terminali piegati o verifica l’inserimento a 2,54 mm. Vale solo per l’aspetto fisico: il modello PNP generico non è del costruttore.",
  "Forward rating at ambient 75°C and 9.5 mm lead length; verify installed thermal conditions. The 24 V project limit still applies.":
      "Corrente diretta valida a 75 °C ambiente con terminali da 9,5 mm; verifica le condizioni termiche reali. Resta il limite di progetto di 24 V.",
  "Generic coupled-inductor model; no actual transformer mechanics or mains rating. Low-voltage virtual teaching and wire-end placement only.":
      "Modello generico di induttori accoppiati, senza meccanica né valori nominali per la rete elettrica. Solo didattica virtuale a bassa tensione e posizione dei fili.",
  "Generic idealized contacts. Verify physical pinout, actuation, ratings, wiring and mounting of the exact specimen.":
      "Contatti ideali generici. Verifica piedinatura, azionamento, valori nominali, cablaggio e fissaggio del componente reale.",
  "Generic logical terminal order, not a physical tube or socket pinout. Virtual only.":
      "Ordine logico dei terminali, non la piedinatura di una valvola o di uno zoccolo. Solo virtuale.",
  "Generic static contact resistance model; Alpha latching series contact rating 30V DC / 4A, 50mΩ initial max. External wire-end allocation, not enclosure geometry.":
      "Modello generico di resistenza di contatto. Serie bistabile Alpha: 30 V DC / 4 A, massimo 50 mΩ iniziali. Sono assegnati i capi dei fili, non la geometria della scatola.",
  "Latching ON-ON contacts; generic resistance model. 9 V DC / 1 A nominal contact screen, verify transient switching and installed load.":
      "Contatti ON-ON bistabili con resistenza generica. Controllo nominale a 9 V DC / 1 A; verifica commutazione e carico reale.",
  "Manufacturer specifies one pole ON/OFF, initial contact resistance max 10 mΩ. Generic contact model only. No DC operating rating inferred from AC ratings; confirm full datasheet and enclosure separately.":
      "Il costruttore indica un polo ON/OFF e al massimo 10 mΩ iniziali. Modello di contatto generico. Dai valori in alternata non si deducono quelli in continua: controlla datasheet e scatola.",
  "Mechanical reference only; eight circular terminals and keyed socket. Tube-specific electrical assignments unsupported.":
      "Solo riferimento meccanico: otto terminali in cerchio e zoccolo con chiave. Le assegnazioni elettriche delle singole valvole non sono gestite.",
  "Nine circular terminals; tube-specific electrical assignments unsupported.":
      "Nove terminali in cerchio; le assegnazioni elettriche delle singole valvole non sono gestite.",
  "No internal connection; verify actual jack and mounting.":
      "Nessun collegamento interno; verifica il jack reale e il fissaggio.",
  "One section only. Use two P parts and synchronize their positions.":
      "Una sola sezione. Usa due componenti P e sincronizzane le posizioni.",
  "Ordering-code reference only. Switching model unavailable. Verify exact order code and terminal diagram.":
      "Solo riferimento al codice d’ordine. Modello di commutazione non disponibile. Verifica codice esatto e schema dei terminali.",
  "PDIP P package geometry and terminal numbering reference only. Generic behavioral electrical model is not a TL072 vendor model or a guarantee of application performance.":
      "Riferimento solo per geometria e numerazione del contenitore PDIP. Il modello elettrico generico non è quello del costruttore del TL072 e non garantisce le prestazioni.",
  "Pinout documented. Cannot route: ideal U model has three ports and no power pins or second channel.":
      "Piedinatura documentata. Non si può sbrogliare: il modello ideale U ha tre terminali, senza alimentazione né secondo canale.",
  "Series includes SPDT and DPDT. Six terminals represented for reference only. Verify exact order code and continuity; switching model unavailable.":
      "La serie comprende SPDT e DPDT. I sei terminali sono solo un riferimento. Verifica codice d’ordine e continuità; modello di commutazione non disponibile.",
  "Specific InterFET pinout, not other J201 suppliers. Leads must be formed for 2.54 mm holes; generic NJF electrical model.":
      "Piedinatura specifica InterFET, non di altri produttori di J201. I terminali vanno piegati per i fori a 2,54 mm; modello NJF generico.",
  "Three latching poles per Rev B. Center common per schematic, verify continuity. Reference only; switching model unavailable.":
      "Tre poli bistabili secondo la Rev B. Comune al centro secondo lo schema: verifica la continuità. Solo riferimento; modello di commutazione non disponibile.",
  "Three-conductor double-open-circuit jack. Independent terminal connections, no model of plug insertion. External three-wire fixture; no enclosure clearance validation.":
      "Jack a tre conduttori a circuito aperto. Collegamenti indipendenti, inserimento dello spinotto non modellato. Componente esterno a tre fili; ingombri nella scatola non verificati.",
  "Two-wire fixture; no enclosure clearance validation.":
      "Componente a due fili; ingombri nella scatola non verificati.",
  "Virtual generic dual-triode and heater model; no vendor electrical equivalence or physical board permission.":
      "Doppio triodo generico con filamento, solo virtuale: non equivale al modello del costruttore e non è ammesso su basetta.",
  "Band at b": "Fascia su b",
  "Black band at b": "Fascia nera su b",
  "Check cathode at b": "Controlla il catodo su b",
  "Color band at b": "Fascia colorata su b",
  "Terminal a is the positive one for a positive voltage":
      "Il terminale a è il positivo quando la tensione è positiva",
  "a positive, b negative": "a positivo, b negativo",
  "a positive, b negative. Verify bias.":
      "a positivo, b negativo. Verifica la polarizzazione.",
  // Datasheet parts.
  "Vishay MBA 0204 metal film 0.4 W": "Vishay MBA 0204 a film metallico 0,4 W",
  "Power-mode rating; standard mode 0.25 W. Minimum lead bend spacing 5 mm. Power at 70 °C ambient, derated to zero at 155 °C. Film resistor.":
      "Potenza in modo «power»; in modo standard 0,25 W. Distanza minima fra le pieghe 5 mm. Potenza a 70 °C ambiente, ridotta a zero a 155 °C. Resistore a film.",
  "Vishay MBB 0207 metal film 0.6 W": "Vishay MBB 0207 a film metallico 0,6 W",
  "Power-mode rating; standard mode 0.4 W. Minimum lead bend spacing 10 mm. Power at 70 °C ambient, derated to zero at 155 °C. Film resistor.":
      "Potenza in modo «power»; in modo standard 0,4 W. Distanza minima fra le pieghe 10 mm. Potenza a 70 °C ambiente, ridotta a zero a 155 °C. Resistore a film.",
  "Vishay MBE 0414 metal film 1 W": "Vishay MBE 0414 a film metallico 1 W",
  "Power-mode rating; standard mode 0.65 W. Minimum lead bend spacing 15 mm. Power at 70 °C ambient, derated to zero at 155 °C. Film resistor.":
      "Potenza in modo «power»; in modo standard 0,65 W. Distanza minima fra le pieghe 15 mm. Potenza a 70 °C ambiente, ridotta a zero a 155 °C. Resistore a film.",
  "Vishay PR01 power metal film 1 W":
      "Vishay PR01 di potenza a film metallico 1 W",
  "Hole spacing chosen by this project from the 8 mm lacquered length. Rating stated for 1 ohm and above. Power at 70 °C ambient, derated to zero at 155 °C. Film resistor.":
      "Distanza fra i fori scelta dal progetto in base alla lunghezza verniciata di 8 mm. Valori dichiarati da 1 ohm in su. Potenza a 70 °C ambiente, ridotta a zero a 155 °C. Resistore a film.",
  "Vishay PR02 power metal film 2 W":
      "Vishay PR02 di potenza a film metallico 2 W",
  "Hole spacing chosen by this project from the 12 mm lacquered length. Rating stated for 1 ohm and above. Power at 70 °C ambient, derated to zero at 155 °C. Film resistor.":
      "Distanza fra i fori scelta dal progetto in base alla lunghezza verniciata di 12 mm. Valori dichiarati da 1 ohm in su. Potenza a 70 °C ambiente, ridotta a zero a 155 °C. Resistore a film.",
  "Vishay PR03 power metal film 3 W":
      "Vishay PR03 di potenza a film metallico 3 W",
  "Hole spacing chosen by this project from the 19.5 mm lacquered length. Rating stated for 1 ohm and above. Power at 70 °C ambient, derated to zero at 155 °C. Film resistor.":
      "Distanza fra i fori scelta dal progetto in base alla lunghezza verniciata di 19,5 mm. Valori dichiarati da 1 ohm in su. Potenza a 70 °C ambiente, ridotta a zero a 155 °C. Resistore a film.",
  "WIMA MKS 4 film 50 V, 4x9x10 mm": "WIMA MKS 4 a film 50 V, 4x9x10 mm",
  "Metallised polyester. Lead spacing 7.5 mm placed on 7.62 mm. DC rating derates 1.25 percent per K above 85 °C.":
      "Poliestere metallizzato. Passo 7,5 mm posato su 7,62 mm. La tensione continua cala dell’1,25 per cento per grado oltre 85 °C.",
  "WIMA MKS 4 film 50 V, 9x16x18 mm": "WIMA MKS 4 a film 50 V, 9x16x18 mm",
  "Metallised polyester. Lead spacing 15 mm placed on 15.24 mm. DC rating derates 1.25 percent per K above 85 °C.":
      "Poliestere metallizzato. Passo 15 mm posato su 15,24 mm. La tensione continua cala dell’1,25 per cento per grado oltre 85 °C.",
  "WIMA MKS 4 film 63 V, 2.5x7x10 mm": "WIMA MKS 4 a film 63 V, 2,5x7x10 mm",
  "WIMA MKS 4 film 63 V, 5x10.5x10.3 mm":
      "WIMA MKS 4 a film 63 V, 5x10,5x10,3 mm",
  "WIMA MKS 4 film 63 V, 5x11x13 mm": "WIMA MKS 4 a film 63 V, 5x11x13 mm",
  "Metallised polyester. Lead spacing 10 mm placed on 10.16 mm. DC rating derates 1.25 percent per K above 85 °C.":
      "Poliestere metallizzato. Passo 10 mm posato su 10,16 mm. La tensione continua cala dell’1,25 per cento per grado oltre 85 °C.",
  "WIMA MKS 4 film 63 V, 8.5x18.5x26.5 mm":
      "WIMA MKS 4 a film 63 V, 8,5x18,5x26,5 mm",
  "Metallised polyester. Lead spacing 22.5 mm placed on 22.86 mm. DC rating derates 1.25 percent per K above 85 °C.":
      "Poliestere metallizzato. Passo 22,5 mm posato su 22,86 mm. La tensione continua cala dell’1,25 per cento per grado oltre 85 °C.",
  "WIMA MKS 4 film 100 V, 2.5x7x10 mm": "WIMA MKS 4 a film 100 V, 2,5x7x10 mm",
  "WIMA MKS 4 film 100 V, 3x8.5x10 mm": "WIMA MKS 4 a film 100 V, 3x8,5x10 mm",
  "WIMA MKS 4 film 100 V, 4.5x9.5x10.3 mm":
      "WIMA MKS 4 a film 100 V, 4,5x9,5x10,3 mm",
  "WIMA MKS 4 film 100 V, 5.7x12.5x10.3 mm":
      "WIMA MKS 4 a film 100 V, 5,7x12,5x10,3 mm",
  "WIMA MKS 4 film 100 V, 8x15x18 mm": "WIMA MKS 4 a film 100 V, 8x15x18 mm",
  "WIMA MKS 4 film 100 V, 9x19x31.5 mm":
      "WIMA MKS 4 a film 100 V, 9x19x31,5 mm",
  "Metallised polyester. Lead spacing 27.5 mm placed on 27.94 mm. DC rating derates 1.25 percent per K above 85 °C.":
      "Poliestere metallizzato. Passo 27,5 mm posato su 27,94 mm. La tensione continua cala dell’1,25 per cento per grado oltre 85 °C.",
  "WIMA MKS 4 film 250 V, 3x8.5x10 mm": "WIMA MKS 4 a film 250 V, 3x8,5x10 mm",
  "WIMA MKS 4 film 250 V, 4x9x10 mm": "WIMA MKS 4 a film 250 V, 4x9x10 mm",
  "WIMA MKS 4 film 250 V, 5x10.5x10.3 mm":
      "WIMA MKS 4 a film 250 V, 5x10,5x10,3 mm",
  "WIMA MKS 4 film 250 V, 6x12x13 mm": "WIMA MKS 4 a film 250 V, 6x12x13 mm",
  "WIMA MKS 4 film 250 V, 8x15x18 mm": "WIMA MKS 4 a film 250 V, 8x15x18 mm",
  "WIMA MKS 4 film 250 V, 10.5x19x26.5 mm":
      "WIMA MKS 4 a film 250 V, 10,5x19x26,5 mm",
  "WIMA MKS 4 film 250 V, 17x29x31.5 mm":
      "WIMA MKS 4 a film 250 V, 17x29x31,5 mm",
  "WIMA MKS 4 film 400 V, 3x8.5x10 mm": "WIMA MKS 4 a film 400 V, 3x8,5x10 mm",
  "WIMA MKS 4 film 400 V, 4x9x10 mm": "WIMA MKS 4 a film 400 V, 4x9x10 mm",
  "WIMA MKS 4 film 400 V, 5x10.5x10.3 mm":
      "WIMA MKS 4 a film 400 V, 5x10,5x10,3 mm",
  "WIMA MKS 4 film 400 V, 6x12x13 mm": "WIMA MKS 4 a film 400 V, 6x12x13 mm",
  "WIMA MKS 4 film 400 V, 8x15x18 mm": "WIMA MKS 4 a film 400 V, 8x15x18 mm",
  "WIMA MKS 4 film 400 V, 10.5x19x26.5 mm":
      "WIMA MKS 4 a film 400 V, 10,5x19x26,5 mm",
  "WIMA MKS 4 film 400 V, 11x21x31.5 mm":
      "WIMA MKS 4 a film 400 V, 11x21x31,5 mm",
  "WIMA MKS 4 film 400 V, 19x32x41.5 mm":
      "WIMA MKS 4 a film 400 V, 19x32x41,5 mm",
  "Metallised polyester. Lead spacing 37.5 mm placed on 38.1 mm. DC rating derates 1.25 percent per K above 85 °C.":
      "Poliestere metallizzato. Passo 37,5 mm posato su 38,1 mm. La tensione continua cala dell’1,25 per cento per grado oltre 85 °C.",
  "WIMA MKS 4 film 630 V, 3x8.5x10 mm": "WIMA MKS 4 a film 630 V, 3x8,5x10 mm",
  "WIMA MKS 4 film 630 V, 4.5x9.5x10.3 mm":
      "WIMA MKS 4 a film 630 V, 4,5x9,5x10,3 mm",
  "WIMA MKS 4 film 630 V, 5.7x12.5x10.3 mm":
      "WIMA MKS 4 a film 630 V, 5,7x12,5x10,3 mm",
  "WIMA MKS 4 film 630 V, 6x12.5x18 mm":
      "WIMA MKS 4 a film 630 V, 6x12,5x18 mm",
  "WIMA MKS 4 film 630 V, 8x15x18 mm": "WIMA MKS 4 a film 630 V, 8x15x18 mm",
  "WIMA MKS 4 film 630 V, 10.5x19x26.5 mm":
      "WIMA MKS 4 a film 630 V, 10,5x19x26,5 mm",
  "WIMA MKS 4 film 630 V, 11x21x31.5 mm":
      "WIMA MKS 4 a film 630 V, 11x21x31,5 mm",
  "WIMA MKS 4 film 630 V, 17x34.5x31.5 mm":
      "WIMA MKS 4 a film 630 V, 17x34,5x31,5 mm",
  "WIMA MKS 4 film 1000 V, 5x10.5x10.3 mm":
      "WIMA MKS 4 a film 1000 V, 5x10,5x10,3 mm",
  "WIMA MKS 4 film 1000 V, 5x11x18 mm": "WIMA MKS 4 a film 1000 V, 5x11x18 mm",
  "WIMA MKS 4 film 1000 V, 7x14x18 mm": "WIMA MKS 4 a film 1000 V, 7x14x18 mm",
  "WIMA MKS 4 film 1000 V, 9x16x18 mm": "WIMA MKS 4 a film 1000 V, 9x16x18 mm",
  "WIMA MKS 4 film 1000 V, 10.5x19x26.5 mm":
      "WIMA MKS 4 a film 1000 V, 10,5x19x26,5 mm",
  "WIMA MKS 4 film 1000 V, 13x24x31.5 mm":
      "WIMA MKS 4 a film 1000 V, 13x24x31,5 mm",
  "WIMA MKS 4 film 1000 V, 17x29x31.5 mm":
      "WIMA MKS 4 a film 1000 V, 17x29x31,5 mm",
  "Panasonic FR electrolytic 16 V, 5x11 mm":
      "Panasonic FR elettrolitico 16 V, 5x11 mm",
  "Aluminium electrolytic. Lead spacing 2 mm placed on 2.54 mm: form the leads.":
      "Elettrolitico in alluminio. Passo 2 mm posato su 2,54 mm: piega i terminali.",
  "Panasonic FR electrolytic 16 V, 6.3x11.2 mm":
      "Panasonic FR elettrolitico 16 V, 6,3x11,2 mm",
  "Aluminium electrolytic. Lead spacing 2.5 mm placed on 2.54 mm: form the leads.":
      "Elettrolitico in alluminio. Passo 2,5 mm posato su 2,54 mm: piega i terminali.",
  "Panasonic FR electrolytic 16 V, 8x11.5 mm":
      "Panasonic FR elettrolitico 16 V, 8x11,5 mm",
  "Aluminium electrolytic. Lead spacing 3.5 mm placed on 2.54 mm: form the leads.":
      "Elettrolitico in alluminio. Passo 3,5 mm posato su 2,54 mm: piega i terminali.",
  "Panasonic FR electrolytic 16 V, 10x16 mm":
      "Panasonic FR elettrolitico 16 V, 10x16 mm",
  "Aluminium electrolytic. Lead spacing 5 mm placed on 5.08 mm: form the leads.":
      "Elettrolitico in alluminio. Passo 5 mm posato su 5,08 mm: piega i terminali.",
  "Panasonic FR electrolytic 25 V, 5x11 mm":
      "Panasonic FR elettrolitico 25 V, 5x11 mm",
  "Panasonic FR electrolytic 25 V, 6.3x11.2 mm":
      "Panasonic FR elettrolitico 25 V, 6,3x11,2 mm",
  "Panasonic FR electrolytic 25 V, 8x11.5 mm":
      "Panasonic FR elettrolitico 25 V, 8x11,5 mm",
  "Panasonic FR electrolytic 25 V, 8x15 mm":
      "Panasonic FR elettrolitico 25 V, 8x15 mm",
  "Panasonic FR electrolytic 25 V, 10x12.5 mm":
      "Panasonic FR elettrolitico 25 V, 10x12,5 mm",
  "Panasonic FR electrolytic 25 V, 10x20 mm":
      "Panasonic FR elettrolitico 25 V, 10x20 mm",
  "Panasonic FR electrolytic 25 V, 12.5x30 mm":
      "Panasonic FR elettrolitico 25 V, 12,5x30 mm",
  "Panasonic FR electrolytic 35 V, 5x11 mm":
      "Panasonic FR elettrolitico 35 V, 5x11 mm",
  "Panasonic FR electrolytic 35 V, 6.3x11.2 mm":
      "Panasonic FR elettrolitico 35 V, 6,3x11,2 mm",
  "Panasonic FR electrolytic 35 V, 8x11.5 mm":
      "Panasonic FR elettrolitico 35 V, 8x11,5 mm",
  "Panasonic FR electrolytic 35 V, 10x16 mm":
      "Panasonic FR elettrolitico 35 V, 10x16 mm",
  "Panasonic FR electrolytic 35 V, 12.5x20 mm":
      "Panasonic FR elettrolitico 35 V, 12,5x20 mm",
  "Panasonic FR electrolytic 50 V, 5x11 mm":
      "Panasonic FR elettrolitico 50 V, 5x11 mm",
  "Panasonic FR electrolytic 50 V, 6.3x11.2 mm":
      "Panasonic FR elettrolitico 50 V, 6,3x11,2 mm",
  "Panasonic FR electrolytic 50 V, 8x11.5 mm":
      "Panasonic FR elettrolitico 50 V, 8x11,5 mm",
  "Panasonic FR electrolytic 50 V, 10x16 mm":
      "Panasonic FR elettrolitico 50 V, 10x16 mm",
  "Panasonic FR electrolytic 50 V, 12.5x20 mm":
      "Panasonic FR elettrolitico 50 V, 12,5x20 mm",
  "Panasonic FR electrolytic 50 V, 16x25 mm":
      "Panasonic FR elettrolitico 50 V, 16x25 mm",
  "Aluminium electrolytic. Lead spacing 7.5 mm placed on 7.62 mm: form the leads.":
      "Elettrolitico in alluminio. Passo 7,5 mm posato su 7,62 mm: piega i terminali.",
  "Panasonic FR electrolytic 63 V, 5x11 mm":
      "Panasonic FR elettrolitico 63 V, 5x11 mm",
  "Panasonic FR electrolytic 63 V, 6.3x11.2 mm":
      "Panasonic FR elettrolitico 63 V, 6,3x11,2 mm",
  "Panasonic FR electrolytic 63 V, 10x12.5 mm":
      "Panasonic FR elettrolitico 63 V, 10x12,5 mm",
  "Panasonic FR electrolytic 100 V, 10x20 mm":
      "Panasonic FR elettrolitico 100 V, 10x20 mm",
  "EPCOS B43504 snap-in 200 V, 22x25 mm":
      "EPCOS B43504 elettrolitico snap-in 200 V, 22x25 mm",
  "Snap-in terminals 10 mm apart need 2 mm holes: chassis or rated board, wired. Datasheet dated 10/2002: confirm the part is still made.":
      "I terminali snap-in a 10 mm richiedono fori da 2 mm: telaio o scheda adatta, con fili. Datasheet del 10/2002: verifica che il componente sia ancora prodotto.",
  "EPCOS B43504 snap-in 200 V, 22x35 mm":
      "EPCOS B43504 elettrolitico snap-in 200 V, 22x35 mm",
  "EPCOS B43504 snap-in 200 V, 30x35 mm":
      "EPCOS B43504 elettrolitico snap-in 200 V, 30x35 mm",
  "EPCOS B43504 snap-in 250 V, 22x30 mm":
      "EPCOS B43504 elettrolitico snap-in 250 V, 22x30 mm",
  "EPCOS B43504 snap-in 250 V, 22x50 mm":
      "EPCOS B43504 elettrolitico snap-in 250 V, 22x50 mm",
  "EPCOS B43504 snap-in 250 V, 35x40 mm":
      "EPCOS B43504 elettrolitico snap-in 250 V, 35x40 mm",
  "EPCOS B43504 snap-in 400 V, 22x25 mm":
      "EPCOS B43504 elettrolitico snap-in 400 V, 22x25 mm",
  "EPCOS B43504 snap-in 400 V, 22x35 mm":
      "EPCOS B43504 elettrolitico snap-in 400 V, 22x35 mm",
  "EPCOS B43504 snap-in 400 V, 25x25 mm":
      "EPCOS B43504 elettrolitico snap-in 400 V, 25x25 mm",
  "EPCOS B43504 snap-in 400 V, 22x40 mm":
      "EPCOS B43504 elettrolitico snap-in 400 V, 22x40 mm",
  "EPCOS B43504 snap-in 400 V, 25x45 mm":
      "EPCOS B43504 elettrolitico snap-in 400 V, 25x45 mm",
  "EPCOS B43504 snap-in 400 V, 35x45 mm":
      "EPCOS B43504 elettrolitico snap-in 400 V, 35x45 mm",
  "EPCOS B43504 snap-in 450 V, 22x30 mm":
      "EPCOS B43504 elettrolitico snap-in 450 V, 22x30 mm",
  "EPCOS B43504 snap-in 450 V, 22x35 mm":
      "EPCOS B43504 elettrolitico snap-in 450 V, 22x35 mm",
  "EPCOS B43504 snap-in 450 V, 25x40 mm":
      "EPCOS B43504 elettrolitico snap-in 450 V, 25x40 mm",
  "EPCOS B43504 snap-in 450 V, 25x50 mm":
      "EPCOS B43504 elettrolitico snap-in 450 V, 25x50 mm",
  "EPCOS B43504 snap-in 450 V, 35x50 mm":
      "EPCOS B43504 elettrolitico snap-in 450 V, 35x50 mm",
  "Vishay H ceramic disc 500 V, 1000 pF":
      "Vishay H ceramico a disco 500 V, 1000 pF",
  "Class 2 X7R disc, 10 percent. Maximum thickness 4 mm.":
      "Disco di classe 2 X7R, 10 per cento. Spessore massimo 4 mm.",
  "Vishay H ceramic disc 500 V, 1500 pF":
      "Vishay H ceramico a disco 500 V, 1500 pF",
  "Vishay H ceramic disc 500 V, 2200 pF":
      "Vishay H ceramico a disco 500 V, 2200 pF",
  "Vishay H ceramic disc 500 V, 3300 pF":
      "Vishay H ceramico a disco 500 V, 3300 pF",
  "Vishay H ceramic disc 500 V, 4700 pF":
      "Vishay H ceramico a disco 500 V, 4700 pF",
  "Vishay H ceramic disc 1000 V, 1000 pF":
      "Vishay H ceramico a disco 1000 V, 1000 pF",
  "Vishay H ceramic disc 1000 V, 1500 pF":
      "Vishay H ceramico a disco 1000 V, 1500 pF",
  "Vishay H ceramic disc 1000 V, 2200 pF":
      "Vishay H ceramico a disco 1000 V, 2200 pF",
  "Vishay H ceramic disc 1000 V, 3300 pF":
      "Vishay H ceramico a disco 1000 V, 3300 pF",
  "Vishay H ceramic disc 1000 V, 4700 pF":
      "Vishay H ceramico a disco 1000 V, 4700 pF",
  "TDK FG28 multilayer ceramic 50 V": "TDK FG28 ceramico multistrato 50 V",
  "Radial MLCC, maximum body size. Covers C0G, X7R, X7S, X7T and X5R codes: X5R stops at 85 °C, the others reach 125 °C. Choose the dielectric for the job.":
      "MLCC radiale, ingombro massimo. Comprende i codici C0G, X7R, X7S, X7T e X5R: X5R si ferma a 85 °C, gli altri arrivano a 125 °C. Scegli il dielettrico in base all’uso.",
  "TDK FG28 multilayer ceramic 100 V": "TDK FG28 ceramico multistrato 100 V",
  "TDK FG28 multilayer ceramic 250 V": "TDK FG28 ceramico multistrato 250 V",
  "TDK FG24 multilayer ceramic 50 V": "TDK FG24 ceramico multistrato 50 V",
  "TDK FG24 multilayer ceramic 100 V": "TDK FG24 ceramico multistrato 100 V",
  "TDK FG24 multilayer ceramic 250 V": "TDK FG24 ceramico multistrato 250 V",
  "TDK FG24 multilayer ceramic 450 V": "TDK FG24 ceramico multistrato 450 V",
  "TDK FG26 multilayer ceramic 50 V": "TDK FG26 ceramico multistrato 50 V",
  "TDK FG26 multilayer ceramic 100 V": "TDK FG26 ceramico multistrato 100 V",
  "TDK FG26 multilayer ceramic 250 V": "TDK FG26 ceramico multistrato 250 V",
  "TDK FG26 multilayer ceramic 450 V": "TDK FG26 ceramico multistrato 450 V",
  "TDK FG26 multilayer ceramic 630 V": "TDK FG26 ceramico multistrato 630 V",
  "onsemi 1N4001 DO-41": "onsemi 1N4001 DO-41",
  "Rectifier. Current rating depends on lead length and ambient temperature.":
      "Raddrizzatore. La corrente ammessa dipende dalla lunghezza dei terminali e dalla temperatura ambiente.",
  "onsemi 1N4002 DO-41": "onsemi 1N4002 DO-41",
  "onsemi 1N4003 DO-41": "onsemi 1N4003 DO-41",
  "onsemi 1N4004 DO-41": "onsemi 1N4004 DO-41",
  "onsemi 1N4005 DO-41": "onsemi 1N4005 DO-41",
  "onsemi 1N4006 DO-41": "onsemi 1N4006 DO-41",
  "onsemi TIP41C TO-220": "onsemi TIP41C TO-220",
  "TO-220. 2 W in free air; 65 W only with the case held at 25 °C on a heatsink.":
      "TO-220. 2 W in aria libera; 65 W solo con il contenitore tenuto a 25 °C su un dissipatore.",
  "onsemi TIP42C TO-220": "onsemi TIP42C TO-220",
  "onsemi MJE340G TO-220": "onsemi MJE340G TO-220",
  "TO-225 case. 20 W only with the case at 25 °C; no free-air power figure in the datasheet, so dissipation is not screened.":
      "Contenitore TO-225. 20 W solo con il contenitore a 25 °C; il datasheet non dà la potenza in aria libera, quindi la dissipazione non è controllata.",
  "onsemi 2N3055 TO-3": "onsemi 2N3055 TO-3",
  "TO-3, mounted on a heatsink and wired. The metal case is the collector. Free-air power not screened.":
      "TO-3, montato su dissipatore e collegato con fili. Il contenitore metallico è il collettore. Potenza in aria libera non controllata.",
  "onsemi MJ2955 TO-3": "onsemi MJ2955 TO-3",
  "onsemi MJL3281A TO-220": "onsemi MJL3281A TO-220",
  "TO-264, mounted on a heatsink and wired. Free-air power not screened.":
      "TO-264, montato su dissipatore e collegato con fili. Potenza in aria libera non controllata.",
  "onsemi MJL1302A TO-220": "onsemi MJL1302A TO-220",
  "Vishay IRFP240 TO-220": "Vishay IRFP240 TO-220",
  "TO-247AC, mounted on a heatsink and wired. Free-air power not screened.":
      "TO-247AC, montato su dissipatore e collegato con fili. Potenza in aria libera non controllata.",
  "JJ ECC82 (12AU7) Noval section 1": "JJ ECC82 (12AU7) Noval, sezione 1",
  "Dimensions and pinout only. The SPICE triode is generic, not this tube.":
      "Solo dimensioni e piedinatura. Il triodo SPICE è generico, non è questa valvola.",
  "JJ EL84 Noval power pentode": "JJ EL84 Noval, pentodo di potenza",
  "Noval base diagram in datasheet": "Schema dello zoccolo Noval nel datasheet",
  "Dimensions and pinout only, chassis socket and wires. The SPICE pentode is generic. Terminals sharing a pin number are joined inside the tube.":
      "Solo dimensioni e piedinatura, zoccolo a telaio e fili. Il pentodo SPICE è generico. I terminali con lo stesso numero di piedino sono uniti dentro la valvola.",
  "JJ EL34 Octal power pentode": "JJ EL34 Octal, pentodo di potenza",
  "Octal base diagram in datasheet": "Schema dello zoccolo Octal nel datasheet",
  "JJ KT88 Octal power pentode": "JJ KT88 Octal, pentodo di potenza",
  "JJ 6L6GC Octal power pentode": "JJ 6L6GC Octal, pentodo di potenza",
  "JJ 6V6S Octal power pentode": "JJ 6V6S Octal, pentodo di potenza",
  "Wire colours and lug numbers as in the datasheet drawing":
      "Colori dei fili e numeri dei terminali come nel disegno del datasheet",
  "Hammond 125H push-pull output, 10k : 8 ohm":
      "Hammond 125H uscita push-pull, 10k : 8 ohm",
  "Push-pull output transformer, secondary lug 4 and common lug 1. The red centre tap is not modelled, so it is offered only when no direct current flows in the primary. Primary inductance 5.6 H. The datasheet gives no temperature range or insulation voltage. Chassis mounted, wired.":
      "Trasformatore d'uscita push-pull, secondario sul terminale 4 e comune sul terminale 1. La presa centrale rossa non è modellata, quindi è proposto solo se nel primario non passa corrente continua. Induttanza primaria 5,6 H. Il datasheet non dà intervallo di temperatura né tensione di isolamento. Montaggio a telaio, con fili.",
  "Hammond 125H push-pull output, 10k : 4 ohm":
      "Hammond 125H uscita push-pull, 10k : 4 ohm",
  "Push-pull output transformer, secondary lug 3 and common lug 1. The red centre tap is not modelled, so it is offered only when no direct current flows in the primary. Primary inductance 5.6 H. The datasheet gives no temperature range or insulation voltage. Chassis mounted, wired.":
      "Trasformatore d'uscita push-pull, secondario sul terminale 3 e comune sul terminale 1. La presa centrale rossa non è modellata, quindi è proposto solo se nel primario non passa corrente continua. Induttanza primaria 5,6 H. Il datasheet non dà intervallo di temperatura né tensione di isolamento. Montaggio a telaio, con fili.",
  "Hammond 125H push-pull output, 10k : 2 ohm":
      "Hammond 125H uscita push-pull, 10k : 2 ohm",
  "Push-pull output transformer, secondary lug 2 and common lug 1. The red centre tap is not modelled, so it is offered only when no direct current flows in the primary. Primary inductance 5.6 H. The datasheet gives no temperature range or insulation voltage. Chassis mounted, wired.":
      "Trasformatore d'uscita push-pull, secondario sul terminale 2 e comune sul terminale 1. La presa centrale rossa non è modellata, quindi è proposto solo se nel primario non passa corrente continua. Induttanza primaria 5,6 H. Il datasheet non dà intervallo di temperatura né tensione di isolamento. Montaggio a telaio, con fili.",
};
