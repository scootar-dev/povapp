class FaqItem {
  final String id;
  final String question;
  final List<String> keywords;
  final String answer;

  const FaqItem({
    required this.id,
    required this.question,
    required this.keywords,
    required this.answer,
  });
}

class FaqRepository {
  static const greeting =
      'Halo! Saya asisten POV Studio. Tanya saja soal sesi foto, frame, cetak, atau QR.';

  static const fallback =
      'Maaf, saya belum punya jawaban untuk itu. Coba kata kunci seperti "mulai sesi", "cetak", "QR", atau "IP server". Kalau masih bingung, hubungi operator.';

  static const quickPrompts = [
    'Cara mulai sesi',
    'Cara cetak foto',
    'QR tidak bisa dibuka',
    'Atur IP server',
    'Stiker tidak tercetak',
  ];

  static const items = [
    FaqItem(
      id: 'start',
      question: 'Cara mulai sesi foto',
      keywords: [
        'mulai',
        'session',
        'sesi',
        'foto',
        'photobooth',
        'mulai sesi',
        'langkah',
      ],
      answer:
          'Pilih frame dan stiker, lalu tekan "Lanjut Foto". Ambil foto sesuai jumlah slot frame, pilih foto yang dipakai di halaman "Pilih Foto", lalu tekan "Cetak & Buat QR".',
    ),
    FaqItem(
      id: 'frame_sticker',
      question: 'Cara ganti frame atau stiker',
      keywords: [
        'frame',
        'template',
        'stiker',
        'sticker',
        'ganti',
        'pilih',
        'warna',
      ],
      answer:
          'Ketuk frame di tab "Template" untuk mengganti template. Tab "Kustom" berisi stiker; ketuk untuk menambah, ketuk lagi untuk menghapus. Stiker bisa digeser di area preview.',
    ),
    FaqItem(
      id: 'retake',
      question: 'Cara mengulang foto',
      keywords: [
        'retake',
        'ulang',
        'ulangi',
        'ganti foto',
        'salah',
        'salah foto',
        'foto buruk',
      ],
      answer:
          'Di halaman "Pilih Foto", tekan tombol panah melingkar di pojok foto. Foto lama yang sudah terunggah akan diganti otomatis, lalu foto baru dipakai saat render.',
    ),
    FaqItem(
      id: 'print',
      question: 'Cara cetak foto dan struk',
      keywords: [
        'cetak',
        'print',
        'struk',
        'kertas',
        'printer',
        'cetak foto',
        'cetak struk',
      ],
      answer:
          'Di halaman hasil, tekan "Cetak Foto + Struk". Foto dicetak di kertas A4, lalu struk 58 mm berisi kode sesi dan QR. Pilih printer yang tersedia di dialog cetak perangkat.',
    ),
    FaqItem(
      id: 'download',
      question: 'QR atau link download tidak bisa dibuka',
      keywords: [
        'qr',
        'qr code',
        'download',
        'unduh',
        'link',
        'hp lain',
        'tidak bisa',
        'gagal dibuka',
      ],
      answer:
          'Pastikan HP yang memindai bisa menjangkau komputer server: gunakan Wi-Fi yang sama dan cek "URL publik untuk QR/download" di pengaturan server. Bila masih gagal, tekan "Bagikan Link" atau salin alamatnya manual.',
    ),
    FaqItem(
      id: 'server',
      question: 'Cara menghubungkan aplikasi tanpa mengetik IP',
      keywords: [
        'ip',
        'server',
        'alamat',
        'koneksi',
        'konek',
        'wifi',
        'offline',
        'tersambung',
        'host',
        'hostname',
        'tanpa ip',
        'otomatis',
      ],
      answer:
          'Aplikasi otomatis mencoba http://povstudio.local:8000 saat dibuka. Pastikan HP dan server satu Wi-Fi, jalankan php artisan serve --host=0.0.0.0 --port=8000, dan daftarkan povstudio.local di router/local DNS atau Avahi/mDNS. Jika gagal, buka pengaturan jaringan lalu tekan "Pakai hostname otomatis" atau isi alamat manual.',
    ),
    FaqItem(
      id: 'offline_sticker',
      question: 'Stiker offline tidak ikut tercetak',
      keywords: [
        'stiker',
        'tidak tercetak',
        'offline',
        'tidak muncul',
        'preview saja',
      ],
      answer:
          'Stiker bawaan aplikasi hanya untuk pratinjau dan sengaja tidak dikirim ke server. Hubungkan aplikasi ke server, lalu pilih stiker dari daftar server yang tersedia agar ikut tercetak.',
    ),
    FaqItem(
      id: 'finish',
      question: 'Cara mengakhiri dan mengulang dari awal',
      keywords: [
        'selesai',
        'ulang',
        'reset',
        'awal',
        'kembali',
        'sesi baru',
      ],
      answer:
          'Tekan "Selesai — Kembali ke Awal" di halaman hasil. Sesi dibersihkan dan anda bisa langsung memulai sesi baru dari halaman utama.',
    ),
    FaqItem(
      id: 'render_error',
      question: 'Render gagal atau gambar tidak muncul',
      keywords: [
        'render',
        'gagal',
        'error',
        'gambar',
        'tidak muncul',
        'broken',
      ],
      answer:
          'Periksa koneksi ke server, lalu coba lagi. Bila tetap gagal, minta operator mengecek log server dan memastikan file frame serta foto sesi masih tersedia di penyimpanan.',
    ),
  ];
}
