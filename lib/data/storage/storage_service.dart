import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:saf/saf.dart';

import 'storage_entry.dart';

class StorageService {
  StorageService({Saf? saf}) : _saf = saf ?? Saf();

  final Saf _saf;

  static const String markdownMimeType = 'text/markdown';

  bool get _usesSaf => Platform.isAndroid;

  // Select a directory.
  Future<StorageEntry?> pickDirectory({String? initialUri}) async {
    if (_usesSaf) {
      final document = await _saf.pickDirectory(
        initialUri: initialUri,
        writePermission: true,
        persistablePermission: true,
      );

      if (document == null) return null;

      return _fromSaf(
        document,
        parentUri: null,
      );
    }

    final path = await FilePicker.getDirectoryPath();

    if (path == null) return null;

    return StorageEntry(
      uri: path,
      name: p.basename(p.normalize(path)),
      isDirectory: true,
      parentUri: Directory(path).parent.path,
    );
  }

  // Get information about a file or directory.
  Future<StorageEntry?> stat(
    String uri, {
    String? parentUri,
  }) async {
    if (_usesSaf) {
      if (!uri.startsWith('content://')) {
        return null;
      }

      final document = await _saf.stat(uri);

      if (document == null) return null;

      return _fromSaf(
        document,
        parentUri: parentUri,
      );
    }

    final type = await FileSystemEntity.type(
      uri,
      followLinks: false,
    );

    if (type == FileSystemEntityType.directory) {
      return StorageEntry(
        uri: uri,
        name: p.basename(p.normalize(uri)),
        isDirectory: true,
        parentUri: p.dirname(uri),
      );
    }

    if (type == FileSystemEntityType.file) {
      return StorageEntry(
        uri: uri,
        name: p.basename(uri),
        isDirectory: false,
        parentUri: p.dirname(uri),
      );
    }

    return null;
  }

  // Lists the contents of a directory (sorted)
  Future<List<StorageEntry>> listDirectory(
    String directoryUri,
  ) async {
    final entries = <StorageEntry>[];

    if (_usesSaf) {
      final documents = await _saf.list(directoryUri);

      entries.addAll(
        documents.map(
          (document) => _fromSaf(
            document,
            parentUri: directoryUri,
          ),
        ),
      );
    } else {
      final directory = Directory(directoryUri);

      if (!await directory.exists()) {
        return entries;
      }

      final entities = await directory.list(followLinks: false).toList();

      for (final entity in entities) {
        entries.add(
          StorageEntry(
            uri: entity.path,
            name: p.basename(entity.path),
            isDirectory: entity is Directory,
            parentUri: directoryUri,
          ),
        );
      }
    }

    // dirs > md > others
    entries.sort((a, b) {
      if (a.isDirectory != b.isDirectory) {
        return a.isDirectory ? -1 : 1;
      }

      if (a.isMarkdown != b.isMarkdown) {
        return a.isMarkdown ? -1 : 1;
      }

      return a.name.toLowerCase().compareTo(
            b.name.toLowerCase(),
          );
    });

    return entries;
  }

  // Read a text file.
  Future<String> readText(StorageEntry entry) async {
    if (entry.isDirectory) {
      throw ArgumentError(
        'Cannot read a directory as a file.',
      );
    }

    if (_usesSaf) {
      final bytes = await _saf.readFileBytes(entry.uri);
      return utf8.decode(bytes);
    }

    return File(entry.uri).readAsString();
  }

  // Write or overwrite a text file.
  Future<void> writeText(
    StorageEntry entry,
    String content,
  ) async {
    if (entry.isDirectory) {
      throw ArgumentError(
        'Cannot write to a directory.',
      );
    }

    if (_usesSaf) {
      final parentUri = entry.parentUri;

      if (parentUri == null || parentUri.isEmpty) {
        throw StateError(
          'Missing parent directory URI. '
          'Reopen the note from its chest.',
        );
      }

      await _saf.writeFileBytes(
        parentUri,
        entry.name,
        entry.mimeType ?? markdownMimeType,
        Uint8List.fromList(
          utf8.encode(content),
        ),
        overwrite: true,
      );

      return;
    }

    await File(entry.uri).writeAsString(
      content,
      flush: true,
    );
  }

  // new file.
  Future<StorageEntry> createFile(
    String parentUri,
    String name,
  ) async {
    final cleanName = _validateName(name);

    if (_usesSaf) {
      final document = await _saf.writeFileBytes(
        parentUri,
        cleanName,
        markdownMimeType,
        Uint8List(0),
        overwrite: false,
      );

      return _fromSaf(
        document,
        parentUri: parentUri,
      );
    }

    final file = File(
      p.join(parentUri, cleanName),
    );

    await file.create(exclusive: true);

    return StorageEntry(
      uri: file.path,
      name: p.basename(file.path),
      isDirectory: false,
      parentUri: parentUri,
      mimeType: markdownMimeType,
    );
  }

  // new dir
  Future<StorageEntry> createDirectory(
    String parentUri,
    String name,
  ) async {
    final cleanName = _validateName(name);

    if (_usesSaf) {
      final document = await _saf.mkdirp(
        parentUri,
        [cleanName],
      );

      return _fromSaf(
        document,
        parentUri: parentUri,
      );
    }

    final directory = Directory(
      p.join(parentUri, cleanName),
    );

    await directory.create();

    return StorageEntry(
      uri: directory.path,
      name: p.basename(directory.path),
      isDirectory: true,
      parentUri: parentUri,
    );
  }

  // Rename a file or directory.
  Future<StorageEntry> rename(
    StorageEntry entry,
    String newName,
  ) async {
    final cleanName = _validateName(newName);

    if (_usesSaf) {
      final document = await _saf.rename(
        entry.uri,
        cleanName,
      );

      return _fromSaf(
        document,
        parentUri: entry.parentUri,
      );
    }

    final parent = entry.parentUri ?? p.dirname(entry.uri);

    final newPath = p.join(
      parent,
      cleanName,
    );

    final renamed = entry.isDirectory
        ? await Directory(entry.uri).rename(newPath)
        : await File(entry.uri).rename(newPath);

    return StorageEntry(
      uri: renamed.path,
      name: p.basename(renamed.path),
      isDirectory: entry.isDirectory,
      parentUri: parent,
      mimeType: entry.mimeType,
    );
  }

  // Delete a file or dir
  Future<void> delete(StorageEntry entry) async {
    if (_usesSaf) {
      await _saf.delete(entry.uri);
      return;
    }

    if (entry.isDirectory) {
      await Directory(entry.uri).delete(
        recursive: true,
      );
    } else {
      await File(entry.uri).delete();
    }
  }

  // Convert SAF metadata into our common entry model.
  StorageEntry _fromSaf(
    SafDocumentFile document, {
    required String? parentUri,
  }) {
    return StorageEntry(
      uri: document.uri,
      name: document.name,
      isDirectory: document.isDir,
      parentUri: parentUri,
      mimeType: document.mimeType,
    );
  }

  // Prevent path traversal and invalid names.
  String _validateName(String value) {
    final name = value.trim();

    if (name.isEmpty || name == '.' || name == '..') {
      throw ArgumentError(
        'Enter a valid name.',
      );
    }

    if (name.contains('/') || name.contains('\\')) {
      throw ArgumentError(
        'Names cannot contain path separators.',
      );
    }

    return name;
  }
}
