"""Small original teaching circuits, deliberately independent of vendor decks."""
from .classics import CLASSICS, classic_parts
from .core import Circuit, Part, lowpass


def demo(name):
    if name in LESSONS:
        return lesson(name)
    if name in ('tube_screamer','tube_screamer_powered'):
        from .screamer import build, build_powered
        return build_powered() if name.endswith('_powered') else build()
    if name == 'rc':
        return lowpass()
    parts = []

    def add(i,a,b,v,x,y,vertical=False,c=None,model=''):
        parts.append(Part(id=i,a=a,b=b,value=v,x=x,y=y,vertical=vertical,c=c,model=model))

    if name in ('divider','rl','rlc','highpass','pot','clip'):
        add('V1','vin','0',2,100,200,True)
        if name == 'pot':
            add('P1','vin','0',10000,300,200,True,'out')
            add('R1','out','0',1e6,500,200,True)
        elif name == 'highpass':
            add('C1','vin','out',1e-7,280,100)
            add('R1','out','0',10000,460,200,True)
        else:
            add('R1','vin','mid' if name=='rlc' else 'out',10 if name.startswith('rl') else 1000,260,100)
            if name == 'divider':
                add('R2','out','0',1000,440,200,True)
            elif name == 'rl':
                add('L1','out','0',.01,440,200,True)
            elif name == 'rlc':
                add('L1','mid','out',.01,420,100)
                add('C1','out','0',1e-6,560,200,True)
            else:
                add('D1','out','0',1,420,200,True)
                add('D2','0','out',1,580,200,True)
    elif name == 'feedback_fuzz':
        # NPN feedback pair teaching variant. See docs/PHYSICAL_VALIDATION.md.
        add('V1','vin','0',.1,80,440,True)
        add('V2','rail','0',9,80,80,True)
        add('C1','base','vin',2.2e-6,240,380)
        parts[-1].reversed = True
        add('R1','rail','link',33000,400,120,True)
        add('Q1','link','base',1,400,380,False,'0','2n3904')
        add('R2','emit','base',100000,480,500)
        parts[-1].reversed = True
        add('Q2','collect','link',1,640,320,False,'emit','2n3904')
        add('R3','rail','tap',330,640,80,True)
        add('R4','tap','collect',8200,640,200,True)
        add('P1','emit','0',1000,640,440,True,'wiper')
        add('C2','wiper','0',20e-6,840,420,True)
        add('C3','tap','top',1e-7,840,120)
        add('P2','top','0',500000,1040,220,True,'out')
    elif name in ('bjt','pnp','fuzz'):
        polarity = -1 if name == 'pnp' else 1
        add('V1','vin','0',1 if name=='fuzz' else .01,80,260,True)
        add('C1','vin','base',1e-6,200,200)
        add('V2','rail','0',9*polarity,80,80,True)
        add('R1','rail','base',47000,320,80,True)
        add('R2','base','0',10000,320,320,True)
        add('R3','rail','out',4700,480,80,True)
        add('Q1','out','base',1,480,200,False,'emit','pnp' if polarity<0 else '2n3904')
        add('R4','emit','0',1000,480,320,True)
        if name=='fuzz':
            add('C2','emit','0',47e-6,640,320,True)
    elif name in ('jfet','mosfet','tube'):
        kind = {'jfet':'J','mosfet':'M','tube':'T'}[name]
        add('V1','gate','0',3 if kind=='M' else 0,100,280,True)
        add('V2','rail','0',250 if kind=='T' else 12,100,100,True)
        add('R1','rail','out',1e5 if kind=='T' else 2200,360,100,True)
        add(kind+'1','out','gate',1,360,220,False,'bias')
        add('R2','bias','0',1500 if kind=='T' else 470,360,340,True)
    elif name == 'opamp':
        add('V1','vin','0',1,100,300,True)
        add('R1','vin','fb',1000,240,240)
        add('R2','fb','out',10000,440,140)
        add('U1','0','fb',100000,440,260,False,'out')
    else:
        raise ValueError('Unknown example')
    return Circuit(parts=parts)


