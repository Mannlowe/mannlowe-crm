import 'package:fimer_care/core/utils/clock.dart';
import 'package:fimer_care/features/assets/domain/entities/equipment_asset.dart';
import 'package:fimer_care/features/authentication/domain/entities/app_user.dart';
import 'package:fimer_care/features/clients/domain/entities/client_org.dart';
import 'package:fimer_care/features/inventory/domain/entities/spare_part.dart';
import 'package:fimer_care/features/settings/domain/entities/billing_settings.dart';
import 'package:fimer_care/features/settings/domain/entities/service_category.dart';
import 'package:fimer_care/features/settings/domain/entities/sla_policy.dart';
import 'package:fimer_care/features/workforce/domain/entities/technician_profile.dart';
import 'package:fimer_care/shared/enums/ticket_enums.dart';
import 'package:fimer_care/shared/enums/user_role.dart';
import 'package:fimer_care/shared/enums/workflow_enums.dart';
import 'staging_db.dart';

/// Deterministic demo dataset (reference data: people, organisations,
/// equipment, stock, configuration). No randomness: ids and dates are stable
/// and anchored at [kDemoEpoch] so every run produces identical JSON.
abstract final class SeedReference {
  static void populate(StagingDb db) {
    _users(db);
    _orgs(db);
    _assets(db);
    _technicians(db);
    _parts(db);
    _config(db);
  }

  // ------------------------------------------------------------------ users

  // id, name, org, title, address
  static const _clients = [
    ('u-c01', 'Ananya Rao', 'org-01', 'Plant Manager', 'Flat 402, Kumar Residency, Baner, Pune 411045'),
    ('u-c02', 'Vikram Shah', 'org-02', 'Facility Head', '12 Ring Road, Adajan, Surat 395009'),
    ('u-c03', 'Meera Iyer', 'org-03', 'Operations Lead', '88 Wardha Road, Dharampeth, Nagpur 440010'),
    ('u-c04', 'Rohan Kapoor', 'org-04', 'Engineering Manager', '5th Cross, Indiranagar, Bengaluru 560038'),
    ('u-c05', 'Sneha Patil', 'org-05', 'Site Reliability Lead', 'Plot 21, Madhapur, Hyderabad 500081'),
    ('u-c06', 'Arjun Nair', 'org-06', 'Resort Engineer', 'Fatehsagar Road, Udaipur 313001'),
    ('u-c07', 'Kavya Menon', 'org-07', 'Plant Supervisor', '33 SG Highway, Bodakdev, Ahmedabad 380054'),
  ];

  static String _email(String name, String domain) => '${name.toLowerCase().replaceAll(' ', '.')}@$domain';

  static const _internalDomain = 'fimer-care.example';

  static void _users(StagingDb db) {
    var phone = 98200_20000;
    String ph() {
      final p = (phone++).toString();
      return '+91 ${p.substring(0, 5)} ${p.substring(5)}';
    }

    var seed = 0;
    AppUser staff(String id, String name, List<UserRole> roles, String title, String city) => AppUser(
          id: id,
          name: name,
          email: _email(name, _internalDomain),
          phone: ph(),
          roles: roles,
          title: title,
          address: 'FIMER Care Service Hub, $city',
          photoSeed: seed++,
        );

    db.users.seed([
      for (final c in _clients)
        AppUser(
          id: c.$1,
          name: c.$2,
          email: _email(c.$2, 'client.example'),
          phone: ph(),
          roles: const [UserRole.client],
          orgId: c.$3,
          title: c.$4,
          address: c.$5,
          photoSeed: seed++,
        ),
      staff('u-m01', 'Priya Menon', const [UserRole.manager], 'Regional Service Manager – West', 'Pune'),
      staff('u-m02', 'Karan Malhotra', const [UserRole.manager, UserRole.supervisor], 'Service Manager & Supervisor – South', 'Hyderabad'),
      staff('u-a01', 'Rahul Verma', const [UserRole.admin], 'System Administrator', 'Mumbai'),
      staff('u-a02', 'Divya Sethi', const [UserRole.admin, UserRole.manager], 'Operations Admin', 'Mumbai'),
      staff('u-s01', 'Neha Gupta', const [UserRole.supervisor], 'Admin Supervisor', 'Pune'),
      staff('u-s02', 'Sanjay Kulkarni', const [UserRole.supervisor], 'Admin Supervisor', 'Bengaluru'),
      for (final t in _techs) staff(t.$1, t.$2, const [UserRole.technician], 'Field Technician', t.$3.split(' – ').last),
    ]);
  }

