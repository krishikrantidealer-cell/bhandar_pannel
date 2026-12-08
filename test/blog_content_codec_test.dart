import 'package:flutter_test/flutter_test.dart';
import 'package:bhandar_pannel/core/utils/blog_content_codec.dart';

void main() {
  test(
      'converts storefront TipTap headings, lists, links, and images to editor delta',
      () {
    final document = BlogContentCodec.toDocument({
      'format': 'TIPTAP_JSON',
      'version': 1,
      'body': {
        'type': 'doc',
        'content': [
          {
            'type': 'heading',
            'attrs': {'level': 2},
            'content': [
              {'type': 'text', 'text': 'Growing guide'},
            ],
          },
          {
            'type': 'paragraph',
            'content': [
              {
                'type': 'text',
                'text': 'Read more',
                'marks': [
                  {'type': 'bold'},
                  {
                    'type': 'link',
                    'attrs': {'href': 'https://example.com/guide'}
                  },
                ],
              },
            ],
          },
          {
            'type': 'bulletList',
            'content': [
              {
                'type': 'listItem',
                'content': [
                  {
                    'type': 'paragraph',
                    'content': [
                      {'type': 'text', 'text': 'First step'},
                    ],
                  },
                ],
              },
            ],
          },
          {
            'type': 'image',
            'attrs': {
              'src':
                  'https://storage.googleapis.com/krishi-bhandar-blogs-media-us/blogs_main_image/00000000-0000-4000-8000-000000000000.webp',
              'alt': 'Field image',
            },
          },
        ],
      },
    });

    final delta = document.toDelta().toJson();
    expect(
        delta.any((op) => (op['attributes'] as Map?)?['header'] == 2), isTrue);
    expect(
        delta.any((op) => (op['attributes'] as Map?)?['bold'] == true), isTrue);
    expect(delta.any((op) => (op['attributes'] as Map?)?['list'] == 'bullet'),
        isTrue);
    expect(
      delta.any((op) =>
          (op['insert'] is Map ? (op['insert'] as Map)['image'] : null) ==
          'https://storage.googleapis.com/krishi-bhandar-blogs-media-us/blogs_main_image/00000000-0000-4000-8000-000000000000.webp'),
      isTrue,
    );
  });

  test('serializes editor delta to the backend TipTap content contract', () {
    final document = BlogContentCodec.toDocument({
      'format': 'TIPTAP_JSON',
      'version': 1,
      'body': {
        'type': 'doc',
        'content': [
          {
            'type': 'paragraph',
            'content': [
              {
                'type': 'text',
                'text': 'Safe link',
                'marks': [
                  {
                    'type': 'link',
                    'attrs': {'href': 'https://example.com'}
                  },
                ],
              },
            ],
          },
          {
            'type': 'image',
            'attrs': {
              'src':
                  'https://storage.googleapis.com/krishi-bhandar-blogs-media-us/blogs_main_image/00000000-0000-4000-8000-000000000000.webp',
              'alt': 'Field image',
            },
          },
        ],
      },
    });

    final content = BlogContentCodec.fromDocument(document);
    expect(content['format'], 'TIPTAP_JSON');
    expect(content['version'], 1);
    final nodes = (content['body'] as Map)['content'] as List;
    expect(nodes.first['content'].first['marks'].first['type'], 'link');
    expect(
        nodes.any((node) =>
            node['type'] == 'image' &&
            node['attrs']['src'].toString().contains('blogs_main_image/')),
        isTrue);
  });
}
