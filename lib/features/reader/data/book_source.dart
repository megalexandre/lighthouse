import 'dart:typed_data';

/// A downloaded book, ready to open: a file on disk, or (in a browser,
/// which has no files) its bytes.
sealed class BookSource {
  const BookSource();
}

/// On disk: a PDF is read from there as needed (PDFium), not all at once.
final class BookFile extends BookSource {
  const BookFile(this.path);
  final String path;
}

/// In memory (the browser's cache, IndexedDB, hands the bytes over).
final class BookBytes extends BookSource {
  const BookBytes(this.bytes);
  final Uint8List bytes;
}
