import 'dart:typed_data';

Future<void> driveUploadAppDataFile({
  required String accessToken,
  required String filename,
  required Uint8List encryptedBytes,
}) async {
  throw UnsupportedError(
    'Direct Google Drive REST upload requires an OAuth client configured for this platform.',
  );
}

Future<Uint8List?> driveDownloadAppDataFile({
  required String accessToken,
  required String filename,
}) async {
  return null;
}
