import 'dart:convert';
import 'dart:developer' as dev;
import 'dart:io';

import 'package:buff_helper/pag_helper/model/mdl_pag_user.dart';
import 'package:buff_helper/xt_ui/wdgt/xtWait.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'package:web/web.dart' as web;

class WgtPagRenderPdf extends StatefulWidget {
  const WgtPagRenderPdf({
    super.key,
    required this.loggedInUser,
    required this.itemInfo,
    // required this.invoice,
    required this.builder,
    this.actionsAtTop = false,
  });

  final MdlPagUser loggedInUser;

  /// Shows Print and Download above the PDF instead of in the preview footer.
  final bool actionsAtTop;
  // final Map<String, dynamic> billingInfo;
  final Map<String, dynamic> itemInfo;
  // final PagBill invoice;
  final Future<Uint8List> Function(
    MdlPagUser loggedInUser,
    PdfPageFormat pageFormat,
    Map<String, dynamic> itemInfo,
    // PagBill invoice,
  )
  builder;

  @override
  State<WgtPagRenderPdf> createState() => _WgtPagRenderPdfState();
}

class _WgtPagRenderPdfState extends State<WgtPagRenderPdf> {
  static const _fileName = 'bill';
  static const _pageFormat = PdfPageFormat.a4;
  late final _printingInfo = Printing.info();

  late final _bottomActions = <PdfPreviewAction>[
    PdfPreviewAction(
      icon: const Icon(Icons.cloud_download),
      onPressed: (_, build, format) => _savePdf(build, format),
    ),
  ];

  Future<void> _savePdf(LayoutCallback build, PdfPageFormat format) async {
    if (kIsWeb) {
      await generateAndSavePdfWeb(build, format, _fileName);
    } else {
      await generateAndSavePdfMobile(build, format, _fileName);
    }
  }

  Future<void> _printPdf(LayoutCallback build) async {
    try {
      if (await Printing.layoutPdf(onLayout: build, format: _pageFormat)) {
        dev.log('Printed');
      }
    } catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'printing',
          context: ErrorDescription('while printing a PDF'),
        ),
      );
    }
  }

  Widget _buildTopActions(BuildContext context, LayoutCallback build) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FutureBuilder<PrintingInfo>(
            future: _printingInfo,
            builder: (context, snapshot) {
              if (snapshot.data?.canPrint != true) {
                return const SizedBox.shrink();
              }
              return IconButton(
                tooltip: 'Print',
                icon: const Icon(Icons.print),
                onPressed: () => _printPdf(build),
              );
            },
          ),
          IconButton(
            tooltip: 'Download',
            icon: const Icon(Icons.cloud_download),
            onPressed: () => _savePdf(build, _pageFormat),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Future<Uint8List> buildPdf(PdfPageFormat format) =>
        widget.builder(widget.loggedInUser, format, widget.itemInfo);

    final preview = PdfPreview(
      maxPageWidth: 700,
      previewPageMargin: const EdgeInsets.all(3),
      allowSharing: false,
      canChangeOrientation: false,
      initialPageFormat: _pageFormat,
      canChangePageFormat: false,
      canDebug: kDebugMode,
      build: buildPdf,
      useActions: !widget.actionsAtTop,
      actions: widget.actionsAtTop ? null : _bottomActions,
      loadingWidget: xtWait(
        size: 34,
        color: Theme.of(context).colorScheme.primary,
      ),
      onPrinted: (_) => dev.log('Printed'),
    );

    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 1000),
      child: widget.actionsAtTop
          ? Column(
              children: [
                _buildTopActions(context, buildPdf),
                Expanded(child: preview),
              ],
            )
          : preview,
    );
  }
}

Future<void> generateAndSavePdfWeb(
  LayoutCallback build,
  PdfPageFormat pageFormat,
  String fileName,
) async {
  final bytes = await build(pageFormat);
  List<int> fileInts = List.from(bytes);
  final base64String = base64.encode(fileInts);

  web.HTMLAnchorElement()
    ..href = 'data:application/pdf;base64,$base64String'
    ..download = '$fileName.pdf'
    ..click();
}

Future<void> generateAndSavePdfMobile(
  LayoutCallback build,
  PdfPageFormat pageFormat,
  String fileName,
) async {
  final bytes = await build(pageFormat);

  final file = File('$fileName.pdf');
  await file.writeAsBytes(bytes);
}
