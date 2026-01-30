/// Enum representing ad format types.
/// Follows the values defined in the ads_configurations collection.
enum AdFormat {
  native('native', 'Native'),
  nativeWithoutMediaView('native_without_mediaview', 'Native Without Media View'),
  fullscreenNative('fullscreen_native', 'Fullscreen Native'),
  interstitial('interstitial', 'Interstitial'),
  mediumRectangle('medium_rectangle', 'Medium Rectangle'),
  adaptiveBanner('adaptive_banner', 'Adaptive Banner'),
  standardBanner('standard_banner', 'Standard Banner'),
  largeBanner('large_banner', 'Large Banner'),
  collapsibleBanner('collapsible_banner', 'Collapsible Banner'),
  appOpen('app_open', 'App Open');

  final String value;
  final String displayName;

  const AdFormat(this.value, this.displayName);

  /// Creates AdFormat from string value
  static AdFormat fromValue(String value) {
    return AdFormat.values.firstWhere(
      (format) => format.value == value,
      orElse: () => AdFormat.native,
    );
  }

  /// Gets all display names for dropdown
  static List<String> get displayNames {
    return AdFormat.values.map((format) => format.displayName).toList();
  }

  /// Gets AdFormat from display name
  static AdFormat fromDisplayName(String displayName) {
    return AdFormat.values.firstWhere(
      (format) => format.displayName == displayName,
      orElse: () => AdFormat.native,
    );
  }
}
