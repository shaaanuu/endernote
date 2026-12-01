abstract class FileEvents {}

class LoadFiles extends FileEvents {
  final String directoryUri;

  LoadFiles(this.directoryUri);
}
