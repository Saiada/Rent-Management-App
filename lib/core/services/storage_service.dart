import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Maximum byte size allowed per Firestore document image payload (~750 KB,
/// staying safely under Cloud Firestore's 1 MiB document limit).
const int kMaxFirestoreMediaBytes = 750 * 1024;

enum MediaCategory { nidFront, nidBack, paymentProof, propertyPhoto, userAvatar }

abstract class MediaStorageService {
  Future<String> uploadBytes({
    required MediaCategory category,
    required String docId,
    required Uint8List bytes,
    required Map<String, dynamic> metadata,
  });

  Future<Uint8List?> fetchBytes({
    required MediaCategory category,
    required String docId,
  });
}

/// Zero-card Spark-plan media storage implementation storing compressed image
/// [Blob]s inside dedicated access-controlled Cloud Firestore collections.
class FirestoreBlobMediaStorageService implements MediaStorageService {
  final FirebaseFirestore _firestore;

  FirestoreBlobMediaStorageService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  String _collectionFor(MediaCategory category) {
    switch (category) {
      case MediaCategory.nidFront:
      case MediaCategory.nidBack:
        return 'nid_documents';
      case MediaCategory.paymentProof:
        return 'payment_proofs';
      case MediaCategory.propertyPhoto:
        return 'property_photos';
      case MediaCategory.userAvatar:
        return 'user_avatars';
    }
  }

  @override
  Future<String> uploadBytes({
    required MediaCategory category,
    required String docId,
    required Uint8List bytes,
    required Map<String, dynamic> metadata,
  }) async {
    if (bytes.lengthInBytes > kMaxFirestoreMediaBytes) {
      throw Exception(
        'Image exceeds 750 KB after compression. Please select a smaller image.',
      );
    }

    final col = _collectionFor(category);
    if (category == MediaCategory.nidFront || category == MediaCategory.nidBack) {
      final field =
          category == MediaCategory.nidFront ? 'frontBlob' : 'backBlob';
      await _firestore.collection(col).doc(docId).set({
        ...metadata,
        field: Blob(bytes),
        'updatedAtMillis': DateTime.now().millisecondsSinceEpoch,
      }, SetOptions(merge: true));
      return docId;
    }

    await _firestore.collection(col).doc(docId).set({
      ...metadata,
      'imageBlob': Blob(bytes),
      'updatedAtMillis': DateTime.now().millisecondsSinceEpoch,
    });
    return docId;
  }

  @override
  Future<Uint8List?> fetchBytes({
    required MediaCategory category,
    required String docId,
  }) async {
    final snap = await _firestore
        .collection(_collectionFor(category))
        .doc(docId)
        .get();
    if (!snap.exists) return null;
    final data = snap.data();
    if (data == null) return null;

    final field = switch (category) {
      MediaCategory.nidFront => 'frontBlob',
      MediaCategory.nidBack => 'backBlob',
      _ => 'imageBlob',
    };
    final raw = data[field];
    if (raw is Blob) return raw.bytes;
    return null;
  }
}

final mediaStorageServiceProvider = Provider<MediaStorageService>((ref) {
  return FirestoreBlobMediaStorageService();
});
