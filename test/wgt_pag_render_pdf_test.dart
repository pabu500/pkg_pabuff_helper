@TestOn('browser')
library;

import 'dart:typed_data';

import 'package:buff_helper/pag_helper/model/mdl_pag_user.dart';
import 'package:buff_helper/pagrid_helper/ems_helper/billing_helper/wgt_pag_render_pdf.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
// The platform interface lets us test without opening a real print dialog.
// ignore: implementation_imports
import 'package:printing/src/interface.dart';

class _FakePrinting extends PrintingPlatform {
  bool canPrint = true;
  PdfPageFormat? printedFormat;
  Uint8List? printedBytes;

  @override
  Future<PrintingInfo> info() async =>
      PrintingInfo(canPrint: canPrint, canRaster: true);

  @override
  Stream<PdfRaster> raster(Uint8List document, List<int>? pages, double dpi) =>
      const Stream.empty();

  @override
  Future<bool> layoutPdf(
    Printer? printer,
    LayoutCallback onLayout,
    String name,
    PdfPageFormat format,
    bool dynamicLayout,
    bool usePrinterSettings,
    OutputType outputType,
    bool forceCustomPrintPaper,
  ) async {
    printedFormat = format;
    printedBytes = await onLayout(format);
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakePrinting printing;
  final bytes = Uint8List.fromList([1, 2, 3]);

  setUp(() {
    final original = PrintingPlatform.instance;
    printing = _FakePrinting();
    PrintingPlatform.instance = printing;
    addTearDown(() => PrintingPlatform.instance = original);
  });

  Future<void> pumpPreview(
    WidgetTester tester, {
    bool actionsAtTop = false,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: 320,
              child: SingleChildScrollView(
                child: WgtPagRenderPdf(
                  actionsAtTop: actionsAtTop,
                  loggedInUser: MdlPagUser(),
                  itemInfo: const {},
                  builder: (_, _, _) async => bytes,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('puts one Print and Download above the invoice preview', (
    tester,
  ) async {
    await pumpPreview(tester, actionsAtTop: true);

    final preview = find.byType(PdfPreview);
    final print = find.byTooltip('Print');
    final download = find.byTooltip('Download');
    expect(find.byIcon(Icons.print), findsOneWidget);
    expect(find.byIcon(Icons.cloud_download), findsOneWidget);
    expect(
      tester.getBottomLeft(print).dy,
      lessThanOrEqualTo(tester.getTopLeft(preview).dy),
    );
    expect(
      tester.getBottomLeft(download).dy,
      lessThanOrEqualTo(tester.getTopLeft(preview).dy),
    );

    await tester.tap(print);
    await tester.pump();
    expect(printing.printedFormat, PdfPageFormat.a4);
    expect(printing.printedBytes, bytes);
  });

  testWidgets('keeps Download when platform printing is unavailable', (
    tester,
  ) async {
    printing.canPrint = false;
    await pumpPreview(tester, actionsAtTop: true);

    expect(find.byIcon(Icons.print), findsNothing);
    expect(find.byTooltip('Download'), findsOneWidget);
  });

  testWidgets('keeps the default actions below the PDF content', (
    tester,
  ) async {
    await pumpPreview(tester);

    final content = find.byType(PdfPreviewCustom);
    final print = find.byIcon(Icons.print);
    final download = find.byIcon(Icons.cloud_download);
    expect(
      tester.getTopLeft(print).dy,
      greaterThan(tester.getTopLeft(content).dy),
    );
    expect(
      tester.getTopLeft(download).dy,
      greaterThan(tester.getTopLeft(content).dy),
    );
  });
}
