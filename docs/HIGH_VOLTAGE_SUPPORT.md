# Supports for tube and high-voltage circuits

Italian original: [HIGH_VOLTAGE_SUPPORT.it.md](HIGH_VOLTAGE_SUPPORT.it.md).

State: the **turret board** described at the end has been in the program since
23 December 2026 (**Turret board** tab). The other structures are only described.

## What is used in practice

These circuits are not built on a breadboard, nor on perfboard or stripboard with
2.54 mm pitch. The typical structure of a tube amplifier is:

1. **Earthed metal chassis** (aluminium or steel). It carries the tube sockets,
   transformers, potentiometers, sockets and fuse.
2. **Component board** fixed to the chassis on spacers:
   - **Turret board:** an insulating sheet (FR4, G10 or phenolic) with riveted
     metal posts. Components are soldered between the posts and the connections
     run underneath. It is sturdy, readable and repairable.
   - **Eyelet board:** the same idea, with eyelets instead of turrets.
   - **Tag strip:** anchoring strips for a few components.
3. **Point-to-point wiring** for what goes directly onto the socket pins.
4. Alternatively, a **printed circuit designed for high voltage**, with
   insulation distances (clearance and creepage) chosen from the applicable
   standard, for example IEC 62368-1 or IPC-2221. The value depends on voltage,
   environment and material: take it from the standard, do not estimate it.

## Things to decide in the design

- Capacitors and resistors rated above the highest voltage present, including the
  no-load voltage before the tubes conduct.
- Bleeder resistors on the supply capacitors.
- Wire with insulation suited to the voltage.
- Fuse, switch and protective earth; with mains, certified insulation.
- Heat: resistor power and space around the tubes.

## Turret board in the program

| Aspect | Behaviour |
|---|---|
| Board | rows of turrets; pitch, diameter, number of rows and their distance chosen by the user or by the program |
| Components | two or three leads between turrets; tubes, transformers, controls and connectors on the chassis, each terminal on a turret |
| Connections | wires under the board; one turret can hold several leads of the same net |
| Checks | equivalence with the schematic; body longer than the distance between turrets; minimum distance between turrets of different nets |
| Outputs | plan, wires under the board, drilling template (PDF, SVG, PNG, CSV), wire list with straight-line lengths, bill of materials with the number of turrets |
| 3D | chassis, spacers, board, turrets, tubes and transformers |

The **minimum distance** has no starting value: while it is missing, the check
says so. Take it from the applicable standard. It is measured between the edges
of the turrets in use; unused turrets are not fitted.

Limits:

- The check does not cover wires, leads, component bodies or the chassis.
- Positions on the chassis, spacers and wire routes in 3D are indicative.
- The board's fixing holes and the hole diameter are not in the template.
- Integrated circuits and other parts with more than three terminals are not
  mounted between turrets.
- If the circuit simulation does not finish, the program cannot compare the
  component ratings and reports it.
- The pentode has an indicative anode capacitance of 10 pF. Transformer and tube
  have no core losses, winding capacitance or arcing: with an ideal step or
  without a load, the computed voltage peaks are far higher than real ones. To
  judge the stage, use a sine signal with the load connected.

The program does not certify safety: the hazard warning stays visible with this
kind of board too.
