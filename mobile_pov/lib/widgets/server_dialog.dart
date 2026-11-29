import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/storage.dart';
import '../services/api_service.dart';
import '../state/session_state.dart';

Future<void> showServerSettingsDialog(BuildContext context, WidgetRef ref) async {
  final changed = await showDialog<bool>(
    context: context,
    builder: (_) => const ServerDialog(),
  );
  if (changed == true) {
    ref.invalidate(baseUrlProvider);
    ref.invalidate(publicBaseUrlProvider);
    ref.invalidate(framesProvider);
    ref.invalidate(stickersProvider);
  }
}

class ServerDialog extends StatefulWidget {
  const ServerDialog({super.key});

  @override
  State<ServerDialog> createState() => _ServerDialogState();
}

class _ServerDialogState extends State<ServerDialog> {
  final _api = ApiService();
  final _controller = TextEditingController();
  final _publicController = TextEditingController();
  bool _busy = false;
  String _status = 'Masukkan alamat server POV Studio.';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final base = await MobileStorage.getBaseUrl();
    final public = await MobileStorage.getPublicBaseUrl();
    if (!mounted) return;
    setState(() {
      _controller.text = base;
      _publicController.text = public;
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _publicController.dispose();
    super.dispose();
  }

  String _normUrl(String raw) {
    var clean = raw.trim();
    if (clean.isEmpty) return '';
    if (clean.endsWith('/')) {
      clean = clean.substring(0, clean.length - 1);
    }
    final uri = Uri.tryParse(clean);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      return '';
    }
    if (!clean.startsWith('http')) {
      clean = 'http://$clean';
    }
    return clean;
  }

  Future<void> _test() async {
    final url = _normUrl(_controller.text);
    if (url.isEmpty) {
      setState(() => _status = 'URL tidak valid. Contoh: http://192.168.1.5:8000');
      return;
    }
    setState(() {
      _busy = true;
      _status = 'Menguji koneksi...';
    });
    final ok = await _api.testConnection(url);
    if (!mounted) return;
    if (!ok) {
      setState(() {
        _busy = false;
        _status = 'Gagal terhubung ke $url';
      });
      return;
    }

    String? publicUrl;
    try {
      final res = await _api.getKioskConfig(url);
      final value = res.data['data']?['public_base_url'] as String?;
      if (value != null && value.isNotEmpty) publicUrl = value;
    } catch (_) {}

    if (publicUrl != null && _publicController.text.trim().isEmpty) {
      _publicController.text = publicUrl;
      await MobileStorage.setPublicBaseUrl(publicUrl);
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _status = publicUrl != null
          ? 'Tersambung. URL publik terisi dari server.'
          : 'Tersambung. Isi URL publik manual untuk QR.';
    });
  }

  Future<void> _checkPublic() async {
    final url = _normUrl(_publicController.text);
    if (url.isEmpty) {
      setState(() => _status = 'URL publik tidak valid.');
      return;
    }
    setState(() {
      _busy = true;
      _status = 'Menguji URL publik...';
    });
    try {
      await _api.getKioskConfig(url);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _status = 'URL publik dapat diakses.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _status = 'URL publik gagal diakses dari perangkat ini.';
      });
    }
  }

  Future<void> _save() async {
    final base = _normUrl(_controller.text);
    final publicUrl = _normUrl(_publicController.text);
    if (base.isEmpty) {
      setState(() => _status = 'URL server tidak valid.');
      return;
    }
    await MobileStorage.setBaseUrl(base);
    if (publicUrl.isNotEmpty) {
      await MobileStorage.setPublicBaseUrl(publicUrl);
    }
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  Future<void> _reset() async {
    await MobileStorage.resetBaseUrl();
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Alamat Server'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _controller,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'URL API kiosk',
                hintText: 'http://192.168.1.5:8000',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _publicController,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'URL publik untuk QR/download',
                hintText: 'http://192.168.1.5:8000',
                helperText: 'Bisa diisi otomatis dari server.',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Text(_status, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : _test,
          child: const Text('Test API'),
        ),
        TextButton(
          onPressed: _busy ? null : _checkPublic,
          child: const Text('Test URL Publik'),
        ),
        TextButton(
          onPressed: _busy ? null : _reset,
          child: const Text('Reset Default',
              style: TextStyle(color: Colors.grey)),
        ),
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
