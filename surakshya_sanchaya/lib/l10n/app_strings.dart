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
  String get homePrompt =>
      _('कस्तो विपद् परेको छ?', 'What disaster has occurred?');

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
  String get gpsOff => _(
    'GPS बन्द छ। सेटिङमा गएर खोल्नुहोस्।',
    'GPS is off. Turn it on in settings.',
  );
  String get permissionDenied =>
      _('स्थान अनुमति दिइएको छैन।', 'Location permission not granted.');
  String get disasterLabel => _('विपद्', 'Disaster');
  String get statusLabel => _('अवस्था', 'Status');
  String get yourName => _('तपाईंको नाम', 'Your name');
  String get nameRequired =>
      _('कृपया तपाईंको नाम लेख्नुहोस्।', 'Please enter your name.');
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
  String photosAdded(int count) =>
      _('$count वटा फोटो थपियो।', '$count photo(s) added.');
  String photoAddError(Object error) =>
      _('फोटो थप्न सकिएन: $error', 'Could not add photos: $error');
  String photoRemoveError(Object error) =>
      _('फोटो हटाउन सकिएन: $error', 'Could not remove photo: $error');
  String get reportSaved =>
      _('रिपोर्ट यस उपकरणमा सुरक्षित गरियो।', 'Report saved on this device.');
  String get reportSavedOnline => _(
    'रिपोर्ट सुरक्षित गरी सर्भरमा पठाइयो।',
    'Report saved and sent to the server.',
  );
  String get reportSavedOffline => _(
    'रिपोर्ट यस उपकरणमा सुरक्षित गरियो, तर सर्भरमा पठाउन सकिएन।',
    'Report saved on this device, but it could not be sent to the server.',
  );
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
  String get deleteError =>
      _('रिपोर्ट मेट्न सकिएन।', 'Could not delete the report.');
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

  // Server reports (online retrieval)
  String get serverReportsTitle =>
      _('सर्भरका रिपोर्टहरू', 'Server Reports');
  String get serverReportsTooltip =>
      _('सर्भरका रिपोर्टहरू', 'Server reports');
  String get serverReportsLoading => _(
    'सर्भरबाट रिपोर्टहरू लोड गर्दै...',
    'Loading reports from the server...',
  );
  String get serverReportsEmpty =>
      _('सर्भरमा कुनै रिपोर्ट भेटिएन।', 'No reports found on the server.');
  String get serverReportsEmptyHint => _(
    'तपाईंको पहिलो रिपोर्ट सर्भरमा पुगेपछि यहाँ देखिनेछ।',
    'Once your first report reaches the server, it will appear here.',
  );
  String get serverReportsError => _(
    'सर्भरबाट रिपोर्टहरू लोड गर्न सकिएन।',
    'Could not load reports from the server.',
  );
  String get retry => _('पुनः प्रयास गर्नुहोस्', 'Retry');

  // Emergency notifications
  String get notificationsTitle =>
      _('आपतकालीन सूचनाहरू', 'Emergency Notifications');
  String get notificationsTooltip => _('सूचनाहरू', 'Notifications');
  String unreadNotifications(int count) =>
      _('नपढिएका सूचनाहरू: $count', '$count unread notification(s)');
  String get markAllRead =>
      _('सबैलाई पढिएको चिन्ह लगाउनुहोस्', 'Mark all as read');
  String get clearNotifications =>
      _('सबै सूचनाहरू हटाउनुहोस्', 'Clear all notifications');
  String get notificationsEmpty => _(
    'अहिले कुनै आपतकालीन सूचना छैन।',
    'No emergency notifications right now.',
  );
  String get notificationsEmptyHint => _(
    'आपत्कालीन रिपोर्ट र विपद् सम्बन्धी सूचनाहरू यहाँ देखिनेछन्।',
    'Emergency reports and disaster alerts will appear here.',
  );
  // Family Circle
  String get familyCircle => _('पारिवारिक चक्र', 'Family Circle');
  String get familyCircleIntro => _(
    'यहाँ आपत्कालीन रिपोर्टहरू मात्र देखिन्छन्। रिपोर्ट हेरेपछि मात्र तपाईं चाहेमा पारिवारिक चक्रसँग साट्न सक्नुहुन्छ।',
    'Only emergency reports appear here. You can share one with your Family Circle only after reviewing it, and only if you choose to.',
  );
  String get noFamilyReports => _(
    'साट्नका लागि कुनै आपत्कालीन रिपोर्ट छैन।',
    'No emergency reports available to share.',
  );
  String get shareQuestion => _(
    'के तपाईं यो आपत्कालीन रिपोर्ट आफ्नो पारिवारिक चक्रसँग साट्न चाहनुहुन्छ?',
    'Do you want to share this emergency report with your Family Circle?',
  );
  String get shareWithFamily =>
      _('पारिवारिक चक्रसँग साट्नुहोस्', 'Share with Family Circle');
  String get shareStateShared => _('साटिएको', 'Selected');
  String get shareSuccessTitle =>
      _('रिपोर्ट साट्नका लागि चयन गरियो', 'Report selected for sharing');
  String get shareSuccessBody => _(
    'यो आपत्कालीन रिपोर्ट पारिवारिक चक्रसँग साट्नका लागि चयन गरियो।',
    'This emergency report has been selected to be shared with your Family Circle.',
  );
  String get shareSimulatedNote => _(
    'डेमो नोट: यो केवल स्थानीय सिमुलेशन हो। कुनै पारिवारिक सदस्य वा उपकरणलाई वास्तवमा रिपोर्ट पठाइएको छैन।',
    'Demo note: this is only a local simulation. No family member or device has actually received the report.',
  );
  String get shareAlreadySelected => _(
    'यो रिपोर्ट पहिले नै पारिवारिक चक्रसँग साट्नका लागि चयन गरिसकेको छ। दोहोर्‍याइएको छैन।',
    'This report was already selected for sharing with your Family Circle. It was not shared again.',
  );
  String get backToFamilyCircle =>
      _('पारिवारिक चक्रमा फर्कनुहोस्', 'Back to Family Circle');
  String get sampleDataLabel => _('नमुना डेटा', 'Sample data');

  // Language menu
  String get languageTooltip => _('भाषा', 'Language');
  String get languageNepali => _('नेपाली', 'Nepali');
  String get languageEnglish => _('अंग्रेजी', 'English');

  // Server connection test
  String get apiTestTitle => _('सर्भर परीक्षण', 'Server test');
  String get apiTestTooltip => _('सर्भर परीक्षण', 'Server test');
  String get apiTestIntro => _(
    'यो पर्दाले एउटा नमुना (काल्पनिक) रिपोर्ट सर्भरमा पठाएर सर्भरले स्वीकार गर्छ कि गर्दैन भनी देखाउँछ।',
    'This screen sends one sample (fictional) report to the server and shows whether the server accepted it.',
  );
  String get apiTestBaseUrlLabel => _('सर्भर ठेगाना', 'Server address');
  String get apiTestFictionalNote => _(
    'नोट: यो काल्पनिक परीक्षण रिपोर्ट हो, वास्तविक आपत्कालीन डेटा होइन।',
    'Note: this is a fictional test report, not real emergency data.',
  );
  String get apiTestSend =>
      _('परीक्षण रिपोर्ट पठाउनुहोस्', 'Send test report');
  String get apiTestSending => _('पठाउँदै...', 'Sending...');
  String apiTestAccepted(String reportId) => _(
    'सर्भरले रिपोर्ट स्वीकार गर्‍यो। रिपोर्ट आईडी: $reportId',
    'The server accepted the report. Report ID: $reportId',
  );
  String apiTestRejected(int statusCode, String message) => _(
    'सर्भरले रिपोर्ट अस्वीकार गर्‍यो (HTTP $statusCode)। $message',
    'The server rejected the report (HTTP $statusCode). $message',
  );
  String apiTestFailed(String message) => _(
    'सर्भरमा पुग्न सकिएन। $message',
    'Could not reach the server. $message',
  );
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
