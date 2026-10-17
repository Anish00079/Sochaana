import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';

import 'material_scan_native.dart'
    if (dart.library.js_interop) 'material_scan_web.dart'
    as platform;

class ScannedMaterial {
  const ScannedMaterial(this.name, this.text);
  final String name, text;
}

typedef MaterialScanner = Future<ScannedMaterial?> Function({
  required bool camera,
  required bool nepali,
});

Future<ScannedMaterial?> scanMaterial({
  required bool camera,
  required bool nepali,
}) async {
  String name;
  Uint8List bytes;
  if (camera) {
    final photo = await ImagePicker().pickImage(
      source: ImageSource.camera,
      maxWidth: 2400,
      maxHeight: 3200,
      imageQuality: 90,
    );
    if (photo == null) return null;
    if (await photo.length() > 10 * 1024 * 1024) {
      throw const FormatException('Choose a file smaller than 10 MB.');
    }
    name = photo.name;
    bytes = await photo.readAsBytes();
  } else {
    final selection = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg', 'webp', 'txt'],
      withData: true,
    );
    if (selection == null) return null;
    final file = selection.files.single;
    if (file.size > 10 * 1024 * 1024) {
      throw const FormatException('Choose a file smaller than 10 MB.');
    }
    if (file.bytes == null) {
      throw const FormatException(
        'This file could not be read. Please select it again.',
      );
    }
    name = file.name;
    bytes = file.bytes!;
  }
  if (bytes.isEmpty) {
    throw const FormatException('This file is empty. Choose another file.');
  }
  final extension = name.split('.').last.toLowerCase();
  if (!['pdf', 'png', 'jpg', 'jpeg', 'webp', 'txt'].contains(extension)) {
    throw const FormatException('Choose a PDF, TXT, JPG, PNG, or WebP file.');
  }
  final text =
      (extension == 'txt'
              ? utf8.decode(bytes)
              : await platform.readMaterial(bytes, extension, nepali: nepali))
          .trim();
  if (text.isEmpty) {
    throw const FormatException(
      'No readable text found. Try a sharper, well-lit photo with printed text.',
    );
  }
  if (text.length > 12000) {
    throw const FormatException(
      'This document contains too much text. Choose fewer pages (up to 12,000 characters).',
    );
  }
  return ScannedMaterial(name, text);
}
