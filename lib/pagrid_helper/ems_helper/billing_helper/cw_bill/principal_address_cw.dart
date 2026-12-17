import 'package:pdf/widgets.dart' as pw;

String cwPrincipalAddress(Map<String, dynamic> billInfo) =>
    [
          billInfo['tenant_building_address_line_1'],
          billInfo['tenant_building_address_line_2'],
          billInfo['tenant_location_label'],
          billInfo['tenant_building_address_line_3'],
        ]
        .map((value) => value?.toString().trim() ?? '')
        .where((value) => value.isNotEmpty)
        .join(', ');

/// One premises entry per known building, using billed meter locations rather
/// than the tenant's mailing address. Legacy rows without a building are listed
/// separately instead of assigning them to the wrong building.
List<String> cwMeterPremisesAddresses(
  Map<String, dynamic> billInfo,
  Iterable<Map<String, dynamic>> singularUsage,
) {
  final meterPremises = _addressesFromBilledMeters(billInfo['meter_premises']);
  if (meterPremises.isNotEmpty) return meterPremises;

  final unitsByBuilding = <String, Set<String>>{};
  final unassignedUnits = <String>{};
  final principalUnit = _text(billInfo['tenant_location_label']);
  final line1 = _text(billInfo['tenant_building_address_line_1']);
  final line2 = _text(billInfo['tenant_building_address_line_2']);
  final line3 = _text(billInfo['tenant_building_address_line_3']);

  void addLocation(Object? buildingValue, Object? unitValue) {
    final building = _text(buildingValue);
    final unit = _text(unitValue);
    if (building.isNotEmpty) {
      final units = unitsByBuilding.putIfAbsent(building, () => {});
      if (unit.isNotEmpty) units.add(unit);
    } else if (unit.isNotEmpty) {
      unassignedUnits.add(unit);
    }
  }

  for (final slot in singularUsage) {
    final snapshot = slot['billed_meter_details'];
    if (snapshot is Map) {
      for (final section in snapshot['sections'] as List? ?? const []) {
        for (final row in section['rows'] as List? ?? const []) {
          if (row is List && row.length >= 3) addLocation(row[0], row[2]);
        }
        for (final row in section['manual_meter_usage'] as List? ?? const []) {
          addLocation(row['building_label'], row['meter_location']);
        }
      }
      continue;
    }
    final summary = slot['tenant_usage_summary'];
    if (summary is! Map) continue;
    for (final group
        in summary['meter_group_usage_list'] as List? ?? const []) {
      final meters = group['meter_group_usage_summary']?['meter_usage_list'];
      for (final row in meters as List? ?? const []) {
        final meter = row['meter_usage_summary'];
        if (meter is Map) {
          addLocation(meter['building_label'], meter['location_label']);
        }
      }
    }
  }

  final buildingLabel = _text(billInfo['tenant_building_label']);
  final labelMatches = unitsByBuilding.keys
      .where((building) => building == line1 || building == line2)
      .toList();
  final unitMatches = unitsByBuilding.entries
      .where((entry) => entry.value.contains(principalUnit))
      .toList();
  // Older bills saved the street address and unit but not the building label.
  final principalBuilding = switch ((
    buildingLabel,
    labelMatches,
    unitMatches,
  )) {
    (final label, _, _) when label.isNotEmpty => label,
    (_, [final label], _) => label,
    (_, [], [final entry]) => entry.key,
    _ => '',
  };
  final principalUnits = unitsByBuilding.remove(principalBuilding);
  unassignedUnits.remove(principalUnit);
  if (principalUnits != null) unassignedUnits.removeAll(principalUnits);
  for (final units in unitsByBuilding.values) {
    unassignedUnits.removeAll(units);
  }

  final principal = _addressLine(
    line1,
    line2.isEmpty && line1.isEmpty ? principalBuilding : line2,
    principalUnits == null || principalUnits.isEmpty
        ? principalUnit
        : principalUnits.join(' & '),
    line3,
  );
  return [
    if (principal.isNotEmpty) principal,
    for (final entry in unitsByBuilding.entries)
      _addressLine('', entry.key, entry.value.join(' & '), ''),
    if (unassignedUnits.isNotEmpty) unassignedUnits.join(' & '),
  ];
}

List<String> _addressesFromBilledMeters(Object? premises) {
  if (premises is! List) return [];
  final buildings =
      <
        String,
        ({String line1, String line2, String line3, Set<String> units})
      >{};
  final unresolved = <String>{};
  for (final row in premises.whereType<Map>()) {
    final buildingId = _text(row['building_id']);
    final buildingLabel = _text(row['building_label']);
    final unit = _text(row['unit']);
    if (buildingId.isEmpty) {
      final address = _addressLine('', buildingLabel, unit, '');
      if (address.isNotEmpty) unresolved.add(address);
      continue;
    }
    final building = buildings.putIfAbsent(buildingId, () {
      final line1 = _text(row['address_line_1']);
      final line2 = _text(row['address_line_2']);
      final line3 = _text(row['address_line_3']);
      return (
        line1: line1,
        line2: line1.isEmpty && line2.isEmpty && line3.isEmpty
            ? buildingLabel
            : line2,
        line3: line3,
        units: <String>{},
      );
    });
    if (unit.isNotEmpty) building.units.add(unit);
  }
  // Keep the legacy rendering when no building ID could be resolved at all.
  if (buildings.isEmpty) return [];
  return [
    for (final building in buildings.values)
      _addressLine(
        building.line1,
        building.line2,
        building.units.join(' & '),
        building.line3,
      ),
    ...unresolved,
  ].where((address) => address.isNotEmpty).toList();
}

String _text(Object? value) => value?.toString().trim() ?? '';

String _addressLine(String line1, String line2, String units, String line3) => [
  line1,
  [line2, units].where((part) => part.isNotEmpty).join(' '),
  line3,
].where((part) => part.isNotEmpty).join(', ');

pw.Widget cwMeterDetailsHeader({
  required String invoiceNumber,
  required List<String> premisesAddresses,
  required pw.TextStyle style,
}) => pw.Column(
  crossAxisAlignment: pw.CrossAxisAlignment.start,
  children: [
    pw.Text(
      'Meter details for $invoiceNumber',
      style: style.copyWith(fontWeight: pw.FontWeight.bold),
    ),
    pw.SizedBox(height: 12),
    if (premisesAddresses.isNotEmpty) ...[
      pw.Text(
        'Premises associated with the meters on this invoice:',
        style: style,
      ),
      for (final address in premisesAddresses)
        pw.Text(address, style: style.copyWith(fontWeight: pw.FontWeight.bold)),
    ],
    pw.Text('Refer to table below for the meter list breakdown', style: style),
    pw.SizedBox(height: 12),
  ],
);
