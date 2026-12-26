import 'package:tawaq/feature/quran/presentation/providers/edition_library_provider.dart';

/// A library with fixed contents that touches neither disk nor network.
class FakeEditionLibrary extends EditionLibrary {
  /// Creates the library showing [initial].
  new([this.initial = const EditionLibraryState()]);

  /// What the library reports.
  final EditionLibraryState initial;

  @override
  Future<EditionLibraryState> build() async => initial;
}
