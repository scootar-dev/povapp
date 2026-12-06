import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../core/storage.dart';
import '../core/url_utils.dart';

/// Wrapper Dio untuk endpoint /api/kiosk/* pada app customer (mobile_pov).
/// Base URL dibaca dari [MobileStorage] setiap request.
/// Tidak ada auth token karena API povstudio_admin bersifat public.
class ApiService {
  ApiService()
    : _dio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 30),
          headers: {'Accept': 'application/json'},
        ),
      ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (o, h) async {
          o.baseUrl = await MobileStorage.getBaseUrl();
          return h.next(o);
        },
        onError: (e, h) async {
          final shouldRetry =
              e.requestOptions.extra['skipRetry'] != true &&
              (e.type == DioExceptionType.connectionTimeout ||
                  e.type == DioExceptionType.receiveTimeout ||
                  e.response?.statusCode == 502 ||
                  e.response?.statusCode == 503);
          final alreadyRetried = e.requestOptions.extra['retried'] == true;
          if (shouldRetry && !alreadyRetried) {
            e.requestOptions.extra['retried'] = true;
            await Future.delayed(const Duration(milliseconds: 800));
            try {
              final res = await _dio.fetch(e.requestOptions);
              return h.resolve(res);
            } catch (_) {}
          }
          return h.next(e);
        },
      ),
    );
  }

  final Dio _dio;

  String _msg(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return 'Koneksi timeout — cek jaringan / alamat server.';
    }
    if (e.type == DioExceptionType.connectionError) {
      return 'Tidak bisa terhubung ke server.';
    }
    final code = e.response?.statusCode;
    final body = e.response?.data;
    if (code == 422) {
      final m = body is Map ? (body['message'] ?? body['msg']) : null;
      return m?.toString() ?? 'Validasi gagal (422).';
    }
    if (code == 404) return 'Data tidak ditemukan (404).';
    if (body is Map && body['message'] != null) {
      return body['message'].toString();
    }
    return e.message ?? 'Terjadi kesalahan jaringan.';
  }

  Future<Response> _guard(Future<Response> Function() fn) async {
    try {
      return await fn();
    } on DioException catch (e) {
      throw Exception(_msg(e));
    }
  }

  Future<Response> getFrames() => _guard(() => _dio.get('/api/kiosk/frames'));
  Future<Response> getFrameDetail(int id) =>
      _guard(() => _dio.get('/api/kiosk/frames/$id'));
  Future<Response> getStickers() =>
      _guard(() => _dio.get('/api/kiosk/stickers'));

  Future<Response> createSession({required int frameId}) => _guard(
    () => _dio.post('/api/kiosk/sessions', data: {'frame_id': frameId}),
  );
  Future<Response> updateStatus(int id, String s) => _guard(
    () => _dio.patch('/api/kiosk/sessions/$id/status', data: {'status': s}),
  );
  Future<Response> uploadPhotoBytes(
    int sid,
    int slot,
    Uint8List bytes,
    String filename,
  ) async {
    try {
      final fd = FormData.fromMap({
        'slot_index': slot,
        'photo': MultipartFile.fromBytes(bytes, filename: filename),
      });
      return await _dio.post('/api/kiosk/sessions/$sid/photos', data: fd);
    } on DioException catch (e) {
      throw Exception(_msg(e));
    }
  }

  Future<bool> testConnection([
    String? customBaseUrl,
    Duration timeout = const Duration(seconds: 4),
  ]) async {
    try {
      final url = customBaseUrl ?? await MobileStorage.getBaseUrl();
      final client = Dio(
        BaseOptions(
          baseUrl: url,
          connectTimeout: timeout,
          receiveTimeout: timeout,
        ),
      );
      final res = await client.get('/api/kiosk/frames');
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<Response> getKioskConfig([
    String? customBaseUrl,
    Duration timeout = const Duration(seconds: 4),
  ]) async {
    final url = customBaseUrl ?? await MobileStorage.getBaseUrl();
    final client = Dio(
      BaseOptions(
        baseUrl: url,
        connectTimeout: timeout,
        receiveTimeout: timeout,
        headers: {'Accept': 'application/json'},
      ),
    );
    return client.get('/api/kiosk/config');
  }

  Future<Response> getChatHistory({
    required String visitorId,
    int? conversationId,
  }) => _guard(
    () => _dio.get(
      '/api/chat',
      queryParameters: {
        'visitor_id': visitorId,
        'conversation_id': ?conversationId,
      },
      options: Options(extra: {'skipRetry': true}),
    ),
  );

  Future<Response> sendChatMessage({
    required String visitorId,
    required String message,
    required String clientMessageId,
    int? conversationId,
  }) => _guard(
    () => _dio.post(
      '/api/chat/messages',
      data: {
        'visitor_id': visitorId,
        'message': message,
        'client_message_id': clientMessageId,
        'conversation_id': ?conversationId,
      },
      options: Options(extra: {'skipRetry': true}),
    ),
  );

  Future<Response> resetChat({required String visitorId}) => _guard(
    () => _dio.post(
      '/api/chat/reset',
      data: {'visitor_id': visitorId},
      options: Options(extra: {'skipRetry': true}),
    ),
  );

  Future<Response> renderOutput(int sid) => _guard(
    () => _dio.post(
      '/api/kiosk/sessions/$sid/render',
      options: Options(
        receiveTimeout: const Duration(seconds: 120),
        extra: {'skipRetry': true},
      ),
    ),
  );
  Future<Response> retakePhoto(int sid, int photoId) => _guard(
    () => _dio.post('/api/kiosk/sessions/$sid/photos/$photoId/retake'),
  );
  Future<Response> getOutputs(int sid) =>
      _guard(() => _dio.get('/api/kiosk/sessions/$sid/outputs'));
  Future<Response> complete(int sid) =>
      _guard(() => _dio.post('/api/kiosk/sessions/$sid/complete'));

  Future<Response> saveStickers(int sid, List<Map<String, dynamic>> stickers) =>
      _guard(
        () => _dio.put(
          '/api/kiosk/sessions/$sid/stickers',
          data: {'stickers': stickers},
        ),
      );

  Future<Response> requestPrint(
    int sid, {
    int? outputId,
    String kind = 'photo',
  }) => _guard(
    () => _dio.post(
      '/api/kiosk/sessions/$sid/print',
      data: {'kind': kind, 'output_id': ?outputId},
    ),
  );

  Future<Response> updatePrintStatus(
    int printLogId,
    String status, {
    String? errorMessage,
  }) => _guard(
    () => _dio.patch(
      '/api/kiosk/print-jobs/$printLogId',
      data: {'status': status, 'error_message': ?errorMessage},
    ),
  );

  Future<Response> recordShare(int sid, String method, {String? sharedWith}) =>
      _guard(
        () => _dio.post(
          '/api/kiosk/sessions/$sid/share',
          data: {'method': method, 'shared_with': ?sharedWith},
        ),
      );

  Future<Uint8List> fetchStorageBytes(String path, {String? baseUrl}) async {
    final base = baseUrl ?? await MobileStorage.getBaseUrl();
    try {
      final res = await Dio().get<List<int>>(
        joinUrl(base, 'storage/$path'),
        options: Options(responseType: ResponseType.bytes),
      );
      return Uint8List.fromList(res.data ?? const []);
    } on DioException catch (e) {
      throw Exception(_msg(e));
    }
  }

  Future<Response> fetchDownload(String code, {String? baseUrl}) async {
    final base = baseUrl ?? await MobileStorage.getBaseUrl();
    return _guard(() => Dio(BaseOptions(baseUrl: base)).get('/download/$code'));
  }
}
