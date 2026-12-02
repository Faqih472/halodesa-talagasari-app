// ============================================================
// tipe_info.dart — DAFTAR JENIS INFO (satu daftar tunggal)
//
// Sebelumnya ada dua pilihan yang tumpang tindih: "jenis postingan"
// (Info Biasa, Kehilangan, Dijual, ...) dan "kategori desa". Sekarang
// warga cukup memilih SATU jenis info yang spesifik, seperti memilih
// layanan di aplikasi pemerintah: tidak ada "Info Biasa" dan tidak ada
// "Lainnya".
//
// Penyimpanan data TIDAK berubah (supaya data lama tetap terbaca):
//   • kategori = nilai kategori yang disimpan di Firestore
//   • jenis    = templat kolom khusus (harga, kontak, waktu, dst.)
// Keduanya ditentukan otomatis dari jenis info yang dipilih.
// ============================================================
import 'models.dart';

class KelompokTipe {
  final String id;
  final String label;
  final String pendek; // untuk tombol kelompok yang ringkas
  const KelompokTipe(this.id, this.label, this.pendek);
}

const List<KelompokTipe> kelompokTipe = [
  KelompokTipe('kabar', '📢 Kabar Resmi Desa', 'Kabar Desa'),
  KelompokTipe('kegiatan', '🎉 Kegiatan & Acara', 'Kegiatan'),
  KelompokTipe('sosial', '🤝 Sosial & Kepedulian', 'Sosial'),
  KelompokTipe('aman', '🛡️ Keamanan & Lingkungan', 'Keamanan'),
  KelompokTipe('ekonomi', '💼 Ekonomi & Usaha', 'Ekonomi'),
  KelompokTipe('didik', '🎓 Pendidikan & Kesehatan', 'Pendidikan'),
];

class TipeInfo {
  final String id;
  final String label; // nama yang jelas dan spesifik
  final String untuk; // satu kalimat: untuk info apa
  final String kelompok;
  final String kategori; // disimpan di field 'kategori'
  final String jenis; // templat kolom khusus ('biasa' = tanpa kolom khusus)
  const TipeInfo(this.id, this.label, this.untuk, this.kelompok, this.kategori,
      {this.jenis = 'biasa'});
}

