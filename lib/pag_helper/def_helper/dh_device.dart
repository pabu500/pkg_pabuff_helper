import 'dart:developer' as dev;

import 'package:buff_helper/pag_helper/def_helper/dh_pag_tenant.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_scope.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_pag_item.dart';
import 'package:buff_helper/pkg_buff_helper.dart';
import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';

import 'enum_helper.dart';

enum PagDeviceCat {
  meter('Meter', 'meter', 'm', Symbols.speed),
  meterGroup('Meter Group', 'meter_group', 'mg', Symbols.graph_6),
  sensor('Sensor', 'sensor', 'ss', Symbols.sensors),
  lock('Lock', 'lock', 'lk', Symbols.lock),
  camera('Camera', 'camera', 'cam', Symbols.videocam),
  gateway('Gateway', 'gateway', 'gw', Symbols.switch_access),
  mcu('MCU', 'mcu', 'mcu', Symbols.memory),
  motherboard('Motherboard', 'motherboard', 'mb', Symbols.developer_board),
  sim('SIM', 'sim', 'sim', Symbols.sim_card),
  none('None', 'none', 'non', Symbols.help),
  controller('Controller', 'controller', 'ctrl', Symbols.memory),
  daq('DAQ', 'daq', 'daq', Symbols.reorder);

  const PagDeviceCat(
    this.label,
    this.value,
    this.tag,
    this.iconData,
  );

  final String label;
  final String value; // the value that is stored in the database
  final String tag; // a short tag for the device category
  final IconData iconData;

  static PagDeviceCat byLabel(String? label) =>
      enumByLabel(label, values, (e) => (e).label) ?? none;

  static PagDeviceCat byValue(String? value) =>
      enumByValue(value, values, (e) => (e).value) ?? none;
}

const pdmDeviceIdentityKeys = {
  PagDeviceCat.controller: 'mac',
  PagDeviceCat.daq: 'serial',
  PagDeviceCat.sensor: 'backend_sensor_id',
};

const pdmLinkSearchKeys = {
  PagDeviceCat.gateway: 'ug_id',
  PagDeviceCat.controller: 'mac',
  PagDeviceCat.daq: 'mac',
  PagDeviceCat.sensor: 'sn',
};

enum PagMeterType {
  electricity('Electricity', 'electricity', 'E', Symbols.bolt, 'kWh', 'MWh'),
  water('Water', 'water', 'W', Symbols.water, 'CuM', 'kCuM'),
  btu('BTU', 'btu', 'B', Symbols.hvac, 'TonHr', 'kTonHr'),
  gas('Gas', 'gas', 'G', Symbols.gas_meter, 'm³', 'm³'),
  newWater('New Water', 'new_water', 'N', Symbols.water_drop, 'CuM', 'kCuM'),
  unknown('Unknown', 'unkn', 'U', Symbols.help, null, null);

  const PagMeterType(
    this.label,
    this.value,
    this.tag,
    this.iconData,
    this.unit,
    this.unitK,
  );

  final String label;
  final String value; // the value that is stored in the database
  final String tag; // a short tag for the device category
  final String? unit;
  final String? unitK;
  final IconData iconData;

  static PagMeterType byLabel(String? label) =>
      enumByLabel(label, values, (e) => (e).label) ?? unknown;

  static PagMeterType byValue(String? value) =>
      enumByValue(value, values, (e) => (e).value) ?? unknown;

  static PagMeterType byTag(String? tag) =>
      enumByValue(tag, values, (e) => (e).tag) ?? unknown;
}

enum MeterDataType {
  amr('AMR', 'amr', 'amr', Colors.blue),
  manual('Manual', 'manual', 'man', Colors.brown),
  unknown('Unknown', 'unknown', 'unkn', Colors.grey);

  const MeterDataType(
    this.label,
    this.value,
    this.tag,
    this.color,
  );

  final String label;
  final String value; // the value that is stored in the database
  final String tag; // a short tag for the device category
  final Color color;

  static MeterDataType byLabel(String? label) =>
      enumByLabel(label, values, (e) => (e).label) ?? amr;

  static MeterDataType byValue(String? value) =>
      enumByValue(value, values, (e) => (e).value) ?? amr;

  static MeterDataType byTag(String? tag) =>
      enumByValue(tag, values, (e) => (e).tag) ?? amr;
}

