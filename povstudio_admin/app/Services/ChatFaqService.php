<?php

namespace App\Services;

use Illuminate\Support\Str;

class ChatFaqService
{
    public const GREETING = 'Halo! Saya asisten POV Studio. Tanya saja soal sesi foto, frame, cetak, atau QR.';

    public const FALLBACK = 'Maaf, saya belum punya jawaban untuk itu. Coba tanyakan soal sesi foto, frame, stiker, cetak, atau QR. Kalau masih bingung, hubungi admin POV Studio.';

    public const QUICK_PROMPTS = [
        'Bagaimana cara menggunakan photobooth?',
        'Bagaimana cara memilih frame?',
        'Bagaimana cara menambahkan stiker?',
        'Bagaimana cara menyimpan hasil foto?',
        'Mengapa kamera tidak dapat digunakan?',
    ];

    private const FAQS = [
        'start' => [
            'keywords' => ['mulai', 'session', 'sesi', 'photobooth', 'mulai sesi', 'langkah'],
            'answer' => 'Pilih frame dan stiker, lalu tekan "Lanjut Foto". Ambil foto sesuai jumlah slot frame, pilih foto yang dipakai di halaman "Pilih Foto", lalu tekan "Cetak & Buat QR".',
        ],
        'frame_sticker' => [
            'keywords' => ['frame', 'template', 'stiker', 'sticker', 'ganti frame', 'pilih frame'],
            'answer' => 'Ketuk frame di tab "Template" untuk mengganti template. Tab "Kustom" berisi stiker; ketuk untuk menambah, ketuk lagi untuk menghapus. Stiker bisa digeser di area preview.',
        ],
        'retake' => [
            'keywords' => ['retake', 'ulang', 'ulangi', 'ganti foto', 'salah foto', 'foto buruk'],
            'answer' => 'Di halaman "Pilih Foto", tekan tombol panah melingkar di pojok foto. Foto lama yang sudah terunggah akan diganti otomatis, lalu foto baru dipakai saat render.',
        ],
        'print' => [
            'keywords' => ['cetak', 'print', 'struk', 'kertas', 'printer', 'cetak foto', 'cetak struk'],
            'answer' => 'Di halaman hasil, tekan "Cetak Foto + Struk". Foto dicetak di kertas A4, lalu struk 58 mm berisi kode sesi dan QR. Pilih printer yang tersedia di dialog cetak perangkat.',
        ],
        'download' => [
            'keywords' => ['qr', 'qr code', 'download', 'unduh', 'link', 'hp lain', 'gagal dibuka'],
            'answer' => 'Pastikan HP yang memindai bisa menjangkau komputer server: gunakan Wi-Fi yang sama dan cek "URL publik untuk QR/download" di pengaturan server. Bila masih gagal, tekan "Bagikan Link" atau salin alamatnya manual.',
        ],
        'server' => [
            'keywords' => ['ip', 'server', 'alamat', 'koneksi', 'konek', 'wifi', 'host', 'hostname', 'tanpa ip', 'otomatis'],
            'answer' => 'Aplikasi otomatis mencoba http://povstudio.local:8000 saat dibuka. Pastikan HP dan server satu Wi-Fi, jalankan php artisan serve --host=0.0.0.0 --port=8000, dan daftarkan povstudio.local di router/local DNS atau Avahi/mDNS. Jika gagal, buka pengaturan jaringan lalu tekan "Pakai hostname otomatis" atau isi alamat manual.',
        ],
        'offline_sticker' => [
            'keywords' => ['stiker tidak tercetak', 'tidak tercetak', 'stiker offline', 'tidak muncul', 'preview saja'],
            'answer' => 'Stiker bawaan aplikasi hanya untuk pratinjau dan sengaja tidak dikirim ke server. Hubungkan aplikasi ke server, lalu pilih stiker dari daftar server yang tersedia agar ikut tercetak.',
        ],
        'save' => [
            'keywords' => ['simpan', 'menyimpan', 'hasil', 'download', 'unduh', 'bagikan', 'share', 'galeri'],
            'answer' => 'Setelah render selesai, hasil foto muncul di halaman hasil. Anda bisa mencetak foto, memindai QR download dari HP lain, atau memakai tombol "Bagikan Link" untuk menyimpan dan membagikan hasil.',
        ],
        'camera' => [
            'keywords' => ['kamera', 'camera', 'tidak bisa', 'gagal', 'hitam', 'blank', 'izin', 'permission', 'digunakan'],
            'answer' => 'Jika kamera tidak bisa digunakan, buka pengaturan HP lalu izinkan akses Kamera untuk POV Studio. Tutup aplikasi lain yang sedang memakai kamera, lalu buka ulang aplikasi. Di emulator, pastikan virtual camera aktif.',
        ],
        'finish' => [
            'keywords' => ['selesai', 'ulang', 'reset', 'awal', 'kembali', 'sesi baru'],
            'answer' => 'Tekan "Selesai — Kembali ke Awal" di halaman hasil. Sesi dibersihkan dan anda bisa langsung memulai sesi baru dari halaman utama.',
        ],
        'render_error' => [
            'keywords' => ['render', 'gagal', 'error', 'gambar', 'tidak muncul', 'broken'],
            'answer' => 'Periksa koneksi ke server, lalu coba lagi. Bila tetap gagal, minta operator mengecek log server dan memastikan file frame serta foto sesi masih tersedia di penyimpanan.',
        ],
    ];

    public function answer(string $message): array
    {
        $normalized = $this->normalize($message);
        $bestIntent = null;
        $bestScore = 0;

        foreach (self::FAQS as $intent => $faq) {
            $score = 0;

            foreach ($faq['keywords'] as $keyword) {
                $normalizedKeyword = $this->normalize($keyword);

                if ($normalizedKeyword !== '' && str_contains($normalized, $normalizedKeyword)) {
                    $score += Str::length($normalizedKeyword);
                }
            }

            if ($score > $bestScore) {
                $bestScore = $score;
                $bestIntent = $intent;
            }
        }

        if ($bestIntent === null) {
            return [
                'answer' => self::FALLBACK,
                'needs_admin' => true,
                'intent' => 'fallback',
            ];
        }

        return [
            'answer' => self::FAQS[$bestIntent]['answer'],
            'needs_admin' => false,
            'intent' => $bestIntent,
        ];
    }

    private function normalize(string $value): string
    {
        $value = Str::lower(trim($value));
        $value = preg_replace('/[^\p{L}\p{N}]+/u', ' ', $value) ?? '';
        $value = preg_replace('/\s+/', ' ', $value) ?? '';

        return trim($value);
    }
}
