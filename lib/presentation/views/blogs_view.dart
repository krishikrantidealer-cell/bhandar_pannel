import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import '../../core/utils/blog_content_codec.dart';
import '../../core/utils/image_upload_helper.dart';
import '../../data/repositories/bhandar_repository.dart';
import '../../models/blog_model.dart';
import '../../logic/blogs/blog_list_cubit.dart';

class BlogsView extends StatelessWidget {
  const BlogsView({super.key});
  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (context) =>
            BlogListCubit(context.read<BhandarRepository>())..load(),
        child: const _BlogsScreen(),
      );
}

class _BlogsScreen extends StatefulWidget {
  const _BlogsScreen();

  @override
  State<_BlogsScreen> createState() => _BlogsViewState();
}

class _BlogsViewState extends State<_BlogsScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  bool _busy = false;

  BlogListCubit get _list => context.read<BlogListCubit>();
  int get _page => _list.state.page;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load({int page = 1}) {
    _debounce?.cancel();
    return _list.load(page: page, search: _search.text.trim());
  }

  void _searchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () => _load());
  }

  Future<void> _edit([BlogModel? blog]) async {
    BlogModel? fullBlog = blog;
    if (blog != null) {
      setState(() => _busy = true);
      try {
        fullBlog =
            await context.read<BhandarRepository>().getAdminBlog(blog.id);
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not load blog: $error')),
          );
        }
        return;
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    }
    if (!mounted) return;
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _BlogEditor(
        repository: context.read<BhandarRepository>(),
        blog: fullBlog,
      ),
    );
    if (mounted && saved == true) _load(page: blog == null ? 1 : _page);
  }

  Future<void> _delete(BlogModel blog) async {
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
              title: const Text('Delete this blog?'),
              content: Text(
                  'Delete "${blog.title}" from the storefront and Admin list?'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(dialog, false),
                    child: const Text('Keep')),
                FilledButton.tonal(
                    onPressed: () => Navigator.pop(dialog, true),
                    child: const Text('Delete'))
              ],
            ));
    if (confirmed != true || !mounted) return;
    await _run(() async {
      await context.read<BhandarRepository>().deleteBlog(blog.id, blog.version);
      await _load(page: _page);
    });
  }

  Future<void> _publication(BlogModel blog, String action) async {
    String status = action;
    String? publishAt;
    if (action == 'SCHEDULE') {
      final day = await showDatePicker(
          context: context,
          firstDate: DateTime.now(),
          lastDate: DateTime.now().add(const Duration(days: 730)),
          initialDate: DateTime.now().add(const Duration(days: 1)));
      if (day == null || !mounted) return;
      publishAt =
          DateTime(day.year, day.month, day.day, 9).toUtc().toIso8601String();
      status = 'PUBLISHED';
    }
    await _run(() async {
      await context.read<BhandarRepository>().setBlogPublication(blog.id, {
        'status': status,
        'version': blog.version,
        if (publishAt != null) 'publishedAt': publishAt,
      });
      await _load(page: _page);
    });
  }

  Future<void> _run(Future<void> Function() task) async {
    setState(() => _busy = true);
    try {
      await task();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(error.toString()),
            behavior: SnackBarBehavior.floating));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Color _statusColor(String status) => switch (status) {
        'PUBLISHED' => const Color(0xFF16A34A),
        'SCHEDULED' => const Color(0xFF2563EB),
        'ARCHIVED' => const Color(0xFF64748B),
        _ => const Color(0xFFD97706),
      };

  @override
  Widget build(BuildContext context) {
    final list = context.watch<BlogListCubit>().state;
    final blogs = list.blogs;
    final pages = list.pages;
    final total = list.total;
    final loading = list.loading;
    final error = list.error;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final card = isDark ? const Color(0xFF141A17) : Colors.white;
    final border = isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0);
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Blogs',
            style: theme.textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 5),
        Text('Create articles, edit storefront content, and manage publishing.',
            style: theme.textTheme.bodyMedium),
      ],
    );
    final create = FilledButton.icon(
      onPressed: _busy ? null : () => _edit(),
      icon: const Icon(Icons.add),
      label: const Text('New blog'),
    );
    return LayoutBuilder(builder: (context, constraints) {
      final compact = constraints.maxWidth < 480;
      return Padding(
          padding: EdgeInsets.all(compact ? 12 : 24),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (compact)
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                heading,
                const SizedBox(height: 8),
                create,
              ])
            else
              Row(children: [
                Expanded(child: heading),
                const SizedBox(width: 12),
                create
              ]),
            const SizedBox(height: 20),
            Card(
                color: card,
                child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Wrap(
                        spacing: 12,
                        runSpacing: 10,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          SizedBox(
                              width: compact ? double.infinity : 340,
                              child: TextField(
                                  controller: _search,
                                  onChanged: _searchChanged,
                                  decoration: const InputDecoration(
                                      prefixIcon: Icon(Icons.search),
                                      hintText:
                                          'Search title, slug, summary, category',
                                      border: OutlineInputBorder(),
                                      isDense: true))),
                          SizedBox(
                              width: compact ? double.infinity : 190,
                              child: DropdownButtonFormField<String?>(
                                  initialValue: list.status,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                      labelText: 'Publication status',
                                      border: OutlineInputBorder(),
                                      isDense: true),
                                  items: const [
                                    DropdownMenuItem(
                                        value: null,
                                        child: Text('All statuses')),
                                    DropdownMenuItem(
                                        value: 'DRAFT', child: Text('Draft')),
                                    DropdownMenuItem(
                                        value: 'PUBLISHED',
                                        child: Text('Published')),
                                    DropdownMenuItem(
                                        value: 'SCHEDULED',
                                        child: Text('Scheduled')),
                                    DropdownMenuItem(
                                        value: 'ARCHIVED',
                                        child: Text('Archived'))
                                  ],
                                  onChanged: (value) {
                                    _debounce?.cancel();
                                    _list.filter(value,
                                        search: _search.text.trim());
                                  })),
                          OutlinedButton.icon(
                              onPressed:
                                  loading ? null : () => _load(page: _page),
                              icon: const Icon(Icons.refresh),
                              label: const Text('Refresh')),
                          Text('$total blogs',
                              style: theme.textTheme.labelLarge),
                        ]))),
            const SizedBox(height: 12),
            if (error != null)
              MaterialBanner(content: Text(error), actions: [
                TextButton(
                    onPressed: () => _load(page: _page),
                    child: const Text('Retry'))
              ]),
            if (loading && blogs.isEmpty)
              const Expanded(child: Center(child: CircularProgressIndicator()))
            else if (blogs.isEmpty)
              Expanded(
                  child: Center(
                      child: Text(
                          error == null
                              ? 'No blogs match these filters.'
                              : 'Could not load blogs.',
                          style: theme.textTheme.titleMedium)))
            else
              Expanded(
                  child: Stack(children: [
                ListView.separated(
                    itemCount: blogs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final blog = blogs[index];
                      final status = blog.effectiveStatus;
                      return Card(
                          color: card,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: BorderSide(color: border)),
                          child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(children: [
                                ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: SizedBox(
                                        width: 104,
                                        height: 78,
                                        child: blog.imageUrl.isEmpty
                                            ? Container(
                                                color: border,
                                                child: const Icon(
                                                    Icons.article_outlined))
                                            : Image.network(blog.imageUrl,
                                                fit: BoxFit.cover,
                                                errorBuilder: (_, __, ___) =>
                                                    Container(
                                                        color: border,
                                                        child: const Icon(Icons
                                                            .broken_image_outlined))))),
                                const SizedBox(width: 14),
                                Expanded(
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                      Wrap(
                                          spacing: 8,
                                          runSpacing: 5,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          children: [
                                            Text(blog.title,
                                                style: theme
                                                    .textTheme.titleMedium
                                                    ?.copyWith(
                                                        fontWeight:
                                                            FontWeight.w700)),
                                            Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 3),
                                                decoration: BoxDecoration(
                                                    color: _statusColor(status)
                                                        .withValues(alpha: .12),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            20)),
                                                child: Text(status,
                                                    style: TextStyle(
                                                        color: _statusColor(
                                                            status),
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w700))),
                                            if (blog.isFeatured)
                                              const Icon(Icons.star,
                                                  size: 16,
                                                  color: Color(0xFFF59E0B))
                                          ]),
                                      const SizedBox(height: 4),
                                      Text('${blog.category} /${blog.slug}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.bodySmall),
                                    ])),
                                PopupMenuButton<String>(
                                    enabled: !_busy,
                                    onSelected: (value) {
                                      if (value == 'edit') {
                                        _edit(blog);
                                      } else if (value == 'delete') {
                                        _delete(blog);
                                      } else {
                                        _publication(blog, value);
                                      }
                                    },
                                    itemBuilder: (_) => [
                                          const PopupMenuItem(
                                              value: 'edit',
                                              child: ListTile(
                                                  leading:
                                                      Icon(Icons.edit_outlined),
                                                  title: Text('Edit'),
                                                  dense: true)),
                                          if (status != 'PUBLISHED')
                                            const PopupMenuItem(
                                                value: 'PUBLISHED',
                                                child: ListTile(
                                                    leading:
                                                        Icon(Icons.publish),
                                                    title: Text('Publish now'),
                                                    dense: true)),
                                          if (status != 'SCHEDULED')
                                            const PopupMenuItem(
                                                value: 'SCHEDULE',
                                                child: ListTile(
                                                    leading:
                                                        Icon(Icons.schedule),
                                                    title: Text('Schedule'),
                                                    dense: true)),
                                          if (status == 'PUBLISHED' ||
                                              status == 'SCHEDULED')
                                            const PopupMenuItem(
                                                value: 'DRAFT',
                                                child: ListTile(
                                                    leading: Icon(Icons
                                                        .unpublished_outlined),
                                                    title:
                                                        Text('Move to draft'),
                                                    dense: true)),
                                          if (status != 'ARCHIVED')
                                            const PopupMenuItem(
                                                value: 'ARCHIVED',
                                                child: ListTile(
                                                    leading: Icon(
                                                        Icons.archive_outlined),
                                                    title: Text('Archive'),
                                                    dense: true)),
                                          const PopupMenuItem(
                                              value: 'delete',
                                              child: ListTile(
                                                  leading: Icon(
                                                      Icons.delete_outline,
                                                      color: Colors.red),
                                                  title: Text('Delete'),
                                                  dense: true)),
                                        ]),
                              ])));
                    }),
                if (loading)
                  const Align(
                      alignment: Alignment.topCenter,
                      child: LinearProgressIndicator()),
              ])),
            if (pages > 1)
              Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                            onPressed:
                                _page > 1 ? () => _load(page: _page - 1) : null,
                            icon: const Icon(Icons.chevron_left)),
                        Text('Page $_page of $pages'),
                        IconButton(
                            onPressed: _page < pages
                                ? () => _load(page: _page + 1)
                                : null,
                            icon: const Icon(Icons.chevron_right)),
                      ])),
          ]));
    });
  }
}

