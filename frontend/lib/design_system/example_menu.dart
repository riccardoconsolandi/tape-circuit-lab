import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'choose_from.dart';
import 'tokens.dart';

/// A short starting set; every other server-provided example stays available.
class ExampleMenu extends StatelessWidget {
  final List<String> examples;
  final bool enabled;
  final ValueChanged<String> onSelected;

  const ExampleMenu({
    super.key,
    required this.examples,
    required this.enabled,
    required this.onSelected,
  });

  static const essentials = [
    'rc',
    'divider',
    'highpass',
    'bjt',
    'clip',
    'fuzz',
    'noninverting',
    'pot',
    'mains_preamp',
    'tube_amp',
  ];
  static const _more = '\u0000more-examples';

  static String label(AppLocalizations l, String name) => switch (name) {
    'rc' => l.exampleRc,
    'divider' => l.exampleDivider,
    'highpass' => l.exampleHighpass,
    'bjt' => l.exampleBjt,
    'clip' => l.exampleClip,
    'fuzz' => l.exampleFuzz,
    'noninverting' => l.exampleOpamp,
    'pot' => l.examplePot,
    'rl' => l.exampleRl,
    'rlc' => l.exampleRlc,
    'pnp' => l.examplePnp,
    'tube' => l.exampleTube,
    'jfet' => l.exampleJfet,
    'mosfet' => l.exampleMosfet,
    'opamp' => l.exampleIdealOpamp,
    'feedback_fuzz' => l.exampleFeedbackFuzz,
    'tube_screamer' => l.exampleTubeScreamer,
    'tube_screamer_powered' => l.exampleTubeScreamerPowered,
    'ohm' => l.exampleOhm,
    'diode' => l.exampleDiode,
    'halfwave' => l.exampleHalfwave,
    'fullwave' => l.exampleFullwave,
    'active_lpf' => l.exampleActiveLpf,
    'active_hpf' => l.exampleActiveHpf,
    'differential' => l.exampleDifferential,
    'buffer' => l.exampleBuffer,
    'common_collector' => l.exampleCommonCollector,
    'common_base' => l.exampleCommonBase,
    'treble' => l.exampleTreble,
    'pickup' => l.examplePickup,
    'cathode_follower' => l.exampleCathodeFollower,
    'tube_clip' => l.exampleTubeClip,
    'asymmetric' => l.exampleAsymmetric,
    'overdrive' => l.exampleOverdrive,
    'inverting' => l.exampleInverting,
    'sallen_key' => l.exampleSallenKey,
    'tone' => l.exampleTone,
    'twin_t' => l.exampleTwinT,
    'wien' => l.exampleWien,
    'speaker_impedance' => l.exampleSpeakerImpedance,
    'crossover' => l.exampleCrossover,
    'dynamic_mic' => l.exampleDynamicMic,
    'phantom_mic' => l.examplePhantomMic,
    'electret_mic' => l.exampleElectretMic,
    'led_meter' => l.exampleLedMeter,
    'mains_preamp' => l.exampleMainsPreamp,
    'tube_amp' => l.exampleTubeAmp,
    'germanium_fuzz' => l.exampleGermaniumFuzz,
    'big_muff' => l.exampleBigMuff,
    'rat' => l.exampleRat,
    'baxandall' => l.exampleBaxandall,
    'triode_load_line' => l.exampleTriodeLoadLine,
    'single_ended' => l.exampleSingleEnded,
    _ => name,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final available = examples.toSet();
    final basic = [
      for (final name in essentials)
        if (available.contains(name)) name,
    ];
    final advanced = [
      for (final name in examples)
        if (!essentials.contains(name)) name,
    ];
    return PopupMenuButton<String>(
      enabled: enabled,
      onSelected: (value) async {
        if (value != _more) {
          onSelected(value);
          return;
        }
        final chosen = await chooseFrom(
          context,
          l.exampleMore.replaceAll('…', ''),
          advanced,
          (name) => label(l, name),
        );
        if (chosen != null && context.mounted) onSelected(chosen);
      },
      itemBuilder: (_) => [
        for (final name in basic)
          PopupMenuItem(height: 30, value: name, child: Text(label(l, name))),
        if (advanced.isNotEmpty)
          PopupMenuItem(height: 30, value: _more, child: Text(l.exampleMore)),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            '${l.examplesMenu} ▾',
            style: TapeTokens.of(context).control,
          ),
        ),
      ),
    );
  }
}
