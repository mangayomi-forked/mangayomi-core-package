import 'package:mangayomi_core/models/settings.dart';
import 'package:mangayomi_core/repositories/settings_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
part 'reader_state_provider.g.dart';

@riverpod
class DefaultReadingModeState extends _$DefaultReadingModeState {
  @override
  ReaderMode build() {
    return settingsRepository.current.defaultReaderMode;
  }

  void set(ReaderMode value) {
    state = value;
    settingsRepository.update((s) => s.defaultReaderMode = value);
  }
}

@riverpod
class AnimatePageTransitionsState extends _$AnimatePageTransitionsState {
  @override
  bool build() {
    return settingsRepository.current.animatePageTransitions!;
  }

  void set(bool value) {
    state = value;
    settingsRepository.update((s) => s.animatePageTransitions = value);
  }
}

@riverpod
class DoubleTapAnimationSpeedState extends _$DoubleTapAnimationSpeedState {
  @override
  int build() {
    return settingsRepository.current.doubleTapAnimationSpeed!;
  }

  void set(int value) {
    state = value;
    settingsRepository.update((s) => s.doubleTapAnimationSpeed = value);
  }
}

@riverpod
class CropBordersState extends _$CropBordersState {
  @override
  bool build() {
    return settingsRepository.current.cropBorders ?? false;
  }

  void set(bool value) {
    state = value;
    settingsRepository.update((s) => s.cropBorders = value);
  }
}

@riverpod
class ScaleTypeState extends _$ScaleTypeState {
  @override
  ScaleType build() {
    return settingsRepository.current.scaleType;
  }

  void set(ScaleType value) {
    state = value;
    settingsRepository.update((s) => s.scaleType = value);
  }
}

@riverpod
class PagePreloadAmountState extends _$PagePreloadAmountState {
  @override
  int build() {
    return settingsRepository.current.pagePreloadAmount ?? 6;
  }

  void set(int value) {
    state = value;
    settingsRepository.update((s) => s.pagePreloadAmount = value);
  }
}

@riverpod
class BackgroundColorState extends _$BackgroundColorState {
  @override
  BackgroundColor build() {
    return settingsRepository.current.backgroundColor;
  }

  void set(BackgroundColor value) {
    state = value;
    settingsRepository.update((s) => s.backgroundColor = value);
  }
}

/// The screen's brightness while a reader is open, 1 to 100, or -1 to
/// leave it to the system.
@riverpod
class ReaderScreenBrightnessState extends _$ReaderScreenBrightnessState {
  @override
  int build() {
    return settingsRepository.current.readerScreenBrightness ?? -1;
  }

  /// [end] saves it; while a slider moves, only the screen follows.
  void set(int value, {bool end = true}) {
    state = value;
    if (end) {
      settingsRepository.update((s) => s.readerScreenBrightness = value);
    }
  }
}

/// How the readers hold the screen: 0 follows the device, 1 portrait,
/// 2 landscape.
@riverpod
class ReaderOrientationState extends _$ReaderOrientationState {
  @override
  int build() {
    return settingsRepository.current.readerOrientation ?? 0;
  }

  void set(int value) {
    state = value;
    settingsRepository.update((s) => s.readerOrientation = value);
  }
}

/// Whether the volume buttons turn the reader's pages.
@riverpod
class VolumeKeysPagingState extends _$VolumeKeysPagingState {
  @override
  bool build() {
    return settingsRepository.current.volumeKeysPaging ?? false;
  }

  void set(bool value) {
    state = value;
    settingsRepository.update((s) => s.volumeKeysPaging = value);
  }
}

/// Whether volume up turns forward rather than back.
@riverpod
class VolumeKeysInvertedState extends _$VolumeKeysInvertedState {
  @override
  bool build() {
    return settingsRepository.current.volumeKeysInverted ?? false;
  }

  void set(bool value) {
    state = value;
    settingsRepository.update((s) => s.volumeKeysInverted = value);
  }
}

@riverpod
class UsePageTapZonesState extends _$UsePageTapZonesState {
  @override
  bool build() {
    return settingsRepository.current.usePageTapZones ?? true;
  }

  void set(bool value) {
    state = value;
    settingsRepository.update((s) => s.usePageTapZones = value);
  }
}

@riverpod
class FullScreenReaderState extends _$FullScreenReaderState {
  @override
  bool build() {
    return settingsRepository.current.fullScreenReader ?? true;
  }

  void set(bool value) {
    state = value;
    settingsRepository.update((s) => s.fullScreenReader = value);
  }
}

@riverpod
class NavigationOrderState extends _$NavigationOrderState {
  final items = [
    '/MangaLibrary',
    '/AnimeLibrary',
    '/NovelLibrary',
    '/updates',
    '/history',
    '/browse',
    '/more',
    '/trackerLibrary',
  ];

  @override
  List<String> build() {
    return _checkMissingItems(
      settingsRepository.current.navigationOrder?.toList() ?? [],
    );
  }

  List<String> _checkMissingItems(List<String> navigationOrder) {
    navigationOrder.addAll(
      items.where((e) => !navigationOrder.contains(e)).toList(),
    );
    return navigationOrder;
  }

  void set(List<String> values) {
    state = values;
    settingsRepository.update((s) => s.navigationOrder = values);
  }
}

@riverpod
class HideItemsState extends _$HideItemsState {
  @override
  List<String> build() {
    return settingsRepository.current.hideItems ?? ['/trackerLibrary'];
  }