  // ------------------------------------------------------------ technicians

  // id, name, zone, skills, rating, mapX, mapY, jobsCompleted, reportsTo
  static const _techs = [
    ('u-t01', 'Amit Desai', 'West – Pune', ['Inverters', 'Commissioning'], 4.8, 0.28, 0.58, 112, 'u-m01'),
    ('u-t02', 'Farhan Sheikh', 'West – Ahmedabad', ['Inverters', 'Cold chain'], 4.6, 0.22, 0.34, 96, 'u-m01'),
    ('u-t03', 'Lakshmi Reddy', 'South – Hyderabad', ['Inverters', 'Monitoring'], 4.9, 0.48, 0.66, 131, 'u-m02'),
    ('u-t04', 'Manoj Yadav', 'South – Bengaluru', ['Battery', 'BMS'], 4.5, 0.42, 0.84, 88, 'u-m02'),
    ('u-t05', 'Pooja Joshi', 'South – Hyderabad', ['Maintenance', 'Thermal scans'], 4.7, 0.52, 0.62, 104, 'u-s01'),
    ('u-t06', 'Imran Qureshi', 'North – Udaipur', ['EV charging', 'Electrical'], 4.4, 0.30, 0.22, 73, 'u-s02'),
    ('u-t07', 'Deepak Rao', 'West – Ahmedabad', ['EV charging', 'Inverters'], 4.3, 0.20, 0.38, 65, 'u-m01'),
  ];

  static void _technicians(StagingDb db) {
    db.technicians.seed([
      for (final t in _techs)
        TechnicianProfile(
          userId: t.$1,
          reportsTo: t.$9,
          skills: t.$4,
          zone: t.$3,
          rating: t.$5,
          // Availability is derived from the ticket data in SeedTickets.
          availability: t.$1 == 'u-t07' ? TechnicianAvailability.offDuty : TechnicianAvailability.available,
          mapX: t.$6,
          mapY: t.$7,
          jobsCompleted: t.$8,
        ),
    ]);
  }

  // ---------------------------------------------------------- organisations

  // id, name, industry, city, address, region, contact, manager
  static const _orgRows = [
    ('org-01', 'SunGrid Energy', 'Renewable energy', 'Pune', 'Survey 44, Hinjewadi Phase 2, Pune 411057', 'West', 'Ananya Rao', 'u-m01'),
    ('org-02', 'Helios Textiles', 'Manufacturing', 'Surat', 'Plot 9, Pandesara GIDC, Surat 394221', 'West', 'Vikram Shah', 'u-m01'),
    ('org-03', 'Greenfield Logistics', 'Logistics', 'Nagpur', 'Hingna MIDC, Nagpur 440016', 'West', 'Meera Iyer', 'u-m01'),
    ('org-04', 'BrightPath Hospitals', 'Healthcare', 'Bengaluru', '100 Feet Road, Koramangala, Bengaluru 560034', 'South', 'Rohan Kapoor', 'u-m02'),
    ('org-05', 'Orbit Data Centers', 'IT infrastructure', 'Hyderabad', 'HITEC City Road, Hyderabad 500081', 'South', 'Sneha Patil', 'u-m02'),
    ('org-06', 'Lakeside Resorts', 'Hospitality', 'Udaipur', 'Lake Palace Road, Udaipur 313001', 'North', 'Arjun Nair', 'u-a02'),
    ('org-07', 'Zenith Cold Storage', 'Food & cold chain', 'Ahmedabad', 'Sanand GIDC, Ahmedabad 382110', 'West', 'Kavya Menon', 'u-m01'),
    ('org-08', 'Pioneer Steel Works', 'Heavy industry', 'Jamshedpur', 'Sakchi Main Road, Jamshedpur 831001', 'East', 'Operations Desk', 'u-a02'),
  ];

  static void _orgs(StagingDb db) {
    var n = 0;
    db.orgs.seed([
      for (final r in _orgRows)
        ClientOrg(
          id: r.$1,
          name: r.$2,
          industry: r.$3,
          city: r.$4,
          address: r.$5,
          region: r.$6,
          contactName: r.$7,
          contactEmail: 'contact${++n}@${r.$2.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '')}.example',
          contactPhone: '+91 98765 4${n.toString().padLeft(4, '0')}',
          managerId: r.$8,
        ),
    ]);
  }

  // ----------------------------------------------------------------- assets

