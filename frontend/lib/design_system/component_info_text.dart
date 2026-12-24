/// Short lessons on every component family, English and Italian side by side.
/// They explain the idea in plain words; a datasheet has the last word on a
/// real part.
library;

typedef Both = (String en, String it);

extension BothText on Both {
  String of(String locale) => locale.startsWith('it') ? $2 : $1;
}

/// One kind inside a family, such as the Zener among the diodes.
class InfoType {
  final String id;
  final Both name, text;
  const InfoType(this.id, this.name, this.text);
}

class ComponentInfo {
  /// What it is and an everyday picture of it.
  final Both theory, picture;

  /// What it is used for, and what to watch.
  final List<Both> uses, cautions;

  /// A formula in TeX, as [MathView] reads it, and what it says. In the prose
  /// a formula stands between dollar signs.
  final List<(String, Both)> formulas;
  final List<InfoType> types;
  const ComponentInfo({
    required this.theory,
    required this.picture,
    required this.uses,
    required this.cautions,
    required this.formulas,
    this.types = const [],
  });
}

/// The kind of [part] inside its family, when its model tells it.
String? infoTypeOf(Map part) {
  final kind = '${part['id'] ?? ' '}'[0];
  final model = '${part['model'] ?? ''}'.trim().toLowerCase();
  final card = RegExp(r'^\.model\s+\S+\s+([a-z]+)').firstMatch(model)?.group(1);
  if (model.startsWith('.') && card == null) return null;
  switch (kind) {
    case 'D':
      if (card != null) return null;
      for (final id in [
        'zener',
        'led',
        'schottky',
        'germanium',
        'rectifier',
        'varicap',
      ]) {
        if (model.startsWith(id)) return id;
      }
      return 'signal';
    case 'Q':
      if (model.startsWith('germanium')) return 'germanium';
      return (card ?? model) == 'pnp' ? 'pnp' : 'npn';
    case 'J':
      return (card ?? model) == 'pjf' ? 'p' : 'n';
    case 'M':
      return (card ?? model) == 'pmos' ? 'p' : 'n';
    case 'H':
      return model == 'pentode' ? 'pentode' : 'dual-triode';
    case 'P':
      return '${part['law'] ?? 'linear'}';
    case 'S':
      return model.isEmpty ? 'spst' : model;
    case 'K':
      return model.startsWith('xlr')
          ? 'xlr'
          : model.startsWith('rca')
          ? 'rca'
          : 'jack';
    case 'G':
      return model.startsWith('electret') || model.startsWith('cui-')
          ? 'electret'
          : model.startsWith('condenser') || model.startsWith('neumann')
          ? 'condenser'
          : model.startsWith('dynamic')
          ? 'dynamic'
          : null;
    case 'N':
      return model.isEmpty ? 'voltmeter' : model;
    case 'Y':
      return model.startsWith('headphone') ? 'headphone' : null;
  }
  return null;
}

