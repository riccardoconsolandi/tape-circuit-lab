# Supporti per circuiti a valvole e ad alta tensione

Stato: la **scheda a torrette** descritta in fondo è nel programma dal 23 dicembre
2026 (scheda **Torrette**). Le altre strutture restano una descrizione.

## Cosa si usa nella pratica

Questi circuiti non si montano su breadboard, né su millefori o basette a piste
comuni a 2,54 mm. La struttura tipica di un amplificatore a valvole è:

1. **Telaio metallico collegato a terra** (alluminio o acciaio). Regge zoccoli
   delle valvole, trasformatori, potenziometri, prese e fusibile.
2. **Scheda dei componenti** fissata al telaio con distanziali:
   - **Turret board (scheda a torrette):** lastra isolante (FR4, G10 o resina
     fenolica) con colonnine metalliche rivettate. I componenti si saldano tra
     le colonnine, i collegamenti corrono sotto. È robusta, leggibile e
     riparabile.
   - **Eyelet board (scheda a occhielli):** stessa idea, con occhielli al posto
     delle torrette.
   - **Tag strip (basette a linguette):** strisce di ancoraggio per pochi
     componenti.
3. **Cablaggio punto-punto** per ciò che va direttamente sui piedini degli
   zoccoli.
4. In alternativa, un **circuito stampato progettato per alta tensione**, con
   distanze di isolamento (in aria e lungo la superficie) scelte secondo la
   norma applicabile, per esempio IEC 62368-1 o IPC-2221. Il valore dipende da
   tensione, ambiente e materiale: va preso dalla norma, non stimato.

## Cose da decidere nel progetto

- Condensatori e resistenze con tensione nominale superiore alla massima
  presente, compresa quella a vuoto prima che le valvole conducano.
- Resistenze di scarica sui condensatori dell'alimentazione.
- Filo con isolamento adeguato alla tensione.
- Fusibile, interruttore e terra di protezione; con la rete, isolamento
  certificato.
- Calore: potenza delle resistenze e spazio attorno alle valvole.

## Scheda a torrette nel programma

| Aspetto | Comportamento |
|---|---|
| Scheda | file di torrette; passo, diametro, numero e distanza delle file scelti dall'utente o dal programma |
| Componenti | due o tre terminali tra le torrette; valvole, trasformatori, controlli e connettori sul telaio, con ogni terminale su una torretta |
| Collegamenti | fili sotto la scheda; una torretta può reggere più terminali della stessa rete |
| Controlli | equivalenza con lo schema; corpo più lungo della distanza tra torrette; distanza minima tra torrette di reti diverse |
| Uscite | pianta, fili sotto la scheda, dima di foratura (PDF, SVG, PNG, CSV), elenco dei fili con lunghezza in linea retta, distinta con il numero di torrette |
| 3D | telaio, distanziali, scheda, torrette, valvole e trasformatori |

La **distanza minima** non ha un valore iniziale: finché manca, la verifica lo
dice. Va presa dalla norma applicabile. Si misura tra i bordi delle torrette in
uso, e quelle non usate non si montano.

Limiti:

- Il controllo non comprende fili, terminali, corpi dei componenti e telaio.
- Posizioni sul telaio, distanziali e percorso dei fili nel 3D sono indicativi.
- I fori di fissaggio della scheda e il diametro dei fori non sono nella dima.
- Gli integrati e gli altri componenti con più di tre terminali non si montano
  tra le torrette.
- Se la simulazione del circuito non arriva alla fine, il programma non può
  confrontare i valori nominali dei componenti e lo segnala.
- Il pentodo ha una capacità anodica indicativa di 10 pF. Trasformatore e valvola
  non hanno perdite nel nucleo, capacità tra le spire né scarica: con un gradino
  ideale o senza carico i picchi di tensione calcolati sono molto più alti di
  quelli reali. Per giudicare lo stadio usa un segnale sinusoidale con il carico
  collegato.

Il programma non certifica la sicurezza: l'avviso di pericolo resta visibile
anche con questo tipo di scheda.