  static void _assets(StagingDb db) {
    // id, org, name, model, site, kW, installedYearsAgo, warrantyYearsLeft
    const rows = [
      ('a01', 'org-01', 'Rooftop Array A – Inverter 1', 'PVS-100-TL', 'Pune Plant 1 – Rooftop', 100.0, 3, 2),
      ('a02', 'org-01', 'Rooftop Array A – Inverter 2', 'PVS-100-TL', 'Pune Plant 1 – Rooftop', 100.0, 3, 2),
      ('a03', 'org-01', 'Carport Array – Inverter', 'TRIO-50.0-TL-OUTD', 'Pune Plant 2 – Carport', 50.0, 2, 3),
      ('a04', 'org-02', 'Mill Roof – Central Inverter', 'PVS-175-TL', 'Surat Mill – Main Roof', 175.0, 4, 1),
      ('a05', 'org-02', 'Mill Annexe Inverter', 'TRIO-50.0-TL-OUTD', 'Surat Mill – Annexe', 50.0, 4, 1),
      ('a06', 'org-03', 'Warehouse Roof Inverter', 'PVS-100-TL', 'Nagpur Hub – Warehouse', 100.0, 2, 3),
      ('a07', 'org-03', 'Depot Canopy Inverter', 'TRIO-27.6-TL-OUTD', 'Nagpur Hub – Depot', 27.6, 1, 4),
      ('a08', 'org-04', 'Hospital Battery Storage', 'REACT2-5.0-TL', 'Bengaluru Main Hospital', 5.0, 2, 3),
      ('a09', 'org-04', 'Backup Hybrid Unit', 'REACT2-5.0-TL', 'Bengaluru Annexe Block', 5.0, 2, 3),
      ('a10', 'org-05', 'DC Roof Array Inverter', 'PVS-100-TL', 'Hyderabad DC-1 – Roof', 100.0, 3, 2),
      ('a11', 'org-05', 'DC Car Park Inverter', 'TRIO-50.0-TL-OUTD', 'Hyderabad DC-1 – Car park', 50.0, 3, 2),
      ('a12', 'org-06', 'Resort Charger Bay', 'AC EV Charger 22 kW', 'Udaipur Lakeside – Bay 1', 22.0, 1, 4),
      ('a13', 'org-07', 'Cold Store Roof Inverter', 'PVS-175-TL', 'Ahmedabad Cold Store 1', 175.0, 3, 2),
      ('a14', 'org-07', 'Loading Dock EV Charger', 'AC EV Charger 22 kW', 'Ahmedabad Cold Store 1 – Dock', 22.0, 1, 4),
      // Out of warranty on purpose: demonstrates the warranty warning on ticket creation.
      ('a15', 'org-08', 'Steel Plant Canopy Inverter', 'PVS-100-TL', 'Jamshedpur Works – Canopy', 100.0, 5, -1),
    ];
    final orgs = {for (final o in db.orgs.items) o.id: o};
    var n = 100;
    db.assets.seed([
      for (final r in rows)
        EquipmentAsset(
          id: r.$1,
          orgId: r.$2,
          name: r.$3,
          model: r.$4,
          serialNumber: 'FC-${r.$4.split('-').first}-22${(++n).toString().padLeft(4, '0')}',
          site: r.$5,
          address: '${r.$5}, ${orgs[r.$2]!.address}',
          region: orgs[r.$2]!.region,
          capacityKw: r.$6,
          installedOn: DateTime(kDemoEpoch.year - r.$7, 3, 15),
          // Warranty runs to a fixed date so asset detail screens stay deterministic.
          warrantyUntil: DateTime(kDemoEpoch.year + r.$8, 3, 15),
        ),
    ]);
  }

  // ------------------------------------------------------------------ parts

