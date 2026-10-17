import 'dart:io';
import 'dart:typed_data';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfx/pdfx.dart';

Future<String> readMaterial(
  Uint8List bytes,
  String extension, {
  required bool nepali,
}) async {
  if (!Platform.isAndroid && !Platform.isIOS) {
    throw const FormatException(
      'Photo scanning is available on Android and in the browser. You can also import a TXT file.',
    );
  }
  final recognizer = TextRecognizer(
    script: nepali
        ? TextRecognitionScript.devanagiri
        : TextRecognitionScript.latin,
  );
  // createTemp creates a child of an existing directory; pass the scan name
  // as its prefix rather than using a nonexistent directory as the parent.
  final directory = await (await getTemporaryDirectory()).createTemp(
    'quiz-scan-',
  );
  PdfDocument? document;
  Future<String> recognize(Uint8List image, String suffix) async {
    final file = File('${directory.path}/page.$suffix');
    await file.writeAsBytes(image, flush: true);
    return (await recognizer.processImage(InputImage.fromFilePath(file.path)))
        .text;
  }

  try {
    if (extension != 'pdf') return await recognize(bytes, extension);
    document = await PdfDocument.openData(bytes);
    if (document.pagesCount > 10) {
      throw const FormatException('Choose a PDF with no more than 10 pages.');
    }
    final text = StringBuffer();
    for (var index = 1; index <= document.pagesCount; index++) {
      final page = await document.getPage(index);
      try {
        final scale =
            2000 / (page.width > page.height ? page.width : page.height);
        final image = await page.render(
          width: page.width * scale,
          height: page.height * scale,
          format: PdfPageImageFormat.png,
          backgroundColor: '#FFFFFF',
        );
        if (image == null) {
          throw const FormatException(
            'A PDF page could not be read. Try another document.',
          );
        }
        text.writeln(await recognize(image.bytes, 'png'));
        if (text.length > 12000) {
          throw const FormatException(
            'Choose fewer pages (up to 12,000 characters).',
          );
        }
      } finally {
        await page.close();
      }
    }
    return text.toString();
  } finally {
    await document?.close();
    await recognizer.close();
    // Only the unique directory created above is removed.
    await directory.delete(recursive: true);
  }
}