  void set(List<String> values) {
    state = values;
    settingsRepository.update((s) => s.hideItems = values);
  }
}

@riverpod
class MergeLibraryNavMobileState extends _$MergeLibraryNavMobileState {
  @override
  bool build() {
    return settingsRepository.current.mergeLibraryNavMobile ?? false;
  }

  void set(bool value) {
    state = value;
    settingsRepository.update((s) => s.mergeLibraryNavMobile = value);
  }
}

@riverpod
class NovelFontSizeState extends _$NovelFontSizeState {
  @override
  int build() {
    return settingsRepository.current.novelFontSize ?? 14;
  }

  void set(int value) {
    state = value;
    settingsRepository.update((s) => s.novelFontSize = value);
  }
}

@riverpod
class NovelTextAlignState extends _$NovelTextAlignState {
  @override
  NovelTextAlign build() {
    return settingsRepository.current.novelTextAlign;
  }

  void set(NovelTextAlign value) {
    state = value;
    settingsRepository.update((s) => s.novelTextAlign = value);
  }
}

@riverpod
class NovelReaderThemeState extends _$NovelReaderThemeState {
  @override
  String build() {
    return settingsRepository.current.novelReaderTheme ?? '#292832';
  }

  void set(String value) {
    state = value;
    settingsRepository.update((s) => s.novelReaderTheme = value);
  }
}

@riverpod
class NovelReaderTextColorState extends _$NovelReaderTextColorState {
  @override
  String build() {
    return settingsRepository.current.novelReaderTextColor ?? '#CCCCCC';
  }

  void set(String value) {
    state = value;
    settingsRepository.update((s) => s.novelReaderTextColor = value);
  }
}

@riverpod
class NovelReaderPaddingState extends _$NovelReaderPaddingState {
  @override
  int build() {
    return settingsRepository.current.novelReaderPadding ?? 16;
  }

  void set(int value) {
    state = value;
    settingsRepository.update((s) => s.novelReaderPadding = value);
  }
}

@riverpod
class NovelReaderLineHeightState extends _$NovelReaderLineHeightState {
  @override
  double build() {
    return settingsRepository.current.novelReaderLineHeight ?? 1.5;
  }

  void set(double value) {
    state = value;
    settingsRepository.update((s) => s.novelReaderLineHeight = value);
  }
}

@riverpod
class NovelFontFamilyState extends _$NovelFontFamilyState {
  @override
  String? build() {
    return settingsRepository.current.novelFontFamily;
  }

  void set(String? value) {
    state = value;
    settingsRepository.update((s) => s.novelFontFamily = value);
  }
}

@riverpod
class NovelShowScrollPercentageState extends _$NovelShowScrollPercentageState {
  @override
  bool build() {
    return settingsRepository.current.novelShowScrollPercentage ?? true;
  }

  void set(bool value) {
    state = value;
    settingsRepository.update((s) => s.novelShowScrollPercentage = value);
  }
}

@riverpod
class NovelRemoveExtraParagraphSpacingState
    extends _$NovelRemoveExtraParagraphSpacingState {
  @override
  bool build() {
    return settingsRepository.current.novelRemoveExtraParagraphSpacing ?? false;
  }

  void set(bool value) {
    state = value;
    settingsRepository.update(
      (s) => s.novelRemoveExtraParagraphSpacing = value,
    );
  }
}

@riverpod
class NovelTapToScrollState extends _$NovelTapToScrollState {
  @override
  bool build() {
    return settingsRepository.current.novelTapToScroll ?? false;
  }

  void set(bool value) {
    state = value;
    settingsRepository.update((s) => s.novelTapToScroll = value);
  }
}

@riverpod
class ShowPagesNumberState extends _$ShowPagesNumberState {
  @override
  bool build() {
    return settingsRepository.current.showPagesNumber ?? true;
  }

  void set(bool value) {
    state = value;
    settingsRepository.update((s) => s.showPagesNumber = value);
  }
}

@riverpod
class KeepScreenOnReaderState extends _$KeepScreenOnReaderState {
  @override
  bool build() {
    return settingsRepository.current.keepScreenOnReader ?? true;
  }

  void set(bool value) {
    state = value;
    settingsRepository.update((s) => s.keepScreenOnReader = value);
  }
}

@riverpod
class WebtoonSidePaddingState extends _$WebtoonSidePaddingState {
  @override
  int build() {
    return settingsRepository.current.webtoonSidePadding ?? 0;
  }

  void set(int value) {
    state = value;
    settingsRepository.update((s) => s.webtoonSidePadding = value);
  }
}

@riverpod
class ShowPageGapsState extends _$ShowPageGapsState {
  @override
  bool build() {
    return settingsRepository.current.showPageGaps ?? true;
  }

  void set(bool value) {
    state = value;
    settingsRepository.update((s) => s.showPageGaps = value);
  }
}

@riverpod
class AutoReadDuplicateChaptersState extends _$AutoReadDuplicateChaptersState {
  @override
  bool build() {
    return settingsRepository.current.autoReadDuplicateChapters ?? false;
  }

  void set(bool value) {
    state = value;
    settingsRepository.update((s) => s.autoReadDuplicateChapters = value);
  }
}

@riverpod
class InvertColorsState extends _$InvertColorsState {
  @override
  bool build() {
    return settingsRepository.current.invertColors ?? false;
  }

  void set(bool value) {
    state = value;
    settingsRepository.update((s) => s.invertColors = value);
