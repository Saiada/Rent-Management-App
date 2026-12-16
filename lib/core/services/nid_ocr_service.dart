import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

import 'runtime_env.dart';

// NEW UPDATE (Mini Phase 4.1 - On-Device NID OCR Service)
class NidFrontScanResult {
  final String nidNumber;
  final String fullName;
  final String fatherName;
  final DateTime? dateOfBirth;
  final String imagePath;
  final bool fromRealOcr;

  const NidFrontScanResult({
    required this.nidNumber,
    required this.fullName,
    required this.fatherName,
    required this.dateOfBirth,
    required this.imagePath,
    required this.fromRealOcr,
  });
}

class NidBackScanResult {
  final String address;
  final String imagePath;
  final bool fromRealOcr;

  const NidBackScanResult({
    required this.address,
    required this.imagePath,
    required this.fromRealOcr,
  });
}

class NidOcrService {
  final ImagePicker _picker;

  NidOcrService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  static final RegExp _nidDigitsRegex = RegExp(r'\b(\d{17}|\d{13}|\d{10})\b');
  static final RegExp _dobNumericRegex =
      RegExp(r'\b(\d{1,2})\s+([A-Za-z]{3,9})\s+(\d{4})\b');
  static final RegExp _dobSlashRegex =
      RegExp(r'\b(\d{1,2})[/-](\d{1,2})[/-](\d{4})\b');

  static const Map<String, int> _months = {
    'jan': 1,
    'january': 1,
    'feb': 2,
    'february': 2,
    'mar': 3,
    'march': 3,
    'apr': 4,
    'april': 4,
    'may': 5,
    'jun': 6,
    'june': 6,
    'jul': 7,
    'july': 7,
    'aug': 8,
    'august': 8,
    'sep': 9,
    'sept': 9,
    'september': 9,
    'oct': 10,
    'october': 10,
    'nov': 11,
    'november': 11,
    'dec': 12,
    'december': 12,
  };

  /// Extracts NID number (10, 13, or 17 digits), Full Name, Father's Name,
  /// and Date of Birth from recognized Bangladesh NID front-side OCR text.
  static NidFrontScanResult parseFrontText(
    String rawText, {
    String imagePath = 'nid_front_local.jpg',
    bool fromRealOcr = true,
  }) {
    final normalized = rawText.replaceAll('\r', '\n');
    final lines = normalized
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    // Remove spaces/hyphens inside candidate ID numbers like "199 226 9584..."
    final compactDigits = normalized.replaceAll(RegExp(r'(?<=\d)\s+(?=\d)'), '');
    final nidMatch = _nidDigitsRegex.firstMatch(compactDigits) ??
        _nidDigitsRegex.firstMatch(normalized);
    final nidNumber = nidMatch?.group(1) ?? '';

    String fullName = '';
    String fatherName = '';
    DateTime? dob;

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final lower = line.toLowerCase();

      if (fullName.isEmpty &&
          (lower.startsWith('name:') ||
              lower == 'name' ||
              lower.contains('full name'))) {
        final afterColon = _afterColon(line);
        if (afterColon.isNotEmpty) {
          fullName = afterColon;
        } else if (i + 1 < lines.length) {
          fullName = lines[i + 1];
        }
      }

      if (fatherName.isEmpty &&
          (lower.contains("father's name") ||
              lower.contains('father name') ||
              lower.startsWith('father:'))) {
        final afterColon = _afterColon(line);
        if (afterColon.isNotEmpty) {
          fatherName = afterColon;
        } else if (i + 1 < lines.length) {
          fatherName = lines[i + 1];
        }
      }

      if (dob == null) {
        final mText = _dobNumericRegex.firstMatch(line);
        if (mText != null) {
          final day = int.tryParse(mText.group(1)!);
          final month = _months[mText.group(2)!.toLowerCase()];
          final year = int.tryParse(mText.group(3)!);
          if (day != null && month != null && year != null) {
            dob = DateTime(year, month, day);
          }
        } else {
          final mSlash = _dobSlashRegex.firstMatch(line);
          if (mSlash != null) {
            final day = int.tryParse(mSlash.group(1)!);
            final month = int.tryParse(mSlash.group(2)!);
            final year = int.tryParse(mSlash.group(3)!);
            if (day != null &&
                month != null &&
                year != null &&
                month >= 1 &&
                month <= 12 &&
                day >= 1 &&
                day <= 31) {
              dob = DateTime(year, month, day);
            }
          }
        }
      }
    }

