import 'dart:convert';

import 'package:crypto/crypto.dart' as crypto;

class StoragePathHasher {
  static String hash(String value) {
    final normalizedValue = value.trim();
    if (normalizedValue.isEmpty) {
      throw ArgumentError('Storage path hash value cannot be empty.');
    }

    return crypto.md5.convert(utf8.encode(normalizedValue)).toString();
  }
}
