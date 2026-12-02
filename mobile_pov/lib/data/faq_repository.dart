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
      'Maaf, saya belum punya jawaban untuk itu. Coba tanyakan soal sesi foto, frame, stiker, cetak, atau QR. Kalau masih bingung, hubungi admin POV Studio.';

  static const quickPrompts = [
    'Bagaimana cara menggunakan photobooth?',
    'Bagaimana cara memilih frame?',
    'Bagaimana cara menambahkan stiker?',
    'Bagaimana cara menyimpan hasil foto?',
    'Mengapa kamera tidak dapat digunakan?',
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
      id: 'save',
      question: 'Cara menyimpan hasil foto',
      keywords: [
        'simpan',
        'menyimpan',
        'hasil',
        'foto',
        'download',
        'unduh',
        'bagikan',
        'share',
        'galeri',
      ],
      answer:
          'Setelah render selesai, hasil foto muncul di halaman hasil. Anda bisa mencetak foto, memindai QR download dari HP lain, atau memakai tombol "Bagikan Link" untuk menyimpan dan membagikan hasil.',
    ),
    FaqItem(
      id: 'camera',
      question: 'Mengapa kamera tidak dapat digunakan',
      keywords: [
        'kamera',
        'camera',
        'tidak bisa',
        'gagal',
        'hitam',
        'blank',
        'izin',
        'permission',
        'digunakan',
      ],
      answer:
          'Jika kamera tidak bisa digunakan, buka pengaturan HP lalu izinkan akses Kamera untuk POV Studio. Tutup aplikasi lain yang sedang memakai kamera, lalu buka ulang aplikasi. Di emulator, pastikan virtual camera aktif.',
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
