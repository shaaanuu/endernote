import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/storage/storage_service.dart';
import 'file_events.dart';
import 'file_states.dart';

class FileBloc extends Bloc<FileEvents, FileStates> {
  FileBloc({
    StorageService? storage,
  })  : _storage = storage ?? StorageService(),
        super(FileInitial()) {
    on<LoadFiles>(_onLoadFiles);
  }

  final StorageService _storage;
  int _latestRequestId = 0;

  Future<void> _onLoadFiles(
    LoadFiles event,
    Emitter<FileStates> emit,
  ) async {
    final requestId = ++_latestRequestId;

    emit(FileLoading());

    try {
      final files = await _storage.listDirectory(event.directoryUri);

      if (emit.isDone || requestId != _latestRequestId) return;

      emit(FileLoaded(List.unmodifiable(files)));
    } catch (error, stackTrace) {
      if (emit.isDone || requestId != _latestRequestId) return;

      addError(error, stackTrace);
      emit(FileError(error.toString()));
    }
  }

  @override
  Future<void> close() {
    _latestRequestId++;
    return super.close();
  }
}
