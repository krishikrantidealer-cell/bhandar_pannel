import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/repositories/bhandar_repository.dart';
import '../../models/product_model.dart';

import '../../logic/home_sections/home_sections_cubit.dart';

class HomeSectionsView extends StatelessWidget {
  const HomeSectionsView({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (context) =>
            HomeSectionsCubit(context.read<BhandarRepository>())..load(),
        child: const _LayoutEditor(),
      );
}

class _LayoutEditor extends StatefulWidget {
  const _LayoutEditor();

  @override
  State<_LayoutEditor> createState() => _LayoutEditorState();
}

class _LayoutEditorState extends State<_LayoutEditor>
    with AutomaticKeepAliveClientMixin {
  bool dirty = false;

  @override
  bool get wantKeepAlive => true;

  Future<void> editSection(List<Section> sections, [int? index]) async {
    final cubit = context.read<HomeSectionsCubit>();
    final entry = await showDialog<Section>(
      context: context,
      builder: (_) => _SectionDialog(
          repository: cubit.repository,
          section: index == null ? null : sections[index]),
    );
    if (!mounted || entry == null) return;
    final updated = [...sections];
    if (index == null) {
      updated.add(entry);
    } else {
      updated[index] = entry;
    }
    change(updated);
  }

  void change(List<Section> sections) {
    setState(() => dirty = true);
    context.read<HomeSectionsCubit>().edit(sections);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final cubit = context.watch<HomeSectionsCubit>();
    final state = cubit.state;
    final sections = state.sections;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed:
                    state.busy || sections == null || sections.length >= 40
                        ? null
                        : () => editSection(sections),
                icon: const Icon(Icons.add),
                label: const Text('Add section'),
              ),
              FilledButton(
                onPressed: state.busy || !dirty
                    ? null
                    : () async {
                        final messenger = ScaffoldMessenger.of(context);
                        await cubit.publish();
                        if (!mounted || cubit.state.error != null) return;
                        setState(() => dirty = false);
                        messenger.showSnackBar(const SnackBar(
                            content: Text('Homepage published')));
                      },
                child: const Text('Publish changes'),
              ),
              OutlinedButton(
                onPressed: state.busy
                    ? null
                    : () async {
                        if (dirty) {
                          final discard = await showDialog<bool>(
                              context: context,
                              builder: (context) => AlertDialog(
                                    title: const Text(
                                        'Discard unpublished changes?'),
                                    actions: [
                                      TextButton(
                                          onPressed: () =>
                                              Navigator.pop(context, false),
                                          child: const Text('Cancel')),
                                      TextButton(
                                          onPressed: () =>
                                              Navigator.pop(context, true),
                                          child: const Text('Reload')),
                                    ],
                                  ));
                          if (!mounted || discard != true) return;
                        }
                        await cubit.load();
                        if (mounted && cubit.state.error == null) {
                          setState(() => dirty = false);
                        }
                      },
                child: const Text('Reload'),
              ),
            ],
          ),
          if (state.busy) const LinearProgressIndicator(),
          if (state.error != null)
            Padding(
                padding: const EdgeInsets.all(8), child: Text(state.error!)),
          if (sections != null)
            Expanded(
                child: ReorderableListView.builder(
              buildDefaultDragHandles: false,
              itemCount: sections.length,
              onReorderItem: (from, to) {
                if (state.busy) return;
                final updated = [...sections];
                final item = updated.removeAt(from);
                updated.insert(to, item);
                change(updated);
              },
              itemBuilder: (context, index) {
                final row = sections[index];
                return ListTile(
                  key: ValueKey(row['key']),
                  leading: ReorderableDragStartListener(
                      index: index,
                      enabled: !state.busy,
                      child: const Icon(Icons.drag_handle)),
                  title: Text(row['title'] as String),
                  subtitle: Text(row['enabled'] == true
                      ? 'Visible when it has products'
                      : 'Hidden'),
                  onTap: state.busy ? null : () => editSection(sections, index),
                  trailing: IconButton(
                    tooltip: 'Remove section',
                    onPressed: state.busy
                        ? null
                        : () => change([...sections]..removeAt(index)),
                    icon: const Icon(Icons.delete_outline),
                  ),
                );
              },
            )),
          if (sections?.isEmpty == true)
            const Text('No homepage product sections.'),
        ],
      ),
    );
  }
}

class _SectionDialog extends StatefulWidget {
  const _SectionDialog({required this.repository, this.section});

  final BhandarRepository repository;
  final Section? section;

  @override
  State<_SectionDialog> createState() => _SectionDialogState();
}

