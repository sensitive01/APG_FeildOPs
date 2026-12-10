import 'dart:io';

Future<String> saveExportedFile(String filename, String content) async {
  final dir = Directory.systemTemp;
  final file = File('${dir.path}${Platform.pathSeparator}$filename');
  await file.writeAsString(content);
  return 'Saved to ${file.path}';
}
