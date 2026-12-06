import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/session_pricing.dart';
import '../core/storage.dart';
import '../core/url_utils.dart';
import '../models/frame_model.dart';
import '../models/photo_model.dart';
import '../models/sticker_model.dart';
import '../services/api_service.dart';

int? _toInt(dynamic value) {
  if (value is int) return value;
  return int.tryParse(value?.toString() ?? '');
}

Map<String, dynamic>? _toMap(dynamic value) {
  if (value is! Map) return null;
  return Map<String, dynamic>.from(value);
}

List<Map<String, dynamic>> _toMapList(dynamic value) {
  if (value is! List) return const [];
  return value
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList();
}

class MobileSessionData {
  final int? sessionId;
  final String? sessionCode;
  final String? downloadUrl;
  final int durationMinutes;
  final int price;
  final FrameModel? frame;
  final List<PlacedSticker> stickers;
  final List<CapturedPhoto> localPhotos;
  final List<int> selectedIndices;
  final int? printOutputId;
  final int? digitalOutputId;
  final String? printPath;
  final String? digitalPath;

  const MobileSessionData({
    this.sessionId,
    this.sessionCode,
    this.downloadUrl,
    this.durationMinutes = kSessionDurationMinutes,
    this.price = kSessionPrice,
    this.frame,
    this.stickers = const [],
    this.localPhotos = const [],
    this.selectedIndices = const [],
    this.printOutputId,
    this.digitalOutputId,
    this.printPath,
    this.digitalPath,
  });

  MobileSessionData copyWith({
    int? sessionId,
    String? sessionCode,
    String? downloadUrl,
    int? durationMinutes,
    int? price,
    FrameModel? frame,
    List<PlacedSticker>? stickers,
    List<CapturedPhoto>? localPhotos,
    List<int>? selectedIndices,
    int? printOutputId,
    int? digitalOutputId,
    String? printPath,
    String? digitalPath,
  }) => MobileSessionData(
    sessionId: sessionId ?? this.sessionId,
    sessionCode: sessionCode ?? this.sessionCode,
    downloadUrl: downloadUrl ?? this.downloadUrl,
    durationMinutes: durationMinutes ?? this.durationMinutes,
    price: price ?? this.price,
    frame: frame ?? this.frame,
    stickers: stickers ?? this.stickers,
    localPhotos: localPhotos ?? this.localPhotos,
    selectedIndices: selectedIndices ?? this.selectedIndices,
    printOutputId: printOutputId ?? this.printOutputId,
    digitalOutputId: digitalOutputId ?? this.digitalOutputId,
    printPath: printPath ?? this.printPath,
    digitalPath: digitalPath ?? this.digitalPath,
  );
}

class MobileSessionNotifier extends StateNotifier<MobileSessionData> {
  MobileSessionNotifier() : super(const MobileSessionData());

  final _api = ApiService();
  final Map<int, int> _uploadedPhotoIds = {};

  int? photoIdForSlot(int slot) => _uploadedPhotoIds[slot];

  static int? _asInt(dynamic value) => _toInt(value);

  static Map<String, dynamic>? _asMap(dynamic value) => _toMap(value);

  static List<Map<String, dynamic>> _asMapList(dynamic value) =>
      _toMapList(value);

  void selectFrame(FrameModel f) => state = state.copyWith(frame: f);

  void addSticker(StickerModel s) {
    if (int.tryParse(s.id) == null) return;
    final dx = 0.35 + (state.stickers.length * 0.12) % 0.35;
    final dy = 0.30 + (state.stickers.length * 0.10) % 0.35;
    state = state.copyWith(
      stickers: [
        ...state.stickers,
        PlacedSticker(sticker: s, dx: dx, dy: dy),
      ],
    );
  }

  void removeSticker(int idx) {
    if (idx >= 0 && idx < state.stickers.length) {
      final list = [...state.stickers];
      list.removeAt(idx);
      state = state.copyWith(stickers: list);
    }
  }

  void toggleSticker(StickerModel s) {
    final exists = state.stickers.any((p) => p.sticker.id == s.id);
    if (exists) {
      state = state.copyWith(
        stickers: state.stickers.where((p) => p.sticker.id != s.id).toList(),
      );
    } else {
      addSticker(s);
    }
  }

