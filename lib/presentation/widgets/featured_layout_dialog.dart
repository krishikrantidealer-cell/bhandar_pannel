import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../data/repositories/bhandar_repository.dart';
import '../../models/product_model.dart';
import 'image_preview.dart';

class FeaturedLayoutDialog extends StatefulWidget {
  const FeaturedLayoutDialog({super.key, required this.repository});

  final BhandarRepository repository;

  @override
  State<FeaturedLayoutDialog> createState() => _FeaturedLayoutDialogState();
}

class _FeaturedLayoutDialogState extends State<FeaturedLayoutDialog> {
  List<ProductModel>? _saved;
  List<ProductModel> _draft = [];
  String _revision = '';
  String _query = '';
  String? _error;
  bool _saving = false;

  bool get _changed => !listEquals(
      _saved?.map((p) => p.id).toList(), _draft.map((p) => p.id).toList());

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final layout = await widget.repository.getFeaturedLayout();
      if (!mounted) return;
      setState(() {
        _revision = layout.revision;
        _saved = layout.products;
        _draft = [...layout.products];
      });
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not load featured products.');
    }
  }

  void _move(int from, int to) {
    if (_saving || _query.isNotEmpty || from == to) return;
    setState(() => _draft.insert(to, _draft.removeAt(from)));
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.repository
          .saveFeaturedLayout(_revision, _draft.map((p) => p.id).toList());
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.toString();
      });
    }
  }

  Widget _row(int index, {required bool canMove}) {
    final product = _draft[index];
    return Card(
      key: ValueKey(product.id),
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          children: [
            SizedBox(
                width: 38,
                child: Text('#${index + 1}', textAlign: TextAlign.center)),
            ImagePreview(url: product.mainImage, width: 38, height: 38),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall),
                  if (product.brand.isNotEmpty)
                    Text(product.brand,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            if (canMove) ...[
              IconButton(
                tooltip: 'Move up',
                onPressed: index == 0 || _saving
                    ? null
                    : () => _move(index, index - 1),
                icon: const Icon(Icons.keyboard_arrow_up),
              ),
              IconButton(
                tooltip: 'Move down',
                onPressed: index == _draft.length - 1 || _saving
                    ? null
                    : () => _move(index, index + 1),
                icon: const Icon(Icons.keyboard_arrow_down),
              ),
              if (!_saving)
                ReorderableDragStartListener(
                  index: index,
                  child: const Tooltip(
                      message: 'Drag to reorder',
                      child: Padding(
                          padding: EdgeInsets.all(8),
                          child: Icon(Icons.drag_indicator))),
                ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final matching = [
      for (var i = 0; i < _draft.length; i++)
        if ('${_draft[i].title} ${_draft[i].brand}'
            .toLowerCase()
            .contains(_query))
          i,
    ];
    return PopScope(
      canPop: !_saving,
      child: Dialog(
        insetPadding: const EdgeInsets.all(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680, maxHeight: 700),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Arrange featured products',
                    style: theme.textTheme.titleLarge),
                const SizedBox(height: 4),
                const Text('Products appear on the storefront in this order.'),
                const SizedBox(height: 12),
                if (_saved != null && _draft.isNotEmpty) ...[
                  TextField(
                    enabled: !_saving,
                    decoration: const InputDecoration(
                        labelText: 'Find by name or brand',
                        prefixIcon: Icon(Icons.search)),
                    onChanged: (value) =>
                        setState(() => _query = value.trim().toLowerCase()),
                  ),
                  const SizedBox(height: 8),
                  Text(
                      _query.isEmpty
                          ? '${_draft.length} products · Drag or use the arrows'
                          : '${matching.length} matches · Clear search to reorder',
                      style: theme.textTheme.bodySmall),
                  const SizedBox(height: 8),
                ],
                if (_error != null)
                  Text(_error!,
                      style: TextStyle(color: theme.colorScheme.error),
                      maxLines: 3),
                Expanded(
                  child: _saved == null
                      ? Center(
                          child: _error == null
                              ? const CircularProgressIndicator()
                              : TextButton(
                                  onPressed: _load, child: const Text('Retry')))
                      : _draft.isEmpty
                          ? const Center(
                              child: Text(
                                  'Mark an active product as featured to start.'))
                          : _query.isNotEmpty
                              ? matching.isEmpty
                                  ? const Center(
                                      child: Text('No matching products.'))
                                  : ListView(children: [
                                      for (final i in matching)
                                        _row(i, canMove: false)
                                    ])
                              : ReorderableListView.builder(
                                  buildDefaultDragHandles: false,
                                  itemCount: _draft.length,
                                  itemBuilder: (_, index) =>
                                      _row(index, canMove: true),
                                  onReorderItem: _move,
                                ),
                ),
                const Divider(),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  children: [
                    TextButton(
                      onPressed: !_saving && _saved != null && _changed
                          ? () => setState(() {
                                _draft = [..._saved!];
                                _error = null;
                              })
                          : null,
                      child: const Text('Reset'),
                    ),
                    TextButton(
                        onPressed:
                            _saving ? null : () => Navigator.of(context).pop(),
                        child: const Text('Cancel')),
                    FilledButton(
                        onPressed: !_saving && _saved != null && _changed
                            ? _save
                            : null,
                        child: Text(_saving ? 'Saving…' : 'Save order')),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
