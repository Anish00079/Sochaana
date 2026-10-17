import 'dart:js_interop';
import 'dart:typed_data';

@JS('quizMaterialScan')
external JSPromise<JSString> _scan(
  JSUint8Array bytes,
  JSString extension,
  JSBoolean nepali,
);

Future<String> readMaterial(
  Uint8List bytes,
  String extension, {
  required bool nepali,
}) async {
  try {
    return (await _scan(bytes.toJS, extension.toJS, nepali.toJS).toDart).toDart;
  } catch (_) {
    throw const FormatException(
      'Could not scan this file. Check your connection, use a clear photo or an unlocked PDF of up to 10 pages, and try again.',
    );
  }
}