enum PagLinkOpType {
  gatewayToDevice,
  none,
  gatewayToController,
  controllerToDaq,
  daqToSensor,
}

// String getPagDeviceTypeStr(dynamic itemType) {
//   switch (itemType) {
//     case PagDeviceCat.meter:
//       return 'meter';
//     case PagDeviceCat.sensor:
//       return 'sensor';
//     case PagDeviceCat.lock:
//       return 'lock';
//     case PagDeviceCat.camera:
//       return 'camera';
//     case PagDeviceCat.gateway:
//       return 'gateway';
//     case PagDeviceCat.meterGroup:
//       return 'meterGroup';
//     default:
//       return '';
//   }
// }

Widget getSensorTypeIcon(SensorType sensorType) {
  Color iconColor = Colors.white.withAlpha(230);
  double iconSize = 25;
  switch (sensorType) {
    case SensorType.temperature:
      return Icon(
        Symbols.thermostat,
        size: iconSize,
        color: iconColor,
      );
    case SensorType.humidity:
      return Icon(
        Symbols.humidity_mid,
        size: iconSize,
        color: iconColor,
      );
    case SensorType.ir:
      return Icon(
        Symbols.infrared,
        size: iconSize,
        color: iconColor,
      );
    case SensorType.smoke:
      return Icon(
        Symbols.detector_smoke,
        size: iconSize,
        color: iconColor,
      );
    case SensorType.water_leak:
      return Icon(
        Symbols.water,
        size: iconSize,
        color: iconColor,
      );
    default:
      return Icon(
        Symbols.help,
        size: iconSize,
        color: iconColor,
      );
  }
}

String? validateDeviceLabel(String val) {
  if (val.trim().isEmpty) {
    return 'required';
  }

  // validate number, letter, underscore, and dash, space,
  // and minimum 5 characters
  // String pattern = r'^[a-zA-Z0-9_ -]{5,}$';
  String pattern = r'^[a-zA-Z0-9_ \-#().&/]{5,}$';
  RegExp regExp = RegExp(pattern);
  if (!regExp.hasMatch(val)) {
    // return 'min length is 5 and letter, number, space, _, - only';
    return 'min length is 5 and letter, number, space, _, -, #, (, ), ., &, / only';
  }
  return null;
}

String? validateDescription(String val) {
  // if (val.trim().isEmpty) {
  //   return 'required';
  // }
  if (val.trim().isEmpty) {
    return null;
  }

  // validate number, letter, _, /, \, -, space, @, #, *, ', "
  // and maximum 255 characters
  String pattern = r'''^[\w&+:;=?@#|'"<>.^ *()%!-/\_]{0,255}$''';
  RegExp regExp = RegExp(pattern);
  if (!regExp.hasMatch(val)) {
    return 'max length is 255 and letter, number, space, _, -, @, #, *, &, +, :, ;, =, ?, \', ", <, >, ., ^, (, ), /, %, !, - only';
  }
  return null;
}

String? validateSerialNumber(String val) {
  if (val.trim().isEmpty) {
    return 'required';
  }
  // validate number, letter, underscore, and dash,
  // and minimum 5 characters
  // String pattern = r'^[a-zA-Z0-9_ -]{5,}$';
  String pattern = r'^[a-zA-Z0-9_<>\-/ ]{5,}$';
  RegExp regExp = RegExp(pattern);
  if (!regExp.hasMatch(val)) {
    return 'min length is 5 and letter, number, _, - only';
  }
  return null;
}

String? validateServiceType2(String val) {
  final normalizedString = val.trim().toLowerCase();

  if (normalizedString.isEmpty) {
    return 'required';
  }

  if (normalizedString != 'comm' && normalizedString != 'evs') {
    return 'service type must be either "comm" or "evs"';
  }
  return null;
}