const List<TipeInfo> semuaTipe = [
  // ── Kabar Resmi Desa
  TipeInfo('pengumuman', 'Pengumuman RT/RW & Desa',
      'Surat edaran, perubahan jam pelayanan, himbauan resmi', 'kabar', 'pengumuman'),
  TipeInfo('rapat', 'Undangan Rapat & Musyawarah',
      'Musyawarah desa, rapat RT/RW', 'kabar', 'rapat'),
  TipeInfo('layanan_kantor', 'Layanan Kantor Desa',
      'Jadwal pelayanan KTP/KK, syarat pengurusan surat', 'kabar', 'layanan_kantor'),
  TipeInfo('transparansi', 'Transparansi Dana Desa',
      'Laporan penggunaan anggaran, hasil pembangunan', 'kabar', 'transparansi'),
  TipeInfo('polling_mini', 'Tanya Cepat ke Warga',
      'Satu pertanyaan, warga langsung memilih jawaban', 'kabar', 'pengumuman',
      jenis: 'polling_mini'),
  // ── Kegiatan & Acara
  TipeInfo('kegiatan', 'Kegiatan Desa',
      'Peringatan hari besar, lomba antar RT', 'kegiatan', 'kegiatan'),
  TipeInfo('galeri', 'Galeri Foto Kegiatan',
      'Dokumentasi foto acara (2 sampai 3 foto terbaik)', 'kegiatan', 'kegiatan',
      jenis: 'galeri'),
  TipeInfo('kerja_bakti', 'Ajakan Kerja Bakti',
      'Jadwal kerja bakti, bersih selokan', 'kegiatan', 'kerja_bakti'),
  TipeInfo('sebelum_sesudah', 'Hasil Kerja Bakti (Sebelum & Sesudah)',
      'Perbandingan foto sebelum dan sesudah perbaikan', 'kegiatan', 'kerja_bakti',
      jenis: 'sebelum_sesudah'),
  TipeInfo('acara_budaya', 'Budaya & Hiburan',
      'Pentas seni, pengajian akbar, bazar', 'kegiatan', 'acara_budaya'),
  TipeInfo('olahraga_pemuda', 'Olahraga & Karang Taruna',
      'Turnamen futsal, kegiatan karang taruna', 'kegiatan', 'olahraga_pemuda'),
  TipeInfo('keagamaan', 'Kegiatan Keagamaan',
      'Jadwal pengajian, pembagian zakat, kegiatan gereja/vihara', 'kegiatan', 'keagamaan'),
  // ── Sosial & Kepedulian
  TipeInfo('kabar_duka', 'Kabar Duka',
      'Berita lelayu warga, waktu dan tempat pemakaman', 'sosial', 'kabar_duka',
      jenis: 'duka'),
  TipeInfo('kabar_bahagia', 'Syukuran & Undangan Hajatan',
      'Pernikahan, khitanan, aqiqah, syukuran', 'sosial', 'kabar_bahagia',
      jenis: 'syukuran'),
  TipeInfo('galang_bantuan', 'Galang Bantuan Warga',
      'Bantuan untuk warga sakit atau terkena musibah', 'sosial', 'galang_bantuan',
      jenis: 'sumbangan'),
  TipeInfo('bantuan_sosial', 'Pembagian Bantuan Sosial',
      'Jadwal pembagian bansos, syarat penerima', 'sosial', 'bantuan_sosial'),
  TipeInfo('kehilangan', 'Kehilangan Barang atau Hewan',
      'Dompet, motor, atau hewan peliharaan yang hilang', 'sosial', 'kehilangan',
      jenis: 'kehilangan'),
  TipeInfo('ditemukan', 'Penemuan Barang',
      'Anda menemukan barang milik orang lain', 'sosial', 'kehilangan',
      jenis: 'ditemukan'),
  // ── Keamanan & Lingkungan
  TipeInfo('keamanan', 'Keamanan & Ronda',
      'Jadwal ronda, imbauan waspada pencurian', 'aman', 'keamanan'),
  TipeInfo('peringatan', 'Peringatan Cuaca & Bencana',
      'Banjir, listrik padam, pohon tumbang', 'aman', 'peringatan'),
  TipeInfo('lingkungan', 'Kebersihan & Sampah',
      'Jadwal angkut sampah, bank sampah', 'aman', 'lingkungan'),
  TipeInfo('infrastruktur', 'Perbaikan Jalan & Fasilitas',
      'Perbaikan jalan, penutupan jalan sementara', 'aman', 'infrastruktur'),
  // ── Ekonomi & Usaha
  TipeInfo('usaha_umkm', 'Usaha & UMKM Warga',
      'Warung baru buka, promo usaha warga', 'ekonomi', 'usaha_umkm'),
  TipeInfo('layanan_jasa', 'Penawaran Jasa Warga',
      'Pasang wifi, servis AC, jasa cuci motor', 'ekonomi', 'layanan_jasa'),
  TipeInfo('jual_beli', 'Jual Barang Warga',
      'Motor bekas, hasil kebun, perabot', 'ekonomi', 'jual_beli',
      jenis: 'dijual'),
  TipeInfo('pasar_murah', 'Pasar Murah & Promo',
      'Operasi pasar, diskon sembako', 'ekonomi', 'pasar_murah'),
  TipeInfo('ketenagakerjaan', 'Lowongan Kerja',
      'Pabrik atau toko sekitar membuka lowongan', 'ekonomi', 'ketenagakerjaan',
      jenis: 'lowongan'),
  // ── Pendidikan & Kesehatan
  TipeInfo('pendidikan', 'Pendidikan & Kursus',
      'Pendaftaran sekolah, bimbingan belajar gratis', 'didik', 'pendidikan'),
  TipeInfo('beasiswa', 'Beasiswa & Pelatihan',
      'Info beasiswa, pelatihan kerja gratis', 'didik', 'beasiswa'),
  TipeInfo('kesehatan', 'Posyandu & Kesehatan',
      'Jadwal posyandu, imunisasi, donor darah', 'didik', 'kesehatan'),
];

/// Jenis yang berdiri sendiri (punya tipe sendiri walau kategorinya sama dengan tipe lain).
const Set<String> _jenisKhusus = {
  'ditemukan',
  'sebelum_sesudah',
  'galeri',
  'polling_mini',
};

TipeInfo tipeDariId(String id) =>
    semuaTipe.firstWhere((t) => t.id == id, orElse: () => semuaTipe.first);

/// Tentukan jenis info sebuah postingan. Data lama (Info Biasa / kategori
/// kustom) otomatis dikelompokkan ke jenis yang paling dekat.
TipeInfo tipeDariNews(NewsModel n) {
  if (_jenisKhusus.contains(n.jenis)) {
    return semuaTipe.firstWhere((t) => t.jenis == n.jenis);
  }
  return semuaTipe.firstWhere(
    (t) => t.kategori == n.kategori && !_jenisKhusus.contains(t.jenis),
    orElse: () => semuaTipe.first,
  );
}