class _BlogEditor extends StatefulWidget {
  final BhandarRepository repository;
  final BlogModel? blog;
  const _BlogEditor({required this.repository, this.blog});
  @override
  State<_BlogEditor> createState() => _BlogEditorState();
}

class _BlogEditorState extends State<_BlogEditor> {
  final _formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _fields;
  late final TextEditingController _sections;
  late final quill.QuillController _content;
  bool _featured = false, _saving = false, _uploading = false;

  static const _sectionKeys = [
    'keyPoints',
    'symptoms',
    'deficiencyTable',
    'causes',
    'treatmentTable',
    'precautions',
    'faqs',
    'recommendedProductIds',
    'relatedPostIds'
  ];

  bool _slugManuallyEdited = false;

  @override
  void initState() {
    super.initState();
    final data = widget.blog?.json ?? const <String, dynamic>{};
    final image = Map<String, dynamic>.from(
        data['featuredImage'] is Map ? data['featuredImage'] as Map : const {});
    _fields = {
      for (final key in [
        'title',
        'slug',
        'shortTitle',
        'englishTitle',
        'summary',
        'category',
        'tags',
        'author',
        'crop',
        'readTime',
        'imageUrl',
        'imageAlt',
        'metaTitle',
        'metaDescription'
      ])
        key: TextEditingController(text: _initialValue(data, image, key))
    };
    _slugManuallyEdited = _fields['slug']!.text.trim().isNotEmpty;
    _featured = data['isFeatured'] == true;
    _content = quill.QuillController(
        document: BlogContentCodec.toDocument(data['content'] is Map
            ? Map<String, dynamic>.from(data['content'] as Map)
            : null),
        selection: const TextSelection.collapsed(offset: 0));
    _sections = TextEditingController(
        text: const JsonEncoder.withIndent('  ').convert({
      for (final key in _sectionKeys)
        key: data[key] ?? (key.endsWith('Table') ? null : const [])
    }));
  }