String? validateModel(String val) {
  val = val.trim();

  if (val.isEmpty) {
    // return 'required';
    return null;
  }

  // Pattern: int.int.int[.alphanumeric] or int.int.int[.int]
  // final pattern = r'^\d{1,3}\.\d{1,3}\.\d{1,3}(\.[A-Za-z0-9]+)?$';
  const pattern1 =
      r'^(\d{1,3}\.\d{1,3}\.\d{1,3}(\.[A-Za-z0-9]+)?|[A-Za-z0-9]{3})$';

  const pattern2 = r'gen[A-Za-z0-9]+';

  // final regExp = RegExp(pattern);
  final regExp = RegExp(
    r'^(' + pattern1 + r'|' + pattern2 + r')$',
    caseSensitive: false,
  );

  if (!regExp.hasMatch(val)) {
    return 'invalid model format';
  }

  return null;
}

String? validateDeviceModel(String val) {
  val = val.trim();

  if (val.isEmpty) {
    return 'required';
  }

  // Alphanumeric, space, dot, underscore, hyphen
  const pattern = r'^[A-Za-z0-9._ -]+$';

  final regExp = RegExp(pattern);

  if (val.length > 55 || !regExp.hasMatch(val)) {
    return 'invalid model format, length must be less than 55 and only alphanumeric, space, dot, underscore, hyphen allowed';
  }

  return null;
}

String? validateMeterMultiplierFactor(String val) {
  val = val.trim();

  if (val.isEmpty) {
    return 'required';
  }

  // number, 1-100
  double? factor = double.tryParse(val);
  if (factor == null || factor < 1 || factor > 100) {
    return 'multiplier factor must be a number between 1 and 100';
  }

  return null;
}

String? validatePhaseType(String val) {
  val = val.trim();

  if (val.isEmpty) {
    return null;
  }

  // validate number, letter, underscore, dash, space,
  // and minimum 1 characters
  String pattern = r'^[a-zA-Z0-9_ -]{3,}$';
  RegExp regExp = RegExp(pattern);
  if (!regExp.hasMatch(val)) {
    return 'min length is 1 and letter, number, space, _, - only';
  }
  return null;
}

String? validateDeviceIccid(String val) {
  val = val.trim();

  if (val.isEmpty) {
    return 'required';
  }

  // At least 7 digits
  String pattern = r'^\d{7,}$';
  RegExp regExp = RegExp(pattern);
  if (!regExp.hasMatch(val)) {
    return 'must have at least 7 digits';
  }

  return null;
}

String? validateIp(String val) {
  val = val.trim();

  if (val.isEmpty) {
    return 'required';
  }

  // IPv4 pattern: 0-255.0-255.0-255.0-255
  String pattern = r'^((25[0-5]|2[0-4]\d|1\d{2}|[1-9]?\d)\.){3}'
      r'(25[0-5]|2[0-4]\d|1\d{2}|[1-9]?\d)$';

  RegExp regExp = RegExp(pattern);
  if (!regExp.hasMatch(val)) {
    return 'invalid IP address';
  }

  return null;
}

String? validateDeviceType(String val) {
  // if (val.trim().isEmpty) {
  //   return 'required';
  // }

  // validate number, letter only, 1 to 21 characters
  String pattern = r'^[a-zA-Z0-9]{1,21}$';
  RegExp regExp = RegExp(pattern);
  if (!regExp.hasMatch(val)) {
    return '1-21 characters, letter and number only';
  }
  return null;
}

String? validateAdapterType(String? val) {
  if (val == null || val.trim().isEmpty) {
    return 'required';
  }

  String value = val.toLowerCase();

  if (!value.contains('jbs2') && !value.contains('evs2sim')) {
    return 'Value must contain "jbs2" or "evs2sim"';
  }

  return null;
}

String? validatePollingLaw(String? val) {
  if (val == null || val.trim().isEmpty) {
    return 'required';
  }

  String value = val.toLowerCase();

  if (value != '0' && value != '1' && value != '2') {
    return 'Value must be "0", "1", or "2"';
  }

  return null;
}

String? validateTag(String val) {
  val = val.trim();

  if (val.isEmpty) {
    return 'required';
  }

  // alphanumeric, underscore, dash, 3 to 21 characters
  String pattern = r"^[a-zA-Z0-9_-]{3,21}$";
  RegExp regExp = RegExp(pattern);
  if (!regExp.hasMatch(val)) {
    return 'alphanumeric, _, - only, 3-21 characters';
  }
  return null;
}

String? validateServiceType(String val) {
  // Service Type pattern: letter, number, underscore, dash, space, 1 to 21 characters

  String pattern = r'^[a-zA-Z0-9_ -]{1,21}$';
  RegExp regExp = RegExp(pattern);
  if (!regExp.hasMatch(val)) {
    return '1-21 characters, letter, number, space, _, - only';
  }

  return null;
}

