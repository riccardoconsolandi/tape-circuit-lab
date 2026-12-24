import '../design_system/backend_messages.dart';
import '../l10n/app_localizations.dart';
import 'package_text.dart';
import 'step_text.dart';

/// The sentences of a printed report in the interface language. [answer] is the
/// reply to `export_physical_layout` with `phrases`: the English sentences and the
/// structured assembly steps. Names, holes, part numbers and links stay as written.
Map<String, String> reportWords(AppLocalizations l, Map answer) {
  final steps = {
    for (final s in (answer['steps'] as List? ?? const []).cast<Map>())
      '${s['text']}': s,
  };
  return {
    for (final phrase
        in (answer['phrases'] as List? ?? const []).cast<String>())
      phrase: steps[phrase] != null
          ? stepText(l, steps[phrase]!)
          : reportText(l, phrase),
  };
}

String reportText(AppLocalizations l, String phrase) {
  if (!l.localeName.startsWith('it')) return phrase;
  final own = _italian[phrase] ?? packageItalian[phrase];
  if (own != null) return own;
  // "1 Emitter": the number of a pin and its name.
  final pin = RegExp(r'^(\d+) (\S.*)$').firstMatch(phrase);
  if (pin != null) return '${pin[1]} ${pinText(l, pin[2]!)}';
  return backendText(l.localeName, phrase);
}

const _italian = {
  'Hazard warnings': 'Avvisi di pericolo',
  'Parts list': 'Elenco delle parti',
  'Assembly': 'Montaggio',
  'Wiring': 'Collegamenti',
  ' (cont.)': ' (segue)',
  'Board cut: {board}': 'Taglio della basetta: {board}',
  'breadboard': 'breadboard',
  'perfboard': 'millefori',
  'stripboard': 'basetta a piste',
  'turretboard': 'scheda a torrette',
  'Breadboard': 'Breadboard',
  'Perfboard': 'Millefori',
  'Stripboard': 'Basetta a piste',
  'Turret board': 'Scheda a torrette',
  'VIEWED FROM THE COPPER SIDE (MIRRORED)': 'VISTA DAL LATO RAME (SPECCHIATA)',
  '10 mm bar, pitch {pitch} mm': 'Barra da 10 mm, passo {pitch} mm',
  '10 mm bar, pitch {pitch} mm, rows {gap} mm apart':
      'Barra da 10 mm, passo {pitch} mm, file a {gap} mm',
  'Marks are turret centres. Take the hole diameter from the turret datasheet.':
      'I segni sono i centri delle torrette. Il diametro del foro è nel datasheet della torretta.',
  'Plate {width} x {height} mm. Mounting holes are not included.':
      'Piastra {width} x {height} mm. I fori di fissaggio non sono compresi.',
  'Wires under the board, seen from above.':
      'Fili sotto la basetta, visti da sopra.',
  'Printed at 1:1. Verify the 10 mm bar with a ruler.':
      'Stampa in scala 1:1. Controlla la barra da 10 mm con un righello.',
  'NOT 1:1: scaled to {percent} % to fit A4. Do not use for dimensions.':
      'NON in scala 1:1: ridotta al {percent} % per stare in un A4. Non usarla per le misure.',
  ', pin {pin},': ', piedino {pin},',
  '{start}{pin} to {end} (net {net})': '{start}{pin} a {end} (nodo {net})',
  'Wire {start} to {end}, {length} mm in a straight line':
      'Filo da {start} a {end}, {length} mm in linea retta',
  'Cut {start} to {end}': 'Taglio tra {start} e {end}',
  'Solder {start} to {end}': 'Ponte di stagno da {start} a {end}',
  'Jumper {start} to {end}': 'Ponticello da {start} a {end}',
  '{refs} (quantity {quantity}): {value}':
      '{refs} (quantità {quantity}): {value}',
  'single device': 'un componente',
  'tolerance {value} %': 'tolleranza {value} %',
  'rating {name} {value}': 'limite {name} {value}',
  'part': 'componente',
  'manufacturer': 'costruttore',
  'body': 'contenitore',
  'power limit (W)': 'limite di potenza (W)',
  'voltage limit (V)': 'limite di tensione (V)',
  'current limit (A)': 'limite di corrente (A)',
  'model': 'modello',
  'datasheet': 'datasheet',
  'catalogue status': 'stato nel catalogo',
  'variant': 'variante',
  'turns ratio': 'rapporto spire',
  'coupling': 'accoppiamento',
  'primary (ohm)': 'primario (ohm)',
  'secondary (ohm)': 'secondario (ohm)',
  'simulation': 'simulazione',
  'law': 'legge',
  'gang': 'gruppo',
  'documented': 'documentato',
  'unverified': 'non verificato',
  'template': 'sagoma generica',
  'power': 'alimentazione',
  'choose for the plate thickness and voltage':
      'da scegliere per spessore della piastra e tensione',
  'Generic powered behavioral amplifier; no vendor equivalence':
      'Amplificatore generico alimentato; non equivale a un modello del costruttore',
  'Turrets': 'Torrette',
  'mm diameter': 'mm di diametro',
  'voltage V': 'tensione V',
  'power W': 'potenza W',
  'audio power W': 'potenza audio W',
  'plate V': 'placca V',
  'plate W': 'placca W',
  'screen V': 'schermo V',
  'heater V A': 'filamento V A',
  'contact DC A': 'contatto in continua A',
  'contact DC V': 'contatto in continua V',
  'supply max V': 'alimentazione massima V',
  'supply min V': 'alimentazione minima V',
  'VGS reverse V': 'VGS inversa V',
  'PD W at TA25': 'PD W con ambiente a 25 °C',
  'PD W at TC25': 'PD W con contenitore a 25 °C',
  'Occupied holes: {columns} columns x {rows} rows':
      'Fori occupati: {columns} colonne x {rows} righe',
  'Between outermost hole centres: {size}':
      'Tra i centri dei fori estremi: {size}',
  'Occupied envelope with bodies: {size}':
      'Ingombro occupato con i componenti: {size}',
  'Finished board: {columns} x {rows} holes, {size}':
      'Basetta finita: {columns} x {rows} fori, {size}',
  'Rough cut before filing: {size} (allowance {allowance} mm per cut side)':
      'Taglio grezzo prima della lima: {size} (margine di {allowance} mm per lato tagliato)',
  'Hole centre to finished edge: {sides}':
      'Dal centro del foro al bordo finito: {sides}',
  'Sides to cut: {sides}': 'Lati da tagliare: {sides}',
  'none': 'nessuno',
  'left': 'sinistra',
  'right': 'destra',
  'top': 'alto',
  'bottom': 'basso',
  'Check: {note} {items}': 'Controlla: {note} {items}',
  'No body dimensions': 'Dimensioni del componente mancanti',
  'Mounted off the board': 'Montato fuori dalla basetta',
  'Path of external wires not defined':
      'Percorso dei fili esterni non definito',
  'Indicative dimensions, measure the part':
      'Dimensioni indicative, misura il componente',
  'Overlapping bodies': 'Componenti sovrapposti',
  'Jumper passes over a body': 'Un ponticello passa sopra un componente',
  'Requested margin does not fit on side':
      'Il margine richiesto non ci sta sul lato',
  'Body extends beyond edge': 'Un componente sporge dal bordo',
  'Layout does not pass validation': 'Il layout non supera la verifica',
  'Estimate from stored geometry, not a certification. Measure board, parts and kerf before cutting.':
      'Stima dalla geometria salvata, non è una certificazione. Misura basetta, componenti e larghezza del taglio prima di tagliare.',
};
