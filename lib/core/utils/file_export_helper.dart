import 'file_export_helper_stub.dart'
    if (dart.library.io) 'file_export_helper_io.dart'
    if (dart.library.html) 'file_export_helper_web.dart'
    as impl;

/// Saves/downloads [content] as [filename] and returns a human-readable
/// location or confirmation message.
Future<String> saveExportedFile(String filename, String content) =>
    impl.saveExportedFile(filename, content);
