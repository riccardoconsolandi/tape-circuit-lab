class PanelLayout {
  const PanelLayout({
    required this.workspace,
    required this.library,
    required this.inspector,
    required this.split,
    required this.inspectorWidth,
    required this.plotHeight,
    this.viewerShare = 0.4,
  });

  static const minViewerShare = 0.1, maxViewerShare = 0.9;

  final String workspace;
  final bool library;
  final bool inspector;
  final bool split;
  final double inspectorWidth;
  final double plotHeight;

  /// Part of the board area given to the 3D view.
  final double viewerShare;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PanelLayout &&
          workspace == other.workspace &&
          library == other.library &&
          inspector == other.inspector &&
          split == other.split &&
          inspectorWidth == other.inspectorWidth &&
          plotHeight == other.plotHeight &&
          viewerShare == other.viewerShare;

  @override
  int get hashCode => Object.hash(
    workspace,
    library,
    inspector,
    split,
    inspectorWidth,
    plotHeight,
    viewerShare,
  );

  Map<String, dynamic> toJson() => {
    'workspace': workspace,
    'library': library,
    'inspector': inspector,
    'split': split,
    'inspectorWidth': inspectorWidth,
    'plotHeight': plotHeight,
    'viewerShare': viewerShare,
  };

  static PanelLayout? fromJson(Object? value) {
    if (value is! Map) return null;
    final d = defaultLayout;
    final rawWorkspace = value['workspace'];
    final workspace =
        rawWorkspace is String &&
            (rawWorkspace == 'schematic' ||
                rawWorkspace == 'breadboard' ||
                rawWorkspace == 'perfboard' ||
                rawWorkspace == 'stripboard' ||
                rawWorkspace == 'turretboard')
        ? rawWorkspace
        : d.workspace;
    final rawLibrary = value['library'];
    final library = rawLibrary is bool ? rawLibrary : d.library;
    final rawInspector = value['inspector'];
    final inspector = rawInspector is bool ? rawInspector : d.inspector;
    final rawSplit = value['split'];
    final split = rawSplit is bool ? rawSplit : d.split;
    final rawInspectorWidth = value['inspectorWidth'];
    final inspectorWidth = rawInspectorWidth is num
        ? rawInspectorWidth.toDouble().clamp(210.0, 400.0)
        : d.inspectorWidth;
    final rawPlotHeight = value['plotHeight'];
    final plotHeight = rawPlotHeight is num
        ? rawPlotHeight.toDouble().clamp(180.0, 580.0)
        : d.plotHeight;
    final rawViewerShare = value['viewerShare'];
    final viewerShare = rawViewerShare is num
        ? rawViewerShare.toDouble().clamp(minViewerShare, maxViewerShare)
        : d.viewerShare;
    return PanelLayout(
      workspace: workspace,
      library: library,
      inspector: inspector,
      split: split,
      inspectorWidth: inspectorWidth,
      plotHeight: plotHeight,
      viewerShare: viewerShare,
    );
  }
}

const defaultLayout = PanelLayout(
  workspace: 'schematic',
  library: true,
  inspector: true,
  split: false,
  inspectorWidth: 296,
  plotHeight: 224,
);

const layoutPresets = <String, PanelLayout>{
  'design': defaultLayout,
  'analysis': PanelLayout(
    workspace: 'schematic',
    library: false,
    inspector: true,
    split: false,
    inspectorWidth: 300,
    plotHeight: 400,
  ),
  'audio': PanelLayout(
    workspace: 'schematic',
    library: false,
    inspector: true,
    split: false,
    inspectorWidth: 300,
    plotHeight: 280,
  ),
  'assembly': PanelLayout(
    workspace: 'perfboard',
    library: false,
    inspector: true,
    split: true,
    inspectorWidth: 296,
    plotHeight: 224,
  ),
};
