import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tape_circuit_lab/design_system/beginner_panel.dart';
import 'package:tape_circuit_lab/design_system/panel_layout.dart';
import 'package:tape_circuit_lab/design_system/side_panel.dart';
import 'package:tape_circuit_lab/design_system/themes.dart';
import 'package:tape_circuit_lab/design_system/tokens.dart';
import 'package:tape_circuit_lab/l10n/app_localizations.dart';
import 'package:tape_circuit_lab/library_inspector.dart';
import 'package:tape_circuit_lab/main.dart';

import 'visual_tool.dart';

void main() {
  setUpAll(loadSystemFonts);
  final records =
      (jsonDecode(
                File('../library/components/passive.json').readAsStringSync(),
              )['records']
              as List)
          .cast<Map<String, dynamic>>();
  final models = records.where((r) => r['manufacturer'] == 'Nichicon').toList();
  final record = models.singleWhere((r) => r['id'] == 'nichicon-uhe');
  const part = <String, dynamic>{
    'id': 'C2',
    'device': 'nichicon-uhe',
    'device_name': 'Nichicon UHE',
    'value': 100e-9,
    'polarized': true,
    'x': 200.0,
    'y': 200.0,
    'vertical': false,
    'a': 'nc2b',
    'b': 'nc2a',
  };

  Future<GlobalKey> pumpPanel(
    WidgetTester t,
    String language,
    double width,
    Widget Function(AppLocalizations) panel,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = Size(width, 1240);
    addTearDown(t.view.reset);
    final key = GlobalKey();
    await t.pumpWidget(
      MaterialApp(
        locale: Locale(language),
        theme: TapeTheme.dark,
        debugShowCheckedModeBanner: false,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: RepaintBoundary(
          key: key,
          child: Scaffold(
            body: SingleChildScrollView(
              child: Builder(
                builder: (context) => panel(AppLocalizations.of(context)),
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    return key;
  }

  Future<void> picture(
    WidgetTester t,
    GlobalKey key,
    String name, {
    Rect? crop,
  }) async {
    final folder = Platform.environment['TAPE_RIGHT_COLUMN_PNG'];
    if (folder == null) return;
    final view =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await t.runAsync(() async {
      final image = await (view.debugLayer! as OffsetLayer).toImage(
        crop ?? (Offset.zero & view.size),
        pixelRatio: 2,
      );
      try {
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File('$folder/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      } finally {
        image.dispose();
      }
    });
  }

  for (final language in ['it', 'en']) {
    for (final width in [190.0, TapeSize.side]) {
      final suffix = '$language-${width.toInt()}';
      testWidgets('linked inspector fits $suffix', (t) async {
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = Size(width == 190 ? width / .31 : 1200, 2160);
        addTearDown(t.view.reset);
        const channel = MethodChannel('tape/window');
        final messenger = t.binding.defaultBinaryMessenger;
        final layout = PanelLayout(
          workspace: 'schematic',
          library: false,
          inspector: true,
          split: false,
          inspectorWidth: TapeSize.side,
          plotHeight: 224,
        );
        messenger.setMockMethodCallHandler(
          channel,
          (call) async =>
              call.method == 'layout-get' ? jsonEncode(layout.toJson()) : null,
        );
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
        final client = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8765/api/'));
        addTearDown(client.close);
        client.interceptors.add(
          InterceptorsWrapper(
            onRequest: (request, handler) {
              handler.resolve(
                Response(
                  requestOptions: request,
                  statusCode: 200,
                  data: switch (request.path) {
                    'health' => {'engine': 'ngspice'},
                    'library' => {'examples': <String>[]},
                    'get_library_component' => {
                      'record': record,
                      'library': {
                        'simulation': 'the values of the part',
                        'estimated': ['leakage_current'],
                      },
                    },
                    'search_library' => {
                      'components': models,
                      'total': models.length,
                      'available': models.length,
                      'manufacturers': ['Nichicon'],
                    },
                    _ => {
                      'revision': 1,
                      'circuit': {
                        'parts': [part],
                      },
                    },
                  },
                ),
              );
            },
          ),
        );
        final key = GlobalKey();
        await HttpOverrides.runZoned(
          () => t.pumpWidget(
            ProviderScope(
              overrides: [api.overrideWithValue(client)],
              child: RepaintBoundary(
                key: key,
                child: MaterialApp(
                  locale: Locale(language),
                  theme: TapeTheme.dark,
                  debugShowCheckedModeBanner: false,
                  localizationsDelegates: const [
                    AppLocalizations.delegate,
                    ...GlobalMaterialLocalizations.delegates,
                  ],
                  supportedLocales: AppLocalizations.supportedLocales,
                  home: const Desk(nativePrompts: true),
                ),
              ),
            ),
          ),
          createHttpClient: (_) => _OfflineClient(),
        );
        await t.pumpAndSettle();
        await t.tap(
          find
              .byWidgetPredicate(
                (w) => w is Tooltip && (w.message?.startsWith('C2\n') ?? false),
              )
              .first,
        );
        await t.pumpAndSettle();
        final l = AppLocalizations.of(t.element(find.byType(LibraryInspector)));
        await t.tap(find.text(l.libraryAllManufacturers));
        await t.pumpAndSettle();
        await t.tap(find.text('Nichicon').last);
        await t.pumpAndSettle();
        final row = find.text('UHE');
        expect(row, findsOneWidget);
        final maker = find.text(l.libraryManufacturer);
        final query = find.byKey(const ValueKey('inspector-library-query'));
        final generic = find.byKey(const ValueKey('inspector-library-generic'));
        final specs = find.text(l.libraryCharacteristics);
        final value = find.byKey(const ValueKey('field-value'));
        final polarity = find.text(l.capacitorPolarized);
        final invert = find.text(l.capacitorSwap);
        expect(t.getRect(value).bottom, lessThan(t.getRect(polarity).top));
        expect(t.getRect(polarity).bottom, lessThan(t.getRect(invert).top));
        expect(t.getRect(invert).bottom, lessThan(t.getRect(maker).top));
        expect(t.getRect(maker).bottom, lessThan(t.getRect(query).top));
        expect(t.getRect(query).bottom, lessThan(t.getRect(row).top));
        expect(t.getRect(row).bottom, lessThan(t.getRect(generic).top));
        expect(t.getRect(generic).bottom, lessThan(t.getRect(specs).top));
        await t.tap(specs);
        await t.pumpAndSettle();
        expect(
          find.textContaining(language == 'it' ? 'Capacità' : 'Capacitance'),
          findsOneWidget,
        );
        expect(
          find.textContaining(
            language == 'it' ? 'Corrente di perdita' : 'Leakage current',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('leakage_current'), findsNothing);
        expect(find.textContaining('https://'), findsNothing);
        expect(t.takeException(), isNull);
        final side = t.getRect(find.byKey(const ValueKey('tut-inspector')));
        expect(side.width, closeTo(width, 1));
        final component = t.getRect(find.text(l.sideComponent));
        final manage = t.getRect(find.text(l.libraryManage));
        expect(manage.bottom + TapeSpace.lg, lessThan(side.bottom));
        await picture(
          t,
          key,
          'inspector-$suffix',
          crop: Rect.fromLTRB(
            side.left,
            component.top - TapeSpace.md,
            side.right,
            manage.bottom + TapeSpace.lg,
          ),
        );
        await t.pumpWidget(const SizedBox.shrink());
        await t.pump(const Duration(seconds: 3));
      });

      testWidgets('Explore fits $suffix', (t) async {
        final key = await pumpPanel(
          t,
          language,
          width,
          (l) => SideSection(
            first: true,
            title: l.sideExplore,
            children: [
              BeginnerPanel(
                part: part,
                terminals: const {'a': '+', 'b': '−'},
                parts: const [part],
                canRun: true,
                onRun: (_) {},
                onOpenLab: () {},
              ),
            ],
          ),
        );
        final l = AppLocalizations.of(t.element(find.byType(BeginnerPanel)));
        final title = find.text(l.sideExplore);
        final detailCard = find.byType(SideCard);
        final action = find.text(l.beginnerVoltages);
        expect(t.getRect(title).bottom, lessThan(t.getRect(detailCard).top));
        expect(t.getRect(detailCard).bottom, lessThan(t.getRect(action).top));
        expect(t.takeException(), isNull);
        await picture(
          t,
          key,
          'explore-$suffix',
          crop: Rect.fromLTWH(
            0,
            0,
            width,
            t.getRect(find.text(l.beginnerAssembly)).bottom + TapeSpace.lg,
          ),
        );
      });
    }
  }
}

// The workspace's event socket is outside this layout test. HTTP operations
// are resolved by the Dio interceptor above without opening a connection.
class _OfflineClient implements HttpClient {
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    throw const SocketException('No sockets in the layout fixture');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
