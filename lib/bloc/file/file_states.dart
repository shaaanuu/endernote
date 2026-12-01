import '../../data/storage/storage_entry.dart';

abstract class FileStates {}

class FileInitial extends FileStates {}

class FileLoading extends FileStates {}

class FileLoaded extends FileStates {
  final List<StorageEntry> files;

  FileLoaded(this.files);
}

class FileError extends FileStates {
  final String msg;

  FileError(this.msg);
}
