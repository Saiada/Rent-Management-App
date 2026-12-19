import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// NEW UPDATE (Mini Phase 3.2 - Spark Free Plan Private Firestore Blob Media Storage)
const int kMaxFirestoreBlobBytes = 750 * 1024;

enum RentleyMediaCollection {
  propertyPhotos('property_photos'),
  nidDocuments('nid_documents'),
  paymentProofs('payment_proofs'),
  userAvatars('user_avatars');

  final String collectionName;
  const RentleyMediaCollection(this.collectionName);
}

class FirestoreBlobStorageService {
  final FirebaseFirestore? _firestoreOverride;

  FirestoreBlobStorageService({FirebaseFirestore? firestore})
      : _firestoreOverride = firestore;

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  static String? validateBytes(Uint8List bytes) {
    if (bytes.isEmpty) {
      return 'Media payload cannot be empty.';
    }
    if (bytes.length > kMaxFirestoreBlobBytes) {
      final kb = (bytes.length / 1024).toStringAsFixed(0);
      return 'Image size ($kb KB) exceeds the 750 KB Spark-plan Firestore limit. Compress before uploading.';
    }
    return null;
  }

  Future<String> uploadBlob({
    required RentleyMediaCollection collection,
    required String documentId,
    required Uint8List bytes,
    required String ownerUid,
    String contentType = 'image/jpeg',
    Map<String, dynamic> metadata = const {},
  }) async {
    final err = validateBytes(bytes);
    if (err != null) throw Exception(err);

    await _firestore
        .collection(collection.collectionName)
        .doc(documentId)
        .set({
      'ownerUid': ownerUid,
      'contentType': contentType,
      'byteLength': bytes.length,
      'data': Blob(bytes),
      'metadata': metadata,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    return documentId;
  }

  Future<Uint8List?> downloadBlob({
    required RentleyMediaCollection collection,
    required String documentId,
  }) async {
    final snap = await _firestore
        .collection(collection.collectionName)
        .doc(documentId)
        .get();
    final raw = snap.data()?['data'];
    if (raw is Blob) return raw.bytes;
    if (raw is Uint8List) return raw;
    if (raw is List<int>) return Uint8List.fromList(raw);
    return null;
  }

  Future<void> deleteBlob({
    required RentleyMediaCollection collection,
    required String documentId,
  }) async {
    await _firestore
        .collection(collection.collectionName)
        .doc(documentId)
        .delete();
  }
}

final firestoreBlobStorageProvider = Provider<FirestoreBlobStorageService>(
  (ref) => FirestoreBlobStorageService(),
);