  void updateStickerPos(int idx, double dx, double dy) {
    if (idx < 0 || idx >= state.stickers.length) return;
    final list = [...state.stickers];
    list[idx] = PlacedSticker(
      sticker: list[idx].sticker,
      dx: dx.clamp(0.0, 0.95),
      dy: dy.clamp(0.0, 0.95),
      scale: list[idx].scale,
    );
    state = state.copyWith(stickers: list);
  }

  Future<void> startSession() async {
    if (state.frame == null) throw Exception('Pilih frame dulu');
    if (state.frame!.id <= 0) {
      throw Exception(
        'Frame offline tidak bisa membuat sesi. Hubungkan ke server dulu.',
      );
    }
    final res = await _api.createSession(frameId: state.frame!.id);
    final data = _asMap(res.data['data']);
    final sid = _asInt(data?['id']);
    final code = data?['session_code']?.toString();
    if (sid == null || sid <= 0 || code == null || code.isEmpty) {
      throw Exception('Server mengembalikan data sesi yang tidak valid');
    }
    _uploadedPhotoIds.clear();
    state = MobileSessionData(
      sessionId: sid,
      sessionCode: code,
      downloadUrl: data?['download_url']?.toString(),
      durationMinutes:
          _toInt(data?['duration_minutes']) ?? kSessionDurationMinutes,
      price: _toInt(data?['price']) ?? kSessionPrice,
      frame: state.frame,
      stickers: state.stickers,
    );
    final statusRes = await _api.updateStatus(sid, 'shooting');
    if ((statusRes.statusCode ?? 0) >= 400) {
      throw Exception('Gagal mengubah status sesi ke shooting');
    }
  }

  void addLocalPhoto(CapturedPhoto photo) =>
      state = state.copyWith(localPhotos: [...state.localPhotos, photo]);

  Future<void> addLocalPhotoPath(String path) async {
    final file = File(path);
    addLocalPhoto(
      CapturedPhoto(
        name: path.split(Platform.pathSeparator).last,
        path: path,
        bytes: await file.readAsBytes(),
      ),
    );
  }

  Future<void> retakePhotoPath(int slot, String path) async {
    final photo = CapturedPhoto(
      name: path.split(Platform.pathSeparator).last,
      path: path,
      bytes: await File(path).readAsBytes(),
    );
    final list = [...state.localPhotos];
    if (slot >= 0 && slot < list.length) {
      list[slot] = photo;
      state = state.copyWith(localPhotos: list);
    } else {
      addLocalPhoto(photo);
    }
  }

  void clearLocalPhotos() {
    _uploadedPhotoIds.clear();
    state = state.copyWith(localPhotos: [], selectedIndices: []);
  }

  void toggleSelect(int idx) {
    final s = [...state.selectedIndices];
    if (s.contains(idx)) {
      s.remove(idx);
    } else {
      s.add(idx);
    }
    state = state.copyWith(selectedIndices: s);
  }

  Future<void> uploadSelected() async {
    if (state.sessionId == null) throw Exception('Sesi belum dimulai');
    final indices = [...state.selectedIndices]..sort();
    final slots = state.frame?.photoCount ?? indices.length;

    if (indices.length != slots) {
      throw Exception('Pilih tepat $slots foto untuk frame ini');
    }
    if (indices.any((i) => i < 0 || i >= state.localPhotos.length)) {
      throw Exception('Foto yang dipilih tidak valid');
    }

    _uploadedPhotoIds.clear();
    for (var slot = 0; slot < slots; slot++) {
      final photo = state.localPhotos[indices[slot]];
      final res = await _api.uploadPhotoBytes(
        state.sessionId!,
        slot,
        photo.bytes,
        photo.name,
      );
      final uploadedId = res.data['data']?['id'];
      if (uploadedId is int) _uploadedPhotoIds[slot] = uploadedId;
    }
  }

  Future<void> retakeSlot(int slot, CapturedPhoto photo) async {
    final sid = state.sessionId;
    if (sid == null) throw Exception('Sesi belum dimulai');
    if (slot < 0 || slot >= state.localPhotos.length) {
      throw Exception('Slot foto tidak valid');
    }

    final oldId = _uploadedPhotoIds[slot];
    if (oldId != null) {
      await _api.retakePhoto(sid, oldId);
      _uploadedPhotoIds.remove(slot);
    }

    final res = await _api.uploadPhotoBytes(sid, slot, photo.bytes, photo.name);
    final uploadedId = res.data['data']?['id'];
    if (uploadedId is int) _uploadedPhotoIds[slot] = uploadedId;

    final list = [...state.localPhotos];
    list[slot] = photo;
    state = state.copyWith(localPhotos: list);
  }

