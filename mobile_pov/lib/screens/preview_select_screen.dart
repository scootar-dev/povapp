import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../models/photo_model.dart';
import '../state/session_state.dart';
import 'qr_result_screen.dart';

class PreviewSelectScreen extends ConsumerStatefulWidget {
  const PreviewSelectScreen({super.key});
  @override
  ConsumerState<PreviewSelectScreen> createState() => _PreviewSelectScreenState();
}

class _PreviewSelectScreenState extends ConsumerState<PreviewSelectScreen> {
  bool _uploading = false;
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final s = ref.read(mobileSessionProvider);
      if (s.selectedIndices.isEmpty) {
        final required = s.frame?.photoCount ?? s.localPhotos.length;
        final notifier = ref.read(mobileSessionProvider.notifier);
        for (var i = 0; i < s.localPhotos.length && i < required; i++) {
          notifier.toggleSelect(i);
        }
      }
    });
  }

  Future<void> _retake(int index) async {
    if (_uploading) return;
    try {
      final x = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1920,
        maxHeight: 1920,
      );
      if (x == null) return;

      if (!mounted) return;
      setState(() => _uploading = true);
      final bytes = await x.readAsBytes();
      await ref.read(mobileSessionProvider.notifier).retakeSlot(
            index,
            CapturedPhoto(
              name: x.name.isNotEmpty
                  ? x.name
                  : 'photo_${DateTime.now().millisecondsSinceEpoch}.jpg',
              path: x.path,
              bytes: bytes,
            ),
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Foto ${index + 1} berhasil diganti.')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal retake: $e')));
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _next() async {
    final s = ref.read(mobileSessionProvider);
    final required = s.frame?.photoCount ?? s.localPhotos.length;
    if (s.selectedIndices.length != required) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Pilih tepat $required foto untuk frame ini.')));
      return;
    }
    setState(() => _uploading = true);
    try {
      await ref.read(mobileSessionProvider.notifier).uploadSelected();
      await ref.read(mobileSessionProvider.notifier).render();
      if (mounted) {
        Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const QrResultScreen()));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Gagal: $e')));
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(mobileSessionProvider);
    final baseUrl = ref.watch(baseUrlProvider).valueOrNull ?? '';
    final publicBaseUrl = ref.watch(publicBaseUrlProvider).valueOrNull ?? baseUrl;
    final required = s.frame?.photoCount ?? s.localPhotos.length;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pilih Foto'),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Text('${s.selectedIndices.length}/$required dipilih'),
            ),
          ),
        ],
      ),
      body: Column(children: [
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(12),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: s.localPhotos.length,
            itemBuilder: (_, i) {
              final sel = s.selectedIndices.contains(i);
              return GestureDetector(
                onTap: () =>
                    ref.read(mobileSessionProvider.notifier).toggleSelect(i),
                child: Stack(children: [
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.memory(
                        s.localPhotos[i].bytes,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Center(
                          child: Icon(Icons.broken_image, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text('Foto ${i + 1}',
                          style: const TextStyle(
                              color: Colors.white, fontSize: 10)),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Icon(
                      sel ? Icons.check_circle : Icons.circle_outlined,
                      color: sel ? Colors.greenAccent : Colors.white,
                    ),
                  ),
                  if (s.stickers.isNotEmpty)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Stack(
                          children: s.stickers
                              .map(
                                (p) => Positioned(
                                  left: p.dx * 160,
                                  top: p.dy * 180,
                                  child: p.sticker.assetPath != null
                                      ? Image.network(
                                          p.sticker.getAssetUrl(publicBaseUrl)!,
                                          width: 28,
                                          height: 28,
                                          errorBuilder: (_, _, _) =>
                                              const Icon(Icons.auto_awesome,
                                                  size: 20,
                                                  color: Colors.white),
                                        )
                                      : const Icon(Icons.auto_awesome,
                                          size: 20, color: Colors.white),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ),
                  Positioned(
                    bottom: 8,
                    right: 8,
                    child: Material(
                      color: Colors.black54,
                      shape: const CircleBorder(),
                      child: IconButton(
                        tooltip: 'Retake foto ${i + 1}',
                        icon: const Icon(Icons.refresh,
                            size: 18, color: Colors.white),
                        onPressed: _uploading ? null : () => _retake(i),
                      ),
                    ),
                  ),
                ]),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _uploading ? null : _next,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: _uploading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Text('Cetak & Buat QR'),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            'Tap foto untuk pilih/batal, tombol refresh untuk retake',
            style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
          ),
        ),
      ]),
    );
  }
}
