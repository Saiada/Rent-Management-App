import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

class ParsedNidData {
  final String? nidNumber;
  final String? fullName;
  final String? fatherName;
  final DateTime? dateOfBirth;
  final String rawText;

  const ParsedNidData({
    this.nidNumber,
    this.fullName,
    this.fatherName,
    this.dateOfBirth,
    required this.rawText,
  });
}

class CapturedNidImage {
  final String path;
  final Uint8List bytes;
  final ParsedNidData? parsed;

  const CapturedNidImage({
    required this.path,
    required this.bytes,
    this.parsed,
  });
}

/// Pure Dart parser for Bangladesh NID OCR text.
/// Supports 10-digit Smart Card, 13-digit, and 17-digit NIDs (with or without
/// spaces between digit groups), plus optional Name and Date of Birth extraction.
ParsedNidData parseBdNidFromOcrText(String rawText) {
  final normalized = rawText.replaceAll('\r', '\n');
  final lines = normalized
      .split('\n')
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .toList();

  String? nidNumber;
  // Match digit runs possibly separated by single spaces (e.g. "552 341 9876")
  final candidateMatches = RegExp(r'\b(?:\d[\d ]{8,22}\d)\b').allMatches(normalized);
  final candidates = <String>[];
  for (final m in candidateMatches) {
    final digits = m.group(0)!.replaceAll(RegExp(r'\s+'), '');
    if (digits.length == 17 || digits.length == 13 || digits.length == 10) {
      candidates.add(digits);
    }
  }
  if (candidates.isNotEmpty) {
    candidates.sort((a, b) => b.length.compareTo(a.length));
    nidNumber = candidates.first;
  }

  String? fullName;
  String? fatherName;
  for (int i = 0; i < lines.length; i++) {
    final line = lines[i];
    final lower = line.toLowerCase();

    if (fullName == null && lower.contains('name') && !lower.contains('father') && !lower.contains('mother')) {
      final afterColon = line.split(':').length > 1
          ? line.split(':').sublist(1).join(':').trim()
          : '';
      if (afterColon.length >= 3) {
        fullName = afterColon;
      } else if (i + 1 < lines.length && lines[i + 1].length >= 3) {
        fullName = lines[i + 1];
      }
    }

    if (fatherName == null && lower.contains('father')) {
      final afterColon = line.split(':').length > 1
          ? line.split(':').sublist(1).join(':').trim()
          : '';
      if (afterColon.length >= 3) {
        fatherName = afterColon;
      } else if (i + 1 < lines.length && lines[i + 1].length >= 3) {
        fatherName = lines[i + 1];
      }
    }
  }

  DateTime? dob;
  final monthMap = const {
    'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6,
    'jul': 7, 'aug': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12,
  };
  final textDateMatch = RegExp(
    r'\b(\d{1,2})\s+(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*[\s,]+(\d{4})\b',
    caseSensitive: false,
  ).firstMatch(normalized);
  if (textDateMatch != null) {
    final d = int.tryParse(textDateMatch.group(1)!);
    final mKey = textDateMatch.group(2)!.substring(0, 3).toLowerCase();
    final y = int.tryParse(textDateMatch.group(3)!);
    final m = monthMap[mKey];
    if (d != null && m != null && y != null && y >= 1920 && y <= DateTime.now().year) {
      dob = DateTime(y, m, d);
    }
  } else {
    final slashMatch =
        RegExp(r'\b(\d{1,2})[/-](\d{1,2})[/-](\d{4})\b').firstMatch(normalized);
    if (slashMatch != null) {
      final d = int.tryParse(slashMatch.group(1)!);
      final m = int.tryParse(slashMatch.group(2)!);
      final y = int.tryParse(slashMatch.group(3)!);
      if (d != null &&
          m != null &&
          y != null &&
          m >= 1 &&
          m <= 12 &&
          d >= 1 &&
          d <= 31 &&
          y >= 1920 &&
          y <= DateTime.now().year) {
        dob = DateTime(y, m, d);
      }
    }
  }

  return ParsedNidData(
    nidNumber: nidNumber,
    fullName: fullName,
    fatherName: fatherName,
    dateOfBirth: dob,
    rawText: rawText,
  );
}

class NidOcrService {
  final ImagePicker _picker;

  NidOcrService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  /// Captures an NID image from [source] compressed for Firestore Blob limits
  /// and optionally runs Google ML Kit on-device text recognition when [runOcr]
  /// is true. OCR failure falls back gracefully so manual entry still works.
  Future<CapturedNidImage?> captureAndExtract({
    required ImageSource source,
    bool runOcr = true,
  }) async {
    final file = await _picker.pickImage(
      source: source,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 70,
    );
    if (file == null) return null;

    final bytes = await file.readAsBytes();
    if (!runOcr) {
      return CapturedNidImage(path: file.path, bytes: bytes);
    }

    ParsedNidData? parsed;
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final inputImage = InputImage.fromFilePath(file.path);
      final recognized = await recognizer.processImage(inputImage);
      parsed = parseBdNidFromOcrText(recognized.text);
    } catch (_) {
      // On unsupported platforms (e.g. Web) or unreadable image, fall back to manual input.
      parsed = null;
    } finally {
      await recognizer.close();
    }

    return CapturedNidImage(path: file.path, bytes: bytes, parsed: parsed);
  }
}

final nidOcrServiceProvider = Provider<NidOcrService>((ref) => NidOcrService());
