import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../models/report_types.dart';

/// All user-facing text in the app, in Nepali and English.
///
/// Nepali is the default. Every string is written as `_(nepali, english)` so
/// adding a new language later only means adding one more branch here.
class AppStrings {
  final bool isNe;
  const AppStrings(this.isNe);

  static AppStrings of(BuildContext context) =>
      Localizations.of<AppStrings>(context, AppStrings)!;

  static const LocalizationsDelegate<AppStrings> delegate =
      _AppStringsDelegate();

  String _(String ne, String en) => isNe ? ne : en;

  // App / common
  String get appTitle => _('सुरक्षा सञ्चय', 'Surakshya Sanchaya');
  String get reportsTooltip => _('रिपोर्टहरू', 'Reports');
  String get notAvailable => _('उपलब्ध छैन', 'Not available');

  // Home
  String get homePrompt => _('कस्तो विपद् परेको छ?', 'What disaster has occurred?');

  // Disaster names
  String disasterName(DisasterType type) {
    switch (type) {
      case DisasterType.landslide:
        return _('पहिरो', 'Landslide');
      case DisasterType.flood:
        return _('बाढी', 'Flood');
      case DisasterType.earthquake:
        return _('भूकम्प', 'Earthquake');
      case DisasterType.fire:
        return _('आगलागी', 'Fire');
    }
  }

  // Status names
  String statusName(ReportStatus status) {
    switch (status) {
      case ReportStatus.safe:
        return _('सुरक्षित', 'Safe');
      case ReportStatus.emergency:
        return _('आपत्कालीन सहायता चाहिन्छ', 'Emergency help needed');
    }
  }

  // Status screen
  String get iAmSafe => _('म सुरक्षित छु', 'I am safe');
  String get needEmergencyHelp =>
      _('आपत्कालीन सहायता चाहिन्छ', 'Emergency help needed');

  // Report form
  String get reportDetails => _('रिपोर्ट विवरण', 'Report Details');
  String get locationUnknown =>
      _('स्थान पत्ता लगाइएको छैन', 'Location not detected');
  String get locating => _('स्थान पत्ता लगाउँदै...', 'Detecting location...');
  String get locationFailed =>
      _('स्थान पत्ता लगाउन सकिएन।', 'Could not detect location.');
  String get gpsOff =>
      _('GPS बन्द छ। सेटिङमा गएर खोल्नुहोस्।', 'GPS is off. Turn it on in settings.');
  String get permissionDenied =>
      _('स्थान अनुमति दिइएको छैन।', 'Location permission not granted.');
  String get disasterLabel => _('विपद्', 'Disaster');
  String get statusLabel => _('अवस्था', 'Status');
  String get yourName => _('तपाईंको नाम', 'Your name');
  String get yourLocation => _('तपाईंको स्थान (GPS)', 'Your location (GPS)');
  String get attachPhotos => _('फोटो संलग्न गर्नुहोस्', 'Attach photos');
  String get addingPhotos => _('फोटो थप्दै...', 'Adding photos...');
  String addPhotos(int count) =>
      _('फोटो थप्नुहोस् ($count)', 'Add photos ($count)');
  String get additionalDetails =>
      _('थप विवरण (वैकल्पिक)', 'Additional details (optional)');
  String get describeHint =>
      _('के भएको हो लेख्नुहोस्...', 'Describe what happened...');
  String get saving => _('सुरक्षित गर्दै...', 'Saving...');
  String get submitReport => _('रिपोर्ट पठाउनुहोस्', 'Submit report');
  String get offlineNote => _(
        'नोट: अहिले रिपोर्ट यस उपकरणमा मात्र सुरक्षित हुन्छ। इन्टरनेट वा अफलाइन सञ्चारमार्फत पठाउने सुविधा पछि थपिनेछ।',
        'Note: For now reports are saved only on this device. Sending over the internet or offline communication will be added later.',
      );
  String photosAdded(int count) =>
      _('$count वटा फोटो थपियो।', '$count photo(s) added.');
  String photoAddError(Object error) =>
      _('फोटो थप्न सकिएन: $error', 'Could not add photos: $error');
  String photoRemoveError(Object error) =>
      _('फोटो हटाउन सकिएन: $error', 'Could not remove photo: $error');
  String get reportSaved =>
      _('रिपोर्ट यस उपकरणमा सुरक्षित गरियो।', 'Report saved on this device.');
  String reportSaveError(Object error) =>
      _('रिपोर्ट सुरक्षित गर्न सकिएन: $error', 'Could not save report: $error');

  // Location handling
  String get locationOffTitle => _('स्थान बन्द छ', 'Location is off');
  String get locationOffBody => _(
        'स्थान सेवा बन्द छ। रिपोर्टमा तपाईंको स्थान समावेश गर्न कृपया यसलाई खोल्नुहोस्।',
        'Location services are off. Please turn them on so your report can include your location.',
      );
  String get openSettings => _('सेटिङ खोल्नुहोस्', 'Open settings');
  String get notNow => _('पछि', 'Not now');
  String get lastKnownLocation =>
      _('अन्तिम ज्ञात स्थान', 'Last known location');

  // Report list
  String get reportsTitle => _('सुरक्षित रिपोर्टहरू', 'Saved Reports');
  String get noReports => _('अहिलेसम्म कुनै रिपोर्ट छैन।', 'No reports yet.');

  // Report detail
  String get deleteReportTitle => _('रिपोर्ट मेट्ने?', 'Delete report?');
  String get deleteReportBody => _(
        'यो रिपोर्ट र यसका फोटोहरू स्थायी रूपमा हटाइनेछन्।',
        'This report and its photos will be permanently removed.',
      );
  String get cancel => _('रद्द गर्नुहोस्', 'Cancel');
  String get delete => _('मेट्नुहोस्', 'Delete');
  String get reportNotFound => _('रिपोर्ट फेला परेन।', 'Report not found.');
  String get fieldDisaster => _('प्रकोप', 'Disaster');
  String get fieldName => _('नाम', 'Name');
  String get fieldDescription => _('विवरण', 'Description');
  String get fieldLocation => _('स्थान', 'Location');
  String get fieldTime => _('समय', 'Time');
  String get fieldSync => _('समक्रमण', 'Sync');
  String get syncPending => _('पठाइएको छैन', 'Not synced');
  String get syncSynced => _('समक्रमित', 'Synced');
  String get photosHeading => _('फोटोहरू', 'Photos');
  String get photoUnavailable => _('फोटो उपलब्ध छैन', 'Photo unavailable');

  // Language menu
  String get languageTooltip => _('भाषा', 'Language');
  String get languageNepali => _('नेपाली', 'Nepali');
  String get languageEnglish => _('अंग्रेजी', 'English');
}

class _AppStringsDelegate extends LocalizationsDelegate<AppStrings> {
  const _AppStringsDelegate();

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == 'ne' || locale.languageCode == 'en';

  @override
  Future<AppStrings> load(Locale locale) =>
      SynchronousFuture(AppStrings(locale.languageCode != 'en'));

  @override
  bool shouldReload(_AppStringsDelegate old) => false;
}