class _SectionDialogState extends State<_SectionDialog> {
  late final title =
      TextEditingController(text: widget.section?['title'] as String?);
  final search = TextEditingController();
  final form = GlobalKey<FormState>();
  late bool enabled = widget.section?['enabled'] as bool? ?? true;
  late final ids =
      List<String>.from(widget.section?['productIds'] as List? ?? []);
  final names = <String, String>{};
  List<ProductModel> results = [];
  bool loading = false;
  String? error;
  int page = 1;
  int pages = 1;
  int requestedPage = 1;
  String query = '';

  @override
  void initState() {
    super.initState();
    lookup(1);
    loadSelectedNames(List.of(ids));
  }

  Future<void> loadSelectedNames(List<String> selectedIds) async {
    for (var start = 0; start < selectedIds.length && mounted; start += 4) {
      final batch = selectedIds.skip(start).take(4);
      final products = await Future.wait(batch.map((id) async {
        try {
          return await widget.repository.getAdminProductById(id);
        } catch (_) {
          return null;
        }
      }));
      if (!mounted) return;
      setState(() {
        for (final product in products.whereType<ProductModel>()) {
          names[product.id] = product.title;
        }
      });
    }
  }

  Future<void> lookup(int target) async {
    if (loading) return;
    setState(() {
      loading = true;
      error = null;
      requestedPage = target;
      results = [];
    });
    try {
      final result = await widget.repository.getAdminProductsPage(
          page: target, limit: 10, search: query, status: 'ACTIVE');
      if (!mounted) return;
      setState(() {
        results = result.products
            .where((product) =>
                product.variants.any((variant) => variant.isActive))
            .toList();
        page = target;
        pages = result.pages;
        for (final product in results) {
          names[product.id] = product.title;
        }
      });
    } catch (failure) {
      if (mounted) setState(() => error = failure.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    title.dispose();
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.section == null
            ? 'Add homepage section'
            : 'Edit homepage section'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
              child: Form(
            key: form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                    controller: title,
                    maxLength: 120,
                    decoration:
                        const InputDecoration(labelText: 'Section title'),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter a title'
                        : null),
                SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Show on homepage'),
                    value: enabled,
                    onChanged: (value) => setState(() => enabled = value)),
                ...[
                  Text('Selected products (${ids.length}/100)'),
                  for (var index = 0; index < ids.length; index++)
                    ListTile(
                      dense: true,
                      title: Text(names[ids[index]] ?? ids[index]),
                      leading: IconButton(
                        tooltip: 'Move product up',
                        onPressed: index == 0
                            ? null
                            : () => setState(() =>
                                ids.insert(index - 1, ids.removeAt(index))),
                        icon: const Icon(Icons.arrow_upward),
                      ),
                      trailing: IconButton(
                          tooltip: 'Remove product',
                          onPressed: () => setState(() => ids.removeAt(index)),
                          icon: const Icon(Icons.close)),
                    ),
                  TextField(
                      controller: search,
                      decoration: InputDecoration(
                        labelText: 'Find products',
                        suffixIcon: IconButton(
                            tooltip: 'Search',
                            onPressed: loading
                                ? null
                                : () {
                                    query = search.text.trim();
                                    lookup(1);
                                  },
                            icon: const Icon(Icons.search)),
                      ),
                      onSubmitted: (value) {
                        if (!loading) {
                          query = value.trim();
                          lookup(1);
                        }
                      }),
                  if (loading) const LinearProgressIndicator(),
                  if (error != null) ...[
                    Text(error!),
                    TextButton(
                        onPressed: () => lookup(requestedPage),
                        child: const Text('Retry search')),
                  ] else if (!loading && results.isEmpty)
                    const Text('No eligible products on this page.'),
                  for (final product in results)
                    CheckboxListTile(
                      title: Text(product.title),
                      value: ids.contains(product.id),
                      onChanged: ids.length >= 100 && !ids.contains(product.id)
                          ? null
                          : (value) => setState(() {
                                if (value == false) {
                                  ids.remove(product.id);
                                } else if (ids.length < 100) {
                                  ids.add(product.id);
                                }
                              }),
                    ),
                  Wrap(children: [
                    TextButton(
                        onPressed: loading || error != null || page <= 1
                            ? null
                            : () => lookup(page - 1),
                        child: const Text('Previous')),
                    TextButton(
                        onPressed: loading || error != null || page >= pages
                            ? null
                            : () => lookup(page + 1),
                        child: const Text('Next')),
                  ]),
                ],
              ],
            ),
          )),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () {
                if (!form.currentState!.validate()) return;
                Navigator.pop(context, <String, dynamic>{
                  'key': widget.section?['key'] ??
                      'section-${DateTime.now().microsecondsSinceEpoch}',
                  'title': title.text.trim(),
                  'enabled': enabled,
                  'productIds': ids,
                });
              },
              child: const Text('Apply')),
        ],
      );
}
