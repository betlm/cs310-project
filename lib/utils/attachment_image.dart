import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';

/// Turns the bytes of a picked photo into text that can be saved in Firestore
/// ("data:image/jpeg;base64,..."), so the photo shows on every device.
String attachmentDataUrl(Uint8List bytes, String fileName) {
  final isPng = fileName.toLowerCase().endsWith('.png');
  final mime = isPng ? 'image/png' : 'image/jpeg';
  return 'data:$mime;base64,${base64Encode(bytes)}';
}

/// Picture for a saved attachment.
/// New records hold the picture itself ("data:..."); records saved before
/// this change hold a file path on that phone, so both are supported.
ImageProvider attachmentImage(String value) {
  if (value.startsWith('data:')) {
    return MemoryImage(base64Decode(value.substring(value.indexOf(',') + 1)));
  }
  return FileImage(File(value));
}
