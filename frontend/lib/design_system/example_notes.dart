/// Italian for the notes of the bundled examples. The project keeps the English
/// text, so saved files stay the same in every language. A note the user wrote
/// or changed is shown as it is.
String exampleNote(String locale, String note) =>
    locale.startsWith('it') ? italianExampleNotes[note] ?? note : note;

const italianExampleNotes = <String, String>{
  'Ohm’s law · I = V/R. Current into V1 has the opposite sign.':
      'Legge di Ohm · I = V/R. La corrente che entra in V1 ha segno opposto.',
  'Diode curve · sweep V1 and use I = (Vin − Vout)/R1.':
      'Curva del diodo · fai variare V1 e usa I = (Vin − Vout)/R1.',
  'Half-wave rectifier · choose a sine transient at 1 kHz.':
      'Raddrizzatore a semionda · scegli un transitorio con sinusoide a 1 kHz.',
  'Bridge rectifier · floating AC input, grounded load. Try a 1 kHz sine transient.':
      'Raddrizzatore a ponte · ingresso in alternata flottante, carico a massa. Prova un transitorio con sinusoide a 1 kHz.',
  'Active low pass · RC pole at 1/(2π R3 C1), passband gain ≈ 2.':
      'Passa-basso attivo · polo RC a 1/(2π R3 C1), guadagno in banda ≈ 2.',
  'Active high pass · RC pole at 1/(2π R3 C1), passband gain ≈ 2.':
      'Passa-alto attivo · polo RC a 1/(2π R3 C1), guadagno in banda ≈ 2.',
  'Asymmetric clipper · one forward diode and two reverse diodes.':
      'Clipping asimmetrico · un diodo in un verso e due nel verso opposto.',
  'Unity feedback · Vout/Vin = A/(1 + A).':
      'Retroazione unitaria · Vout/Vin = A/(1 + A).',
  'Generic cathode follower · plate at 250 V. Inspect the positive AC gain.':
      'Inseguitore catodico generico · anodo a 250 V. Osserva il guadagno AC positivo.',
  'Common base · V2 biases the base. Try a 10 mV sine at 1 kHz.':
      'Base comune · V2 polarizza la base. Prova una sinusoide da 10 mV a 1 kHz.',
  'Emitter follower · Vout ≈ Vbase − Vbe.':
      'Inseguitore di emettitore · Vout ≈ Vbase − Vbe.',
  'First order crossover · C1 feeds the tweeter, L1 the woofer. Compare V(high) and V(out) in AC.':
      'Crossover del primo ordine · C1 alimenta il tweeter, L1 il woofer. Confronta V(high) e V(out) in AC.',
  'Difference amplifier · Vout ≈ 2(V1 − V2). V2 stays at 0.25 V.':
      'Amplificatore differenziale · Vout ≈ 2(V1 − V2). V2 resta a 0,25 V.',
  'Balanced dynamic microphone · 1 Pa is 94 dB SPL. V(out) = EMF (R2 + R4)/(R1 + R3 + Z), about 0.145 V/Pa.':
      'Microfono dinamico bilanciato · 1 Pa equivale a 94 dB SPL. V(out) = FEM (R2 + R4)/(R1 + R3 + Z), circa 0,145 V/Pa.',
  'Electret capsule · R1 supplies the internal JFET and sets the gain, C1 removes the DC.':
      'Capsula electret · R1 alimenta il JFET interno e fissa il guadagno, C1 elimina la continua.',
  'Inverting amplifier · gain = −R2/R1 = −10 for a high open loop gain. Phase is 180°.':
      'Amplificatore invertente · guadagno = −R2/R1 = −10 con guadagno ad anello aperto elevato. La fase è 180°.',
  'LED with series resistor · N1 reads the current, N2 the forward voltage. I = (V1 − VLED)/R1.':
      'LED con resistenza in serie · N1 legge la corrente, N2 la tensione diretta. I = (V1 − VLED)/R1.',
  'Preamplifier on 9 V · V2 is the transformer winding, or a 9 V battery. Open Hum and grounding and follow its guide.':
      'Preamplificatore a 9 V · V2 è l’avvolgimento del trasformatore, oppure una batteria da 9 V. Apri Ronzio e masse e segui la guida.',
  'Two-tube line amplifier · generic triodes T1 and T2, 10:1 output transformer, 600 Ω load. V2 is the 200 V supply winding: lethal voltage in a real build.':
      'Amplificatore di linea a due valvole · triodi generici T1 e T2, trasformatore d’uscita 10:1, carico da 600 Ω. V2 è l’avvolgimento di alimentazione da 200 V: tensione letale in un montaggio vero.',
  'Non-inverting amplifier · ideal gain ≈ 1 + R2/R1.':
      'Amplificatore non invertente · guadagno ideale ≈ 1 + R2/R1.',
  'Feedback overdrive · antiparallel diodes reduce gain at large amplitudes.':
      'Overdrive in retroazione · i diodi in antiparallelo riducono il guadagno alle ampiezze elevate.',
  'Condenser microphone on XLR · 48 V phantom through two equal 6.81 kΩ resistors. Read about 37 V at pins 2 and 3 in OP.':
      'Microfono a condensatore su XLR · phantom a 48 V tramite due resistenze uguali da 6,81 kΩ. In OP si leggono circa 37 V sui pin 2 e 3.',
  'Illustrative magnetic pickup · series winding R and L with cable capacitance.':
      'Pickup magnetico indicativo · R e L dell’avvolgimento in serie, con la capacità del cavo.',
  'Sallen-Key unity gain low pass · R = 10 kΩ, C1 = 20 nF, C2 = 10 nF. Q = 1/√2, fc ≈ 1.125 kHz, 12 dB/octave.':
      'Passa-basso Sallen-Key a guadagno unitario · R = 10 kΩ, C1 = 20 nF, C2 = 10 nF. Q = 1/√2, fc ≈ 1,125 kHz, 12 dB/ottava.',
  'Loudspeaker impedance · V(out) in millivolts reads |Z| in ohms. Find the resonance peak at 120 Hz in the AC curve.':
      'Impedenza dell’altoparlante · V(out) in mV equivale a |Z| in ohm. Cerca il picco di risonanza a 120 Hz in AC.',
  'Passive tone network · vary P1 position for treble cut.':
      'Rete di tono passiva · varia la posizione di P1 per attenuare gli acuti.',
  'Treble booster · compare C1 = 10 nF and 1 µF.':
      'Treble booster · confronta C1 = 10 nF e 1 µF.',
  'Generic triode · apply a 4 V peak sine to observe cutoff. Grid current omitted.':
      'Triodo generico · applica una sinusoide da 4 V di picco per osservare l’interdizione. La corrente di griglia è trascurata.',
  'Tube Screamer true bypass audio path. Q1 Q3 use 2N3904 DC parameters, D1 D2 use the generic diode, U1 is an ideal VCVS. Substitutions for unavailable 2SC1815 MA150 JRC4558. Not a measurement of the real pedal.':
      'Percorso audio del Tube Screamer true bypass. Q1 e Q3 usano i parametri DC del 2N3904, D1 e D2 il diodo generico, U1 è un VCVS ideale. Sostituiscono 2SC1815, MA150 e JRC4558, non disponibili. Non è una misura del pedale reale.',
  'Tube Screamer audio path teaching variant. A1 is a generic powered dual op amp, and its eight DIP terminals explicitly include the 9 V supply and ground. Rail-limited behavioral sources, 100 ohm output resistance, 1 Gohm input bias paths and 1 Mohm idle rail load; no vendor model, current limit, frequency compensation or slew-rate model. Q1/Q3 use reduced 2N3904 parameters and D1/D2 generic diodes. The signal path retains the original demo circuit; bypass and reverse-polarity diode are omitted. Physical layout uses generic verified geometry templates and needs actual part checks before assembly. No hardware prediction.':
      'Tube Screamer, variante didattica del percorso audio. A1 è un doppio operazionale generico alimentato: gli otto terminali DIP includono i 9 V e la massa. Sorgenti comportamentali limitate dall’alimentazione, uscita 100 ohm, ingressi polarizzati con 1 Gohm, carico a riposo 1 Mohm; nessun modello del produttore, limite di corrente, compensazione in frequenza o slew rate. Q1/Q3 usano parametri 2N3904 ridotti, D1/D2 diodi generici. Il segnale segue il circuito demo originale, senza bypass né diodo contro l’inversione di polarità. Il layout usa geometrie generiche verificate: controlla i componenti reali prima del montaggio. Non prevede il comportamento dell’hardware.',
  'Twin-T notch · R = 10 kΩ, C = 15.9 nF, 2C and R/2 in the shunt arms. Unloaded, the notch at 1 kHz is ideally a null.':
      'Notch a doppio T · R = 10 kΩ, C = 15,9 nF, 2C e R/2 verso massa. A vuoto, a 1 kHz il segnale idealmente si annulla.',
  'Wien network band pass · R = 10 kΩ, C = 15.9 nF. At f0 = 1/(2π R C) = 1 kHz the gain is exactly 1/3 with 0° phase.':
      'Rete di Wien passa-banda · R = 10 kΩ, C = 15,9 nF. A f0 = 1/(2π R C) = 1 kHz il guadagno è esattamente 1/3 con fase 0°.',
  'Germanium fuzz · PNP pair on −9 V, positive ground. P1 sets the fuzz, P2 the volume. Q1: Vbe ≈ Vt ln(Ic/Is). Illustrative values, not a replica of a pedal.':
      'Fuzz al germanio · coppia PNP a −9 V, positivo a massa. P1 regola il fuzz, P2 il volume. Q1: Vbe ≈ Vt ln(Ic/Is). Valori indicativi, non è la copia di un pedale.',
  'Sustaining fuzz, Big Muff style · booster, two diode stages, tone blend, recovery. Try a 50 mV sine at 1 kHz. Illustrative values, not a replica of the pedal.':
      'Fuzz con sustain, stile Big Muff · booster, due stadi a diodi, miscela di tono, recupero. Prova una sinusoide da 50 mV a 1 kHz. Valori indicativi, non è la copia del pedale.',
  'Distortion, Rat style · gain ≈ 1 + position × P1/R2, diodes to ground, low-pass filter. Ideal op amps, no slew limit. Illustrative values, not a replica of the pedal.':
      'Distorsore, stile Rat · guadagno ≈ 1 + position × P1/R2, diodi verso massa, filtro passa-basso. Operazionali ideali, senza limite di slew. Valori indicativi, non è la copia del pedale.',
  'Baxandall tone control · P1 bass, P2 treble. Both at centre give gain −1; toward 0 boosts, toward 1 cuts. Illustrative values, ideal op amp.':
      'Controllo di toni Baxandall · P1 bassi, P2 acuti. Entrambi al centro danno guadagno −1; verso 0 esaltano, verso 1 attenuano. Valori indicativi, operazionale ideale.',
  'Triode load line · open Device curves on T1: Ip = (V2 − Vpk)/(R1 + R2), V2 = 250 V. Generic triode. Lethal voltage in a real build.':
      'Retta di carico del triodo · apri le curve del dispositivo su T1: Ip = (V2 − Vpk)/(R1 + R2), V2 = 250 V. Triodo generico. Tensione letale in un montaggio vero.',
  'Single-ended output stage · generic triode T1, transformer F1, 8 Ω load. Idle Ik = Vk/R2, about 29 mA. Try a 1 V sine at 1 kHz. V2 is 250 V: lethal voltage in a real build.':
      'Stadio finale single-ended · triodo generico T1, trasformatore F1, carico da 8 Ω. A riposo Ik = Vk/R2, circa 29 mA. Prova una sinusoide da 1 V a 1 kHz. V2 è 250 V: tensione letale in un montaggio vero.',
};
