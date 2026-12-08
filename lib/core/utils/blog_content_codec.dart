import 'package:flutter_quill/flutter_quill.dart' as quill;

class BlogContentCodec {
  static quill.Document toDocument(Map<String, dynamic>? value) {
    final operations = <Map<String, dynamic>>[];
    final body = value?['body'];

    Map<String, dynamic> marksFor(dynamic marks) {
      final result = <String, dynamic>{};
      if (marks is! List) return result;
      for (final mark in marks.whereType<Map>()) {
        switch (mark['type']) {
          case 'bold':
            result['bold'] = true;
            break;
          case 'italic':
            result['italic'] = true;
            break;
          case 'strike':
            result['strike'] = true;
            break;
          case 'underline':
            result['underline'] = true;
            break;
          case 'code':
            result['code'] = true;
            break;
          case 'link':
            final href = (mark['attrs'] as Map?)?['href'];
            if (href is String) result['link'] = href;
            break;
        }
      }
      return result;
    }

    void addText(String text, [Map<String, dynamic>? attributes]) {
      if (text.isEmpty) return;
      operations.add({
        'insert': text,
        if (attributes != null && attributes.isNotEmpty)
          'attributes': attributes
      });
    }

    void addInline(dynamic node) {
      if (node is! Map) return;
      if (node['type'] == 'text') {
        addText((node['text'] ?? '').toString(), marksFor(node['marks']));
      } else if (node['type'] == 'hardBreak') {
        addText('\n');
      } else if (node['type'] == 'image') {
        final src = (node['attrs'] as Map?)?['src'];
        if (src is String && src.isNotEmpty) {
          operations.add({
            'insert': {'image': src}
          });
        }
      } else if (node['content'] is List) {
        for (final child in node['content'] as List) {
          addInline(child);
        }
      }
    }

    void addBlock(dynamic node, {String? listType}) {
      if (node is! Map) return;
      final type = node['type'];
      if (type == 'doc') {
        for (final child in (node['content'] as List? ?? const [])) {
          addBlock(child);
        }
        return;
      }
      if (type == 'bulletList' || type == 'orderedList') {
        final list = type == 'bulletList' ? 'bullet' : 'ordered';
        for (final item in (node['content'] as List? ?? const [])) {
          for (final block
              in (item is Map ? item['content'] as List? : null) ?? const []) {
            addBlock(block, listType: list);
          }
        }
        return;
      }
      if (type == 'listItem') {
        for (final child in (node['content'] as List? ?? const [])) {
          addBlock(child, listType: listType);
        }
        return;
      }
      if (type == 'horizontalRule') {
        addText('Ã¢â‚¬â€Ã¢â‚¬â€Ã¢â‚¬â€');
        addText('\n');
        return;
      }
      if (type == 'image') {
        addInline(node);
        addText('\n');
        return;
      }
      for (final child in (node['content'] as List? ?? const [])) {
        addInline(child);
      }
      final attributes = <String, dynamic>{};
      if (type == 'heading') {
        attributes['header'] =
            ((node['attrs'] as Map?)?['level'] as num?)?.toInt() ?? 2;
      }
      if (type == 'blockquote') attributes['blockquote'] = true;
      if (type == 'codeBlock') attributes['code-block'] = true;
      if (listType != null) attributes['list'] = listType;
      operations.add({
        'insert': '\n',
        if (attributes.isNotEmpty) 'attributes': attributes
      });
    }

    if (body is Map) addBlock(body);
    if (operations.isEmpty ||
        operations.last['insert'] is! String ||
        !(operations.last['insert'] as String).endsWith('\n')) {
      operations.add({'insert': '\n'});
    }
    return quill.Document.fromJson(operations);
  }

  static Map<String, dynamic> fromDocument(quill.Document document) {
    final blocks = <Map<String, dynamic>>[];
    var inlineNodes = <Map<String, dynamic>>[];
    void flush(Map? lineAttributes) {
      final attrs = lineAttributes ?? const {};
      if (inlineNodes.isEmpty && attrs.isEmpty) return;
      final children = inlineNodes;
      inlineNodes = <Map<String, dynamic>>[];
      Map<String, dynamic> paragraph() =>
          {'type': 'paragraph', if (children.isNotEmpty) 'content': children};
      final heading = attrs['header'];
      if (heading is num) {
        blocks.add({
          'type': 'heading',
          'attrs': {'level': heading.toInt()},
          if (children.isNotEmpty) 'content': children
        });
      } else if (attrs['list'] == 'bullet' || attrs['list'] == 'ordered') {
        blocks.add({
          'type': attrs['list'] == 'bullet' ? 'bulletList' : 'orderedList',
          'content': [
            {
              'type': 'listItem',
              'content': [paragraph()]
            }
          ]
        });
      } else if (attrs['blockquote'] == true) {
        blocks.add({
          'type': 'blockquote',
          'content': [paragraph()]
        });
      } else if (attrs['code-block'] == true) {
        blocks.add({
          'type': 'codeBlock',
          if (children.isNotEmpty)
            'content': children
                .map((node) => {'type': 'text', 'text': node['text'] ?? ''})
                .toList()
        });
      } else {
        blocks.add(paragraph());
      }
    }

    void appendText(String text, Map? attributes) {
      final marks = <Map<String, dynamic>>[];
      for (final entry in (attributes ?? const {}).entries) {
        final key = entry.key.toString();
        if (entry.value == true &&
            const {'bold', 'italic', 'strike', 'underline', 'code'}
                .contains(key)) {
          marks.add({'type': key});
        }
        if (key == 'link' && entry.value is String) {
          marks.add({
            'type': 'link',
            'attrs': {'href': entry.value}
          });
        }
      }
      if (text.isNotEmpty) {
        inlineNodes.add({
          'type': 'text',
          'text': text,
          if (marks.isNotEmpty) 'marks': marks
        });
      }
    }

    for (final operation in document.toDelta().toJson()) {
      final insert = operation['insert'];
      final attributes = operation['attributes'] as Map?;
      if (insert is String) {
        var start = 0;
        for (var index = 0; index < insert.length; index++) {
          if (insert[index] != '\n') continue;
          appendText(insert.substring(start, index), attributes);
          flush(attributes);
          start = index + 1;
        }
        if (start < insert.length) {
          appendText(insert.substring(start), attributes);
        }
      } else if (insert is Map && insert['image'] is String) {
        flush(null);
        blocks.add({
          'type': 'image',
          'attrs': {'src': insert['image'], 'alt': ''},
        });
      }
    }
    if (inlineNodes.isNotEmpty) flush(null);
    return {
      'format': 'TIPTAP_JSON',
      'version': 1,
      'body': {'type': 'doc', 'content': blocks}
    };
  }
}