String? validateMeterReadingValue(String val) {
  val = val.trim();

  if (val.isEmpty) {
    return 'required';
  }

  // validate double value, can have decimal point
  String pattern = r'^\d+(\.\d+)?$';
  RegExp regExp = RegExp(pattern);
  if (!regExp.hasMatch(val)) {
    return 'invalid reading value';
  }

  // max value 1 billion
  double? readingValue = double.tryParse(val);
  if (readingValue == null || readingValue > 1000000000) {
    return 'reading value must be less than 1 billion';
  }

  return null;
}

enum PagDeviceOpType {
  onboarding('Onboarding', 'onb', 'onb'),
  // mbOnb1on1('Meter Group Onboarding 1-on-1', 'mg_onb_1on1', 'mg_onb_1on1'),
  update('Update', 'update', 'update'),
  none('None', 'none', 'none');

  const PagDeviceOpType(
    this.label,
    this.value,
    this.tag,
  );

  final String label;
  final String value; // the value that is stored in the database
  final String tag; // a short tag for the device category

  static PagDeviceOpType byLabel(String? label) =>
      enumByLabel(label, values, (e) => (e).label) ?? none;

  static PagDeviceOpType byValue(String? value) =>
      enumByValue(value, values, (e) => (e).value) ?? none;

  static PagDeviceOpType byTag(String? tag) =>
      enumByValue(tag, values, (e) => (e).tag) ?? none;
}

final List<Map<String, dynamic>> listConfigBaseDevice = [
  {
    'col_key': 'sn',
    'title': 'S/N',
    'col_type': 'string',
    'width': 200,
    'is_mapping_required': true,
    'validator': validateSerialNumber,
  },
  {
    'col_key': 'label',
    'title': 'Label',
    'col_type': 'string',
    'width': 150,
    'is_mapping_required': false,
    'validator': validateDeviceLabel,
  },
  {
    'col_key': 'displayname',
    'title': 'Displayname',
    'col_type': 'string',
    'width': 150,
    'is_mapping_required': false,
    'validator': validateDeviceLabel,
  },
  {
    'col_key': 'tag',
    'title': 'tag',
    'col_type': 'string',
    'width': 150,
    'is_mapping_required': false,
    'validator': validateTag,
  },
  {
    'col_key': 'type',
    'title': 'Type',
    'col_type': 'string',
    'width': 200,
    'is_mapping_required': false,
    'validator': validateDeviceType,
  },
  {
    'col_key': 'model',
    'title': 'model',
    'col_type': 'string',
    'width': 150,
    'is_mapping_required': false,
    'validator': validateModel,
  },
  {
    'col_key': 'description',
    'title': 'Description',
    'col_type': 'string',
    'width': 150,
    'is_mapping_required': false,
    'validator': validateDescription,
  },
];

final List<Map<String, dynamic>> listConfigBaseMeter = [
  {
    'col_key': 'phase_type',
    'title': 'Phase',
    'col_type': 'string',
    'width': 150,
    'is_mapping_required': false,
    'validator': validatePhaseType,
  },
  {
    'col_key': 'site_label',
    'title': 'Site Label',
    'col_type': 'string',
    'width': 150,
    'is_mapping_required': false,
    'validator': validateLabelScope,
  },
  {
    'col_key': 'building_label',
    'title': 'Building Label',
    'col_type': 'string',
    'width': 150,
    'is_mapping_required': false,
    'validator': validateLabelScope,
  },
  {
    'col_key': 'location_label',
    'title': 'Location Label',
    'col_type': 'string',
    'width': 150,
    'is_mapping_required': false,
    'validator': validateLabelScope,
  },
];

final List<Map<String, dynamic>> listConfigBaseGateway = [
  {
    'col_key': 'ip',
    'title': 'ip',
    'col_type': 'string',
    'width': 150,
    'is_mapping_required': false,
    'validator': validateIp,
  },
  {
    'col_key': 'iccid',
    'title': 'iccid',
    'col_type': 'string',
    'width': 150,
    'is_mapping_required': false,
    'validator': validateDeviceIccid,
  },
];