  // sku, name, category, unit, stock, reorder, pricePaise, warehouse
  static const partRows = [
    ('FS-DC-15A', 'DC fuse 15A (gPV)', 'Protection', 'pcs', 120, 30, 45000, 'Pune WH'),
    ('SPD-AC-T2', 'AC surge protector Type 2', 'Protection', 'pcs', 40, 10, 285000, 'Pune WH'),
    ('FAN-PVS-100', 'Cooling fan assembly (PVS-100)', 'Cooling', 'pcs', 12, 6, 640000, 'Pune WH'),
    ('CB-PVS-CTL', 'Main control board (PVS)', 'Electronics', 'pcs', 6, 3, 4850000, 'Hyderabad WH'),
    ('SW-DC-1000', 'DC disconnect switch 1000 V', 'Switchgear', 'pcs', 14, 5, 1120000, 'Pune WH'),
    ('DSP-LCD-01', 'LCD display module', 'Electronics', 'pcs', 9, 4, 760000, 'Hyderabad WH'),
    ('COM-RS485', 'RS-485 communication card', 'Communication', 'pcs', 18, 6, 520000, 'Hyderabad WH'),
    ('LOG-WIFI', 'Wi-Fi datalogger stick', 'Communication', 'pcs', 25, 8, 380000, 'Pune WH'),
    ('MPPT-DRV', 'MPPT driver board', 'Electronics', 'pcs', 5, 3, 2250000, 'Hyderabad WH'),
    ('IGBT-MOD', 'IGBT power module', 'Power', 'pcs', 2, 2, 6200000, 'Pune WH'),
    ('BAT-5KWH', 'Battery module 5 kWh', 'Battery', 'pcs', 2, 2, 14500000, 'Bengaluru WH'),
    ('BMS-CTL', 'BMS controller unit', 'Battery', 'pcs', 7, 3, 1850000, 'Bengaluru WH'),
    ('EV-CONT-32', 'EV charger contactor 32 A', 'EV charging', 'pcs', 15, 5, 640000, 'Ahmedabad WH'),
    ('EV-CBL-22', 'Charging cable 22 kW Type 2', 'EV charging', 'pcs', 8, 4, 920000, 'Ahmedabad WH'),
    ('RCD-A-40', 'RCD module Type A 40 A', 'Protection', 'pcs', 22, 8, 410000, 'Pune WH'),
    ('MC4-PAIR', 'MC4 connector pair', 'Cabling', 'pair', 300, 100, 8500, 'Pune WH'),
    ('GND-KIT', 'Grounding kit', 'Cabling', 'set', 35, 10, 135000, 'Ahmedabad WH'),
    ('FLT-AIR', 'Cabinet air filter', 'Cooling', 'pcs', 50, 15, 42000, 'Pune WH'),
    ('THM-PASTE', 'Thermal paste 30 g', 'Consumables', 'tube', 40, 10, 18000, 'Hyderabad WH'),
    ('CT-METER', 'Energy meter CT set', 'Metering', 'set', 11, 4, 560000, 'Ahmedabad WH'),
  ];

  static String partId(int oneBased) => 'prt-${oneBased.toString().padLeft(3, '0')}';

  static void _parts(StagingDb db) {
    var i = 0;
    db.parts.seed([
      for (final r in partRows)
        SparePart(
          id: partId(++i),
          sku: r.$1,
          name: r.$2,
          category: r.$3,
          unit: r.$4,
          stock: r.$5,
          reorderLevel: r.$6,
          unitPricePaise: r.$7,
          warehouse: r.$8,
        ),
    ]);
    db.primeCounter('prt', partRows.length);
  }

  // ----------------------------------------------------------------- config

  static void _config(StagingDb db) {
    db.categories.seed(const [
      ServiceCategory(id: 'cat-inverter', name: 'Inverter fault', iconKey: 'bolt'),
      ServiceCategory(id: 'cat-comm', name: 'Monitoring & communication', iconKey: 'wifi'),
      ServiceCategory(id: 'cat-battery', name: 'Battery storage', iconKey: 'battery'),
      ServiceCategory(id: 'cat-ev', name: 'EV charging', iconKey: 'ev'),
      ServiceCategory(id: 'cat-maint', name: 'Preventive maintenance', iconKey: 'build'),
      ServiceCategory(id: 'cat-install', name: 'Installation & commissioning', iconKey: 'install'),
    ]);
    db.slaPolicies.seed(const [
      SlaPolicy(priority: TicketPriority.critical, responseHours: 1, resolutionHours: 12),
      SlaPolicy(priority: TicketPriority.high, responseHours: 4, resolutionHours: 48),
      SlaPolicy(priority: TicketPriority.medium, responseHours: 8, resolutionHours: 72),
      SlaPolicy(priority: TicketPriority.low, responseHours: 24, resolutionHours: 120),
    ]);
    db.billing = const BillingSettings();
  }

  /// Lookup helpers shared with SeedTickets.
  static String userName(StagingDb db, String id) {
    if (id == 'system') return 'System';
    return db.users.items.firstWhere((u) => u.id == id).name;
  }

  static UserRole userRole(StagingDb db, String id, {UserRole? hint}) {
    final u = db.users.items.firstWhere((u) => u.id == id);
    if (hint != null && u.roles.contains(hint)) return hint;
    return u.primaryRole;
  }
}
