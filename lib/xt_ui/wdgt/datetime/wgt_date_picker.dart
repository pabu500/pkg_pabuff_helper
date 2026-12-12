import 'package:buff_helper/pkg_buff_helper.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

class WgtDatePicker extends StatefulWidget {
  const WgtDatePicker({
    super.key,
    required this.timeZone,
    this.prefix, //= const Icon(Icons.arrow_right),
    this.suffix, // = const Icon(Icons.arrow_drop_down),
    this.defaultFirstDate,
    this.defaultLastDate,
    this.onDateChanged,
    this.onDateCleared,
    this.label,
    this.initialDate,
    this.enabled = true,
    this.labelFontSize,
    this.iconSize = 30,
    this.boarderColor,
  });

  final int timeZone;
  final Icon? prefix;
  final Icon? suffix;
  final double? labelFontSize;
  final DateTime? defaultFirstDate;
  final DateTime? defaultLastDate;
  final Function(DateTime)? onDateChanged;
  final Function()? onDateCleared;
  final String? label;
  final DateTime? initialDate;
  final bool enabled;
  final double iconSize;
  final Color? boarderColor;

  @override
  State<WgtDatePicker> createState() => _WgtDatePickerState();
}

class _WgtDatePickerState extends State<WgtDatePicker> {
  // final sDateFormate = "dd/MM/yyyy";
  // DateTime selectedDate = DateTime.now();
  // String date = DateFormat("dd/MM/yyyy").format(DateTime.now());

  String _selectedDateText = 'Select date';
  DateTime? _selectedDateTime;

  Future<void> _selectDate(BuildContext context) async {
    final theme = Theme.of(context);
    final actionStyle = TextButton.styleFrom(
      foregroundColor: theme.colorScheme.onSurface,
    );
    final DateTime? d = await showDatePicker(
      context: context,
      locale: const Locale('en', 'GB'),
      builder: (context, child) => Theme(
        data: theme.copyWith(
          datePickerTheme: theme.datePickerTheme.copyWith(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(5),
            ),
            cancelButtonStyle: actionStyle,
            confirmButtonStyle: actionStyle,
          ),
        ),
        child: child!,
      ),
      initialDate:
          widget.initialDate, //?? getTargetLocalDatetimeNow(widget.timeZone),
      // fieldHintText: sDateFormate,
      firstDate: widget.defaultFirstDate ?? DateTime(2020),
      lastDate: widget.defaultLastDate ??
          DateTime.now().add(const Duration(days: 60)),
    );
    if (d != null) {
      setState(() {
        // _selectedDate = DateFormat(sDateFormate).format(d);
        _selectedDateText = DateFormat.yMMMd().format(d);
        _selectedDateTime = d;
      });
      widget.onDateChanged?.call(d);
    }
  }

  @override
  void initState() {
    super.initState();
    _selectedDateText = widget.label ?? 'Select date';
    if (widget.initialDate != null) {
      _selectedDateText = DateFormat.yMMMd().format(widget.initialDate!);
      _selectedDateTime = widget.initialDate;
    }
  }

  @override
  Widget build(BuildContext context) {
    Color boarderColor = widget.boarderColor ?? Theme.of(context).hintColor;
    return SizedBox(
      // width: 80,
      child: Container(
        decoration: panelBoxDecor(boarderColor),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: <Widget>[
              widget.prefix ?? Container(),
              InkWell(
                onTap: widget.enabled
                    ? () {
                        _selectDate(context);
                      }
                    : null,
                child: Text(_selectedDateText,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: widget.labelFontSize ?? 18,
                      color: _selectedDateTime == null
                          ? widget.enabled
                              ? Theme.of(context).hintColor
                              : Theme.of(context).hintColor.withAlpha(120)
                          : widget.enabled
                              ? null
                              : Theme.of(context).hintColor.withAlpha(120),
                    )),
              ),
              _selectedDateTime == null
                  ? Container()
                  : InkWell(
                      onTap: widget.enabled
                          ? () {
                              setState(() {
                                _selectedDateText =
                                    widget.label ?? 'Select date';
                                _selectedDateTime = null;
                              });
                              widget.onDateCleared?.call();
                            }
                          : null,
                      child: Icon(Icons.close,
                          size: widget.iconSize,
                          color: Theme.of(context).hintColor.withAlpha(120)),
                    ),
              InkWell(
                onTap: widget.enabled
                    ? () {
                        _selectDate(context);
                      }
                    : null,
                child: Icon(Icons.calendar_today,
                    size: widget.iconSize,
                    color: Theme.of(context).colorScheme.primary),
              ),
              widget.suffix ?? Container(),
            ],
          ),
        ),
      ),
    );
  }
}