final List<Map<String, dynamic>> listConfigBaseMcu = [
  // {
  //   'col_key': 'ip',
  //   'title': 'ip',
  //   'col_type': 'string',
  //   'width': 150,
  //   'is_mapping_required': false,
  //   'validator': validateIp,
  // },
  // {
  //   'col_key': 'iccid',
  //   'title': 'iccid',
  //   'col_type': 'string',
  //   'width': 150,
  //   'is_mapping_required': false,
  //   'validator': validateDeviceIccid,
  // },
  {
    'col_key': 'motherboard_sn',
    'title': 'Motherboard S/N',
    'col_type': 'string',
    'width': 150,
    'is_mapping_required': false,
    'validator': validateSerialNumber,
  },
];

final List<Map<String, dynamic>> listConfigBaseMotherboard = [];

final List<Map<String, dynamic>> listConfigBaseMeterGroup = [
  {
    'col_key': 'service_type',
    'title': 'Service Type',
    'col_type': 'string',
    'width': 150,
    'is_mapping_required': true,
    'validator': validateServiceType,
  },
  {
    'col_key': 'site_label',
    'title': 'Site Label',
    'col_type': 'string',
    'width': 150,
    'is_mapping_required': false,
    'validator': validateLabelScope,
  },
  {
    'col_key': 'building_label',
    'title': 'Building Label',
    'col_type': 'string',
    'width': 150,
    'is_mapping_required': true,
    'validator': validateLabelScope,
  },
  {
    'col_key': 'location_label',
    'title': 'Location Label',
    'col_type': 'string',
    'width': 150,
    'is_mapping_required': true,
    'validator': validateLabelScope,
  },
];

final List<Map<String, dynamic>> listConfigBaseSim = [
  {
    'col_key': 'ip',
    'title': 'ip',
    'col_type': 'string',
    'width': 150,
    'is_mapping_required': true,
    'validator': validateIp,
  },
  {
    'col_key': 'iccid',
    'title': 'ICCID',
    'col_type': 'string',
    'width': 150,
    'is_mapping_required': true,
    'validator': validateDeviceIccid,
  },
  {
    'col_key': 'package',
    'title': 'Package',
    'col_type': 'string',
    'width': 200,
    'is_mapping_required': true,
    'validator': validateDeviceType,
  },
  {
    'col_key': 'adapter_type',
    'title': 'Adapter Type',
    'col_type': 'string',
    'width': 200,
    'is_mapping_required': true,
    'validator': validateAdapterType,
  },
];

List<Map<String, dynamic>> getDeviceConfigListByCat(PagDeviceCat cat) {
  switch (cat) {
    case PagDeviceCat.meter:
      return listConfigBaseDevice + listConfigBaseMeter;
    case PagDeviceCat.gateway:
      return listConfigBaseDevice + listConfigBaseGateway;
    case PagDeviceCat.mcu:
      return listConfigBaseDevice + listConfigBaseMcu;
    case PagDeviceCat.motherboard:
      return listConfigBaseDevice + listConfigBaseMotherboard;
    case PagDeviceCat.meterGroup:
      return listConfigBaseDevice + listConfigBaseMeterGroup;
    case PagDeviceCat.sim:
      return listConfigBaseDevice + listConfigBaseSim;
    case PagDeviceCat.controller:
    case PagDeviceCat.daq:
      final identityKey = pdmDeviceIdentityKeys[cat]!;
      return [
        {
          'col_key': identityKey,
          'title': cat == PagDeviceCat.controller ? 'MAC' : 'Serial',
          'col_type': 'string',
          'width': 150,
          'is_mapping_required': true,
          'validator': getPdmDeviceValidator(identityKey, isValueRequired: true),
        },
        if (cat == PagDeviceCat.daq)
          {
            'col_key': 'vendor',
            'title': 'Vendor',
            'col_type': 'string',
            'width': 150,
            'is_mapping_required': true,
            'validator': getPdmDeviceValidator('vendor', isValueRequired: true),
          },
        ...listConfigBaseDevice.where(
          (column) => const {'label', 'tag'}.contains(column['col_key']),
        ),
      ];
    default:
      return listConfigBaseDevice;
  }
}