    return NidFrontScanResult(
      nidNumber: nidNumber,
      fullName: fullName,
      fatherName: fatherName,
      dateOfBirth: dob,
      imagePath: imagePath,
      fromRealOcr: fromRealOcr,
    );
  }

  /// Extracts Present Address from recognized Bangladesh NID back-side OCR text.
  static NidBackScanResult parseBackText(
    String rawText, {
    String imagePath = 'nid_back_local.jpg',
    bool fromRealOcr = true,
  }) {
    final normalized = rawText.replaceAll('\r', '\n');
    final lines = normalized
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final addressLines = <String>[];
    var collecting = false;
    for (final line in lines) {
      final lower = line.toLowerCase();
      if (lower.contains('address') ||
          lower.contains('road') ||
          lower.contains('house') ||
          lower.contains('dhaka')) {
        collecting = true;
        final afterColon = _afterColon(line);
        addressLines.add(afterColon.isNotEmpty ? afterColon : line);
        continue;
      }
      if (collecting) {
        if (lower.contains('blood group') ||
            lower.contains('issue date') ||
            lower.contains('place of birth')) {
          break;
        }
        addressLines.add(line);
        if (addressLines.length >= 2) break;
      }
    }

    final address = addressLines.isNotEmpty
        ? addressLines.join(', ')
        : (lines.isNotEmpty ? lines.take(2).join(', ') : '');

    return NidBackScanResult(
      address: address,
      imagePath: imagePath,
      fromRealOcr: fromRealOcr,
    );
  }

  static String _afterColon(String line) {
    final idx = line.indexOf(':');
    if (idx < 0 || idx + 1 >= line.length) return '';
    return line.substring(idx + 1).trim();
  }

  Future<NidFrontScanResult?> scanFront({required bool fromCamera}) async {
    if (kIsWeb || isFlutterTest) {
      return _demoFrontFallback();
    }
    try {
      final file = await _picker.pickImage(
        source: fromCamera ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 85,
      );
      if (file == null) return null;

      final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
      try {
        final inputImage = InputImage.fromFilePath(file.path);
        final recognized = await recognizer.processImage(inputImage);
        final parsed = parseFrontText(
          recognized.text,
          imagePath: file.path,
          fromRealOcr: true,
        );
        // UPDATED SECTION (Feedback #5 - Never substitute fake demo NID/name on real photos)
        return parsed;
      } finally {
        await recognizer.close();
      }
    } on MissingPluginException {
      return _demoFrontFallback();
    } on UnimplementedError {
      return _demoFrontFallback();
    } on PlatformException {
      return _demoFrontFallback();
    } on Error {
      return _demoFrontFallback();
    }
  }

  Future<NidBackScanResult?> scanBack({required bool fromCamera}) async {
    if (kIsWeb || isFlutterTest) {
      return _demoBackFallback();
    }
    try {
      final file = await _picker.pickImage(
        source: fromCamera ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 85,
      );
      if (file == null) return null;

      final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
      try {
        final inputImage = InputImage.fromFilePath(file.path);
        final recognized = await recognizer.processImage(inputImage);
        final parsed = parseBackText(
          recognized.text,
          imagePath: file.path,
          fromRealOcr: true,
        );
        // UPDATED SECTION (Feedback #5 - Never substitute fake demo address on real photos)
        return parsed;
      } finally {
        await recognizer.close();
      }
    } on MissingPluginException {
      return _demoBackFallback();
    } on UnimplementedError {
      return _demoBackFallback();
    } on PlatformException {
      return _demoBackFallback();
    } on Error {
      return _demoBackFallback();
    }
  }

  NidFrontScanResult _demoFrontFallback() => NidFrontScanResult(
        nidNumber: '19922695847000182',
        fullName: 'KAMRUL HASSAN',
        fatherName: 'Late Mahbubul Hassan',
        dateOfBirth: DateTime(1992, 10, 14),
        imagePath: 'nid_front_local.jpg',
        fromRealOcr: false,
      );

  NidBackScanResult _demoBackFallback() => const NidBackScanResult(
        address: 'House 22, Road 11, Banani, Dhaka 1213',
        imagePath: 'nid_back_local.jpg',
        fromRealOcr: false,
      );
}

final nidOcrServiceProvider = Provider<NidOcrService>((ref) => NidOcrService());
