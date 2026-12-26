/// Formats a byte count for compact UI labels (B, KB, MB, GB).
///
/// The result is marked left-to-right, or Arabic text around it would turn
/// "834 KB" into "KB 834".
String formatByteSize(int bytes) => '\u2066${_size(bytes)}\u2069';

String _size(int bytes) {
  if (bytes >= 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
  if (bytes >= 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(0)} MB';
  }
  if (bytes >= 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
  return '$bytes B';
}
