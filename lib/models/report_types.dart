/// Stable identifiers for the disasters the app supports.
///
/// The enum [name] (for example `landslide`) is what gets stored in Hive, so a
/// report stays correct even when the user switches the app language. Older
/// reports may contain the Nepali label instead; [fromStored] still understands
/// those so nothing breaks.
enum DisasterType {
  landslide,
  flood,
  earthquake,
  fire;

  /// Asset image that represents this disaster.
  String get asset => 'assets/disasters/$name.jpg';

  static DisasterType? fromStored(String? value) {
    if (value == null) return null;

    for (final type in values) {
      if (type.name == value) return type;
    }

    switch (value) {
      case 'पहिरो':
        return landslide;
      case 'बाढी':
        return flood;
      case 'भूकम्प':
        return earthquake;
      case 'आगलागी':
        return fire;
      default:
        return null;
    }
  }
}

/// Stable identifiers for the safety status of a report.
///
/// Like [DisasterType], the enum [name] (`safe` / `emergency`) is stored, and
/// the old Nepali labels are still recognised when loading old reports.
enum ReportStatus {
  safe,
  emergency;

  static ReportStatus? fromStored(String? value) {
    if (value == null) return null;

    for (final status in values) {
      if (status.name == value) return status;
    }

    switch (value) {
      case 'सुरक्षित':
        return safe;
      case 'आपत्कालीन सहायता चाहिन्छ':
        return emergency;
      default:
        return null;
    }
  }
}
