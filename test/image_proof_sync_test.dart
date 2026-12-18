import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:fieldops/services/supabase_service.dart';
import 'package:fieldops/services/sync_service.dart';

void main() {
  group('SupabaseService image proof helpers', () {
    test('detects sb://APG_image_proofs/ references and extracts object path', () {
      const validRef = 'sb://APG_image_proofs/user-1/obs_12345.jpg';
      expect(SupabaseService.isImageProofRef(validRef), isTrue);
      expect(
        SupabaseService.extractImageProofObjectPath(validRef),
        'user-1/obs_12345.jpg',
      );

      expect(SupabaseService.isImageProofRef('/local/path/photo.jpg'), isFalse);
      expect(SupabaseService.extractImageProofObjectPath('https://x.com/a.jpg'), isNull);
    });

    test('validates allowed MIME types for APG_image_proofs', () {
      expect(SupabaseService.mimeTypeForImageFileName('a.jpg'), 'image/jpeg');
      expect(SupabaseService.mimeTypeForImageFileName('a.JPEG'), 'image/jpeg');
      expect(SupabaseService.mimeTypeForImageFileName('a.png'), 'image/png');
      expect(SupabaseService.mimeTypeForImageFileName('a.pdf'), isNull);
    });

    test('normalizes localhost:8000 signed URLs to supabaseUrl host', () {
      const raw =
          'http://localhost:8000/storage/v1/object/sign/APG_image_proofs/u/a.jpg?token=abc';
      expect(
        SupabaseService.normalizeStorageUrl(
          raw,
          baseUrl: 'https://adityaprabha.com',
        ),
        'https://adityaprabha.com/storage/v1/object/sign/APG_image_proofs/u/a.jpg?token=abc',
      );
    });
  });

  group('SyncService.uploadLocalImagesInPayload', () {
    test('replaces local image file paths with sb://APG_image_proofs/ refs recursively', () async {
      final tempDir = await Directory.systemTemp.createTemp('apg_img_test_');
      final tempFile = File('${tempDir.path}/proof.jpg');
      await tempFile.writeAsBytes(Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]));

      try {
        final payload = <String, dynamic>{
          'id': 'survey-1',
          'responses': {
            'Z-ENUMERATOR-OBSERVATION': {
              'photo_ref': tempFile.path,
              'remarks': 'All good',
            },
            'E-LIVESTOCK-MANAGEMENT': {
              'disease_records': [
                {'photo_ref': tempFile.path},
                {'photo_ref': 'sb://APG_image_proofs/already_uploaded.jpg'},
              ],
            },
            'non_image': 'hello.txt',
          },
        };

        var uploadCount = 0;
        await SyncService.instance.uploadLocalImagesInPayload(
          payload,
          uploader: (bytes, fileName, folder) async {
            uploadCount++;
            return 'sb://APG_image_proofs/uid/${folder}_$fileName';
          },
        );

        expect(uploadCount, 2);
        final obs =
            (payload['responses'] as Map)['Z-ENUMERATOR-OBSERVATION'] as Map;
        expect(obs['photo_ref'], 'sb://APG_image_proofs/uid/photo_ref_proof.jpg');
        expect(obs['remarks'], 'All good');

        final livestock =
            (payload['responses'] as Map)['E-LIVESTOCK-MANAGEMENT'] as Map;
        final records = livestock['disease_records'] as List;
        expect(
          (records[0] as Map)['photo_ref'],
          'sb://APG_image_proofs/uid/photo_ref_proof.jpg',
        );
        expect(
          (records[1] as Map)['photo_ref'],
          'sb://APG_image_proofs/already_uploaded.jpg',
        );
      } finally {
        await tempDir.delete(recursive: true);
      }
    });
  });
}
