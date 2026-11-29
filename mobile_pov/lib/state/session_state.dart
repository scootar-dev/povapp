import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/storage.dart';
import '../models/frame_model.dart';
import '../models/photo_model.dart';
import '../models/sticker_model.dart';
import '../services/api_service.dart';

class MobileSessionData {
  final int? sessionId;
  final String? sessionCode;
  final String? downloadUrl;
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
    FrameModel? frame,
    List<PlacedSticker>? stickers,
    List<CapturedPhoto>? localPhotos,
    List<int>? selectedIndices,
    int? printOutputId,
    int? digitalOutputId,
    String? printPath,
    String? digitalPath,
  }) =>
      MobileSessionData(
        sessionId: sessionId ?? this.sessionId,
        sessionCode: sessionCode ?? this.sessionCode,
        downloadUrl: downloadUrl ?? this.downloadUrl,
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

  void selectFrame(FrameModel f) => state = state.copyWith(frame: f);

  void addSticker(StickerModel s) {
    final dx = 0.35 + (state.stickers.length * 0.12) % 0.35;
    final dy = 0.30 + (state.stickers.length * 0.10) % 0.35;
    state = state.copyWith(
      stickers: [...state.stickers, PlacedSticker(sticker: s, dx: dx, dy: dy)],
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
      throw Exception('Frame offline tidak bisa membuat sesi. Hubungkan ke server dulu.');
    }
    final res = await _api.createSession(frameId: state.frame!.id);
    final d = res.data['data'];
    _uploadedPhotoIds.clear();
    state = state.copyWith(
      sessionId: d['id'],
      sessionCode: d['session_code'],
      downloadUrl: d['download_url'] as String?,
      localPhotos: [],
      selectedIndices: [],
    );
    await _api.updateStatus(state.sessionId!, 'shooting');
  }

  void addLocalPhoto(CapturedPhoto photo) => state = state.copyWith(
        localPhotos: [...state.localPhotos, photo],
      );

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
    final renderedDownload = rendered.data['download_url'] as String?;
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
      final outputDownload = res.data['download_url'] as String?;
      if (outputDownload != null && outputDownload.isNotEmpty) {
        downloadUrl = outputDownload;
      }
      final outs = (res.data['data'] as List).cast<Map<String, dynamic>>();
      final printMatches = outs.where((o) => o['type'] == 'print_image').toList();
      final digitalMatches = outs.where((o) => o['type'] == 'digital_image').toList();

      if (printMatches.isNotEmpty) {
        printOut = printMatches.first;
        digitalOut = digitalMatches.isEmpty ? null : digitalMatches.first;
        break;
      }
    }

    if (printOut == null) {
      throw Exception('Gagal render: output tidak ditemukan');
    }

    if ((downloadUrl == null || downloadUrl.isEmpty) && state.sessionCode != null) {
      try {
        final cfg = await _api.getKioskConfig();
        final base = cfg.data['data']?['public_base_url'] as String?;
        if (base != null && base.isNotEmpty) {
          downloadUrl = '$base/download/${state.sessionCode}';
        }
      } catch (_) {}
    }

    state = state.copyWith(
      downloadUrl: downloadUrl,
      printOutputId: printOut['id'] as int?,
      printPath: printOut['file_path'] as String?,
      digitalOutputId: digitalOut?['id'] as int?,
      digitalPath: digitalOut?['file_path'] as String?,
    );
    return printOut['id'] as int;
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
        (ref) => MobileSessionNotifier());

final framesProvider = FutureProvider<List<FrameModel>>((ref) async {
  try {
    final res = await ApiService().getFrames();
    final apiList = (res.data['data'] as List)
        .map((f) => FrameModel.fromJson(f))
        .toList();
    if (apiList.isNotEmpty) {
      return apiList;
    }
  } catch (_) {
    return FrameModel.defaultFrames;
  }
  return FrameModel.defaultFrames;
});

final stickersProvider = FutureProvider<List<StickerModel>>((ref) async {
  try {
    final res = await ApiService().getStickers();
    final apiList = (res.data['data'] as List)
        .map((s) => StickerModel.fromJson(s))
        .toList();
    if (apiList.isNotEmpty) {
      return apiList;
    }
  } catch (_) {
    return kStickers;
  }
  return kStickers;
});

final baseUrlProvider =
    FutureProvider<String>((ref) => MobileStorage.getBaseUrl());

final publicBaseUrlProvider =
    FutureProvider<String>((ref) => MobileStorage.getPublicBaseUrl());