enum PagMeterOpType {
  // NONE,
  none,
  CPC,
  BYPASS,
  UNBYPASS,
  SET_CONC,
  SET_SITE,
  SET_CONC_TARIFF,
  REPLACEMENT,
  DETACH_SN,
  ATTACH_SN,
  // READING_DATA_INSERT,
  readingDataInsert,
  SET_LC_STATUS,
  MANUAL_READING,
}

final List<Map<String, dynamic>> listConfigMeterOpsBase = [
  {
    'col_key': 'meter_sn',
    'title': 'S/N',
    'col_type': 'string',
    'width': 200,
    'is_mapping_required': true,
    'validator': validateSerialNumber,
  },
];

final List<Map<String, dynamic>> listConfigMeterOpsInsertReadingSingleVal = [
  {
    'col_key': 'dt',
    'title': 'Reading Time',
    'col_type': 'string',
    'width': 200,
    'is_mapping_required': true,
    'validator': validateDatTimeStr,
  },
  {
    'col_key': 'val',
    'title': 'Reading',
    'col_type': 'double',
    'width': 150,
    'is_mapping_required': true,
    'validator': validateLastReadingValue,
  },
];

List<Map<String, dynamic>> getMeterOpsConfigList(PagMeterOpType opType) {
  switch (opType) {
    case PagMeterOpType.readingDataInsert:
      return listConfigMeterOpsBase + listConfigMeterOpsInsertReadingSingleVal;
    default:
      return listConfigMeterOpsBase;
  }
}

String getMeterOpsFileUploadMessage(PagMeterOpType opType) {
  switch (opType) {
    case PagMeterOpType.readingDataInsert:
      return 'Upload Meter Reading Data';
    default:
      return 'Unsupported Meter Operation';
  }
}

enum PagMeterCommType {
  mms('mms', 'mms', 'mms', Colors.brown),
  evs2loop('evs2loop', 'evs2_loop', 'evs2loop', Colors.deepPurple),
  evs2mcu('evs2mcu', 'evs2_mcu', 'evs2mcu', Colors.green),
  mcu05('mcu05', 'mcu05', 'mcu05', Colors.indigo),
  unknown('unknown', 'unknown', 'unknown', Colors.grey);

  const PagMeterCommType(
    this.label,
    this.value, // the value that is stored in the database
    this.tag,
    this.color,
  );

  final String label;
  final String value;
  final String tag;

  final Color color;

  static PagMeterCommType? byLabel(String? label) => enumByLabel(
        label,
        values,
        (e) => (e).label,
      );

  static PagMeterCommType byValue(String? value) =>
      enumByValue(
        value,
        values,
        (e) => (e).value,
      ) ??
      unknown;

  static PagMeterCommType? byTag(String? tag) => enumByTag(
        tag,
        values,
        (e) => (e).tag,
      );

  static Widget getTagWidget(PagMeterCommType status) {
    Color color = status.color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
      decoration: BoxDecoration(
        color: color.withAlpha(210),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        status.tag,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 13,
        ),
      ),
    );
  }
}

enum PagDeviceLsStatus {
  cip('Commission in Progress', 'cip', 'cip', Colors.lime),
  normal('Noraml', 'normal', 'norm', Colors.lightGreen),
  maintenance('Maintenance', 'maint', 'maint', Colors.orangeAccent),
  dc('Decommissioned', 'dc', 'dc', Colors.brown),
  mfd('Marked for Delete', 'mfd', 'mfd', Colors.redAccent),
  ;

  const PagDeviceLsStatus(
    this.label,
    this.value,
    this.tag,
    this.color,
  );

  final String label;
  final String value;
  final String tag;
  final Color color;

  static PagDeviceLsStatus byValue(String? value) =>
      enumByValue(
        value,
        values,
        (e) => (e).value,
      ) ??
      normal;

  static PagDeviceLsStatus byLabel(String? label) =>
      enumByLabel(
        label,
        values,
        (e) => (e).label,
      ) ??
      normal;

  static PagDeviceLsStatus byTag(String? tag) =>
      enumByTag(
        tag,
        values,
        (e) => (e).tag,
      ) ??
      normal;
}

enum PagMeterPhaseType {
  single('Single Phase', 'single_phase'),
  threePhaseDirect('Three Phase Direct', 'three_phase_direct'),
  threePhaseCt('Three Phase CT', 'three_phase_ct');

