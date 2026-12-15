import 'package:mangayomi_core/models/manga.dart';

extension ItemTypeLocalization on ItemType {
  String localized(dynamic l10n) {
    return switch (this) {
      ItemType.manga => l10n.manga as String,
      ItemType.anime => l10n.anime as String,
      ItemType.novel => l10n.novel as String,
    };
  }

  String localizedSources(dynamic l10n) {
    return switch (this) {
      ItemType.manga => l10n.manga_sources as String,
      ItemType.anime => l10n.anime_sources as String,
      ItemType.novel => l10n.novel_sources as String,
    };
  }

  String localizedExtensions(dynamic l10n) {
    return switch (this) {
      ItemType.manga => l10n.manga_extensions as String,
      ItemType.anime => l10n.anime_extensions as String,
      ItemType.novel => l10n.novel_extensions as String,
    };
  }
}