const componentInfo = <String, ComponentInfo>{
  'R': ComponentInfo(
    theory: (
      'A resistor makes it harder for current to flow. The more ohms it has, the less current passes for the same voltage. The energy it takes from the circuit becomes heat.',
      'Un resistore rende più difficile il passaggio della corrente. Più ohm ha, meno corrente passa a parità di tensione. L’energia che toglie al circuito diventa calore.',
    ),
    picture: (
      'Think of a narrow stretch in a water pipe: the pressure is the voltage, the flow is the current.',
      'Pensa a una strozzatura in un tubo dell’acqua: la pressione è la tensione, la portata è la corrente.',
    ),
    uses: [
      (
        'Limiting the current in an LED or in a transistor base.',
        'Limitare la corrente in un LED o nella base di un transistor.',
      ),
      (
        'Dividing a voltage with two resistors in series.',
        'Dividere una tensione con due resistori in serie.',
      ),
      (
        'Setting gain and, with a capacitor, the cutoff of a filter.',
        'Fissare il guadagno e, con un condensatore, la frequenza di taglio di un filtro.',
      ),
    ],
    cautions: [
      (
        'Compute the power and choose a part rated for at least twice as much.',
        'Calcola la potenza e scegli un pezzo che ne regga almeno il doppio.',
      ),
      (
        'It has no polarity: either way round is fine.',
        'Non ha polarità: si può montare in entrambi i versi.',
      ),
    ],
    formulas: [
      (
        r'V = R \cdot I',
        (
          'Ohm’s law: voltage is resistance times current.',
          'Legge di Ohm: la tensione è la resistenza per la corrente.',
        ),
      ),
      (
        r'P = V \cdot I = R \cdot I^2',
        ('Power turned into heat.', 'Potenza trasformata in calore.'),
      ),
      (
        r'R_s = R_1 + R_2',
        ('Two in series add up.', 'Due in serie si sommano.'),
      ),
      (
        r'R_p = \frac{R_1 \cdot R_2}{R_1 + R_2}',
        (
          'Two in parallel: less than the smaller one.',
          'Due in parallelo: meno della più piccola.',
        ),
      ),
    ],
    types: [
      InfoType(
        'film',
        ('Metal or carbon film', 'A strato metallico o di carbone'),
        (
          'The common ones. Metal film is more precise and quieter.',
          'I più comuni. Quelli a strato metallico sono più precisi e meno rumorosi.',
        ),
      ),
      InfoType(
        'wire',
        ('Wirewound', 'A filo'),
        (
          'A wire around a core: made for high power. It also behaves a little like a coil.',
          'Un filo avvolto su un supporto: adatto a potenze elevate. Si comporta un po’ anche come una bobina.',
        ),
      ),
    ],
  ),
  'C': ComponentInfo(
    theory: (
      'A capacitor stores charge on two plates separated by an insulator. Its voltage cannot jump: it has to charge or discharge first. It stops a steady current and lets changes through, the faster the better.',
      'Un condensatore accumula carica su due armature separate da un isolante. La sua tensione non può saltare: prima deve caricarsi o scaricarsi. Blocca la corrente continua e lascia passare le variazioni, tanto meglio quanto più sono veloci.',
    ),
    picture: (
      'Like a small water tank: it fills and empties, and smooths the pressure.',
      'Come un piccolo serbatoio d’acqua: si riempie, si svuota e rende regolare la pressione.',
    ),
    uses: [
      (
        'Passing the audio signal and blocking the DC voltage between two stages.',
        'Far passare il segnale audio e bloccare la tensione continua fra due stadi.',
      ),
      (
        'Building filters together with resistors.',
        'Costruire filtri insieme ai resistori.',
      ),
      ('Smoothing a power supply.', 'Rendere stabile un’alimentazione.'),
    ],
    cautions: [
      (
        'Electrolytic and tantalum types have a plus and a minus: reversed, they can burst.',
        'Gli elettrolitici e quelli al tantalio hanno un più e un meno: al contrario possono scoppiare.',
      ),
      (
        'Choose a voltage rating above the highest voltage in the circuit. A charged one can hold energy after the power is off.',
        'Scegli una tensione nominale superiore alla massima del circuito. Da carico conserva energia anche a circuito spento.',
      ),
    ],
    formulas: [
      (
        r'i = C \cdot \frac{dv}{dt}',
        (
          'Current flows only while the voltage changes.',
          'La corrente passa solo mentre la tensione cambia.',
        ),
      ),
      (
        r'\tau = R \cdot C',
        (
          r'Time constant: after one $\tau$ it has reached 63 %, after five it is practically charged.',
          r'Costante di tempo: dopo un $\tau$ è al 63 %, dopo cinque è praticamente carico.',
        ),
      ),
      (
        r'X_C = \frac{1}{2\pi f C}',
        (
          'Its opposition to AC falls as the frequency rises.',
          'La sua opposizione alla corrente alternata cala al crescere della frequenza.',
        ),
      ),
      (
        r'f_c = \frac{1}{2\pi R C}',
        (
          'Cutoff frequency of an RC filter.',
          'Frequenza di taglio di un filtro RC.',
        ),
      ),
      (r'E = \frac{1}{2} C V^2', ('Stored energy.', 'Energia accumulata.')),
    ],
    types: [
      InfoType(
        'ceramic',
        ('Ceramic', 'Ceramico'),
        (
          'Small, no polarity. Good next to integrated circuits. Some types lose capacitance as the voltage rises.',
          'Piccolo, senza polarità. Adatto accanto ai circuiti integrati. Alcuni tipi perdono capacità quando la tensione sale.',
        ),
      ),
      InfoType(
        'film',
        ('Film', 'A film plastico'),
        (
          'Stable and linear, no polarity. A common choice for audio signals and filters.',
          'Stabile e lineare, senza polarità. Scelta comune per segnali audio e filtri.',
        ),
      ),
      InfoType(
        'electrolytic',
        ('Electrolytic', 'Elettrolitico'),
        (
          'A lot of capacitance in little space, for power supplies. It has polarity and it ages.',
          'Molta capacità in poco spazio, per le alimentazioni. Ha polarità e invecchia.',
        ),
      ),
    ],
  ),
  'L': ComponentInfo(
    theory: (
      'An inductor is a coil of wire. Current creates a magnetic field in it, and the field resists any change of that current. It lets a steady current through and holds back fast changes: the opposite of a capacitor.',
      'Un induttore è una bobina di filo. La corrente vi crea un campo magnetico, e il campo si oppone a ogni variazione di quella corrente. Lascia passare la corrente continua e frena le variazioni veloci: il contrario di un condensatore.',
    ),
    picture: (
      'Like a heavy flywheel: hard to start and hard to stop.',
      'Come un volano pesante: difficile da avviare e difficile da fermare.',
    ),
    uses: [
      (
        'Filters, for example in loudspeaker crossovers.',
        'Filtri, per esempio nei crossover degli altoparlanti.',
      ),
      (
        'Storing energy in switching power supplies.',
        'Accumulare energia negli alimentatori a commutazione.',
      ),
      (
        'Guitar pickups and wah circuits behave as inductors.',
        'I pickup delle chitarre e i circuiti wah si comportano da induttori.',
      ),
    ],
    cautions: [
      (
        'Opening the circuit suddenly creates a voltage spike. A diode across the coil protects the switch.',
        'Aprire il circuito di colpo crea un picco di tensione. Un diodo in parallelo alla bobina protegge l’interruttore.',
      ),
      (
        'Too much current saturates the core. The ideal model here does not.',
        'Troppa corrente satura il nucleo. Il modello ideale usato qui non satura.',
      ),
    ],
    formulas: [
      (
        r'v = L \cdot \frac{di}{dt}',
        (
          'Voltage appears only while the current changes.',
          'C’è tensione solo mentre la corrente cambia.',
        ),
      ),
      (
        r'X_L = 2\pi f L',
        (
          'Its opposition to AC grows with frequency.',
          'La sua opposizione alla corrente alternata cresce con la frequenza.',
        ),
      ),
      (
        r'\tau = \frac{L}{R}',
        (
          'Time constant with a resistor in series.',
          'Costante di tempo con un resistore in serie.',
        ),
      ),
      (r'E = \frac{1}{2} L I^2', ('Stored energy.', 'Energia accumulata.')),
    ],
    types: [
      InfoType(
        'air',
        ('Air core', 'In aria'),
        (
          'Never saturates, but needs many turns.',
          'Non satura mai, ma richiede molte spire.',
        ),
      ),
      InfoType(
        'ferrite',
        ('Ferrite or iron core', 'Con nucleo in ferrite o ferro'),
        (
          'More inductance in the same space, up to a current limit.',
          'Più induttanza nello stesso spazio, fino a un limite di corrente.',
        ),
      ),
    ],
  ),
  'V': ComponentInfo(
    theory: (
      'A voltage source keeps a chosen voltage between its two terminals. It stands for a battery, a power supply or a signal such as a guitar. The ideal one gives any current the circuit asks for; a real one drops a little when the current grows.',
      'Un generatore di tensione mantiene una tensione scelta fra i suoi due terminali. Rappresenta una batteria, un alimentatore o un segnale come quello di una chitarra. Quello ideale fornisce tutta la corrente richiesta; quello reale cala un po’ quando la corrente cresce.',
    ),
    picture: (
      'Like a pump that keeps the same pressure.',
      'Come una pompa che mantiene sempre la stessa pressione.',
    ),
    uses: [
      ('Powering the circuit.', 'Alimentare il circuito.'),
      (
        'Applying a test signal: sine, square, pulse or a WAV file.',
        'Applicare un segnale di prova: sinusoide, onda quadra, impulso o un file WAV.',
      ),
    ],
    cautions: [
      (
        'Never short it: in reality the current would be limited only by its small internal resistance.',
        'Non metterlo mai in corto: nella realtà la corrente sarebbe limitata solo dalla piccola resistenza interna.',
      ),
      (
        'Voltages above 24 V and the mains can kill. Here they are for simulation.',
        'Tensioni oltre 24 V e la rete elettrica possono uccidere. Qui servono alla simulazione.',
      ),
    ],
    formulas: [
      (
        r'V = E - R_i \cdot I',
        (
          r'Real source: the internal resistance $R_i$ takes a part of E.',
          r'Generatore reale: la resistenza interna $R_i$ si prende una parte di E.',
        ),
      ),
      (
        r'v\left(t\right) = A \cdot \sin\left(2\pi f t\right)',
        (
          'Sine of amplitude A and frequency f.',
          'Sinusoide di ampiezza A e frequenza f.',
        ),
      ),
      (
        r'V_{RMS} = \frac{A}{\sqrt{2}}',
        (
          'Effective value of a sine: the one a multimeter shows.',
          'Valore efficace di una sinusoide: quello che mostra il multimetro.',
        ),
      ),
    ],
  ),
  'I': ComponentInfo(
    theory: (
      'A current source pushes the same current whatever is connected to it. The voltage follows from the circuit. It is less familiar than a battery, but it is found inside almost every amplifier, made with transistors.',
      'Un generatore di corrente spinge sempre la stessa corrente, qualunque cosa sia collegata. La tensione dipende dal circuito. È meno familiare di una batteria, ma si trova dentro quasi tutti gli amplificatori, realizzato con transistor.',
    ),
    picture: (
      'Like a pump that always moves the same litres per minute.',
      'Come una pompa che sposta sempre gli stessi litri al minuto.',
    ),
    uses: [
      (
        'Biasing transistors and driving LEDs.',
        'Polarizzare transistor e pilotare LED.',
      ),
      (
        'Modelling a sensor that delivers a current.',
        'Rappresentare un sensore che fornisce una corrente.',
      ),
    ],
    cautions: [
      (
        'Never leave it open: an ideal one would raise the voltage without limit.',
        'Non lasciarlo aperto: quello ideale alzerebbe la tensione senza limite.',
      ),
    ],
    formulas: [
      (
        r'V = I \cdot R',
        (
          'The load decides the voltage.',
          'È il carico a decidere la tensione.',
        ),
      ),
      (
        r'I = I_s - \frac{V}{R_o}',
        (
          r'Real source: a part of the current $I_s$ is lost in the output resistance $R_o$.',
          r'Generatore reale: una parte della corrente $I_s$ si perde nella resistenza d’uscita $R_o$.',
        ),
      ),
    ],
  ),
  'D': ComponentInfo(
    theory: (
      'A diode lets current through in one direction only, from anode to cathode. It joins two pieces of semiconductor, one with spare electrons and one with gaps for them. In the right direction it starts to conduct when the voltage is high enough, about 0.6 V in silicon; in the other it blocks.',
      'Un diodo lascia passare la corrente in un solo verso, dall’anodo al catodo. Unisce due pezzi di semiconduttore, uno con elettroni in più e uno con posti liberi per accoglierli. Nel verso giusto comincia a condurre quando la tensione è abbastanza alta, circa 0,6 V nel silicio; nell’altro blocca.',
    ),
    picture: (
      'Like a one-way valve with a spring: a small push is needed to open it.',
      'Come una valvola di non ritorno con una molla: serve una piccola spinta per aprirla.',
    ),
    uses: [
      (
        'Turning AC into DC in a power supply.',
        'Trasformare la corrente alternata in continua in un alimentatore.',
      ),
      (
        'Clipping a signal: this is how many distortion pedals work.',
        'Tagliare i picchi di un segnale: così funzionano molti pedali di distorsione.',
      ),
      (
        'Protecting a circuit from reversed polarity.',
        'Proteggere un circuito dalla polarità invertita.',
      ),
    ],
    cautions: [
      (
        'The band on the body marks the cathode.',
        'La fascia sul corpo indica il catodo.',
      ),
      (
        'Above its threshold the current grows very fast: put a resistor in series.',
        'Oltre la soglia la corrente cresce molto in fretta: metti un resistore in serie.',
      ),
    ],
    formulas: [
      (
        r'I = I_s \left( e^{V / \left(n V_T\right)} - 1 \right)',
        (
          r'Shockley’s equation. $I_s$ is the tiny reverse current, n a number between 1 and 2.',
          r'Equazione di Shockley. $I_s$ è la piccolissima corrente inversa, n un numero fra 1 e 2.',
        ),
      ),
      (
        r'V_T = \frac{k T}{q} \approx 26\,\text{mV}',
        (
          'Thermal voltage at room temperature.',
          'Tensione termica a temperatura ambiente.',
        ),
      ),
      (
        r'R = \frac{V_s - V_d}{I}',
        (
          'Series resistor for a wanted current: supply minus diode voltage, divided by the current.',
          'Resistore in serie per la corrente voluta: alimentazione meno tensione del diodo, diviso la corrente.',
        ),
      ),
    ],
    types: [
      InfoType(
        'signal',
        ('Silicon signal diode', 'Diodo di segnale al silicio'),
        (
          'Small and fast, for weak currents. It conducts at about 0.6–0.7 V. Used to clip, protect and route signals.',
          'Piccolo e veloce, per correnti deboli. Conduce a circa 0,6–0,7 V. Si usa per tagliare, proteggere e smistare segnali.',
        ),
      ),
      InfoType(
        'rectifier',
        ('Rectifier diode', 'Diodo raddrizzatore'),
        (
          'Made for large currents and high reverse voltages, but slow. It is the diode of power supplies.',
          'Fatto per correnti forti e tensioni inverse elevate, ma lento. È il diodo degli alimentatori.',
        ),
      ),
      InfoType(
        'zener',
        ('Zener diode', 'Diodo Zener'),
        (
          'Made to work in reverse. Forwards it is an ordinary diode; backwards it blocks up to a precise voltage, then conducts and holds that voltage almost constant. Connect it with the cathode to the plus and always with a series resistor. It gives a small voltage reference, limits peaks and protects inputs.',
          'È fatto per lavorare al contrario. In diretta è un diodo normale; in inversa blocca fino a una tensione precisa, poi conduce e mantiene quella tensione quasi costante. Si collega con il catodo al più e sempre con un resistore in serie. Serve come piccolo riferimento di tensione, per limitare i picchi e proteggere gli ingressi.',
        ),
      ),
      InfoType(
        'led',
        ('LED', 'LED'),
        (
          'A diode that gives light when current passes. The voltage depends on the colour: about 2 V for red, about 3 V for blue and white. It always needs a series resistor.',
          'Un diodo che emette luce quando passa corrente. La tensione dipende dal colore: circa 2 V per il rosso, circa 3 V per blu e bianco. Richiede sempre un resistore in serie.',
        ),
      ),
      InfoType(
        'schottky',
        ('Schottky diode', 'Diodo Schottky'),
        (
          'A junction between metal and semiconductor. It conducts at a lower voltage, about 0.2–0.4 V, and switches very fast, so it wastes less energy. It leaks more in reverse.',
          'Una giunzione fra metallo e semiconduttore. Conduce a una tensione più bassa, circa 0,2–0,4 V, e commuta molto in fretta, quindi spreca meno energia. In inversa perde di più.',
        ),
      ),
      InfoType(
        'germanium',
        ('Germanium diode', 'Diodo al germanio'),
        (
          'An older material that starts to conduct at about 0.2–0.3 V, gradually. Found in crystal radios and in distortion pedals with a softer clipping.',
          'Un materiale più antico che comincia a condurre a circa 0,2–0,3 V, in modo graduale. Si trova nelle radio a cristallo e nei pedali di distorsione dal taglio più morbido.',
        ),
      ),
      InfoType(
        'varicap',
        ('Varicap', 'Varicap'),
        (
          'Used in reverse as a capacitor whose value changes with the voltage. It tunes radios and oscillators.',
          'Usato in inversa come condensatore la cui capacità cambia con la tensione. Sintonizza radio e oscillatori.',
        ),
      ),
    ],
  ),
  'Q': ComponentInfo(
    theory: (
      'A bipolar transistor uses a small current to control a large one. It has three terminals: base, collector and emitter. A small current into the base opens the way from collector to emitter. Depending on how it is biased, it amplifies a signal or works as a switch.',
      'Un transistor bipolare usa una piccola corrente per comandarne una grande. Ha tre terminali: base, collettore ed emettitore. Una piccola corrente nella base apre il passaggio fra collettore ed emettitore. A seconda di come viene polarizzato, amplifica un segnale o fa da interruttore.',
    ),
    picture: (
      'Like a tap: a light turn of the handle, the base, controls a strong flow.',
      'Come un rubinetto: un piccolo giro della manopola, la base, comanda un flusso forte.',
    ),
    uses: [
      (
        'Amplifying weak signals, for example in a preamplifier or a fuzz.',
        'Amplificare segnali deboli, per esempio in un preamplificatore o in un fuzz.',
      ),
      (
        'Switching relays, LEDs and motors.',
        'Accendere e spegnere relè, LED e motori.',
      ),
      (
        'Emitter follower: it copies the voltage and delivers more current.',
        'Inseguitore di emettitore: copia la tensione e fornisce più corrente.',
      ),
    ],
    cautions: [
      (
        r'The gain $\beta$ changes a lot from piece to piece: a good circuit does not depend on it.',
        r'Il guadagno $\beta$ cambia molto da un pezzo all’altro: un buon circuito non dipende dal suo valore.',
      ),
      (
        'The order of the pins changes between models. Check the datasheet.',
        'L’ordine dei piedini cambia da un modello all’altro. Controlla il datasheet.',
      ),
      (
        'Respect maximum collector current, voltage and power.',
        'Rispetta corrente di collettore, tensione e potenza massime.',
      ),
    ],
    formulas: [
      (
        r'I_C = \beta \cdot I_B',
        (
          r'Active region: the collector current is $\beta$ times the base current.',
          r'Regione attiva: la corrente di collettore è $\beta$ volte quella di base.',
        ),
      ),
      (
        r'I_E = I_C + I_B',
        (
          'What enters must leave through the emitter.',
          'Ciò che entra esce dall’emettitore.',
        ),
      ),
      (
        r'I_C \approx I_s \cdot e^{V_{BE} / V_T}',
        (
          'A few millivolts on the base change the current a lot.',
          'Pochi millivolt sulla base cambiano molto la corrente.',
        ),
      ),
      (
        r'g_m = \frac{I_C}{V_T}',
        (
          'Transconductance: how strongly the base voltage drives the current.',
          'Transconduttanza: quanto la tensione di base comanda la corrente.',
        ),
      ),
      (
        r'A_v \approx -\frac{R_C}{R_E}',
        (
          'Gain of a common emitter with an emitter resistor. The minus means inverted.',
          'Guadagno di un emettitore comune con resistore di emettitore. Il meno indica che inverte.',
        ),
      ),
    ],
    types: [
      InfoType(
        'npn',
        ('NPN transistor', 'Transistor NPN'),
        (
          'The most common. Current flows from collector to emitter when the base is about 0.6–0.7 V above the emitter. The arrow of the symbol points outwards.',
          'Il più comune. La corrente va dal collettore all’emettitore quando la base è circa 0,6–0,7 V sopra l’emettitore. La freccia del simbolo punta verso l’esterno.',
        ),
      ),
      InfoType(
        'pnp',
        ('PNP transistor', 'Transistor PNP'),
        (
          'The mirror image of the NPN: voltages and currents are reversed. It conducts when the base is about 0.6–0.7 V below the emitter. The arrow points inwards.',
          'L’immagine speculare dell’NPN: tensioni e correnti sono invertite. Conduce quando la base è circa 0,6–0,7 V sotto l’emettitore. La freccia punta verso l’interno.',
        ),
      ),
      InfoType(
        'germanium',
        ('Germanium transistor', 'Transistor al germanio'),
        (
          'The first transistors, used in the fuzz pedals of the sixties. It needs only 0.2–0.3 V on the base, but leaks current and changes with temperature.',
          'I primi transistor, usati nei fuzz degli anni Sessanta. Alla base bastano 0,2–0,3 V, ma ha corrente di perdita e cambia con la temperatura.',
        ),
      ),
    ],
  ),
  'J': ComponentInfo(
    theory: (
      'A JFET controls a current with a voltage. Between drain and source there is a channel that is open at rest. A voltage on the gate squeezes the channel until it closes. The gate takes almost no current, so it does not load the signal.',
      'Un JFET comanda una corrente con una tensione. Fra drain e source c’è un canale che a riposo è aperto. Una tensione sul gate stringe il canale fino a chiuderlo. Il gate non assorbe quasi corrente, quindi non appesantisce il segnale.',
    ),
    picture: (
      'Like a hose you squeeze with your fingers: released, water flows; squeezed, it stops.',
      'Come un tubo di gomma che stringi con le dita: rilasciato l’acqua passa, stretto si ferma.',
    ),
    uses: [
      (
        'Preamplifiers for guitar pickups and microphones.',
        'Preamplificatori per pickup di chitarra e microfoni.',
      ),
      (
        'Electronic switches for audio and variable resistors.',
        'Interruttori elettronici per l’audio e resistenze variabili.',
      ),
    ],
    cautions: [
      (
        r'$I_{DSS}$ and $V_P$ vary a lot between pieces of the same model.',
        r'$I_{DSS}$ e $V_P$ variano molto fra pezzi dello stesso modello.',
      ),
      (
        'Keep the gate junction reversed: a forward gate takes current.',
        'Mantieni la giunzione del gate in inversa: in diretta il gate assorbe corrente.',
      ),
    ],
    formulas: [
      (
        r'I_D = I_{DSS} \left( 1 - \frac{V_{GS}}{V_P} \right)^2',
        (
          r'Current in the active region. $I_{DSS}$ is the current with the gate at the source voltage, $V_P$ closes the channel.',
          r'Corrente nella regione attiva. $I_{DSS}$ è la corrente con il gate alla tensione del source, $V_P$ chiude il canale.',
        ),
      ),
      (
        r'g_m = \frac{2 \sqrt{I_{DSS} \cdot I_D}}{\left|V_P\right|}',
        (
          'How much the gate voltage moves the current.',
          'Quanto la tensione di gate muove la corrente.',
        ),
      ),
      (
        r'A_v \approx -g_m \cdot R_D',
        (
          'Gain of a common source stage with a bypassed source.',
          'Guadagno di uno stadio a source comune con source a massa per il segnale.',
        ),
      ),
    ],
    types: [
      InfoType(
        'n',
        ('N-channel JFET', 'JFET a canale N'),
        (
          'The usual one. It closes with a gate voltage below the source.',
          'Il più usato. Si chiude con una tensione di gate più bassa del source.',
        ),
      ),
      InfoType(
        'p',
        ('P-channel JFET', 'JFET a canale P'),
        (
          'The opposite signs: it closes with a gate voltage above the source.',
          'Segni opposti: si chiude con una tensione di gate più alta del source.',
        ),
      ),
    ],
  ),
  'M': ComponentInfo(
    theory: (
      'A MOSFET is a transistor whose gate is insulated by a very thin layer of oxide. The usual type is off at rest: when the gate voltage passes a threshold, a channel appears between drain and source and current flows. At rest the gate takes no current.',
      'Un MOSFET è un transistor con il gate isolato da uno strato sottilissimo di ossido. Il tipo più comune a riposo è spento: quando la tensione di gate supera una soglia, fra drain e source si forma un canale e passa corrente. A riposo il gate non assorbe corrente.',
    ),
    picture: (
      'Like a gate opened by a magnet: you never touch the flow, you only bring the magnet closer.',
      'Come un cancello aperto da una calamita: non tocchi il flusso, avvicini soltanto la calamita.',
    ),
    uses: [
      (
        'Switching loads with little loss: motors, lamps, power supplies.',
        'Comandare carichi con poche perdite: motori, lampade, alimentatori.',
      ),
      (
        'Audio power amplifiers and signal boosters.',
        'Amplificatori di potenza audio e booster di segnale.',
      ),
      (
        'All digital chips are made of MOSFETs.',
        'Tutti i chip digitali sono fatti di MOSFET.',
      ),
    ],
    cautions: [
      (
        'The threshold is where it begins to conduct, not where it is fully on.',
        'La soglia è il punto in cui comincia a condurre, non quello in cui è del tutto acceso.',
      ),
      (
        'Static electricity can pierce the gate: handle with care.',
        'L’elettricità statica può forare il gate: maneggialo con cura.',
      ),
    ],
    formulas: [
      (
        r'I_D = \frac{1}{2} K \left( V_{GS} - V_{th} \right)^2',
        (
          r'Current in saturation, above the threshold $V_{th}$.',
          r'Corrente in saturazione, sopra la soglia $V_{th}$.',
        ),
      ),
      (
        r'g_m = K \left( V_{GS} - V_{th} \right)',
        (
          'How much the gate voltage moves the current.',
          'Quanto la tensione di gate muove la corrente.',
        ),
      ),
      (
        r'P = R_{DS(on)} \cdot I^2',
        (
          'Heat when it works as a closed switch.',
          'Calore quando lavora come interruttore chiuso.',
        ),
      ),
    ],
    types: [
      InfoType(
        'n',
        ('N-channel MOSFET', 'MOSFET a canale N'),
        (
          'Turns on with a gate voltage above the source. Usually placed between the load and ground.',
          'Si accende con una tensione di gate più alta del source. Di solito si mette fra il carico e la massa.',
        ),
      ),
      InfoType(
        'p',
        ('P-channel MOSFET', 'MOSFET a canale P'),
        (
          'Turns on with a gate voltage below the source. Handy between the supply and the load.',
          'Si accende con una tensione di gate più bassa del source. Comodo fra l’alimentazione e il carico.',
        ),
      ),
    ],
  ),
  'P': ComponentInfo(
    theory: (
      'A potentiometer is a resistor with a third contact, the wiper, that slides along it. Turning the shaft moves the wiper and changes how the resistance is split into two parts. With a voltage across the ends, the wiper picks up a fraction of it.',
      'Un potenziometro è un resistore con un terzo contatto, il cursore, che scorre lungo la pista. Girando l’albero il cursore si sposta e cambia come la resistenza si divide in due parti. Con una tensione fra gli estremi, il cursore ne preleva una frazione.',
    ),
    picture: (
      'Like a volume knob: at one end silence, at the other everything.',
      'Come la manopola del volume: da un lato silenzio, dall’altro tutto.',
    ),
    uses: [
      ('Volume and tone controls.', 'Controlli di volume e tono.'),
      (
        'Setting a gain or a voltage by hand.',
        'Regolare a mano un guadagno o una tensione.',
      ),
      (
        'Variable resistor, using the wiper and one end.',
        'Resistenza variabile, usando il cursore e un estremo.',
      ),
    ],
    cautions: [
      (
        'A load on the wiper lowers the output and bends the curve: see the graph.',
        'Un carico sul cursore abbassa l’uscita e piega la curva: guarda il grafico.',
      ),
      (
        'It carries little power: it is not a dimmer for lamps.',
        'Regge poca potenza: non è un regolatore per lampade.',
      ),
    ],
    formulas: [
      (
        r'V_{out} = V_{in} \cdot x',
        (
          'Without load. x is the position, from 0 to 1.',
          'Senza carico. x è la posizione, da 0 a 1.',
        ),
      ),
      (
        r'V_{out} = V_{in} \cdot \frac{x}{1 + x \left(1 - x\right) \frac{R}{R_L}}',
        (
          r'With a load $R_L$ on the wiper.',
          r'Con un carico $R_L$ sul cursore.',
        ),
      ),
    ],
    types: [
      InfoType(
        'linear',
        ('Linear potentiometer', 'Potenziometro lineare'),
        (
          'Half a turn gives half the resistance. Suited to tone, balance and settings.',
          'A metà corsa dà metà della resistenza. Adatto a toni, bilanciamento e regolazioni.',
        ),
      ),
      InfoType(
        'log',
        ('Logarithmic potentiometer', 'Potenziometro logaritmico'),
        (
          'Changes slowly at first, then quickly. It follows the ear, so it is the one for volume.',
          'Cambia lentamente all’inizio e poi in fretta. Segue l’orecchio, quindi è quello per il volume.',
        ),
      ),
      InfoType(
        'reverse-log',
        ('Reverse logarithmic', 'Logaritmico inverso'),
        (
          'The opposite curve, used in some gain and speed controls.',
          'La curva opposta, usata in alcuni controlli di guadagno e velocità.',
        ),
      ),
    ],
  ),
  'U': ComponentInfo(
    theory: (
      'An operational amplifier multiplies the difference between its two inputs by a huge number. Alone it would be too much, so part of the output is sent back to the inverting input: this is feedback. With feedback the resistors around it decide the gain, not the chip.',
      'Un amplificatore operazionale moltiplica la differenza fra i suoi due ingressi per un numero enorme. Da solo sarebbe troppo, perciò una parte dell’uscita torna all’ingresso invertente: è la retroazione. Con la retroazione il guadagno lo decidono i resistori intorno, non il chip.',
    ),
    picture: (
      'Like a driver who keeps correcting the wheel until the car is exactly on the line.',
      'Come chi guida e corregge di continuo il volante finché l’auto è esattamente sulla linea.',
    ),
    uses: [
      (
        'Amplifiers with a precise gain.',
        'Amplificatori con un guadagno preciso.',
      ),
      ('Active filters, mixers and buffers.', 'Filtri attivi, mixer e buffer.'),
      (
        'Comparing two voltages, without feedback.',
        'Confrontare due tensioni, senza retroazione.',
      ),
    ],
    cautions: [
      (
        'The output of a real one stops near the supply voltages: beyond that it clips.',
        'In uno reale l’uscita si ferma vicino alle tensioni di alimentazione: oltre, taglia il segnale.',
      ),
      (
        'More gain means less bandwidth. The ideal model here ignores this limit.',
        'Più guadagno significa meno banda. Il modello ideale usato qui trascura questo limite.',
      ),
    ],
    formulas: [
      (
        r'V_{out} = A \left( V_+ - V_- \right)',
        (
          'A is the open-loop gain, often above 100 000.',
          'A è il guadagno ad anello aperto, spesso oltre 100 000.',
        ),
      ),
      (
        r'G = 1 + \frac{R_2}{R_1}',
        ('Non-inverting amplifier.', 'Amplificatore non invertente.'),
      ),
      (
        r'G = -\frac{R_2}{R_1}',
        ('Inverting amplifier.', 'Amplificatore invertente.'),
      ),
      (
        r'B \approx \frac{\text{GBW}}{G}',
        (
          'Bandwidth: the gain-bandwidth product divided by the gain.',
          'Banda: il prodotto guadagno-banda diviso il guadagno.',
        ),
      ),
    ],
    types: [
      InfoType(
        'bipolar',
        ('Bipolar input', 'Con ingresso bipolare'),
        (
          'Low voltage noise: good with low-resistance sources such as microphones.',
          'Basso rumore di tensione: adatto a sorgenti a bassa resistenza, come i microfoni.',
        ),
      ),
      InfoType(
        'fet',
        ('FET input', 'Con ingresso a FET'),
        (
          'Takes almost no current at the inputs: good for guitar pickups.',
          'Non assorbe quasi corrente agli ingressi: adatto ai pickup di chitarra.',
        ),
      ),
      InfoType(
        'comparator',
        ('Comparator', 'Comparatore'),
        (
          'Made to work without feedback: the output is only high or low.',
          'Fatto per lavorare senza retroazione: l’uscita è solo alta o bassa.',
        ),
      ),
    ],
  ),
  'S': ComponentInfo(
    theory: (
      'A switch opens or closes a path for the current. Closed, it is almost a wire; open, almost nothing passes. Poles say how many separate circuits it moves together, throws say how many positions each one can take.',
      'Un interruttore apre o chiude una strada alla corrente. Chiuso è quasi un filo; aperto non passa quasi nulla. I poli dicono quanti circuiti separati muove insieme, le vie quante posizioni può prendere ciascuno.',
    ),
    picture: ('Like a drawbridge.', 'Come un ponte levatoio.'),
    uses: [
      ('Turning a circuit on and off.', 'Accendere e spegnere un circuito.'),
      (
        'Choosing between two paths, such as effect and bypass in a pedal.',
        'Scegliere fra due strade, come effetto e bypass in un pedale.',
      ),
    ],
    cautions: [
      (
        'Contacts bounce for a few milliseconds and have limits of voltage and current.',
        'I contatti rimbalzano per qualche millisecondo e hanno limiti di tensione e corrente.',
      ),
    ],
    formulas: [
      (
        r'V = R_{on} \cdot I',
        (
          'A closed contact loses very little: Ron is a fraction of an ohm.',
          'Un contatto chiuso perde pochissimo: Ron è una frazione di ohm.',
        ),
      ),
    ],
    types: [
      InfoType(
        'spst',
        ('SPST', 'SPST'),
        (
          'One circuit, open or closed: the light switch.',
          'Un circuito, aperto o chiuso: l’interruttore della luce.',
        ),
      ),
      InfoType(
        'spdt',
        ('SPDT', 'SPDT'),
        (
          'One circuit sent to one of two paths.',
          'Un circuito inviato a una di due strade.',
        ),
      ),
      InfoType(
        'dpdt',
        ('DPDT', 'DPDT'),
        (
          'Two SPDT moved together: useful to reverse a polarity.',
          'Due SPDT mossi insieme: utile per invertire una polarità.',
        ),
      ),
      InfoType(
        '3pdt',
        ('3PDT', '3PDT'),
        (
          'Three together: the footswitch of many pedals, with bypass and LED.',
          'Tre insieme: il pulsante a pedale di molti effetti, con bypass e LED.',
        ),
      ),
    ],
  ),
  'K': ComponentInfo(
    theory: (
      'A connector brings signals in and out of the circuit. One contact carries the signal, the other is the shield, which is tied to ground and keeps noise away. Balanced connectors carry the signal twice, once inverted, so noise picked up on the way cancels.',
      'Un connettore porta i segnali dentro e fuori dal circuito. Un contatto porta il segnale, l’altro è lo schermo, collegato a massa, che tiene lontani i disturbi. I connettori bilanciati portano il segnale due volte, una invertita, così i disturbi raccolti lungo il cavo si annullano.',
    ),
    picture: (
      'Like the door of a house: it decides who enters and where.',
      'Come la porta di casa: decide chi entra e da dove.',
    ),
    uses: [
      (
        'Guitar, line, headphone and microphone inputs and outputs.',
        'Ingressi e uscite per chitarra, linea, cuffie e microfoni.',
      ),
    ],
    cautions: [
      (
        'Check the pinout on the real part: the same shape can have different contacts.',
        'Controlla la piedinatura sul pezzo reale: la stessa forma può avere contatti diversi.',
      ),
    ],
    formulas: [
      (
        r'V = V_{hot} - V_{cold}',
        (
          'Balanced line: the noise common to both wires disappears.',
          'Linea bilanciata: il disturbo comune ai due fili sparisce.',
        ),
      ),
    ],
    types: [
      InfoType(
        'jack',
        ('Jack', 'Jack'),
        (
          'TS has tip and sleeve, for mono. TRS adds a ring, for stereo or balanced signals.',
          'Il TS ha punta e manica, per il mono. Il TRS aggiunge un anello, per lo stereo o i segnali bilanciati.',
        ),
      ),
      InfoType(
        'xlr',
        ('XLR', 'XLR'),
        (
          'Three pins: 1 shield, 2 hot, 3 cold. The connector of microphones.',
          'Tre contatti: 1 schermo, 2 caldo, 3 freddo. È il connettore dei microfoni.',
        ),
      ),
      InfoType(
        'rca',
        ('RCA', 'RCA'),
        (
          'Signal in the centre, shield around. Used by home audio equipment.',
          'Segnale al centro, schermo intorno. Usato negli impianti audio domestici.',
        ),
      ),
    ],
  ),
  'F': ComponentInfo(
    theory: (
      'A transformer has two coils around the same core. An alternating current in the first creates a changing magnetic field, and the field creates a voltage in the second. The ratio of the turns decides the voltage. It does not work with a steady current.',
      'Un trasformatore ha due bobine attorno allo stesso nucleo. Una corrente alternata nella prima crea un campo magnetico variabile, e il campo crea una tensione nella seconda. Il rapporto fra le spire decide la tensione. Con la corrente continua non funziona.',
    ),
    picture: (
      'Like the gears of a bicycle: more speed, less force, and the reverse.',
      'Come il cambio della bicicletta: più velocità e meno forza, o il contrario.',
    ),
    uses: [
      (
        'Lowering the mains voltage in a power supply.',
        'Abbassare la tensione di rete in un alimentatore.',
      ),
      (
        'Matching a tube to a loudspeaker.',
        'Adattare una valvola a un altoparlante.',
      ),
      (
        'Separating two circuits electrically.',
        'Separare elettricamente due circuiti.',
      ),
    ],
    cautions: [
      (
        'A winding connected to the mains is deadly. Here it is only simulated.',
        'Un avvolgimento collegato alla rete è mortale. Qui viene solo simulato.',
      ),
      (
        'A real core saturates and loses energy; the model used here is linear.',
        'Un nucleo reale satura e disperde energia; il modello usato qui è lineare.',
      ),
    ],
    formulas: [
      (
        r'\frac{V_2}{V_1} = \frac{N_2}{N_1}',
        ('The voltages follow the turns.', 'Le tensioni seguono le spire.'),
      ),
      (
        r'\frac{I_2}{I_1} = \frac{N_1}{N_2}',
        (
          'The currents do the opposite: the power stays the same.',
          'Le correnti fanno il contrario: la potenza resta uguale.',
        ),
      ),
      (
        r'Z_1 = Z_2 \left( \frac{N_1}{N_2} \right)^2',
        (
          'How a load looks from the primary.',
          'Come il primario vede il carico.',
        ),
      ),
    ],
    types: [
      InfoType(
        'power',
        ('Power transformer', 'Di alimentazione'),
        (
          'Works at 50 or 60 Hz and changes the mains voltage.',
          'Lavora a 50 o 60 Hz e cambia la tensione di rete.',
        ),
      ),
      InfoType(
        'output',
        ('Output transformer', 'Di uscita'),
        (
          'Turns the high voltage and small current of a tube into what a loudspeaker needs.',
          'Trasforma l’alta tensione e la poca corrente di una valvola in ciò che serve a un altoparlante.',
        ),
      ),
    ],
  ),
  'T': ComponentInfo(
    theory: (
      'A triode is a vacuum tube with three electrodes. A heated cathode releases electrons, the plate attracts them with a high positive voltage, and the grid in between lets more or fewer through. A small change on the grid makes a large change at the plate: it amplifies.',
      'Un triodo è una valvola a vuoto con tre elettrodi. Il catodo riscaldato libera elettroni, la placca li attira con un’alta tensione positiva, e la griglia in mezzo ne lascia passare di più o di meno. Una piccola variazione sulla griglia ne produce una grande sulla placca: amplifica.',
    ),
    picture: (
      'Like a Venetian blind between the sun and a room: a small tilt changes the light a lot.',
      'Come una veneziana fra il sole e la stanza: basta inclinarla poco per cambiare molto la luce.',
    ),
    uses: [
      (
        'Preamplifiers for guitar and hi-fi.',
        'Preamplificatori per chitarra e hi-fi.',
      ),
      (
        'Small power stages with a mild distortion.',
        'Piccoli stadi di potenza con una distorsione morbida.',
      ),
    ],
    cautions: [
      (
        'It works with hundreds of volts, and the capacitors stay charged after switch-off: it can kill.',
        'Lavora con centinaia di volt, e i condensatori restano carichi dopo lo spegnimento: può uccidere.',
      ),
      (
        'It needs a separate supply for the heater.',
        'Richiede un’alimentazione separata per il filamento.',
      ),
    ],
    formulas: [
      (
        r'I_a = G \left( V_g + \frac{V_a}{\mu} \right)^{3/2}',
        (
          r'Ideal law: plate current from grid voltage $V_g$ and plate voltage $V_a$.',
          r'Legge ideale: corrente di placca dalla tensione di griglia $V_g$ e di placca $V_a$.',
        ),
      ),
      (
        r'\mu = g_m \cdot r_a',
        (
          'Amplification factor: transconductance times plate resistance.',
          'Fattore di amplificazione: transconduttanza per resistenza di placca.',
        ),
      ),
      (
        r'A_v = -\mu \cdot \frac{R_a}{R_a + r_a}',
        (
          r'Gain with a plate resistor $R_a$ and a bypassed cathode.',
          r'Guadagno con un resistore di placca $R_a$ e catodo a massa per il segnale.',
        ),
      ),
    ],
    types: [
      InfoType(
        'high',
        ('High μ', 'Ad alto μ'),
        (
          'A lot of gain, little current: guitar preamplifiers.',
          'Molto guadagno, poca corrente: preamplificatori per chitarra.',
        ),
      ),
      InfoType(
        'low',
        ('Low μ', 'A basso μ'),
        (
          'Less gain, more current: drivers and output stages.',
          'Meno guadagno, più corrente: stadi pilota e finali.',
        ),
      ),
    ],
  ),
  'H': ComponentInfo(
    theory: (
      'Many tubes hold more than one section, or more than one grid, in the same glass. The heater warms the cathode, the cathode releases electrons and the grids control how many reach the plate. The symbol shows every terminal, heater included.',
      'Molte valvole contengono più di una sezione, o più di una griglia, nello stesso vetro. Il filamento scalda il catodo, il catodo libera elettroni e le griglie decidono quanti arrivano alla placca. Il simbolo mostra tutti i terminali, filamento compreso.',
    ),
    picture: (
      'Like two taps in the same body, or one tap with several filters.',
      'Come due rubinetti nello stesso corpo, o uno solo con più filtri.',
    ),
    uses: [
      (
        'Two gain stages in one tube.',
        'Due stadi di guadagno in una sola valvola.',
      ),
      (
        'Power stages of guitar and hi-fi amplifiers.',
        'Stadi finali di amplificatori per chitarra e hi-fi.',
      ),
    ],
    cautions: [
      (
        'It works with hundreds of volts, and the capacitors stay charged after switch-off: it can kill.',
        'Lavora con centinaia di volt, e i condensatori restano carichi dopo lo spegnimento: può uccidere.',
      ),
      (
        'Here it is a virtual model. Check the pinout of the real tube.',
        'Qui è un modello virtuale. Controlla la piedinatura della valvola reale.',
      ),
    ],
    formulas: [
      (
        r'I_a = G \left( V_g + \frac{V_a}{\mu} \right)^{3/2}',
        (
          'Ideal law of one triode section.',
          'Legge ideale di una sezione triodo.',
        ),
      ),
      (
        r'P = V_h \cdot I_h',
        (
          'Power spent to heat the cathode.',
          'Potenza spesa per scaldare il catodo.',
        ),
      ),
    ],
    types: [
      InfoType(
        'dual-triode',
        ('Dual triode', 'Doppio triodo'),
        (
          'Two triodes that share the heater. The usual tube of preamplifiers.',
          'Due triodi che condividono il filamento. È la valvola tipica dei preamplificatori.',
        ),
      ),
      InfoType(
        'pentode',
        ('Pentode', 'Pentodo'),
        (
          'Three grids. The screen grid makes the current almost independent of the plate voltage, so gain and power rise. The third grid sends stray electrons back.',
          'Tre griglie. La griglia schermo rende la corrente quasi indipendente dalla tensione di placca, così guadagno e potenza crescono. La terza griglia rimanda indietro gli elettroni vaganti.',
        ),
      ),
    ],
  ),
  'X': ComponentInfo(
    theory: (
      'A subcircuit is a small circuit closed in a box and used as if it were one component. From outside only its terminals matter. It is how a complex part, such as an integrated circuit, is described for the simulator.',
      'Un sottocircuito è un piccolo circuito chiuso in una scatola e usato come un solo componente. Da fuori contano soltanto i terminali. È il modo in cui si descrive al simulatore un componente complesso, come un integrato.',
    ),
    picture: (
      'Like a household appliance: you use the buttons without opening it.',
      'Come un elettrodomestico: usi i pulsanti senza aprirlo.',
    ),
    uses: [
      (
        'Reusing the same block several times.',
        'Riutilizzare più volte lo stesso blocco.',
      ),
      (
        'Using a model that a manufacturer describes with many parts.',
        'Usare un modello che il costruttore descrive con molti elementi.',
      ),
    ],
    cautions: [
      (
        'The order of the terminals depends on the model. Read its description.',
        'L’ordine dei terminali dipende dal modello. Leggi la sua descrizione.',
      ),
    ],
    formulas: [
      (
        r'\sum I = 0',
        (
          'Kirchhoff: all currents entering the box add up to zero.',
          'Kirchhoff: le correnti che entrano nella scatola hanno somma zero.',
        ),
      ),
    ],
  ),
  'Y': ComponentInfo(
    theory: (
      'A loudspeaker turns electric current into sound. A coil fixed to a cone sits in the field of a magnet; the current makes it move back and forth, and the cone moves the air. While it moves it also produces a voltage, so its impedance changes with the frequency.',
      'Un altoparlante trasforma la corrente elettrica in suono. Una bobina fissata a un cono si trova nel campo di un magnete; la corrente la fa muovere avanti e indietro, e il cono muove l’aria. Muovendosi produce anche una tensione, perciò la sua impedenza cambia con la frequenza.',
    ),
    picture: (
      'Like a drum skin pushed and pulled by a magnet.',
      'Come la pelle di un tamburo spinta e tirata da una calamita.',
    ),
    uses: [
      (
        'Listening: loudspeakers, guitar cabinets, headphones.',
        'Ascoltare: casse, amplificatori per chitarra, cuffie.',
      ),
      (
        'Loading an amplifier realistically, instead of with a plain resistor.',
        'Caricare un amplificatore in modo realistico, invece che con un semplice resistore.',
      ),
    ],
    cautions: [
      (
        'The 8 Ω written on it is a nominal value: the peak at resonance can be much higher.',
        'Gli 8 Ω indicati sono un valore nominale: alla risonanza l’impedenza può essere molto più alta.',
      ),
      (
        'Do not feed it DC: the coil overheats.',
        'Non mandargli corrente continua: la bobina si scalda.',
      ),
    ],
    formulas: [
      (
        r'F = B \cdot l \cdot i',
        (
          'Force on the coil: magnetic field, wire length, current.',
          'Forza sulla bobina: campo magnetico, lunghezza del filo, corrente.',
        ),
      ),
      (
        r'P = \frac{V^2}{R}',
        (
          'Electric power on a nominal resistance R.',
          'Potenza elettrica su una resistenza nominale R.',
        ),
      ),
      (
        r'f_s = \frac{1}{2\pi \sqrt{M C}}',
        (
          'Resonance: moving mass M and softness of the suspension C.',
          'Risonanza: massa mobile M e cedevolezza della sospensione C.',
        ),
      ),
    ],
    types: [
      InfoType(
        'fullrange',
        ('Full range', 'Larga banda'),
        (
          'One driver for most of the audible range.',
          'Un solo altoparlante per quasi tutte le frequenze udibili.',
        ),
      ),
      InfoType(
        'woofer',
        ('Woofer and subwoofer', 'Woofer e subwoofer'),
        (
          'Large cone for low frequencies.',
          'Cono grande per le basse frequenze.',
        ),
      ),
      InfoType(
        'tweeter',
        ('Tweeter', 'Tweeter'),
        (
          'Small and light, for high frequencies.',
          'Piccolo e leggero, per le alte frequenze.',
        ),
      ),
      InfoType(
        'headphone',
        ('Headphone', 'Cuffia'),
        (
          'The same principle in small, with higher impedance and little power.',
          'Lo stesso principio in piccolo, con impedenza più alta e poca potenza.',
        ),
      ),
    ],
  ),
  'G': ComponentInfo(
    theory: (
      'A microphone turns sound into a voltage. The air moves a thin membrane and the movement becomes an electric signal, often just a few millivolts. It is followed by a preamplifier.',
      'Un microfono trasforma il suono in una tensione. L’aria muove una membrana sottile e il movimento diventa un segnale elettrico, spesso di pochi millivolt. Per questo è seguito da un preamplificatore.',
    ),
    picture: (
      'Like an eardrum with two wires.',
      'Come un timpano con due fili.',
    ),
    uses: [
      ('Recording voices and instruments.', 'Registrare voci e strumenti.'),
      ('Measuring sound levels.', 'Misurare livelli sonori.'),
    ],
    cautions: [
      (
        'A condenser needs its supply; a dynamic one does not.',
        'Un microfono a condensatore vuole la sua alimentazione; uno dinamico no.',
      ),
      (
        'In this program the value is a sound pressure in pascal.',
        'In questo programma il valore è una pressione sonora in pascal.',
      ),
    ],
    formulas: [
      (
        r'V = S \cdot p',
        (
          'Sensitivity S in V/Pa times sound pressure p.',
          'Sensibilità S in V/Pa per la pressione sonora p.',
        ),
      ),
      (
        r'L = 20 \log_{10} \left( \frac{p}{20\,\text{µPa}} \right)',
        (
          'Level in dB SPL. 1 Pa is 94 dB.',
          'Livello in dB SPL. 1 Pa sono 94 dB.',
        ),
      ),
    ],
    types: [
      InfoType(
        'dynamic',
        ('Dynamic microphone', 'Microfono dinamico'),
        (
          'A coil moves in a magnet: a loudspeaker in reverse. Robust, no supply. Typical on stage.',
          'Una bobina si muove in un magnete: un altoparlante al contrario. Robusto, senza alimentazione. Tipico sul palco.',
        ),
      ),
      InfoType(
        'condenser',
        ('Condenser microphone', 'Microfono a condensatore'),
        (
          'The membrane is one plate of a capacitor. Detailed and sensitive, it needs 48 V phantom power. Typical in studios.',
          'La membrana è un’armatura di un condensatore. Dettagliato e sensibile, richiede l’alimentazione phantom a 48 V. Tipico in studio.',
        ),
      ),
      InfoType(
        'electret',
        ('Electret capsule', 'Capsula electret'),
        (
          'A small condenser with a permanent charge and a built-in JFET. It needs a few volts through a resistor. Found in phones and headsets.',
          'Un piccolo condensatore con carica permanente e un JFET interno. Bastano pochi volt attraverso un resistore. Si trova in telefoni e cuffie.',
        ),
      ),
    ],
  ),
  'N': ComponentInfo(
    theory: (
      'A meter shows a voltage or a current. To measure it must touch the circuit, and so it changes it a little. A good voltmeter has a very high resistance, a good ammeter a very low one.',
      'Uno strumento mostra una tensione o una corrente. Per misurare deve toccare il circuito, quindi lo cambia un po’. Un buon voltmetro ha una resistenza altissima, un buon amperometro bassissima.',
    ),
    picture: (
      'Like a thermometer in a cup: a large one cools the tea it measures.',
      'Come un termometro in una tazza: se è grande raffredda il tè che misura.',
    ),
    uses: [
      (
        'Checking the voltages of a circuit.',
        'Controllare le tensioni di un circuito.',
      ),
      (
        'Reading the audio level with a VU meter.',
        'Leggere il livello audio con un VU meter.',
      ),
    ],
    cautions: [
      (
        'Voltmeter in parallel, ammeter in series. An ammeter in parallel is a short circuit.',
        'Voltmetro in parallelo, amperometro in serie. Un amperometro in parallelo è un cortocircuito.',
      ),
    ],
    formulas: [
      (
        r'V_m = V \cdot \frac{R_m}{R_m + R_s}',
        (
          r'What a voltmeter of resistance $R_m$ reads on a source of resistance $R_s$.',
          r'Che cosa legge un voltmetro di resistenza $R_m$ su una sorgente di resistenza $R_s$.',
        ),
      ),
    ],
    types: [
      InfoType(
        'voltmeter',
        ('Voltmeter', 'Voltmetro'),
        (
          'Connected across two points, it reads the voltage between them.',
          'Collegato fra due punti, legge la tensione che c’è fra loro.',
        ),
      ),
      InfoType(
        'ammeter',
        ('Ammeter', 'Amperometro'),
        (
          'The current must pass through it, so the circuit is opened to insert it.',
          'La corrente deve attraversarlo, quindi si apre il circuito per inserirlo.',
        ),
      ),
      InfoType(
        'vu',
        ('VU meter', 'VU meter'),
        (
          'Shows the average audio level. 0 VU is 1.228 V RMS on a sine.',
          'Mostra il livello audio medio. 0 VU corrisponde a 1,228 V RMS in sinusoide.',
        ),
      ),
    ],
  ),
};

/// The dual op amp follows the lesson of the single one.
ComponentInfo? infoFor(String kind) => componentInfo[kind == 'A' ? 'U' : kind];
