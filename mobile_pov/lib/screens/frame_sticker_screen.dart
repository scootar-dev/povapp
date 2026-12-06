import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/session_pricing.dart';
import '../services/server_resolver.dart';
import '../state/session_state.dart';
import '../widgets/server_dialog.dart';
import 'shoot_mobile_screen.dart';

class FrameStickerScreen extends ConsumerStatefulWidget {
  const FrameStickerScreen({super.key});
  @override
  ConsumerState<FrameStickerScreen> createState() => _FrameStickerScreenState();
}

class _FrameStickerScreenState extends ConsumerState<FrameStickerScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  bool _starting = false;
  static bool _prompted = false;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    _promptIfNeeded();
  }

  Future<void> _promptIfNeeded() async {
    if (_prompted) return;
    _prompted = true;
    final resolved = await ensureServerConfigured();
    if (!mounted) return;
    if (resolved == null) {
      showServerSettingsDialog(context, ref);
      return;
    }
    ref.invalidate(baseUrlProvider);
    ref.invalidate(publicBaseUrlProvider);
    ref.invalidate(hasPublicBaseUrlProvider);
    ref.invalidate(framesProvider);
    ref.invalidate(stickersProvider);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final framesAsync = ref.watch(framesProvider);
    final stickersAsync = ref.watch(stickersProvider);
    final baseUrl = ref.watch(baseUrlProvider).valueOrNull ?? '';
    final publicBaseUrl =
        ref.watch(publicBaseUrlProvider).valueOrNull ?? baseUrl;
    final session = ref.watch(mobileSessionProvider);
    final selectedFrame = session.frame;
    final stickers = session.stickers;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pilih Frame & Stiker'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_ethernet),
            tooltip: 'Pengaturan Server',
            onPressed: () => showServerSettingsDialog(context, ref),
          ),
        ],
        bottom: TabBar(
          controller: _tab,
          tabs: const [
            Tab(icon: Icon(Icons.dashboard), text: 'Template'),
            Tab(icon: Icon(Icons.brush), text: 'Kustom'),
          ],
        ),
      ),
      body: Column(
        children: [
          Container(
            height: 140,
            margin: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Stack(
              children: [
                Center(
                  child: selectedFrame == null
                      ? const Text(
                          'Pilih frame dulu',
                          style: TextStyle(color: Colors.black54),
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (selectedFrame.thumbnailPath != null &&
                                publicBaseUrl.isNotEmpty)
                              SizedBox(
                                height: 72,
                                child: Image.network(
                                  selectedFrame.getThumbnailUrl(publicBaseUrl)!,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, _, _) => const Icon(
                                    Icons.filter_frames,
                                    size: 32,
                                    color: Colors.deepPurple,
                                  ),
                                ),
                              ),
                            const Icon(
                              Icons.filter_frames,
                              size: 24,
                              color: Colors.deepPurple,
                            ),
                            Text(
                              selectedFrame.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text('${selectedFrame.photoCount} foto'),
                          ],
                        ),
                ),
                ...stickers.asMap().entries.map(
                  (e) => Positioned(
                    left: e.value.dx * 260,
                    top: e.value.dy * 100,
                    child: GestureDetector(
                      onPanUpdate: (d) => ref
                          .read(mobileSessionProvider.notifier)
                          .updateStickerPos(
                            e.key,
                            (e.value.dx + d.delta.dx / 300).clamp(0.0, 0.85),
                            (e.value.dy + d.delta.dy / 120).clamp(0.0, 0.85),
                          ),
                      child: e.value.sticker.assetPath != null
                          ? Image.network(
                              e.value.sticker.getAssetUrl(publicBaseUrl)!,
                              width: 40,
                              height: 40,
                              errorBuilder: (_, _, _) =>
                                  const Icon(Icons.auto_awesome, size: 28),
                            )
                          : const Icon(Icons.auto_awesome, size: 28),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (stickers.isNotEmpty)
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: stickers
                    .map(
                      (p) => Chip(
                        label: Text(p.sticker.name),
                        onDeleted: () => ref
                            .read(mobileSessionProvider.notifier)
                            .toggleSticker(p.sticker),
                      ),
                    )
                    .toList(),
              ),
            ),
          Expanded(
            child: TabBarView(
              controller: _tab,
              children: [
                framesAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.cloud_off,
                            size: 48,
                            color: Colors.redAccent,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Gagal terhubung ke server',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$e',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.black54,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Server URL: $baseUrl',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.blueGrey,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            alignment: WrapAlignment.center,
                            children: [
                              FilledButton.icon(
                                icon: const Icon(Icons.refresh, size: 16),
                                onPressed: () => ref.invalidate(framesProvider),
                                label: const Text('Coba Lagi'),
                              ),
                              OutlinedButton.icon(
                                icon: const Icon(
                                  Icons.settings_ethernet,
                                  size: 16,
                                ),
                                label: const Text('Ubah Server'),
                                onPressed: () =>
                                    showServerSettingsDialog(context, ref),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  data: (frames) => GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 0.85,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                    itemCount: frames.length,
                    itemBuilder: (_, i) {
                      final f = frames[i];
                      final sel = selectedFrame?.id == f.id;
                      return GestureDetector(
                        onTap: f.id <= 0
                            ? null
                            : () => ref
                                  .read(mobileSessionProvider.notifier)
                                  .selectFrame(f),
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: sel
                                  ? Colors.deepPurple
                                  : Colors.grey.shade300,
                              width: sel ? 3 : 1,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            children: [
                              Expanded(
                                child: f.thumbnailPath != null
                                    ? Image.network(
                                        f.getThumbnailUrl(publicBaseUrl)!,
                                        fit: BoxFit.cover,
                                        width: double.infinity,
                                        errorBuilder: (_, _, _) =>
                                            const Icon(Icons.image),
                                      )
                                    : const Icon(Icons.filter_frames, size: 48),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(8),
                                child: Text(
                                  f.name,
                                  style: TextStyle(
                                    fontWeight: sel
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                  ),
                                ),
                              ),
                              Text(
                                '${f.photoCount} foto',
                                style: const TextStyle(fontSize: 11),
                              ),
                              if (f.id <= 0)
                                const Text(
                                  'Offline',
                                  style: TextStyle(
                                    fontSize: 9,
                                    color: Colors.orange,
                                  ),
                                ),
                              if (sel)
                                const Icon(
                                  Icons.check_circle,
                                  color: Colors.deepPurple,
                                  size: 16,
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Column(
                  children: [
                    Expanded(
                      child: framesAsync.when(
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (e, _) => Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('Error $e', textAlign: TextAlign.center),
                              const SizedBox(height: 8),
                              FilledButton(
                                onPressed: () => ref.invalidate(framesProvider),
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                        data: (frames) => GridView.builder(
                          padding: const EdgeInsets.all(12),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 3,
                                childAspectRatio: 0.75,
                                crossAxisSpacing: 8,
                                mainAxisSpacing: 8,
                              ),
                          itemCount: frames.length,
                          itemBuilder: (_, i) {
                            final f = frames[i];
                            final sel = selectedFrame?.id == f.id;
                            return InkWell(
                              onTap: f.id <= 0
                                  ? null
                                  : () => ref
                                        .read(mobileSessionProvider.notifier)
                                        .selectFrame(f),
                              child: Container(
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: sel
                                        ? Colors.deepPurple
                                        : Colors.grey.shade300,
                                    width: sel ? 2 : 1,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Column(
                                  children: [
                                    Expanded(
                                      child: Icon(
                                        Icons.filter_frames,
                                        color: sel
                                            ? Colors.deepPurple
                                            : Colors.black54,
                                      ),
                                    ),
                                    Text(
                                      f.name,
                                      style: const TextStyle(fontSize: 10),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const Divider(),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Pilih Stiker (tap untuk tambah, drag di preview untuk pindah)',
                          style: TextStyle(fontSize: 11, color: Colors.black54),
                        ),
                      ),
                    ),
                    SizedBox(
                      height: 80,
                      child: stickersAsync.when(
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (e, _) =>
                            Center(child: Text('Gagal load stiker: $e')),
                        data: (apiStickers) => GridView.builder(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.all(8),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 1,
                                mainAxisSpacing: 8,
                              ),
                          itemCount: apiStickers.length,
                          itemBuilder: (_, i) {
                            final s = apiStickers[i];
                            final chosen = stickers.any(
                              (p) => p.sticker.id == s.id,
                            );
                            return GestureDetector(
                              onTap: () => ref
                                  .read(mobileSessionProvider.notifier)
                                  .toggleSticker(s),
                              child: Container(
                                width: 60,
                                decoration: BoxDecoration(
                                  color: chosen
                                      ? Colors.deepPurple.withValues(
                                          alpha: 0.15,
                                        )
                                      : Colors.grey.shade100,
                                  border: Border.all(
                                    color: chosen
                                        ? Colors.deepPurple
                                        : Colors.grey.shade300,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    s.assetPath != null
                                        ? Image.network(
                                            s.getAssetUrl(publicBaseUrl)!,
                                            width: 28,
                                            height: 28,
                                            errorBuilder: (_, _, _) =>
                                                const Icon(
                                                  Icons.auto_awesome,
                                                  size: 24,
                                                ),
                                          )
                                        : const Icon(
                                            Icons.auto_awesome,
                                            size: 24,
                                          ),
                                    Text(
                                      int.tryParse(s.id) == null
                                          ? '${s.name} (tidak tercetak)'
                                          : s.name,
                                      style: const TextStyle(fontSize: 9),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.deepPurple.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.deepPurple.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.timer_outlined,
                        size: 18,
                        color: Colors.deepPurple,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          sessionInfoLabel(),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.deepPurple,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: selectedFrame == null || _starting
                        ? null
                        : () async {
                            setState(() => _starting = true);
                            try {
                              await ref
                                  .read(mobileSessionProvider.notifier)
                                  .startSession();
                              if (context.mounted) {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const ShootMobileScreen(),
                                  ),
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Gagal mulai sesi: $e'),
                                  ),
                                );
                              }
                            } finally {
                              if (mounted) setState(() => _starting = false);
                            }
                          },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: _starting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Lanjut Foto'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
