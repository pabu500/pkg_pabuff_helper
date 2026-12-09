import 'package:buff_helper/pag_helper/def_helper/dh_device.dart';
import 'package:buff_helper/xt_ui/xt_helpers.dart';
import 'package:material_ui/material_ui.dart';

const meterReadingFormWidth = 395.0;

class MeterGroupCard extends StatelessWidget {
  const MeterGroupCard({
    super.key,
    required this.name,
    required this.label,
    this.action,
    required this.meters,
  });

  final String name;
  final String label;
  final Widget? action;
  final List<Widget> meters;

  @override
  Widget build(BuildContext context) => Container(
    width: meterReadingFormWidth,
    decoration: BoxDecoration(
      border: Border.all(color: Theme.of(context).hintColor.withAlpha(210)),
      borderRadius: BorderRadius.circular(5),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    child: Column(
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 4,
          runSpacing: 5,
          children: [
            Icon(PagDeviceCat.meterGroup.iconData),
            Text(name),
            if (action != null) action!,
          ],
        ),
        if (label.isNotEmpty) ...[verticalSpaceTiny, Text(label)],
        verticalSpaceTiny,
        ...meters,
      ],
    ),
  );
}

class MeterReadingHeading extends StatelessWidget {
  const MeterReadingHeading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 4,
    children: [
      Icon(PagDeviceCat.meter.iconData),
      Text(text, style: const TextStyle(fontWeight: FontWeight.bold)),
    ],
  );
}

class MeterReadingInputBox extends StatelessWidget {
  const MeterReadingInputBox({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      border: Border.all(color: Theme.of(context).hintColor.withAlpha(130)),
      borderRadius: BorderRadius.circular(5),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    child: child,
  );
}
