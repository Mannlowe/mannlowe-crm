import '../../../../shared/enums/workflow_enums.dart';

/// Skills that qualify an engineer for each service category.
const categorySkills = <String, Set<String>>{
  'cat-inverter': {'Inverters'},
  'cat-comm': {'Monitoring'},
  'cat-battery': {'Battery', 'BMS'},
  'cat-ev': {'EV charging', 'Electrical'},
  'cat-maint': {'Maintenance', 'Thermal scans'},
  'cat-install': {'Commissioning'},
};

/// The checks an assigner makes before choosing an engineer (KT 9.6:
/// availability, service region, skill mapping, workload, priority).
class TechnicianMatch {
  TechnicianMatch({
    required this.skillMatch,
    required this.regionMatch,
    required this.availability,
    required this.activeJobs,
    required this.rating,
  });

  factory TechnicianMatch.evaluate({
    required String categoryId,
    required String? siteRegion,
    required List<String> skills,
    required String zone,
    required TechnicianAvailability availability,
    required int activeJobs,
    required double rating,
  }) {
    final needed = categorySkills[categoryId] ?? const <String>{};
    return TechnicianMatch(
      skillMatch: needed.isEmpty || skills.any(needed.contains),
      // Zones read "West – Pune"; the first word is the service region.
      regionMatch: siteRegion != null && zone.toLowerCase().startsWith(siteRegion.toLowerCase()),
      availability: availability,
      activeJobs: activeJobs,
      rating: rating,
    );
  }

  final bool skillMatch;
  final bool regionMatch;
  final TechnicianAvailability availability;
  final int activeJobs;
  final double rating;

  /// Higher is better. Off-duty engineers sink to the bottom.
  double score({required bool urgent}) {
    var s = 0.0;
    if (skillMatch) s += 40;
    if (regionMatch) s += 25;
    s += switch (availability) {
      TechnicianAvailability.available => urgent ? 30 : 20,
      TechnicianAvailability.busy => 5,
      TechnicianAvailability.offDuty => -60,
    };
    s -= activeJobs * 6;
    s += rating;
    return s;
  }
}