  Future<int> render() async {
    final sid = state.sessionId;
    if (sid == null) throw Exception('Sesi belum dimulai');

    await _api.updateStatus(sid, 'rendering');

    final placements = <Map<String, dynamic>>[];
    for (final p in state.stickers) {
      final stickerId = int.tryParse(p.sticker.id);
      if (stickerId == null) continue;
      placements.add({
        'sticker_id': stickerId,
        'x': p.dx.clamp(0.0, 0.95),
        'y': p.dy.clamp(0.0, 0.95),
        'size': (0.18 * p.scale).clamp(0.05, 1.0),
        'rotation': 0,
      });
    }
    await _api.saveStickers(sid, placements);

    String? downloadUrl = state.downloadUrl;
    final rendered = await _api.renderOutput(sid);
    final renderedDownload = rendered.data['download_url']?.toString();
    if (renderedDownload != null && renderedDownload.isNotEmpty) {
      downloadUrl = renderedDownload;
    }

    Map<String, dynamic>? printOut;
    Map<String, dynamic>? digitalOut;

    for (var attempt = 0; attempt < 3; attempt++) {
      if (attempt > 0) {
        await Future.delayed(const Duration(milliseconds: 300));
      }
      final res = await _api.getOutputs(sid);
      final outputDownload = res.data['download_url']?.toString();
      if (outputDownload != null && outputDownload.isNotEmpty) {
        downloadUrl = outputDownload;
      }
      final outs = _asMapList(res.data['data']);
      final printMatches = outs
          .where((o) => o['type'] == 'print_image')
          .toList();
      final digitalMatches = outs
          .where((o) => o['type'] == 'digital_image')
          .toList();

      if (printMatches.isNotEmpty) {
        printOut = printMatches.first;
        digitalOut = digitalMatches.isEmpty ? null : digitalMatches.first;
        break;
      }
    }

    if (printOut == null) {
      throw Exception('Gagal render: output tidak ditemukan');
    }

    if ((downloadUrl == null || downloadUrl.isEmpty) &&
        state.sessionCode != null) {
      try {
        final cfg = await _api.getKioskConfig();
        final base = cfg.data['data']?['public_base_url']?.toString();
        if (base != null && base.isNotEmpty && state.sessionCode != null) {
          downloadUrl = joinUrl(base, 'download/${state.sessionCode}');
        }
      } catch (_) {}
    }

    final printId = _asInt(printOut['id']);
    if (printId == null) {
      throw Exception('Gagal render: id output tidak valid');
    }

    state = state.copyWith(
      downloadUrl: downloadUrl,
      printOutputId: printId,
      printPath: printOut['file_path']?.toString(),
      digitalOutputId: _asInt(digitalOut?['id']),
      digitalPath: digitalOut?['file_path']?.toString(),
    );
    return printId;
  }

  Future<void> complete() async {
    if (state.sessionId != null) {
      try {
        await _api.complete(state.sessionId!);
      } catch (_) {}
    }
  }

  void reset() {
    _uploadedPhotoIds.clear();
    state = const MobileSessionData();
  }
}

final mobileSessionProvider =
    StateNotifierProvider<MobileSessionNotifier, MobileSessionData>(
      (ref) => MobileSessionNotifier(),
    );

final framesProvider = FutureProvider<List<FrameModel>>((ref) async {
  final res = await ApiService().getFrames();
  final apiList = _toMapList(
    res.data['data'],
  ).map((f) => FrameModel.fromJson(f)).toList();
  if (apiList.isEmpty) throw Exception('Tidak ada frame aktif di server');
  return apiList;
});

final stickersProvider = FutureProvider<List<StickerModel>>((ref) async {
  final res = await ApiService().getStickers();
  final apiList = _toMapList(
    res.data['data'],
  ).map((s) => StickerModel.fromJson(s)).toList();
  if (apiList.isEmpty) throw Exception('Tidak ada stiker aktif di server');
  return apiList;
});

final baseUrlProvider = FutureProvider<String>(
  (ref) => MobileStorage.getBaseUrl(),
);

final publicBaseUrlProvider = FutureProvider<String>(
  (ref) => MobileStorage.getPublicBaseUrl(),
);

final hasPublicBaseUrlProvider = FutureProvider<bool>(
  (ref) => MobileStorage.hasPublicBaseUrl(),
);
