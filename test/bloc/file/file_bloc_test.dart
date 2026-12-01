import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:endernote/bloc/file/file_bloc.dart';
import 'package:endernote/bloc/file/file_events.dart';
import 'package:endernote/bloc/file/file_states.dart';
import 'package:endernote/data/storage/storage_entry.dart';
import 'package:endernote/data/storage/storage_service.dart';

class _FakeStorageService extends StorageService {
  _FakeStorageService(this.directories);

  final Map<String, List<StorageEntry>> directories;

  @override
  Future<List<StorageEntry>> listDirectory(String directoryUri) async {
    return directories[directoryUri] ?? const [];
  }
}

void main() {
  late _FakeStorageService storage;

  const folder = StorageEntry(
    uri: 'test://root/folder',
    name: 'folder',
    isDirectory: true,
    parentUri: 'test://root',
  );

  const note = StorageEntry(
    uri: 'test://root/note.md',
    name: 'note.md',
    isDirectory: false,
    parentUri: 'test://root',
  );

  setUp(() {
    storage = _FakeStorageService({
      'test://empty': const [],
      'test://root': [folder, note],
    });
  });

  group('FileBloc', () {
    test('initial state is FileInitial', () async {
      final bloc = FileBloc(storage: storage);

      expect(bloc.state, isA<FileInitial>());

      await bloc.close();
    });

    blocTest<FileBloc, FileStates>(
      'emits [FileLoading, FileLoaded] for an empty directory',
      build: () => FileBloc(storage: storage),
      act: (bloc) => bloc.add(LoadFiles('test://empty')),
      expect: () => [
        isA<FileLoading>(),
        isA<FileLoaded>().having(
          (state) => state.files,
          'files',
          isEmpty,
        ),
      ],
    );

    blocTest<FileBloc, FileStates>(
      'emits entries returned by StorageService',
      build: () => FileBloc(storage: storage),
      act: (bloc) => bloc.add(LoadFiles('test://root')),
      expect: () => [
        isA<FileLoading>(),
        isA<FileLoaded>().having(
          (state) => state.files.map((entry) => entry.uri).toList(),
          'entry URIs',
          ['test://root/folder', 'test://root/note.md'],
        ),
      ],
    );

    blocTest<FileBloc, FileStates>(
      'emits an empty list when storage returns no entries',
      build: () => FileBloc(storage: storage),
      act: (bloc) => bloc.add(LoadFiles('test://unknown')),
      expect: () => [
        isA<FileLoading>(),
        isA<FileLoaded>().having(
          (state) => state.files,
          'files',
          isEmpty,
        ),
      ],
    );
  });
}
