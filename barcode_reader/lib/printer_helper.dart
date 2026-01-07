import 'dart:ffi';
import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

class PrinterHelper {
  /// 🔹 Imprimir texto plano
  static bool printText(String printerName, String text) {
    final hPrinter = calloc<HANDLE>();
    final pPrinterName = printerName.toNativeUtf16();

    final printerDefaults = calloc<PRINTER_DEFAULTS>()
      ..ref.DesiredAccess = PRINTER_ALL_ACCESS;

    final opened = OpenPrinter(pPrinterName, hPrinter, printerDefaults);
    if (opened == 0) {
      print('❌ Error al abrir la impresora');
      calloc.free(pPrinterName);
      calloc.free(printerDefaults);
      calloc.free(hPrinter);
      return false;
    }

    final h = hPrinter.value;

    final docInfo = calloc<DOC_INFO_1>()
      ..ref.pDocName = 'Flutter Print'.toNativeUtf16()
      ..ref.pOutputFile = nullptr
      ..ref.pDatatype = 'RAW'.toNativeUtf16();

    StartDocPrinter(h, 1, docInfo);
    StartPagePrinter(h);

    final lpData = text.toNativeUtf8();
    final dwCount = text.length;
    final written = calloc<Uint32>();

    final result = WritePrinter(h, lpData.cast<Void>(), dwCount, written);

    EndPagePrinter(h);
    EndDocPrinter(h);
    ClosePrinter(h);

    calloc.free(lpData);
    calloc.free(docInfo.ref.pDocName);
    calloc.free(docInfo.ref.pDatatype);
    calloc.free(docInfo);
    calloc.free(printerDefaults);
    calloc.free(pPrinterName);
    calloc.free(hPrinter);

    if (result == 0 || written.value == 0) {
      print('❌ Falló la impresión de texto');
      return false;
    }

    print('✅ Texto enviado a la impresora: $text');
    return true;
  }

  /// 🔹 Imprimir bytes (para ESC/POS)
  static bool printBytes(String printerName, List<int> bytes) {
    final hPrinter = calloc<HANDLE>();
    final pPrinterName = printerName.toNativeUtf16();

    final printerDefaults = calloc<PRINTER_DEFAULTS>()
      ..ref.DesiredAccess = PRINTER_ALL_ACCESS;

    final opened = OpenPrinter(pPrinterName, hPrinter, printerDefaults);
    if (opened == 0) {
      print('❌ Error al abrir la impresora');
      calloc.free(pPrinterName);
      calloc.free(printerDefaults);
      calloc.free(hPrinter);
      return false;
    }

    final h = hPrinter.value;

    final docInfo = calloc<DOC_INFO_1>()
      ..ref.pDocName = 'Flutter Raw Print'.toNativeUtf16()
      ..ref.pOutputFile = nullptr
      ..ref.pDatatype = 'RAW'.toNativeUtf16();

    StartDocPrinter(h, 1, docInfo);
    StartPagePrinter(h);

    final lpData = calloc<Uint8>(bytes.length);
    for (int i = 0; i < bytes.length; i++) {
      lpData[i] = bytes[i];
    }
    final written = calloc<Uint32>();

    final result = WritePrinter(h, lpData.cast<Void>(), bytes.length, written);

    EndPagePrinter(h);
    EndDocPrinter(h);
    ClosePrinter(h);

    calloc.free(lpData);
    calloc.free(docInfo.ref.pDocName);
    calloc.free(docInfo.ref.pDatatype);
    calloc.free(docInfo);
    calloc.free(printerDefaults);
    calloc.free(pPrinterName);
    calloc.free(hPrinter);

    if (result == 0 || written.value == 0) {
      print('❌ Falló la impresión de bytes');
      return false;
    }

    print('✅ Bytes enviados a la impresora (${written.value} bytes)');
    return true;
  }
}
