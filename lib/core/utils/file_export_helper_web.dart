import 'dart:convert';
import 'package:universal_html/html.dart' as html;

Future<String> saveExportedFile(String filename, String content) async {
  final bytes = utf8.encode(content);
  final blob = html.Blob([bytes]);
  final url = html.Url.createObjectUrlFromBlob(blob);
  final anchor = html.AnchorElement(href: url)
    ..setAttribute('download', filename)
    ..click();
  anchor.remove();
  html.Url.revokeObjectUrl(url);
  return 'Downloaded $filename';
}