LESSONS = {
    'ohm': 'Ohm’s law · I = V/R. Current into V1 has the opposite sign.',
    'diode': 'Diode curve · sweep V1 and use I = (Vin − Vout)/R1.',
    'halfwave': 'Half-wave rectifier · choose a sine transient at 1 kHz.',
    'fullwave': 'Bridge rectifier · floating AC input, grounded load. Try a 1 kHz sine transient.',
    'noninverting': 'Non-inverting amplifier · ideal gain ≈ 1 + R2/R1.',
    'active_lpf': 'Active low pass · RC pole at 1/(2π R3 C1), passband gain ≈ 2.',
    'active_hpf': 'Active high pass · RC pole at 1/(2π R3 C1), passband gain ≈ 2.',
    'differential': 'Difference amplifier · Vout ≈ 2(V1 − V2). V2 stays at 0.25 V.',
    'buffer': 'Unity feedback · Vout/Vin = A/(1 + A).',
    'common_collector': 'Emitter follower · Vout ≈ Vbase − Vbe.',
    'common_base': 'Common base · V2 biases the base. Try a 10 mV sine at 1 kHz.',
    'treble': 'Treble booster · compare C1 = 10 nF and 1 µF.',
    'pickup': 'Illustrative magnetic pickup · series winding R and L with cable capacitance.',
    'tone': 'Passive tone network · vary P1 position for treble cut.',
    'asymmetric': 'Asymmetric clipper · one forward diode and two reverse diodes.',
    'overdrive': 'Feedback overdrive · antiparallel diodes reduce gain at large amplitudes.',
    'cathode_follower': 'Generic cathode follower · plate at 250 V. Inspect the positive AC gain.',
    'wien': 'Wien network band pass · R = 10 kΩ, C = 15.9 nF. At f0 = 1/(2π R C) = 1 kHz the gain is exactly 1/3 with 0° phase.',
    'twin_t': 'Twin-T notch · R = 10 kΩ, C = 15.9 nF, 2C and R/2 in the shunt arms. Unloaded, the notch at 1 kHz is ideally a null.',
    'sallen_key': 'Sallen-Key unity gain low pass · R = 10 kΩ, C1 = 20 nF, C2 = 10 nF. Q = 1/√2, fc ≈ 1.125 kHz, 12 dB/octave.',
    'inverting': 'Inverting amplifier · gain = −R2/R1 = −10 for a high open loop gain. Phase is 180°.',
    'speaker_impedance': 'Loudspeaker impedance · V(out) in millivolts reads |Z| in ohms. Find the resonance peak at 120 Hz in the AC curve.',
    'crossover': 'First order crossover · C1 feeds the tweeter, L1 the woofer. Compare V(high) and V(out) in AC.',
    'dynamic_mic': 'Balanced dynamic microphone · 1 Pa is 94 dB SPL. V(out) = EMF (R2 + R4)/(R1 + R3 + Z), about 0.145 V/Pa.',
    'phantom_mic': 'Condenser microphone on XLR · 48 V phantom through two equal 6.81 kΩ resistors. Read about 37 V at pins 2 and 3 in OP.',
    'electret_mic': 'Electret capsule · R1 supplies the internal JFET and sets the gain, C1 removes the DC.',
    'led_meter': 'LED with series resistor · N1 reads the current, N2 the forward voltage. I = (V1 − VLED)/R1.',
    'mains_preamp': 'Preamplifier on 9 V · V2 is the transformer winding, or a 9 V battery. Open Hum and grounding and follow its guide.',
    'tube_amp': 'Two-tube line amplifier · generic triodes T1 and T2, 10:1 output transformer, 600 Ω load. V2 is the 200 V supply winding: lethal voltage in a real build.',
    'tube_clip': 'Generic triode · apply a 4 V peak sine to observe cutoff. Grid current omitted.',
    'germanium_fuzz': 'Germanium fuzz · PNP pair on −9 V, positive ground. P1 sets the fuzz, P2 the volume. Q1: Vbe ≈ Vt ln(Ic/Is). Illustrative values, not a replica of a pedal.',
    'big_muff': 'Sustaining fuzz, Big Muff style · booster, two diode stages, tone blend, recovery. Try a 50 mV sine at 1 kHz. Illustrative values, not a replica of the pedal.',
    'rat': 'Distortion, Rat style · gain ≈ 1 + position × P1/R2, diodes to ground, low-pass filter. Ideal op amps, no slew limit. Illustrative values, not a replica of the pedal.',
    'baxandall': 'Baxandall tone control · P1 bass, P2 treble. Both at centre give gain −1; toward 0 boosts, toward 1 cuts. Illustrative values, ideal op amp.',
    'triode_load_line': 'Triode load line · open Device curves on T1: Ip = (V2 − Vpk)/(R1 + R2), V2 = 250 V. Generic triode. Lethal voltage in a real build.',
    'single_ended': 'Single-ended output stage · generic triode T1, transformer F1, 8 Ω load. Idle Ik = Vk/R2, about 29 mA. Try a 1 V sine at 1 kHz. V2 is 250 V: lethal voltage in a real build.',
}

