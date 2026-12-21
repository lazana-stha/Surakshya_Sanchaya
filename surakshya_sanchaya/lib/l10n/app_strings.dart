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
  String get quickActions => _('छिटो कार्यहरू', 'Quick actions');
  String get emergencyReport => _('आपत्कालीन रिपोर्ट', 'Emergency report');
  String get emergencyReportHint => _(
    'तुरुन्त सहायता माग्नुहोस्',
    'Ask for help right away',
  );
  String get safeHint => _('आफू सुरक्षित भएको जानकारी दिनुहोस्', 'Let others know you are safe');
  String get disasterCategories => _('विपद् कोटिहरू', 'Disaster categories');
  String get recentReports => _('हालका रिपोर्टहरू', 'Recent reports');
  String get viewAll => _('सबै हेर्नुहोस्', 'View all');
  String get optional => _('वैकल्पिक', 'Optional');
  String get chooseDisaster => _('विपद् छान्नुहोस्', 'Choose a disaster');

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
  String get reportSavedSynced => _(
    'रिपोर्ट सुरक्षित भयो र सर्भरसँग समक्रमित भयो।',
    'Report saved and synced with the server.',
  );
  String get reportSavedPending => _(
    'रिपोर्ट यस उपकरणमा सुरक्षित भयो। सर्भर उपलब्ध हुँदा स्वतः पठाइनेछ।',
    'Report saved on this device. It will upload automatically when the server is reachable.',
  );
  String get offlineReportHint => _(
    'इन्टरनेट नभए पनि रिपोर्ट यस उपकरणमा सुरक्षित हुन्छ र पछि स्वतः पठाइन्छ।',
    'The report is saved on this device even without internet, then uploaded automatically later.',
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
  String get syncPending => _('पठाउन बाँकी', 'Pending upload');
  String get syncSynced => _('समक्रमित', 'Synced');
  String get syncFailed => _('पठाउन असफल — फेरि प्रयास हुनेछ', 'Upload failed — retrying');
  String get syncRetryTooltip => _('अহिले पठाउने प्रयास गर्नुहोस्', 'Try uploading now');
  String get syncing => _('पठाउँदै...', 'Uploading...');
  String syncLabel(String status) => status == 'synced'
      ? syncSynced
      : status == 'failed'
          ? syncFailed
          : syncPending;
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
    'आपत्कालीन सम्पर्कहरू व्यवस्थापन गर्नुहोस्। रिपोर्ट साट्नका लागि वैकल्पिक।',
    'Manage emergency contacts. Optional, for sharing reports with contacts.',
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

  // Auth
  String get loginTitle => _('लग इन', 'Log in');
  String get signUpTitle => _('खाता बनाउनुहोस्', 'Create account');
  String get emailLabel => _('इमेल', 'Email');
  String get emailHint => _('तपाईंको इमेल ठेगाना', 'Your email address');
  String get passwordLabel => _('पासवर्ड', 'Password');
  String get passwordHint => _('कम्तीमा ८ अक्षर', 'At least 8 characters');
  String get nameHint => _('तपाईंको पूरा नाम', 'Your full name');
  String get confirmPasswordLabel => _('पासवर्ड पुष्टि गर्नुहोस्', 'Confirm password');
  String get fullNameLabel => _('पूरा नाम', 'Full name');
  String get loginButton => _('लग इन गर्नुहोस्', 'Log in');
  String get createAccountButton => _('खाता बनाउनुहोस्', 'Create account');
  String get noAccount => _('खाता छैन?', "Don't have an account?");
  String get haveAccount => _('पहिले नै खाता छ?', 'Already have an account?');
  String get signUpLink => _('साइन अप', 'Sign up');
  String get loginLink => _('लग इन', 'Log in');
  String get logout => _('लग आउट', 'Log out');
  String get logoutConfirmTitle => _('लग आउट गर्ने?', 'Log out?');
  String get logoutConfirmBody => _('तपाईं यो डिभाइसबाट लग आउट हुनुहुनेछ।', 'You will be signed out on this device.');
  String get requiredField => _('यो फिल्ड आवश्यक छ।', 'This field is required.');
  String get invalidEmail => _('मान्य इमेल ठेगाना लेख्नुहोस्।', 'Enter a valid email address.');
  String get passwordTooShort => _('पासवर्ड कम्तीमा ८ अक्षरको हुनुपर्छ।', 'Password must be at least 8 characters.');
  String get passwordsDoNotMatch => _('पासवर्ड मिलेन।', 'Passwords do not match.');
  String get loginFailed => _('लग इन गर्न सकिएन।', 'Could not log in.');
  String get registrationFailed => _('खाता बनाउन सकिएन।', 'Could not create account.');
  String get sessionExpired => _('सत्र समाप्त भयो। फेरि लग इन गर्नुहोस्।', 'Session expired. Please log in again.');
  String get loggingIn => _('लग इन हुँदैछ...', 'Logging in...');
  String get creatingAccount => _('खाता बनाउँदै...', 'Creating account...');
  String get showPassword => _('पासवर्ड देखाउनुहोस्', 'Show password');
  String get hidePassword => _('पासवर्ड लुकाउनुहोस्', 'Hide password');
  String get networkError => _('इन्टरनेट जडान जाँच गर्नुहोस्।', 'Please check your internet connection.');

  // Family Circle setup
  String get familyCircleSetupTitle => _('फ्यामिली सर्कल सेटअप', 'Family Circle setup');
  String get familyCircleSetupIntro => _('फ्यामिली सर्कलमा तपाईंका आपतकालीन सम्पर्कहरू राखिन्छन्। यो वैकल्पिक हो। सम्पर्क नभए पनि तपाईं आपत्कालीन रिपोर्ट पठाउन सक्नुहुन्छ।', 'Family Circle holds your emergency contacts. It is optional: you can submit emergency reports even without any accepted contacts.');
  String get addContact => _('सम्पर्क थप्नुहोस्', 'Add contact');
  String get inviteByEmail => _('इमेलबाट निम्ता', 'Invite by email');
  String get inviteByPhone => _('फोनबाट निम्ता', 'Invite by phone');
  String get sendInvitation => _('निम्ता पठाउनुहोस्', 'Send invitation');
  String get invitationCodeLabel => _('निम्ता कोड', 'Invitation code');
  String get enterInvitationCode => _('निम्ता कोड हाल्नुहोस्', 'Enter invitation code');
  String get acceptInvitation => _('स्वीकार गर्नुहोस्', 'Accept');
  String get rejectInvitation => _('अस्वीकार गर्नुहोस्', 'Reject');
  String get cancelInvitation => _('रद्द गर्नुहोस्', 'Cancel');
  String get pendingInvitations => _('पेन्डिङ निम्ताहरू', 'Pending invitations');
  String get receivedInvitations => _('प्राप्त निम्ताहरू', 'Received invitations');
  String get acceptedContacts => _('स्वीकृत सम्पर्कहरू', 'Accepted contacts');
  String get noPendingInvitations => _('कुनै पेन्डिङ निम्ता छैन।', 'No pending invitations.');
  String get noReceivedInvitations => _('कुनै प्राप्त निम्ता छैन।', 'No received invitations.');
  String get noAcceptedContacts => _('अहिलेसम्म कुनै सम्पर्क स्वीकृत भएको छैन।', 'No accepted contacts yet.');
  String get invitationSent => _('निम्ता पठाइयो।', 'Invitation sent.');
  String get invitationCreatedShareCode => _('निम्ता बनाइयो। यो कोड प्राप्तकर्तालाई पठाउनुहोस्।', 'Invitation created. Share this code with the recipient.');
  String get invitationAccepted => _('निम्ता स्वीकार गरियो।', 'Invitation accepted.');
  String get invitationRejected => _('निम्ता अस्वीकार गरियो।', 'Invitation rejected.');
  String get invitationCancelled => _('निम्ता रद्द गरियो।', 'Invitation cancelled.');
  String get memberRemoved => _('सम्पर्क हटाइयो।', 'Contact removed.');
  String get removeContact => _('हटाउनुहोस्', 'Remove');
  String get continueToDashboard => _('ड्यासबोर्डमा जानुहोस्', 'Continue to dashboard');
  String get setupComplete => _('सेटअप पूरा भयो', 'Setup complete');
  String get familyCircleOptionalNote => _('यो चरण वैकल्पिक हो। तपाईं अहिले रिपोर्ट पठाउन सक्नुहुन्छ।', 'This step is optional. You can submit reports now.');
  String get inviteRequiresInternet => _('निम्ता पठाउन इन्टरनेट आवश्यक छ।', 'Internet is required to send invitations.');
  String get actionRequiresInternet => _('यो कार्यका लागि इन्टरनेट आवश्यक छ।', 'This action requires internet.');
  String get loading => _('लोड हुँदैछ...', 'Loading...');
  String get phoneLabel => _('फोन नम्बर', 'Phone number');
  String get orLabel => _('वा', 'or');
  String get copyCode => _('कोड कपी गर्नुहोस्', 'Copy code');
  String get codeCopied => _('कोड कपी भयो।', 'Code copied.');
  String get refresh => _('रिफ्रेस', 'Refresh');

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
