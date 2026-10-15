import 'report_record.dart';
import 'report_types.dart';

/// One emergency report offered for sharing in the Family Circle screen.
///
/// These are fictional sample reports used by the prototype. They are built
/// with the app's real [ReportRecord] model, so the Family Circle list, the
/// report preview and the report details all show exactly the same fields as
/// a report the user created themselves.
///
/// Sample reports are kept completely separate from the reports stored in
/// Hive: nothing here is ever written to local storage, and sharing one of
/// them only flips a local flag in [FamilyCircleStore].
class FamilyCircleReport {
  const FamilyCircleReport({
    required this.id,
    required this.type,
    required this.status,
    required this.name,
    required this.descriptionNe,
    required this.descriptionEn,
    required this.createdAt,
    this.latitude,
    this.longitude,
    this.imageAsset,
  });

  /// Stable id used for navigation and for remembering share decisions.
  final String id;

  final DisasterType type;
  final ReportStatus status;

  /// Reporter's name (fictional, like every other sample field).
  final String name;

  /// Description in both app languages, so sample content follows the
  /// interface language like the rest of the screen.
  final String descriptionNe;
  final String descriptionEn;

  final DateTime createdAt;
  final double? latitude;
  final double? longitude;

  /// Bundled picture shown in place of a stored photo, when the sample has
  /// one attached.
  final String? imageAsset;

  /// Always true: Family Circle reports are sample data in this prototype.
  bool get isSample => true;

  bool get hasLocation => latitude != null && longitude != null;

  bool get hasImage => imageAsset != null;

  /// Builds the shared report model for the given interface language.
  ReportRecord toRecord(bool isNe) => ReportRecord(
    key: id,
    type: type,
    status: status,
    typeRaw: type.name,
    statusRaw: status.name,
    name: name,
    description: isNe ? descriptionNe : descriptionEn,
    latitude: latitude,
    longitude: longitude,
    createdAt: createdAt,
    photoIds: const <String>[],
    syncStatus: 'pending',
  );

  /// The small fictional report set used by the Family Circle prototype.
  ///
  /// Times are relative to app start so the list always looks current.
  static final List<FamilyCircleReport> samples = <FamilyCircleReport>[
    FamilyCircleReport(
      id: 'family_sample_flood',
      type: DisasterType.flood,
      status: ReportStatus.emergency,
      name: 'सीता तामाङ',
      descriptionNe:
          'सुनकोशी नदी उफ्रिएर तल्लो टोलका १२ घरहरू पानीमा डुबेका छन्। '
          'बुढाबुढी र बालबालिका बचाउन आपत्कालीन सहायता चाहिन्छ।',
      descriptionEn:
          'The Sun Koshi river has overflowed and 12 houses in the '
          'lower settlement are flooded. Elderly people and children need '
          'emergency rescue help.',
      createdAt: DateTime.now().subtract(const Duration(hours: 3)),
      latitude: 26.6428,
      longitude: 87.9061,
      imageAsset: 'assets/disasters/flood.jpg',
    ),
    FamilyCircleReport(
      id: 'family_sample_landslide',
      type: DisasterType.landslide,
      status: ReportStatus.emergency,
      name: 'रामबहादुर थापा',
      descriptionNe:
          'पृथ्वी मार्गको चिह्रित ठाउँमा पहिरो परेको छ। मार्ग '
          'अवरुद्ध छ र तीन गाडीहरू फसेका छन्।',
      descriptionEn:
          'A landslide has blocked the marked section of the '
          'Prithvi Highway. The road is cut off and three vehicles are '
          'trapped.',
      createdAt: DateTime.now().subtract(const Duration(days: 1, hours: 5)),
      imageAsset: 'assets/disasters/landslide.jpg',
    ),
    FamilyCircleReport(
      id: 'family_sample_earthquake',
      type: DisasterType.earthquake,
      status: ReportStatus.safe,
      name: 'अनिता गुरुङ',
      descriptionNe:
          'भूकम्पपछि घरको भित्तामा सानो दरार भयो। परिवारका सबै '
          'सदस्य सुरक्षित छन् र बाहिर बस्दैछौँ।',
      descriptionEn:
          'A small crack appeared in the house wall after the '
          'earthquake. All family members are safe and we are staying '
          'outside.',
      createdAt: DateTime.now().subtract(const Duration(days: 2, hours: 6)),
      latitude: 27.7172,
      longitude: 85.3240,
    ),
    FamilyCircleReport(
      id: 'family_sample_fire',
      type: DisasterType.fire,
      status: ReportStatus.emergency,
      name: 'बिनोद के.सी.',
      descriptionNe:
          'स्थानीय बजारको पसलमा आगलागी भएको छ। धुवाँ कारण '
          'आसपासका घरहरू खाली गराइएको छ।',
      descriptionEn:
          'A fire has broken out in a shop in the local market. '
          'Nearby houses have been evacuated because of the smoke.',
      createdAt: DateTime.now().subtract(const Duration(days: 4, hours: 2)),
      imageAsset: 'assets/disasters/fire.jpg',
    ),
  ];

  /// Looks a sample report up by its stable id, returning null when it is
  /// missing (for example after the sample set changes).
  static FamilyCircleReport? byId(String? id) {
    if (id == null) return null;
    for (final report in samples) {
      if (report.id == id) return report;
    }
    return null;
  }
}