NAMES = ('rc', 'divider', 'highpass', 'rl', 'rlc', 'bjt', 'pnp', 'clip', 'fuzz', 'tube',
         'jfet', 'mosfet', 'opamp', 'pot', 'feedback_fuzz', 'tube_screamer', 'tube_screamer_powered', *LESSONS)


def lesson(name: str) -> Circuit:
    if name in CLASSICS:
        return Circuit(parts=classic_parts(name), notes=LESSONS[name])
    if name in ('treble', 'tube_clip'):
        circuit = demo('bjt' if name == 'treble' else 'tube')
        if name == 'treble':
            next(p for p in circuit.parts if p.id == 'C1').value = 10e-9
        else:
            circuit.parts[0].value = 4
        circuit.notes = LESSONS[name]
        return circuit

    parts = []

    def add(ref, a, b, value, x, y, vertical=False, c=None, model=''):
        parts.append(Part(id=ref, a=a, b=b, value=value, x=x, y=y,
                          vertical=vertical, c=c, model=model))

    if name == 'ohm':
        add('V1','out','0',5,100,200,True)
        add('R1','out','0',1000,320,200,True)
    elif name in ('diode','asymmetric'):
        add('V1','vin','0',2,100,220,True)
        add('R1','vin','out',1000,260,120)
        add('D1','out','0',1,420,220,True)
        if name == 'asymmetric':
            add('D2','junction','out',1,600,220,True)
            parts[-1].reversed = True
            add('D3','0','junction',1,600,400,True)
            parts[-1].reversed = True
    elif name == 'halfwave':
        add('V1','vin','0',5,100,220,True)
        add('D1','vin','out',1,260,120)
        add('R1','out','0',1000,420,220,True)
    elif name == 'fullwave':
        add('V1','acp','acn',5,260,260)
        add('D1','acp','out',1,160,140,True)
        add('D2','acn','out',1,360,140,True)
        add('D3','0','acp',1,160,380,True)
        add('D4','0','acn',1,360,380,True)
        add('R1','out','0',1000,580,260,True)
        for part in parts[1:5]:
            part.reversed = True
    elif name in ('noninverting','active_lpf','active_hpf','buffer'):
        add('V1','vin','0',1,100,340,True)
        pos = 'vin'
        if name.startswith('active'):
            pos = 'filtered'
            x, y = ('R3','C1') if name == 'active_lpf' else ('C1','R3')
            add(x,'vin',pos,10000 if x=='R3' else 1e-8,260,280)
            add(y,pos,'0',10000 if y=='R3' else 1e-8,380,340,True)
        add('U1',pos,'out' if name=='buffer' else 'fb',100000,540,260,False,'out')
        if name != 'buffer':
            add('R1','fb','0',10000,400,160,True)
            add('R2','out','fb',10000,540,100)
            parts[-1].reversed = True
        add('R4','out','0',100000,660,320,True)
    elif name == 'differential':
        add('V1','vin','0',1,200,380,True)
        add('V2','ref','0',.25,100,280,True)
        add('R1','vin','plus',10000,320,320)
        add('R2','plus','0',20000,420,380,True)
        add('R3','ref','fb',10000,320,220)
        add('R4','out','fb',20000,540,120)
        parts[-1].reversed = True
        add('U1','plus','fb',100000,540,240,False,'out')
    elif name in ('common_collector','common_base'):
        follower = name == 'common_collector'
        add('V1','base' if follower else 'vin','0',2 if follower else 0,
            *((100, 300) if follower else (620, 480)),True)
        add('V2','rail' if follower else 'base','0',9 if follower else 1.5,
            *((100, 100) if follower else (400, 300)),True)
        if not follower:
            add('V3','rail','0',9,320,120,True)
            add('R1','rail','out',4700,500,120,True)
        add('Q1','rail' if follower else 'out','base',1,500,240,False,
            'out' if follower else 'emit','2n3904')
        add('R2','out' if follower else 'emit','0' if follower else 'vin',1000,500,360,True)
    elif name == 'pickup':
        add('V1','vin','0',.1,100,240,True)
        add('R1','vin','coil',6000,260,120)
        add('L1','coil','out',2.5,440,120)
        add('C1','out','0',500e-12,580,240,True)
        add('R2','out','0',250000,760,240,True)
    elif name == 'tone':
        add('V1','vin','0',.1,100,240,True)
        add('R1','vin','out',10000,260,120)
        add('P1','out','wiper',100000,460,120,False,'wiper')
        add('C1','wiper','0',22e-9,580,240,True)
        add('R2','out','0',1e6,380,300,True)
    elif name == 'overdrive':
        add('V1','vin','0',.5,100,420,True)
        add('R1','vin','fb',10000,280,360)
        add('R2','fb','out',100000,500,100)
        add('D1','fb','out',1,500,200)
        add('D2','out','fb',1,500,280)
        parts[-1].reversed = True
        add('U1','0','fb',100000,500,380,False,'out')
    elif name == 'cathode_follower':
        add('V1','grid','0',0,100,300,True)
        add('V2','rail','0',250,100,100,True)
        add('T1','rail','grid',1,380,240,False,'out')
        add('R1','out','0',4700,380,360,True)
    elif name == 'wien':
        add('V1','vin','0',1,100,240,True)
        add('R1','vin','mid',10000,260,120)
        add('C1','mid','out',15.9155e-9,400,120)
        add('R2','out','0',10000,560,240,True)
        add('C2','out','0',15.9155e-9,700,240,True)
    elif name == 'twin_t':
        add('V1','vin','0',1,100,260,True)
        add('R1','vin','x',10000,260,120)
        add('R2','x','out',10000,440,120)
        add('C3','x','0',31.831e-9,350,260,True)
        add('C1','vin','y',15.9155e-9,260,400)
        add('C2','y','out',15.9155e-9,440,400)
        add('R3','y','0',5000,350,540,True)
    elif name == 'sallen_key':
        add('V1','vin','0',1,100,220,True)
        add('R1','vin','a',10000,260,120)
        add('R2','a','b',10000,420,120)
        add('C2','b','0',10e-9,540,240,True)
        add('C1','a','out',20e-9,420,20)
        add('U1','b','out',100000,640,100,False,'out')
        add('R3','out','0',100000,760,160,True)
    elif name == 'inverting':
        add('V1','vin','0',.1,100,260,True)
        add('R1','vin','fb',1000,260,200)
        add('R2','fb','out',10000,440,100)
        add('U1','0','fb',100000,440,220,False,'out')
        add('R3','out','0',100000,640,280,True)
    elif name == 'speaker_impedance':
        add('V1','vin','0',1,100,240,True)
        add('R1','vin','out',1000,260,120)
        add('Y1','out','0',1,460,200,model='visaton-frs8')
    elif name == 'crossover':
        add('V1','vin','0',2.83,100,300,True)
        add('C1','vin','high',10e-6,280,140)
        add('Y1','high','0',1,480,160,model='dayton-dc28f-8')
        add('L1','vin','out',.47e-3,280,360)
        add('Y2','out','0',1,480,380,model='dayton-rs180-8')
    elif name in ('dynamic_mic','phantom_mic'):
        phantom = name == 'phantom_mic'
        hot, cold = ('hot_ac','cold_ac') if phantom else ('hot','cold')
        add('G1','0','hot',1,100,300,c='cold',model='neumann-km184' if phantom else 'shure-sm58')
        add('K1','0','hot',1,300,300,c='cold',model='xlr3')
        if phantom:
            add('V1','supply','0',48,100,120,True)
            add('R5','supply','hot',6810,300,60)
            add('R6','supply','cold',6810,300,140)
            add('C1','hot','hot_ac',47e-6,480,220)
            add('C2','cold','cold_ac',47e-6,480,400)
        x = 660 if phantom else 480
        add('R3',hot,'plus',1500,x,220)
        add('R1',cold,'fb',1500,x,400)
        add('R4','plus','0',15000 if phantom else 150000,x+100,120,True)
        parts[-1].reversed = True
        add('R2','fb','out',15000 if phantom else 150000,x+220,400)
        add('U1','plus','fb',100000,x+220,280,c='out')
        add('R7','out','0',10000,x+360,360,True)
    elif name == 'electret_mic':
        add('V1','supply','0',5,100,160,True)
        add('R1','supply','capsule',2200,280,100)
        add('G1','capsule','0',1,240,260,model='cui-cma-4544pf-w')
        add('C1','capsule','out',1e-6,460,200)
        add('R2','out','0',100000,600,280,True)
    elif name == 'led_meter':
        add('V1','vin','0',5,100,240,True)
        add('N1','vin','sense',.1,260,120,model='ammeter')
        add('R1','sense','out',150,420,120)
        add('D1','out','0',1,560,240,True,model='led-red')
        add('N2','out','0',1e7,700,240,True,model='voltmeter')
    elif name == 'mains_preamp':
        # 9 V is both a battery and the rms value the hum window proposes.
        add('V1','vin','0',.01,100,340,True)
        add('C1','vin','base',1e-6,200,220)
        add('Q1','out','base',1,440,220,False,'emit','2n3904')
        add('R1','rail','base',47000,300,120,True)
        add('R2','base','0',10000,300,340,True)
        add('R3','rail','out',4700,440,120,True)
        add('R4','emit','0',1000,440,340,True)
        add('C2','emit','0',47e-6,540,340,True)
        add('C4','rail','0',220e-6,640,220,True)
        add('R5','rail','dc',100,720,60)
        add('C3','dc','0',1000e-6,800,220,True)
        add('V2','acp','acn',9,1000,220)
        add('D1','acp','dc',1,920,120,True)
        add('D2','acn','dc',1,1080,120,True)
        add('D3','0','acp',1,920,320,True)
        add('D4','0','acn',1,1080,320,True)
        for part in parts[-4:]:
            part.reversed = True
    elif name == 'tube_amp':
        add('V1','vin','0',0,100,380,True)
        add('R1','vin','0',1e6,200,380,True)
        add('T1','p1','vin',1,340,280,False,'k1')
        add('R2','hv2','p1',1e5,340,160,True)
        add('R3','k1','0',1500,340,420,True)
        add('C1','k1','0',22e-6,440,420,True)
        add('C2','p1','g2',22e-9,480,220)
        add('R4','g2','0',470e3,560,380,True)
        add('T2','p2','g2',1,700,280,False,'k2')
        add('R5','k2','0',1000,700,420,True)
        add('C3','k2','0',47e-6,800,420,True)
        parts.append(Part(id='F1',a='hv',b='p2',c='out',d='0',value=10,turns_ratio=.1,x=880,y=220))
        add('R7','out','0',600,1000,380,True)
        add('C4','hv2','0',10e-6,520,100,True)
        add('R6','hv2','hv',10000,700,60)
        add('C5','hv','0',47e-6,1120,240,True)
        add('V2','acp','acn',200,1300,240)
        add('D1','acp','hv',1,1220,140,True)
        add('D2','acn','hv',1,1380,140,True)
        add('D3','0','acp',1,1220,340,True)
        add('D4','0','acn',1,1380,340,True)
        for part in parts[-4:]:
            part.reversed = True
    return Circuit(parts=parts, notes=LESSONS[name])
