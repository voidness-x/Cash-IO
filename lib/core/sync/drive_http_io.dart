import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Finds an existing file ID inside Google Drive's sandboxed `appDataFolder` scope.
Future<String?> _findAppDataFileId(HttpClient client, String accessToken, String filename) async {
  final q = Uri.encodeQueryComponent("name = '$filename' and 'appDataFolder' in parents and trashed = false");
  final uri = Uri.parse(
    'https://www.googleapis.com/drive/v3/files?spaces=appDataFolder&fields=files(id,name)&q=$q',
  );
  final req = await client.getUrl(uri);
  req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $accessToken');
  final res = await req.close();
  if (res.statusCode < 200 || res.statusCode >= 300) {
    throw HttpException('Google Drive list failed (${res.statusCode})', uri: uri);
  }
  final body = await utf8.decodeStream(res);
  final jsonMap = jsonDecode(body) as Map<String, dynamic>;
  final files = jsonMap['files'] as List<dynamic>? ?? const [];
  if (files.isEmpty) return null;
  return (files.first as Map<String, dynamic>)['id'] as String?;
}

/// Uploads or updates an encrypted vault blob inside Google Drive `appDataFolder`.
Future<void> driveUploadAppDataFile({
  required String accessToken,
  required String filename,
  required Uint8List encryptedBytes,
}) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  try {
    final existingId = await _findAppDataFileId(client, accessToken, filename);
    if (existingId != null) {
      final uri = Uri.parse(
        'https://www.googleapis.com/upload/drive/v3/files/$existingId?uploadType=media',
      );
      final req = await client.patchUrl(uri);
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $accessToken');
      req.headers.contentType = ContentType.binary;
      req.add(encryptedBytes);
      final res = await req.close();
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw HttpException('Google Drive update failed (${res.statusCode})', uri: uri);
      }
      await res.drain<void>();
    } else {
      const boundary = 'cashio_e2ee_boundary_v4';
      final metadata = jsonEncode({
        'name': filename,
        'parents': ['appDataFolder'],
      });
      final builder = BytesBuilder()
        ..add(utf8.encode('--$boundary\r\n'))
        ..add(utf8.encode('Content-Type: application/json; charset=UTF-8\r\n\r\n'))
        ..add(utf8.encode('$metadata\r\n'))
        ..add(utf8.encode('--$boundary\r\n'))
        ..add(utf8.encode('Content-Type: application/octet-stream\r\n\r\n'))
        ..add(encryptedBytes)
        ..add(utf8.encode('\r\n--$boundary--\r\n'));

      final uri = Uri.parse(
        'https://www.googleapis.com/upload/drive/v3/files?uploadType=multipart',
      );
      final req = await client.postUrl(uri);
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $accessToken');
      req.headers.set(
        HttpHeaders.contentTypeHeader,
        'multipart/related; boundary=$boundary',
      );
      req.add(builder.takeBytes());
      final res = await req.close();
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw HttpException('Google Drive upload failed (${res.statusCode})', uri: uri);
      }
      await res.drain<void>();
    }
  } finally {
    client.close(force: true);
  }
}

/// Downloads an encrypted vault blob from Google Drive `appDataFolder`, if present.
Future<Uint8List?> driveDownloadAppDataFile({
  required String accessToken,
  required String filename,
}) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  try {
    final existingId = await _findAppDataFileId(client, accessToken, filename);
    if (existingId == null) return null;
    final uri = Uri.parse('https://www.googleapis.com/drive/v3/files/$existingId?alt=media');
    final req = await client.getUrl(uri);
    req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $accessToken');
    final res = await req.close();
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw HttpException('Google Drive download failed (${res.statusCode})', uri: uri);
    }
    final bytesBuilder = BytesBuilder();
    await for (final chunk in res) {
      bytesBuilder.add(chunk);
    }
    return bytesBuilder.takeBytes();
  } finally {
    client.close(force: true);
  }
}
