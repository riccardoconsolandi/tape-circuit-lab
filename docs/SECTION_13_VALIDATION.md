# Component brief §13 verification

This change uses project-written ngspice decks and vendor datasheet test
points, formulas and package pin orders. These checks are simulation
evidence. The full catalog and board routing checks use the same terminals
as the Flutter schematic. Fit and thermal performance require separate
evidence.

The schematic and ngspice offer 59 of the 65 distinct requested parts,
including the parts already supported. SA571 appears once in that count.

| Family | Independent checks in the backend |
|---|---|
| Comparators | Both output polarities at the specified pull-up or load current, with all channels exercised on open-collector models |
| OTA, multiplier and VCA | Datasheet transconductance and peak bias current, four multiplier quadrants with a separate summing voltage, 20 dB control steps and rectifier gain at a known DC input |
| Audio power | Fixed and external-feedback gain, LM383 and TDA2002 closed-loop bandwidth, output excursion calculated from a rated load and output-power point, differential bridge gain, mute and shutdown |
| Timers, oscillators and PLL | Astable period from external R and C, ICL8038 frequency and triangle excursion, XR2206 FSK and amplitude, CD4046B VCO frequency and both phase detectors |
| Delay and clock | Delayed step arrival, BBD attenuation at the specified 40 kHz clock, half-rate complementary outputs and datasheet gate-bias ratio |
| Physical and library | Board/schematic connectivity for breadboard, stripboard and perfboard, matching-pin library links and consultation metadata |

The final focused backend run passed 279 tests, including the production
catalog fixture and all Section 13 checks. The full regression and Flutter
results are recorded in [VALIDATION_REPORT.md](VALIDATION_REPORT.md).

## Open items

| Parts | Remaining work |
|---|---|
| MN3205 | Verify the pin map from the original Panasonic package diagram. The manufacturer selection guide establishes the stage count and supply family. |
| V3102 | Verify the external excitation division ratio and VGG law for the exact part. |
| THAT4301, TPA3110D2, TPA3116D2, TPA3255 | Add support beyond 18 terminals and verify the RMS detector or Class-D power stage with their documented control interfaces. |

The BBD transport model operates at a fixed clock setting and approximates
the bandwidth with a pole scaled from the 40 kHz test. MN3101 and
MN3102 support external excitation. The PT2399 represents the nominal
audio delay and reference bias for fixed-delay experiments. The catalog
and inspector identify the omitted pin functions and effects. The
audio power models approximate the tested operating points. They do
not establish speaker stability, thermal suitability, insulation,
PCB fit or protection behaviour.

Sources include the [Texas Instruments comparator datasheets](https://www.ti.com/lit/ds/symlink/lm393.pdf),
[Intersil ICL8038 datasheet](https://www.renesas.com/en/document/dst/icl8038-datasheet),
[Exar XR2206 datasheet](https://cdn.sparkfun.com/assets/8/a/b/3/9/XR2206.pdf),
[TI CD4046B application note](https://www.ti.com/lit/an/scha002a/scha002a.pdf),
[Panasonic MN3102 datasheet](https://media.digikey.com/pdf/Data%20Sheets/Panasonic%20Semiconductors%20ICs%20PDFs/MN3102_Rev_Nov_2011.pdf)
and [Princeton PT2399 datasheet](https://www.princeton.com.tw/en-us/Products/Multi-Media-Audio/Echo-Processor/EP-PT2399).
The [catalog](../library/components/section-13.json) links the sheet used for each additional part.
