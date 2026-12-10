
import 'dart:convert';
import 'dart:html' as html;

Future<void> exportCsv(String csv, String fileName) async {
  final bytes = utf8.encode(csv);

  final blob = html.Blob(
    [bytes],
    'text/csv;charset=utf-8',
  );

  final url = html.Url.createObjectUrlFromBlob(blob);

  final anchor = html.AnchorElement(href: url)
    ..setAttribute('download', fileName)
    ..style.display = 'none';

  html.document.body?.children.add(anchor);

  anchor.click();

  anchor.remove();

  html.Url.revokeObjectUrl(url);
}