  String _initialValue(
      Map<String, dynamic> data, Map<String, dynamic> image, String key) {
    final source = key == 'imageUrl'
        ? image['url']
        : key == 'imageAlt'
            ? image['altText']
            : data[key];
    if (key == 'tags' && source is List) return source.join('\n');
    return (source ?? '').toString();
  }

  @override
  void dispose() {
    for (final field in _fields.values) {
      field.dispose();
    }
    _sections.dispose();
    _content.dispose();
    super.dispose();
  }

  String _slugify(String value) => value
      .toLowerCase()
      .trim()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');

  Future<void> _uploadImage() async {
    setState(() => _uploading = true);
    try {
      final url = await ImageUploadHelper.pickAndUploadImage(
          context: context, folder: 'blogs_main_image');
      if (mounted && url != null) {
        setState(() => _fields['imageUrl']!.text = url);
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _insertInlineImage() async {
    setState(() => _uploading = true);
    try {
      final url = await ImageUploadHelper.pickAndUploadImage(
        context: context,
        folder: 'blogs_main_image',
      );
      if (!mounted || url == null) return;
      final base = _content.selection.baseOffset;
      final extent = _content.selection.extentOffset;
      final start = (base < extent ? base : extent)
          .clamp(0, _content.document.length - 1)
          .toInt();
      final length = (base - extent).abs();
      _content.replaceText(
        start,
        length,
        quill.BlockEmbed.image(url),
        TextSelection.collapsed(offset: start + 1),
      );
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    Map<String, dynamic> sections;
    try {
      final decoded = jsonDecode(_sections.text);
      if (decoded is! Map) {
        throw const FormatException('Expected a JSON object.');
      }
      sections = Map<String, dynamic>.from(decoded);
      if (sections.keys.any((key) => !_sectionKeys.contains(key))) {
        throw const FormatException('Remove unsupported section keys.');
      }
    } catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Storefront sections JSON is invalid: $error')));
      return;
    }
    setState(() => _saving = true);
    try {
      final title = _fields['title']!.text.trim();
      final body = <String, dynamic>{
        if (widget.blog != null) 'version': widget.blog!.version,
        'title': title,
        'slug': _fields['slug']!.text.trim().isEmpty
            ? _slugify(title)
            : _fields['slug']!.text.trim(),
        'shortTitle': _fields['shortTitle']!.text.trim(),
        'englishTitle': _fields['englishTitle']!.text.trim(),
        'summary': _fields['summary']!.text.trim(),
        'category': _fields['category']!.text.trim(),
        'tags': _fields['tags']!
            .text
            .split('\n')
            .map((value) => value.trim())
            .where((value) => value.isNotEmpty)
            .toList(),
        'featuredImage': {
          'url': _fields['imageUrl']!.text.trim(),
          'altText': _fields['imageAlt']!.text.trim()
        },
        'isFeatured': _featured,
        'author': _fields['author']!.text.trim(),
        'crop': _fields['crop']!.text.trim(),
        'readTime': _fields['readTime']!.text.trim(),
        'metaTitle': _fields['metaTitle']!.text.trim(),
        'metaDescription': _fields['metaDescription']!.text.trim(),
        'content': BlogContentCodec.fromDocument(_content.document),
        ...sections,
      };
      if (widget.blog == null) {
        await widget.repository.createBlog(body);
      } else {
        await widget.repository.updateBlog(widget.blog!.id, body);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(error.toString()), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _text(String key, String label,
          {int maxLines = 1, bool required = false, String? hint}) =>
      Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextFormField(
            controller: _fields[key],
            maxLines: maxLines,
            validator: required
                ? (value) => value == null || value.trim().isEmpty
                    ? '$label is required'
                    : null
                : null,
            onChanged: key == 'title'
                ? (value) {
                    if (!_slugManuallyEdited) {
                      _fields['slug']!.text = _slugify(value);
                    }
                  }
                : key == 'slug'
                    ? (value) {
                        _slugManuallyEdited = value.trim().isNotEmpty;
                      }
                    : null,
            decoration: InputDecoration(
                labelText: label,
                hintText: hint,
                border: const OutlineInputBorder(),
                alignLabelWithHint: maxLines > 1),
          ));

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final border = isDark ? const Color(0xFF29342E) : const Color(0xFFE2E8F0);
    return Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        child: LayoutBuilder(builder: (context, constraints) {
          final compact = constraints.maxWidth < 480;
          Widget fields(Widget first, Widget second) => compact
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [first, second])
              : Row(children: [
                  Expanded(child: first),
                  const SizedBox(width: 12),
                  Expanded(child: second)
                ]);
          return ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 980, maxHeight: 900),
              child: Form(
                  key: _formKey,
                  child: Column(children: [
                    Padding(
                        padding: const EdgeInsets.fromLTRB(24, 20, 16, 12),
                        child: Row(children: [
                          const Icon(Icons.article_outlined,
                              color: Color(0xFF16A34A)),
                          const SizedBox(width: 10),
                          Expanded(
                              child: Text(
                                  widget.blog == null
                                      ? 'Create blog draft'
                                      : 'Edit blog',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleLarge
                                      ?.copyWith(fontWeight: FontWeight.w800))),
                          IconButton(
                              onPressed: _saving
                                  ? null
                                  : () => Navigator.pop(context, false),
                              icon: const Icon(Icons.close))
                        ])),
                    Divider(height: 1, color: border),
                    Expanded(
                        child: SingleChildScrollView(
                            padding: EdgeInsets.all(compact ? 12 : 24),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Article details',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium),
                                  const SizedBox(height: 12),
                                  _text('title', 'Title', required: true),
                                  _text('slug', 'URL slug',
                                      required: true,
                                      hint: 'auto-created from title'),
                                  _text('shortTitle', 'Short title'),
                                  _text('englishTitle', 'English title'),
                                  _text('summary', 'Summary',
                                      maxLines: 3, required: true),
                                  fields(
                                      _text('category', 'Category',
                                          required: true),
                                      _text('author', 'Author')),
                                  fields(
                                      _text('crop', 'Crop'),
                                      _text('readTime', 'Read time',
                                          hint: 'e.g. 5 min read')),
                                  _text('tags', 'Tags (one per line)',
                                      maxLines: 3),
                                  SwitchListTile(
                                      contentPadding: EdgeInsets.zero,
                                      title: const Text('Feature this article'),
                                      value: _featured,
                                      onChanged: (value) =>
                                          setState(() => _featured = value)),
                                  const SizedBox(height: 8),
                                  fields(
                                      _text('imageUrl', 'Cover image URL'),
                                      OutlinedButton.icon(
                                          onPressed:
                                              _uploading ? null : _uploadImage,
                                          icon: _uploading
                                              ? const SizedBox(
                                                  width: 16,
                                                  height: 16,
                                                  child:
                                                      CircularProgressIndicator(
                                                          strokeWidth: 2))
                                              : const Icon(Icons.upload),
                                          label: const Text('Upload image'))),
                                  _text('imageAlt',
                                      'Cover image alternative text'),
                                  if (_fields['imageUrl']!.text.isNotEmpty)
                                    Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 16),
                                        child: ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            child: Image.network(
                                                _fields['imageUrl']!.text,
                                                height: 180,
                                                width: double.infinity,
                                                fit: BoxFit.cover,
                                                errorBuilder: (_, __, ___) =>
                                                    const SizedBox(
                                                        height: 72,
                                                        child: Center(
                                                            child: Text(
                                                                'Image preview unavailable')))))),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 12,
                                    runSpacing: 8,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text('Article body',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium),
                                      OutlinedButton.icon(
                                        onPressed: _uploading
                                            ? null
                                            : _insertInlineImage,
                                        icon: const Icon(
                                            Icons.add_photo_alternate_outlined),
                                        label: const Text('Insert image'),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                      height: 330,
                                      decoration: BoxDecoration(
                                          border: Border.all(color: border),
                                          borderRadius:
                                              BorderRadius.circular(10)),
                                      child: Column(children: [
                                        quill.QuillSimpleToolbar(
                                            controller: _content,
                                            config: const quill
                                                .QuillSimpleToolbarConfig(
                                                showFontFamily: false,
                                                showFontSize: false,
                                                showInlineCode: false,
                                                showSubscript: false,
                                                showSuperscript: false,
                                                showSearchButton: false,
                                                showColorButton: false,
                                                showBackgroundColorButton:
                                                    false,
                                                showListCheck: false,
                                                showUndo: true,
                                                showRedo: true,
                                                showBoldButton: true,
                                                showItalicButton: true,
                                                showUnderLineButton: true,
                                                showStrikeThrough: true,
                                                showListNumbers: true,
                                                showListBullets: true,
                                                showHeaderStyle: true,
                                                showLink: true,
                                                showQuote: true,
                                                showClearFormat: true)),
                                        Divider(height: 1, color: border),
                                        Expanded(
                                          child: Padding(
                                            padding: const EdgeInsets.all(12),
                                            child: quill.QuillEditor.basic(
                                              controller: _content,
                                              config:
                                                  const quill.QuillEditorConfig(
                                                placeholder:
                                                    'Write the article here. Use headings, lists, links, and formatting.',
                                              ),
                                            ),
                                          ),
                                        ),
                                      ])),
                                  const SizedBox(height: 18),
                                  Text('Storefront sections',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium),
                                  const SizedBox(height: 5),
                                  const Text(
                                      'Edit this JSON to manage key points, symptoms, diagnosis and treatment tables, causes, precautions, FAQs, recommended product IDs, and related blog slugs.'),
                                  const SizedBox(height: 8),
                                  TextField(
                                      controller: _sections,
                                      minLines: 12,
                                      maxLines: 24,
                                      style: const TextStyle(
                                          fontFamily: 'monospace',
                                          fontSize: 12),
                                      decoration: const InputDecoration(
                                          border: OutlineInputBorder(),
                                          alignLabelWithHint: true,
                                          labelText:
                                              'Structured sections JSON')),
                                  const SizedBox(height: 16),
                                  Text('Search engine settings',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium),
                                  const SizedBox(height: 8),
                                  _text('metaTitle', 'SEO title'),
                                  _text('metaDescription', 'SEO description',
                                      maxLines: 3),
                                  if (widget.blog != null &&
                                      (widget.blog!.json['statusHistory']
                                                  as List?)
                                              ?.isNotEmpty ==
                                          true) ...[
                                    const SizedBox(height: 10),
                                    Text('Publication history',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium),
                                    for (final item in (widget.blog!
                                            .json['statusHistory'] as List)
                                        .take(10))
                                      if (item is Map)
                                        Text(
                                            '${item['status']} - ${item['occurredAt'] ?? ''}'),
                                  ],
                                ]))),
                    Divider(height: 1, color: border),
                    Padding(
                        padding: const EdgeInsets.all(16),
                        child: Wrap(
                            alignment: WrapAlignment.end,
                            spacing: 8,
                            children: [
                              TextButton(
                                  onPressed: _saving
                                      ? null
                                      : () => Navigator.pop(context, false),
                                  child: const Text('Cancel')),
                              FilledButton.icon(
                                  onPressed: _saving ? null : _save,
                                  icon: _saving
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2))
                                      : const Icon(Icons.save_outlined),
                                  label: Text(
                                      _saving ? 'Saving...' : 'Save draft'))
                            ])),
                  ])));
        }));
  }
}