  const PagMeterPhaseType(this.key, this.value);

  final String key; // UI display
  final String value; // API / storage

  static PagMeterPhaseType? byKey(String? key) {
    for (final e in values) {
      if (e.key == key) return e;
    }
    return null;
  }

  static PagMeterPhaseType? byValue(String? value) {
    for (final e in values) {
      if (e.value == value) return e;
    }
    return null;
  }
}

enum PagSimPackageEnum {
  nano("Nano"),
  micro("Micro"),
  standard("Standard"),
  ;

  const PagSimPackageEnum(this.label);

  final String label;

  static PagSimPackageEnum? byLabel(String? label) =>
      enumByLabel(label, values, (e) => e.label);
}

String? Function(String) getPdmDeviceValidator(String key,
    {required bool isValueRequired}) {
  return (value) {
    if (value.trim().isEmpty) return isValueRequired ? 'required' : null;
    switch (key) {
      case 'mac':
        final mac = RegExp(
          r'^(?:[0-9a-f]{12}|[0-9a-f]{2}([:-])[0-9a-f]{2}(?:\1[0-9a-f]{2}){4})$',
          caseSensitive: false,
        );
        return mac.hasMatch(value) ? null : 'invalid MAC address';
      case 'sn':
        return RegExp(r'^[A-Za-z0-9][A-Za-z0-9._/-]{0,54}$').hasMatch(value)
            ? null
            : 'invalid sensor S/N (maximum 55 characters)';
      case 'serial':
      case 'hailo_serial':
        return RegExp(r'^[A-Za-z0-9][A-Za-z0-9._/-]{0,33}$').hasMatch(value)
            ? null
            : 'invalid serial number';
      case 'vendor':
        return const ['mr', 'pdv'].contains(value) ? null : 'use mr or pdv';
      case 'lc_status':
        return value == 'prov' ||
                PagDeviceLsStatus.values.any((status) => status.value == value)
            ? null
            : 'invalid lifecycle status';
      case 'factor':
        return (num.tryParse(value)?.isFinite ?? false) ? null : 'enter a number';
      default:
        return null;
    }
  };
}

String? Function(String) getDeviceValidator(String key, dynamic itemType,
    {bool isValueRequired = true}) {
  if (itemType == PagDeviceCat.controller ||
      itemType == PagDeviceCat.daq ||
      (itemType == PagDeviceCat.sensor && key == 'backend_sensor_id')) {
    return getPdmDeviceValidator(key, isValueRequired: isValueRequired);
  }
  switch (itemType) {
    case PagDeviceCat.meter:
    case PagDeviceCat.meterGroup:
    case PagDeviceCat.gateway:
    case PagDeviceCat.mcu:
    case PagDeviceCat.motherboard:
    case PagDeviceCat.sensor:
      return getDefaultDeviceValidator(key, isValueRequired: isValueRequired);
    default:
      dev.log('No validator found for key: $key');
      return (String? value) {
        return null;
      };
  }
}

String? Function(String) getDefaultDeviceValidator(String key,
    {bool isValueRequired = true}) {
  switch (key) {
    case 'label':
    case 'displayname':
      // return (String value) => validateDeviceLabel(value);
      return getValidator(validateDeviceLabel, isValueRequired);
    case 'sn':
    case 'meter_sn':
      // return (String value) => validateSerialNumber(value);
      return getValidator(validateSerialNumber, isValueRequired);
    case 'type':
    case 'meter_type':
      // return (String value) => validateDeviceType(value);
      return getValidator(validateDeviceType, isValueRequired);
    case 'tag':
      // return (String value) => validateTag(value);
      return getValidator(validateTag, isValueRequired);
    case 'phase_type':
      // return (String value) => validatePhaseType(value);
      return getValidator(validatePhaseType, isValueRequired);
    case 'model':
      // return (String value) => validateModel(value);
      return getValidator(validateModel, isValueRequired);
    case 'iccid':
      // return (String value) => validateDeviceIccid(value);
      return getValidator(validateDeviceIccid, isValueRequired);
    case 'description':
      // return (String value) => validateDescription(value);
      return getValidator(validateDescription, isValueRequired);
    default:
      dev.log('No validator found for key: $key');
      return (String? value) {
        return null;
      };
  }
}
