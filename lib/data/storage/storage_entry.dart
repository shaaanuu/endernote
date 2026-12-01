class StorageEntry {
  const StorageEntry({
    required this.uri,
    required this.name,
    required this.isDirectory,
    this.parentUri,
    this.mimeType,
  });

  final String uri;
  final String name;
  final bool isDirectory;
  final String? parentUri;
  final String? mimeType;

  bool get isMarkdown => name.toLowerCase().endsWith('.md');

  String get extension {
    final index = name.lastIndexOf('.');
    if (index <= 0) return '';
    return name.substring(index + 1).toLowerCase();
  }
}
