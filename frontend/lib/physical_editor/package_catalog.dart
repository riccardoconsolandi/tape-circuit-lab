import 'package:material_ui/material_ui.dart';

import '../design_system/dialog.dart';
import 'board_text.dart';
import 'package_text.dart';

/// Searchable list of packages. With [part] it pops the chosen key;
/// otherwise it only shows the recorded data.
class PackageCatalogDialog extends StatefulWidget {
  final Map catalog;
  final List<String> keys;
  final String? part, current, note;
  final void Function(String key) onDetails;
  const PackageCatalogDialog({
    required this.catalog,
    required this.keys,
    required this.onDetails,
    this.part,
    this.current,
    this.note,
    super.key,
  });

  @override
  State<PackageCatalogDialog> createState() => _PackageCatalogDialogState();
}

class _PackageCatalogDialogState extends State<PackageCatalogDialog> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final l = boardStrings(context);
    final t = TapeTokens.of(context);
    final words = query.toLowerCase().split(' ').where((w) => w.isNotEmpty);
    String name(String key) => packageName(l, widget.catalog[key], key);
    final found = [
      for (final key in widget.keys)
        if ('${name(key)} ${packageSummary(l, widget.catalog[key])} '
                '${widget.catalog[key]['name']} '
                '${widget.catalog[key]['manufacturer'] ?? ''}'
            .toLowerCase()
            .let((text) => words.every(text.contains)))
          key,
    ];
    return TapeDialog(
      title: widget.part == null
          ? l.boardPackages
          : l.packageChooseFor(widget.part!),
      description: l.packageCatalogHelp,
      // From the whole list: searching does not resize the window.
      height: (250.0 + 54 * widget.keys.length).clamp(340, 640),
      autofocus: false,
      onClose: () => Navigator.pop(context),
      status: Text(
        l.packageCount('${found.length}', '${widget.keys.length}'),
        style: t.description,
      ),
      actions: [
        TapeSecondaryButton(
          label: l.uiClose,
          onPressed: () => Navigator.pop(context),
        ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              TapeSpace.xl,
              TapeSpace.lg,
              TapeSpace.xl,
              TapeSpace.sm,
            ),
            child: Semantics(
              label: l.packageSearch,
              child: TextField(
                key: const ValueKey('package-search'),
                autofocus: true,
                onChanged: (v) => setState(() => query = v),
                style: t.control,
                decoration: InputDecoration(
                  hintText: l.packageSearch,
                  prefixIconConstraints: const BoxConstraints(
                    minWidth: TapeSize.control,
                    minHeight: TapeSize.control - 2,
                  ),
                  prefixIcon: Icon(Icons.search, size: 18, color: t.faint),
                ),
              ),
            ),
          ),
          if (widget.note != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: TapeSpace.xl),
              child: Text(widget.note!, style: t.description),
            ),
          Expanded(
            child: found.isEmpty
                ? Center(child: Text(l.packageNone, style: t.description))
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: TapeSpace.xl,
                      vertical: TapeSpace.sm,
                    ),
                    itemCount: found.length,
                    separatorBuilder: (_, _) =>
                        Divider(height: 1, color: t.border),
                    itemBuilder: (context, i) {
                      final key = found[i];
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: TapeSpace.sm,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(name(key), style: t.control),
                                  Text(
                                    packageSummary(l, widget.catalog[key]),
                                    style: t.description,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: TapeSpace.md),
                            TextButton(
                              onPressed: () => widget.onDetails(key),
                              child: Text(l.packageDetails),
                            ),
                            if (widget.part != null)
                              key == widget.current
                                  ? Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: TapeSpace.md,
                                      ),
                                      child: Text(
                                        l.packageInUse,
                                        style: t.description,
                                      ),
                                    )
                                  : TapeSecondaryButton(
                                      label: l.packageUse,
                                      onPressed: () =>
                                          Navigator.pop(context, key),
                                    ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

extension<T> on T {
  R let<R>(R Function(T) f) => f(this);
}
