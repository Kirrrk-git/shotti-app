import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shotti_app/features/recreations/data/cloudinary_media_storage_service.dart';

class FakeCloudinaryHttpClient extends http.BaseClient {
  FakeCloudinaryHttpClient({
    this.statusCode = 200,
    this.responseBody = '{"secure_url": "https://res.cloudinary.com/test_cloud/image/upload/sample.jpg"}',
  });

  final int statusCode;
  final String responseBody;
  http.BaseRequest? capturedRequest;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    capturedRequest = request;
    final bytes = utf8.encode(responseBody);
    final stream = Stream.value(bytes);
    return http.StreamedResponse(
      stream,
      statusCode,
      contentLength: bytes.length,
      headers: {'content-type': 'application/json'},
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late File tempFile;

  setUp(() async {
    final tempDir = Directory.systemTemp.createTempSync('cloudinary_test');
    tempFile = File('${tempDir.path}/test_photo.jpg');
    await tempFile.writeAsBytes([1, 2, 3, 4]);
  });

  tearDown(() {
    if (tempFile.existsSync()) {
      tempFile.parent.deleteSync(recursive: true);
    }
  });

  group('CloudinaryMediaStorageService Unit Tests', () {
    test('Constructs with provided credentials and defaults', () {
      final service = CloudinaryMediaStorageService(
        cloudName: 'custom_cloud',
        uploadPreset: 'custom_preset',
      );

      expect(service.cloudName, 'custom_cloud');
      expect(service.uploadPreset, 'custom_preset');
    });

    test('Uploads photo successfully via unsigned multipart request', () async {
      final fakeClient = FakeCloudinaryHttpClient();
      final service = CloudinaryMediaStorageService(
        cloudName: 'test_cloud',
        uploadPreset: 'test_preset',
        httpClient: fakeClient,
      );

      final url = await service.uploadImage(
        filePath: tempFile.path,
        folder: 'test_folder',
      );

      expect(
        url,
        'https://res.cloudinary.com/test_cloud/image/upload/sample.jpg',
      );
      expect(fakeClient.capturedRequest, isNotNull);
      expect(
        fakeClient.capturedRequest!.url.toString(),
        'https://api.cloudinary.com/v1_1/test_cloud/image/upload',
      );

      final multipart = fakeClient.capturedRequest as http.MultipartRequest;
      expect(multipart.fields['upload_preset'], 'test_preset');
      expect(multipart.fields['folder'], 'test_folder');
      expect(multipart.files.length, 1);
      expect(multipart.files.first.field, 'file');
    });

    test('Throws HttpException when Cloudinary returns error status', () async {
      final fakeClient = FakeCloudinaryHttpClient(
        statusCode: 400,
        responseBody: '{"error": {"message": "Invalid preset"}}',
      );
      final service = CloudinaryMediaStorageService(
        cloudName: 'test_cloud',
        uploadPreset: 'invalid_preset',
        httpClient: fakeClient,
      );

      expect(
        () => service.uploadImage(filePath: tempFile.path),
        throwsA(isA<HttpException>()),
      );
    });

    test('Throws StateError when file does not exist', () async {
      final service = CloudinaryMediaStorageService(
        cloudName: 'test_cloud',
        uploadPreset: 'test_preset',
      );

      expect(
        () => service.uploadImage(filePath: '/non_existent/path/image.jpg'),
        throwsA(isA<StateError>()),
      );
    });
  });
}
