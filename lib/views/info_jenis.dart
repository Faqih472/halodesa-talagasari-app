// ============================================================
// info_jenis.dart — JENIS INFO WARGA + tampilan khusus di Beranda
//   Jenis: Info Biasa, Kehilangan, Ditemukan, Dijual, Dicari, Sumbangan,
//   Pinjam/Barter, Kabar Duka, Syukuran, Sebelum-Sesudah, Galeri, Polling Mini.
//   Tiap jenis punya contoh judul/isi, kolom tambahan, dan tampilan kartu sendiri.
//   Semua data di Firestore (gratis). Foto base64.
// ============================================================
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show TextInputFormatter, TextEditingValue, TextSelection;
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../core/core.dart';
import '../core/models.dart';
import '../core/tipe_info.dart';
import '../core/ui_helpers.dart';


// ─────────────────────────────────────────────────────────────
// FORMAT RUPIAH: 1500000 -> Rp 1.500.000 (kolom harga & gaji)
// Angka yang diikuti "juta/ribu/jt/rb" dibiarkan apa adanya.
// ─────────────────────────────────────────────────────────────
const Set<String> kolomRupiah = {'harga', 'gaji'};

final RegExp _poleAngka = RegExp(r'\d[\d.,]*');
final RegExp _satuanTeks = RegExp(r'^\s*(juta|jt|ribu|rb|k\b|miliar|m\b)', caseSensitive: false);

String _beriTitik(String digit) {
  final b = StringBuffer();
  for (int i = 0; i < digit.length; i++) {
    if (i > 0 && (digit.length - i) % 3 == 0) b.write('.');
    b.write(digit[i]);
  }
  return b.toString();
}

/// Sisipkan titik ribuan saja (dipakai saat mengetik).
String titikRibuan(String t) => t.replaceAllMapped(_poleAngka, (m) {
      if (_satuanTeks.hasMatch(t.substring(m.end))) return m[0]!;
      final d = m[0]!.replaceAll(RegExp(r'[.,]'), '');
      return _beriTitik(d);
    });

/// Rapikan jadi "Rp 1.500.000" (dipakai saat menyimpan & menampilkan).
String rapikanRupiah(String t) {
  return t.replaceAllMapped(RegExp(r'(Rp\.?\s*)?(\d[\d.,]*)', caseSensitive: false), (m) {
    if (_satuanTeks.hasMatch(t.substring(m.end))) return m[0]!;
    final d = m[2]!.replaceAll(RegExp(r'[.,]'), '');
    if (d.length < 4 && m[1] == null) return m[0]!;
    return 'Rp ${_beriTitik(d)}';
  });
}

class RupiahInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue lama, TextEditingValue baru) {
    final teks = titikRibuan(baru.text);
    if (teks == baru.text) return baru;
    // posisi kursor: hitung jumlah karakter non-titik di kiri kursor
    final kiri = baru.text.substring(0, baru.selection.baseOffset.clamp(0, baru.text.length));
    final n = kiri.replaceAll('.', '').length;
    int pos = 0, hitung = 0;
    while (pos < teks.length && hitung < n) {
      if (teks[pos] != '.') hitung++;
      pos++;
    }
    return TextEditingValue(text: teks, selection: TextSelection.collapsed(offset: pos));
  }
}

class EkstraField {
  final String key;
  final String label;
  final String hint;
  final IconData ikon;
  final int baris;
  const EkstraField(this.key, this.label, this.hint, this.ikon, {this.baris = 1});
}

class JenisInfo {
  final String id;
  final String label;
  final IconData ikon;
  final Color warna;
  final String ringkas;
  final String kategori; // kategori Beranda yang dipakai
  final int hari; // lama tayang awal
  final String contohJudul;
  final String contohIsi;
  final List<EkstraField> ekstra;
  final String? fotoBantu;
  final int fotoMin;
  const JenisInfo(this.id, this.label, this.ikon, this.warna, this.ringkas, this.kategori, this.hari,
      this.contohJudul, this.contohIsi,
      {this.ekstra = const [], this.fotoBantu, this.fotoMin = 0});
}

const List<JenisInfo> jenisInfo = [
  JenisInfo('biasa', 'Info Biasa', Icons.article_outlined, Color(0xFF2E7D32),
      'Pengumuman atau kabar umum untuk warga.', 'pengumuman', 14,
      'Jadwal Kerja Bakti RT 03',
      'Kerja bakti membersihkan selokan hari Minggu pukul 07.00. Mohon warga membawa sapu dan cangkul.'),
  JenisInfo('kehilangan', 'Kehilangan', Icons.search, Color(0xFFE65100),
      'Barang atau hewan Anda hilang.', 'kehilangan', 7,
      'Kucing oren hilang di sekitar Blok C',
      'Kucing oren bernama Mimi, ekor pendek, memakai kalung biru. Terakhir terlihat Selasa sore. Mohon info jika melihatnya.',
      ekstra: [
        EkstraField('terakhir', 'Terakhir terlihat di', 'Contoh: Dekat warung Bu Ani, Blok C', Icons.place_outlined),
        EkstraField('kontak', 'Hubungi (WhatsApp)', 'Contoh: 0812xxxxxxx', Icons.phone_outlined),
      ],
      fotoBantu: 'Foto jelas barang atau hewan sangat membantu.'),
  JenisInfo('ditemukan', 'Ditemukan', Icons.volunteer_activism_outlined, Color(0xFF00897B),
      'Anda menemukan barang milik orang lain.', 'kehilangan', 7,
      'Ditemukan dompet cokelat di dekat masjid',
      'Ditemukan dompet cokelat berisi kartu identitas. Pemilik silakan menghubungi dan menyebutkan ciri isinya.',
      ekstra: [
        EkstraField('terakhir', 'Ditemukan di', 'Contoh: Depan Masjid Al-Ikhlas', Icons.place_outlined),
        EkstraField('kontak', 'Hubungi (WhatsApp)', 'Contoh: 0812xxxxxxx', Icons.phone_outlined),
      ]),
  JenisInfo('dijual', 'Dijual', Icons.sell_outlined, Color(0xFFAD1457),
      'Jual barang atau hasil kebun ke tetangga.', 'jual_beli', 14,
      'Dijual sepeda anak masih bagus',
      'Sepeda anak usia 6 sampai 9 tahun, kondisi baik, ban baru diganti. Bisa dilihat langsung di rumah.',
      ekstra: [
        EkstraField('harga', 'Harga', 'Contoh: Rp 350.000 (bisa nego)', Icons.payments_outlined),
        EkstraField('kontak', 'Hubungi (WhatsApp)', 'Contoh: 0812xxxxxxx', Icons.phone_outlined),
      ],
      fotoBantu: 'Tambahkan foto barang dari beberapa sisi.'),
  JenisInfo('sumbangan', 'Sumbangan & Bantuan', Icons.favorite_border, Color(0xFFD81B60),
      'Menggalang atau membagikan bantuan.', 'galang_bantuan', 14,
      'Galang bantuan untuk warga yang sakit',
      'Bapak Ahmad (RT 02) sedang dirawat. Mari bantu meringankan biaya sesuai kemampuan. Penyaluran dilaporkan di sini.',
      ekstra: [
        EkstraField('rekening', 'Cara menyalurkan', 'Contoh: Diserahkan ke Ketua RT 02, atau transfer ke rekening ...', Icons.account_balance_wallet_outlined, baris: 2),
        EkstraField('kontak', 'Penanggung jawab', 'Contoh: Pak RT 02 (0812xxxxxxx)', Icons.phone_outlined),
      ]),
  JenisInfo('duka', 'Kabar Duka', Icons.spa_outlined, Color(0xFF455A64),
      'Berita lelayu warga. Tampil khusus dan tenang di Beranda.', 'kabar_duka', 3,
      'Innalillahi wa inna ilaihi raji\'un',
      'Telah berpulang Bapak/Ibu ... warga RT 02/RW 05, pada hari ... Mohon dimaafkan segala kesalahannya dan doa terbaik untuk almarhum/almarhumah.',
      ekstra: [
        EkstraField('waktu', 'Waktu pemakaman', 'Contoh: Kamis, 13.00 WIB', Icons.schedule),
        EkstraField('tempat', 'Rumah duka / tempat pemakaman', 'Contoh: Blok B3 No. 7 / TPU Talagasari', Icons.place_outlined),
      ]),
  JenisInfo('syukuran', 'Syukuran & Undangan', Icons.celebration_outlined, Color(0xFFF9A825),
      'Kabar bahagia, hajatan, atau undangan acara.', 'kabar_bahagia', 7,
      'Undangan syukuran khitanan',
      'Dengan penuh syukur kami mengundang Bapak/Ibu/Saudara untuk hadir pada acara syukuran khitanan putra kami.',
      ekstra: [
        EkstraField('waktu', 'Hari dan jam', 'Contoh: Minggu, 10.00 WIB', Icons.schedule),
        EkstraField('tempat', 'Tempat', 'Contoh: Blok A3 No. 12', Icons.place_outlined),
      ]),
  JenisInfo('sebelum_sesudah', 'Sebelum & Sesudah', Icons.compare_outlined, Color(0xFF00838F),
      'Tunjukkan hasil kerja bakti atau perbaikan dengan geser foto.', 'kerja_bakti', 30,
      'Selokan RW 05 kini bersih dan lancar',
      'Berkat kerja bakti warga RW 05, selokan yang tersumbat sudah dibersihkan dan air kembali mengalir. Terima kasih semua!',
      fotoBantu: 'Pilih TEPAT 2 foto: yang pertama SEBELUM, yang kedua SESUDAH.',
      fotoMin: 2),
  JenisInfo('galeri', 'Galeri Kegiatan', Icons.photo_library_outlined, Color(0xFF7B1FA2),
      'Foto-foto acara seperti 17 Agustus atau pengajian.', 'kegiatan', 30,
      'Foto seru lomba 17 Agustus di RW 03',
      'Dokumentasi lomba balap karung, tarik tambang, dan makan kerupuk. Terima kasih kepada panitia dan semua warga yang hadir!',
      fotoBantu: 'Pilih 2 sampai 3 foto terbaik.',
      fotoMin: 2),
  // Info LOWONGAN KERJA = postingan biasa di Beranda (gambar + info lengkap + kontak).
  // BUKAN fitur Lowongan di modul Jasa (itu [HIDDEN-FITUR]).
  JenisInfo('lowongan', 'Lowongan Kerja', Icons.work_outline, Color(0xFF1565C0),
      'Info lowongan kerja lengkap dengan gambar dan kontak untuk melamar.', 'ketenagakerjaan', 14,
      'Lowongan Operator Produksi di PT [Nama Perusahaan]',
      'Dibuka lowongan operator produksi, jumlah 5 orang. Syarat: pendidikan minimal SMA/SMK, usia maksimal 30 tahun, sehat jasmani, bersedia kerja shift. Kirim lamaran dan CV ke kontak di bawah paling lambat batas melamar.',
      ekstra: [
        EkstraField('perusahaan', 'Nama perusahaan / usaha', 'Contoh: PT Maju Jaya', Icons.business_outlined),
        EkstraField('posisi', 'Posisi yang dibuka', 'Contoh: Operator Produksi (5 orang)', Icons.badge_outlined),
        EkstraField('gaji', 'Gaji (opsional)', 'Contoh: Rp 3.500.000 - Rp 4.500.000', Icons.payments_outlined),
        EkstraField('batas', 'Batas melamar', 'Contoh: 30 Desember 2026', Icons.event_outlined),
        EkstraField('wa', 'WhatsApp / No. telepon', 'Contoh: 0812xxxxxxx', Icons.phone_outlined),
        EkstraField('email', 'Email (opsional)', 'Contoh: hrd@perusahaan.com', Icons.email_outlined),
      ],
      fotoBantu: 'Tambahkan gambar atau poster lowongan agar jelas.'),
  JenisInfo('polling_mini', 'Tanya Cepat', Icons.poll_outlined, Color(0xFF3949AB),
      'Satu pertanyaan cepat, warga langsung memilih.', 'pengumuman', 7,
      'Kerja bakti enaknya hari apa?',
      'Mari tentukan hari kerja bakti bulan ini supaya sebanyak mungkin warga bisa ikut.',
      ekstra: [
        EkstraField('opsi', 'Pilihan jawaban (satu baris satu, 2 sampai 4)', 'Sabtu pagi\nMinggu pagi\nMinggu sore', Icons.list_alt, baris: 4),
      ]),
];

JenisInfo jenisDari(String id) => jenisInfo.firstWhere((j) => j.id == id, orElse: () => jenisInfo.first);

const Map<String, Color> temaWarna = {
  'hijau': Color(0xFF2E7D32),
  'biru': Color(0xFF1565C0),
  'kuning': Color(0xFFF9A825),
  'oranye': Color(0xFFEF6C00),
  'ungu': Color(0xFF6A1B9A),
  'merah': Color(0xFFC62828),
};

/// Warna aksen kartu: tema pilihan > warna jenis > null (pakai warna kategori)
Color? warnaAksen(NewsModel n) {
  if (n.tema.isNotEmpty && temaWarna.containsKey(n.tema)) return temaWarna[n.tema];
  if (n.jenis != 'biasa') return jenisDari(n.jenis).warna;
  return null;
}

// ─────────────────────────────────────────────────────────────
// PEMILIH JENIS (di formulir)
// ─────────────────────────────────────────────────────────────
class PilihJenisInfo extends StatelessWidget {
  final String terpilih;
  final void Function(JenisInfo) onPilih;
  const PilihJenisInfo({super.key, required this.terpilih, required this.onPilih});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 1.05,
        children: [
          for (final j in jenisInfo)
            InkWell(
              onTap: () => onPilih(j),
              borderRadius: BorderRadius.circular(14),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: terpilih == j.id ? j.warna : j.warna.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: terpilih == j.id ? j.warna : j.warna.withOpacity(0.25), width: 1.5),
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(j.ikon, size: 26, color: terpilih == j.id ? Colors.white : j.warna),
                  const SizedBox(height: 5),
                  Text(j.label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: terpilih == j.id ? Colors.white : j.warna)),
                ]),
              ),
            ),
        ],
      ),
      const SizedBox(height: 8),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
            color: jenisDari(terpilih).warna.withOpacity(0.08), borderRadius: BorderRadius.circular(10)),
        child: Text(jenisDari(terpilih).ringkas,
            style: TextStyle(fontSize: 12.5, color: jenisDari(terpilih).warna, fontWeight: FontWeight.w600)),
      ),
    ]);
  }
}

/// Pilihan tingkat kepentingan info (khusus Admin). 0 biasa, 1 penting, 2 sangat penting.
class PilihPrioritasInfo extends StatelessWidget {
  final int nilai;
  final ValueChanged<int> onPilih;
  const PilihPrioritasInfo({super.key, required this.nilai, required this.onPilih});

  static Color warna(int p) =>
      p >= 2 ? Colors.red.shade700 : (p == 1 ? Colors.orange.shade800 : Colors.grey.shade600);

  static IconData ikon(int p) => p >= 2
      ? Icons.priority_high_rounded
      : (p == 1 ? Icons.push_pin_outlined : Icons.horizontal_rule_rounded);

  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: 8, runSpacing: 6, children: [
      for (int p = 0; p <= 2; p++)
        ChoiceChip(
          avatar: Icon(ikon(p), size: 16, color: nilai == p ? Colors.white : warna(p)),
          label: Text(NewsModel.labelPrioritas(p),
              style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: nilai == p ? Colors.white : AppTheme.textPrimary)),
          selected: nilai == p,
          selectedColor: warna(p),
          showCheckmark: false,
          onSelected: (_) => onPilih(p),
        ),
    ]);
  }
}

/// Lencana kecil "Penting" / "Sangat Penting" di kartu Beranda.
class BadgePrioritas extends StatelessWidget {
  final int prioritas;
  const BadgePrioritas({super.key, required this.prioritas});

  @override
  Widget build(BuildContext context) {
    if (prioritas <= 0) return const SizedBox.shrink();
    final w = PilihPrioritasInfo.warna(prioritas);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
            color: w.withOpacity(0.12),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: w.withOpacity(0.5))),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(PilihPrioritasInfo.ikon(prioritas), size: 13, color: w),
          const SizedBox(width: 4),
          Text(NewsModel.labelPrioritas(prioritas).toUpperCase(),
              style: TextStyle(
                  fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 0.4, color: w)),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// PEMILIH JENIS INFO (satu daftar tunggal, dikelompokkan)
// Dipakai di form (Ajukan/Buat Info) dan di Beranda (tabel pilihan).
// ─────────────────────────────────────────────────────────────
const Map<String, Color> _warnaKelompokTipe = {
  'kabar': Color(0xFF2E7D32),
  'kegiatan': Color(0xFF6A1B9A),
  'sosial': Color(0xFFD81B60),
  'aman': Color(0xFFE65100),
  'ekonomi': Color(0xFF1565C0),
  'didik': Color(0xFF00838F),
};

const Map<String, IconData> _ikonKelompokTipe = {
  'kabar': Icons.campaign_outlined,
  'kegiatan': Icons.event_outlined,
  'sosial': Icons.volunteer_activism_outlined,
  'aman': Icons.shield_outlined,
  'ekonomi': Icons.storefront_outlined,
  'didik': Icons.school_outlined,
};

Color warnaTipe(TipeInfo t) => t.jenis != 'biasa'
    ? jenisDari(t.jenis).warna
    : (_warnaKelompokTipe[t.kelompok] ?? const Color(0xFF2E7D32));

IconData ikonTipe(TipeInfo t) => t.jenis != 'biasa'
    ? jenisDari(t.jenis).ikon
    : (_ikonKelompokTipe[t.kelompok] ?? Icons.article_outlined);

/// Contoh judul + isi untuk sebuah jenis info.
(String, String) contohTipe(TipeInfo t) {
  if (t.jenis != 'biasa') {
    final j = jenisDari(t.jenis);
    return (j.contohJudul, j.contohIsi);
  }
  return contohKategori[t.kategori] ??
      (jenisInfo.first.contohJudul, jenisInfo.first.contohIsi);
}

/// Bottom sheet pilih jenis info. Ringkas: 6 tombol kelompok di atas, lalu
/// hanya jenis di kelompok terpilih yang tampil (tanpa scroll panjang).
/// [jumlah] (opsional) menampilkan banyaknya info tayang per jenis (Beranda).
Future<TipeInfo?> pilihTipeInfo({
  String? sekarang,
  bool staf = false,
  Map<String, int>? jumlah,
  String judul = 'Pilih jenis info',
  String sub = 'Pilih kelompok, lalu pilih jenis yang sesuai.',
}) {
  String kelompok = sekarang != null
      ? tipeDariId(sekarang).kelompok
      : kelompokTipe.first.id;
  return Get.bottomSheet<TipeInfo>(
    StatefulBuilder(builder: (ctx, setS) {
      final daftar = tipeTampil().where((t) => t.kelompok == kelompok).toList();
      final Color wk = _warnaKelompokTipe[kelompok] ?? const Color(0xFF2E7D32);
      return Container(
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 16),
        child: SafeArea(
          top: false,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 10),
            Align(
                alignment: Alignment.centerLeft,
                child: Text(judul,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17))),
            Align(
                alignment: Alignment.centerLeft,
                child: Text(sub,
                    style: TextStyle(fontSize: 12, color: AppTheme.textSecondary))),
            const SizedBox(height: 10),
            // 6 tombol kelompok (3 x 2)
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 7,
              crossAxisSpacing: 7,
              childAspectRatio: 1.75,
              children: [
                for (final g in kelompokTipe)
                  Builder(builder: (_) {
                    final w = _warnaKelompokTipe[g.id] ?? const Color(0xFF2E7D32);
                    final aktif = g.id == kelompok;
                    final int? total = jumlah == null
                        ? null
                        : semuaTipe
                            .where((t) => t.kelompok == g.id)
                            .fold<int>(0, (a, t) => a + (jumlah[t.id] ?? 0));
                    return InkWell(
                      onTap: () => setS(() => kelompok = g.id),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                        decoration: BoxDecoration(
                          color: aktif ? w : w.withOpacity(0.07),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: aktif ? w : w.withOpacity(0.25)),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(_ikonKelompokTipe[g.id] ?? Icons.article_outlined,
                                size: 20, color: aktif ? Colors.white : w),
                            const SizedBox(height: 3),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                  total == null ? g.pendek : '${g.pendek} · $total',
                                  maxLines: 1,
                                  style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: aktif ? Colors.white : w)),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
            const SizedBox(height: 10),
            // Daftar jenis di kelompok terpilih (maks. 7, muat satu layar)
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final t in daftar)
                    Builder(builder: (_) {
                      final w = warnaTipe(t);
                      final pilih = t.id == sekarang;
                      final int? n = jumlah?[t.id];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 5),
                        decoration: BoxDecoration(
                          color: pilih ? w.withOpacity(0.10) : AppTheme.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: pilih ? w : Colors.grey.shade300,
                              width: pilih ? 1.5 : 1),
                        ),
                        child: ListTile(
                          dense: true,
                          visualDensity: VisualDensity.compact,
                          onTap: () => Get.back(result: t),
                          leading: Icon(ikonTipe(t), size: 22, color: w),
                          title: Text(
                              AppUtils.labelKategoriForm(t.kategori, t.label, staf),
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 13.5)),
                          subtitle: Text(t.untuk,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11.5)),
                          trailing: pilih
                              ? Icon(Icons.check_circle, color: w)
                              : (n != null
                                  ? Text('$n',
                                      style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          color: n > 0 ? w : Colors.grey.shade500))
                                  : null),
                        ),
                      );
                    }),
                ],
              ),
            ),
          ]),
        ),
      );
    }),
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
  );
}

class PilihTemaInfo extends StatelessWidget {
  final String tema;
  final ValueChanged<String> onPilih;
  const PilihTemaInfo({super.key, required this.tema, required this.onPilih});

  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: 10, runSpacing: 6, children: [
      InkWell(
        onTap: () => onPilih(''),
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: tema.isEmpty ? Colors.black87 : Colors.grey.shade400, width: tema.isEmpty ? 2.5 : 1)),
          child: const Icon(Icons.auto_awesome, size: 18, color: Colors.grey),
        ),
      ),
      for (final e in temaWarna.entries)
        InkWell(
          onTap: () => onPilih(e.key),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
                color: e.value,
                shape: BoxShape.circle,
                border: Border.all(color: tema == e.key ? Colors.black87 : Colors.transparent, width: 2.5)),
            child: tema == e.key ? const Icon(Icons.check, color: Colors.white, size: 18) : null,
          ),
        ),
    ]);
  }
}

// ─────────────────────────────────────────────────────────────
// LABEL JENIS + KOLOM TAMBAHAN (di kartu)
// ─────────────────────────────────────────────────────────────
class LabelJenisInfo extends StatelessWidget {
  final NewsModel n;
  const LabelJenisInfo({super.key, required this.n});

  @override
  Widget build(BuildContext context) {
    if (n.jenis == 'biasa') return const SizedBox.shrink();
    final j = jenisDari(n.jenis);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: j.warna, borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(j.ikon, size: 14, color: Colors.white),
        const SizedBox(width: 5),
        Text(j.label.toUpperCase(),
            style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: .4)),
      ]),
    );
  }
}

class EkstraInfo extends StatelessWidget {
  final NewsModel n;
  const EkstraInfo({super.key, required this.n});

  @override
  Widget build(BuildContext context) {
    final j = jenisDari(n.jenis);
    final rows = <Widget>[];
    for (final f in j.ekstra) {
      dynamic v = n.ekstra[f.key];
      if (v is List && v.isNotEmpty) v = v.map((e) => '$e').join(' • ');
      if (v is String && kolomRupiah.contains(f.key)) v = rapikanRupiah(v);
      if (v is String && v.trim().isNotEmpty) {
        rows.add(Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(f.ikon, size: 15, color: j.warna),
            const SizedBox(width: 6),
            Expanded(
                child: Text.rich(TextSpan(children: [
              TextSpan(text: '${f.label.split('(').first.trim()}: ', style: const TextStyle(fontWeight: FontWeight.w700)),
              TextSpan(text: v),
            ]), style: const TextStyle(fontSize: 12.5, height: 1.35))),
          ]),
        ));
      }
    }
    if (rows.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
      decoration: BoxDecoration(color: j.warna.withOpacity(0.08), borderRadius: BorderRadius.circular(10)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: rows),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// FOTO KHUSUS: sebelum-sesudah (geser) dan galeri (mosaik)
// ─────────────────────────────────────────────────────────────
class SebelumSesudah extends StatefulWidget {
  final String sebelum;
  final String sesudah;
  final double radius;
  const SebelumSesudah({super.key, required this.sebelum, required this.sesudah, this.radius = 14});

  @override
  State<SebelumSesudah> createState() => _SebelumSesudahState();
}

class _SebelumSesudahState extends State<SebelumSesudah> {
  double _pos = 0.5;

  Widget _label(String t, Alignment a, Color c) => Align(
        alignment: a,
        child: Container(
          margin: const EdgeInsets.all(8),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(8)),
          child: Text(t, style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.bold)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.radius),
      child: SizedBox(
        height: 230,
        child: LayoutBuilder(builder: (context, c) {
          final w = c.maxWidth;
          return GestureDetector(
            onHorizontalDragUpdate: (d) => setState(() => _pos = (_pos + d.delta.dx / w).clamp(0.02, 0.98)),
            onTapDown: (d) => setState(() => _pos = (d.localPosition.dx / w).clamp(0.02, 0.98)),
            child: Stack(children: [
              Positioned.fill(child: ImageUtil.image(widget.sesudah, fit: BoxFit.cover)),
              Positioned.fill(
                child: ClipRect(
                  clipper: _PotongKiri(_pos),
                  child: ImageUtil.image(widget.sebelum, fit: BoxFit.cover),
                ),
              ),
              _label('SEBELUM', Alignment.topLeft, Colors.red.shade700),
              _label('SESUDAH', Alignment.topRight, Colors.green.shade700),
              Positioned(
                left: w * _pos - 1.5,
                top: 0,
                bottom: 0,
                child: Container(width: 3, color: Colors.white),
              ),
              Positioned(
                left: w * _pos - 17,
                top: 230 / 2 - 17,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                      color: AppTheme.surface, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.black38, blurRadius: 6)]),
                  child: const Icon(Icons.compare_arrows, size: 20),
                ),
              ),
            ]),
          );
        }),
      ),
    );
  }
}

class _PotongKiri extends CustomClipper<Rect> {
  final double p;
  _PotongKiri(this.p);
  @override
  Rect getClip(Size s) => Rect.fromLTWH(0, 0, s.width * p, s.height);
  @override
  bool shouldReclip(_PotongKiri o) => o.p != p;
}

class GaleriMosaik extends StatelessWidget {
  final List<String> foto;
  final double radius;
  const GaleriMosaik({super.key, required this.foto, this.radius = 14});

  Widget _img(String f) => GestureDetector(
        onTap: () => tampilkanFoto(f),
        child: ImageUtil.image(f, fit: BoxFit.cover),
      );

  @override
  Widget build(BuildContext context) {
    if (foto.length < 2) return foto.isEmpty ? const SizedBox.shrink() : fotoFull(foto.first, radius: 14);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        height: 240,
        child: foto.length == 2
            ? Row(children: [
                Expanded(child: SizedBox.expand(child: _img(foto[0]))),
                const SizedBox(width: 3),
                Expanded(child: SizedBox.expand(child: _img(foto[1]))),
              ])
            : Row(children: [
                Expanded(flex: 3, child: SizedBox.expand(child: _img(foto[0]))),
                const SizedBox(width: 3),
                Expanded(
                    flex: 2,
                    child: Column(children: [
                      Expanded(child: SizedBox.expand(child: _img(foto[1]))),
                      const SizedBox(height: 3),
                      Expanded(child: SizedBox.expand(child: _img(foto[2]))),
                    ])),
              ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// TANYA CEPAT (polling mini di dalam info)
// ─────────────────────────────────────────────────────────────
class PollingMini extends StatelessWidget {
  final NewsModel n;
  const PollingMini({super.key, required this.n});

  @override
  Widget build(BuildContext context) {
    final opsi = n.ekstra['opsi'] is List ? (n.ekstra['opsi'] as List).map((e) => '$e').toList() : <String>[];
    if (opsi.length < 2) return const SizedBox.shrink();
    final uid = Get.find<AuthController>().currentUser.value?.uid ?? '';
    final col = FirebaseFirestore.instance.collection('announcements').doc(n.id).collection('pilih');
    final warna = warnaAksen(n) ?? const Color(0xFF3949AB);
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: col.limit(500).snapshots(),
      builder: (context, snap) {
        final hitung = List<int>.filled(opsi.length, 0);
        int milik = -1;
        for (final d in snap.data?.docs ?? const <QueryDocumentSnapshot<Map<String, dynamic>>>[]) {
          final i = (d.data()['i'] as num?)?.toInt() ?? -1;
          if (i >= 0 && i < opsi.length) hitung[i]++;
          if (d.id == uid) milik = i;
        }
        final total = hitung.fold<int>(0, (a, b) => a + b);
        final sudah = milik >= 0;
        return Container(
          margin: const EdgeInsets.only(top: 10),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: warna.withOpacity(0.07), borderRadius: BorderRadius.circular(12)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(Icons.poll_outlined, size: 16, color: warna),
              const SizedBox(width: 6),
              Text(sudah ? 'Terima kasih, suara Anda tercatat' : 'Ketuk satu pilihan untuk menjawab',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: warna)),
            ]),
            for (var i = 0; i < opsi.length; i++)
              Padding(
                padding: const EdgeInsets.only(top: 7),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: uid.isEmpty
                      ? null
                      : () async {
                          try {
                            await col.doc(uid).set({'i': i, 'at': Timestamp.now()});
                          } catch (_) {
                            showSnack(false, '', 'Gagal menyimpan suara. Coba lagi.');
                          }
                        },
                  child: Stack(children: [
                    Container(
                      height: 38,
                      decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: milik == i ? warna : Colors.grey.shade300, width: milik == i ? 2 : 1)),
                    ),
                    if (sudah && total > 0)
                      FractionallySizedBox(
                        widthFactor: (hitung[i] / total).clamp(0.02, 1.0),
                        child: Container(
                            height: 38,
                            decoration: BoxDecoration(color: warna.withOpacity(0.22), borderRadius: BorderRadius.circular(10))),
                      ),
                    Positioned.fill(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(children: [
                          Expanded(child: Text(opsi[i], style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                          if (sudah) Text('${(hitung[i] * 100 / (total == 0 ? 1 : total)).round()}%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        ]),
                      ),
                    ),
                  ]),
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('$total suara', style: TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
            ),
          ]),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────
// BANNER GESER DI BERANDA (info pilihan Admin)
// ─────────────────────────────────────────────────────────────
class BannerBeranda extends StatefulWidget {
  final List<NewsModel> daftar;
  final void Function(NewsModel) onTap;
  const BannerBeranda({super.key, required this.daftar, required this.onTap});

  @override
  State<BannerBeranda> createState() => _BannerBerandaState();
}

class _BannerBerandaState extends State<BannerBeranda> {
  final _pc = PageController(viewportFraction: 0.92);
  int _i = 0;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || widget.daftar.length < 2 || !_pc.hasClients) return;
      _pc.animateToPage((_i + 1) % widget.daftar.length,
          duration: const Duration(milliseconds: 500), curve: Curves.easeInOut);
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final list = widget.daftar;
    if (list.isEmpty) return const SizedBox.shrink();
    return Column(children: [
      const SizedBox(height: 10),
      SizedBox(
        height: 150,
        child: PageView.builder(
          controller: _pc,
          itemCount: list.length,
          onPageChanged: (v) => setState(() => _i = v),
          itemBuilder: (_, k) {
            final n = list[k];
            final warna = warnaAksen(n) ?? const Color(0xFF2E7D32);
            final foto = n.semuaFoto.isNotEmpty ? n.semuaFoto.first : '';
            return GestureDetector(
              onTap: () => widget.onTap(n),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 5),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: LinearGradient(colors: [warna, warna.withOpacity(0.7)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  boxShadow: [BoxShadow(color: warna.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4))],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Stack(children: [
                    if (foto.isNotEmpty) Positioned.fill(child: ImageUtil.image(foto, fit: BoxFit.cover)),
                    if (foto.isNotEmpty)
                      Positioned.fill(
                          child: Container(
                              decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [Colors.black.withOpacity(0.1), Colors.black.withOpacity(0.75)])))),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.end, children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                          decoration: BoxDecoration(color: Colors.white.withOpacity(0.25), borderRadius: BorderRadius.circular(12)),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(n.jenis == 'biasa' ? Icons.push_pin : jenisDari(n.jenis).ikon, size: 13, color: Colors.white),
                            const SizedBox(width: 4),
                            Text(n.jenis == 'biasa' ? 'SOROTAN DESA' : jenisDari(n.jenis).label.toUpperCase(),
                                style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
                          ]),
                        ),
                        const SizedBox(height: 6),
                        Text(n.judul,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800, height: 1.2)),
                        const SizedBox(height: 2),
                        const Text('Ketuk untuk membaca', style: TextStyle(color: Colors.white70, fontSize: 11.5)),
                      ]),
                    ),
                  ]),
                ),
              ),
            );
          },
        ),
      ),
      if (list.length > 1)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var k = 0; k < list.length; k++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: _i == k ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                    color: _i == k ? const Color(0xFF2E7D32) : Colors.grey.shade300, borderRadius: BorderRadius.circular(3)),
              ),
          ]),
        ),
    ]);
  }
}

// ─────────────────────────────────────────────────────────────
// KABAR DUKA: strip tenang di atas Beranda selama beberapa hari
// ─────────────────────────────────────────────────────────────
class StripDuka extends StatelessWidget {
  final List<NewsModel> daftar;
  final void Function(NewsModel) onTap;
  const StripDuka({super.key, required this.daftar, required this.onTap});

  @override
  Widget build(BuildContext context) {
    if (daftar.isEmpty) return const SizedBox.shrink();
    return Column(children: [
      for (final n in daftar.take(2))
        GestureDetector(
          onTap: () => onTap(n),
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF37474F),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(children: [
              const Text('🕊️', style: TextStyle(fontSize: 26)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('KABAR DUKA', style: TextStyle(color: Colors.white60, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
                  const SizedBox(height: 2),
                  Text(n.judul, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
                  if ('${n.ekstra['waktu'] ?? ''}'.isNotEmpty)
                    Text('Pemakaman: ${n.ekstra['waktu']}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ]),
              ),
              const Icon(Icons.chevron_right, color: Colors.white54),
            ]),
          ),
        ),
    ]);
  }
}

/// Contoh judul + isi untuk setiap kategori. Terisi otomatis saat kategori diganti.
/// Bagian dalam [ ] adalah isian yang tinggal diganti.
const Map<String, (String, String)> contohKategori = {
  'pengumuman': ('Pengumuman Libur Pelayanan Kantor Desa',
      'Diberitahukan kepada seluruh warga bahwa pelayanan Kantor Desa Talagasari libur pada [tanggal] dalam rangka [alasan]. Pelayanan dibuka kembali pada [tanggal]. Mohon maaf atas ketidaknyamanannya.'),
  'rapat': ('Undangan Musyawarah Desa',
      'Mengundang Bapak/Ibu perwakilan warga untuk hadir pada musyawarah desa.\nHari/tanggal: [hari, tanggal]\nPukul: [jam] WIB\nTempat: [Balai Desa]\nAcara: [pokok bahasan]\nMohon hadir tepat waktu.'),
  'layanan_kantor': ('Jadwal dan Syarat Pengurusan KTP/KK',
      'Pelayanan KTP/KK di Kantor Desa: [hari] pukul [jam]. Syarat: fotokopi KK, surat pengantar RT/RW, dan [berkas lain]. Pengurusan tidak dipungut biaya.'),
  'transparansi': ('Laporan Penggunaan Dana Desa Tahun [tahun]',
      'Berikut ringkasan penggunaan dana desa: pembangunan [nama kegiatan] sebesar Rp [jumlah], kegiatan [nama kegiatan] sebesar Rp [jumlah]. Warga yang ingin bertanya dapat datang ke Kantor Desa.'),
  'kegiatan': ('Lomba 17 Agustus Antar RT',
      'Mari ikut memeriahkan lomba antar RT.\nWaktu: [hari, tanggal] pukul [jam]\nTempat: [lokasi]\nCabang lomba: [daftar lomba]\nPendaftaran melalui ketua RT masing-masing.'),
  'kerja_bakti': ('Kerja Bakti Bersih Lingkungan RW [nomor]',
      'Mengajak seluruh warga kerja bakti membersihkan [selokan/jalan/musala].\nWaktu: [hari, tanggal] pukul [jam]\nKumpul di: [lokasi]\nMohon membawa [cangkul/sapu/karung].'),
  'acara_budaya': ('Pentas Seni dan Bazar Desa',
      'Warga dihimbau hadir pada pentas seni dan bazar.\nWaktu: [hari, tanggal] pukul [jam]\nTempat: [lokasi]\nAcara: [penampilan]. Terbuka untuk umum, gratis.'),
  'olahraga_pemuda': ('Turnamen Futsal Antar RW',
      'Karang Taruna mengadakan turnamen futsal antar RW.\nWaktu: [tanggal] pukul [jam]\nTempat: [lapangan]\nPendaftaran: Rp [biaya] per tim, hubungi [nama] ([nomor HP]). Maksimal [jumlah] tim.'),
  'keagamaan': ('Jadwal Pengajian Akbar',
      'Mengundang warga menghadiri pengajian.\nWaktu: [hari, tanggal] pukul [jam]\nTempat: [masjid/musala]\nPenceramah: [nama]\nUntuk umum, jamaah putra dan putri.'),
  'kabar_duka': ('Innalillahi wa inna ilaihi raji\'un',
      'Telah meninggal dunia [nama], warga RT [..]/RW [..], pada [hari, tanggal] pukul [jam]. Disemayamkan di [alamat]. Pemakaman: [waktu, tempat]. Mohon doa dan kehadirannya.'),
  'kabar_bahagia': ('Kabar Bahagia: Syukuran [Acara]',
      'Dengan rasa syukur kami mengundang Bapak/Ibu pada acara [pernikahan/syukuran/aqiqah].\nWaktu: [hari, tanggal] pukul [jam]\nTempat: [alamat]\nTerima kasih atas doa dan kehadirannya.'),
  'galang_bantuan': ('Galang Bantuan untuk Warga yang Terkena Musibah',
      'Warga kita, [nama], RT [..]/RW [..], sedang tertimpa [musibah/sakit]. Mari bantu semampunya. Bantuan dapat diserahkan ke [nama pengurus] ([nomor HP]) paling lambat [tanggal]. Penyaluran akan diumumkan di sini.'),
  'bantuan_sosial': ('Pembagian Bantuan Sosial [Nama Program]',
      'Pembagian bantuan [nama program] untuk warga yang terdaftar.\nWaktu: [hari, tanggal] pukul [jam]\nTempat: [lokasi]\nBawa: KTP asli dan [berkas lain]. Tidak ada pungutan biaya.'),
  'kehilangan': ('Kehilangan [Barang] di Sekitar [Lokasi]',
      'Telah hilang [barang, warna, ciri] pada [hari, tanggal] di sekitar [lokasi]. Bagi yang menemukan mohon menghubungi [nama] ([nomor HP]). Imbalan diberikan.'),
  'keamanan': ('Himbauan Keamanan Lingkungan',
      'Dihimbau warga meningkatkan kewaspadaan karena [kejadian]. Mohon [kunci pintu/pagar, lapor ronda]. Bila melihat hal mencurigakan hubungi [ketua RT/Hansip] ([nomor HP]).'),
  'peringatan': ('Peringatan: [Cuaca/Bencana/Wabah]',
      'Berdasarkan informasi [sumber], diperkirakan [kejadian] pada [waktu]. Warga dihimbau [langkah yang harus dilakukan]. Hubungi [nomor] bila membutuhkan bantuan.'),
  'lingkungan': ('Jadwal Pengangkutan Sampah',
      'Pengangkutan sampah dilakukan setiap [hari] pukul [jam]. Mohon sampah dipilah dan diletakkan di depan rumah sebelum jam tersebut. Dilarang membuang sampah ke sungai.'),
  'infrastruktur': ('Perbaikan Jalan [Nama Jalan]',
      'Akan dilakukan perbaikan jalan [nama jalan] pada [tanggal] sampai [tanggal]. Selama pekerjaan jalan ditutup sebagian. Mohon gunakan jalur alternatif [nama jalan].'),
  'usaha_umkm': ('Buka Usaha Baru: [Nama Usaha]',
      'Dengan bangga kami membuka [jenis usaha] di [alamat]. Menyediakan [produk/jasa]. Buka [hari] pukul [jam]. Pesan antar tersedia: [nomor HP].'),
  'layanan_jasa': ('Menerima Jasa [Jenis Jasa]',
      'Menerima jasa [servis/tukang/les] untuk warga Talagasari. Wilayah layanan: [RT/RW]. Tarif mulai Rp [jumlah]. Hubungi [nama] ([nomor HP]).'),
  'jual_beli': ('Dijual: [Nama Barang]',
      '[Barang], kondisi [baru/bekas, kelengkapan]. Harga Rp [jumlah], bisa nego. Lokasi: [alamat/RT/RW]. Hubungi [nama] ([nomor HP]). COD sekitar desa.'),
  'pasar_murah': ('Pasar Murah [Bulan/Tahun]',
      'Pasar murah menyediakan sembako harga terjangkau.\nWaktu: [hari, tanggal] pukul [jam]\nTempat: [lokasi]\nBarang: [beras, minyak, gula]. Bawa KTP, stok terbatas.'),
  'ketenagakerjaan': ('Lowongan Kerja di [Perusahaan/Usaha]',
      'Dibuka lowongan [posisi], jumlah [..] orang. Syarat: [pendidikan, usia, pengalaman]. Kirim lamaran ke [alamat/nomor HP] paling lambat [tanggal].'),
  'pendidikan': ('Pendaftaran [Les/Kursus/Sekolah]',
      'Dibuka pendaftaran [nama program] untuk [usia/kelas]. Jadwal: [hari, jam]. Tempat: [lokasi]. Biaya: [jumlah]. Daftar ke [nama] ([nomor HP]).'),
  'beasiswa': ('Informasi Beasiswa [Nama Beasiswa]',
      'Dibuka beasiswa untuk pelajar/mahasiswa warga Talagasari. Syarat: [syarat]. Berkas: [daftar berkas]. Batas pendaftaran [tanggal]. Informasi ke [nama] ([nomor HP]).'),
  'kesehatan': ('Jadwal Posyandu dan Imunisasi',
      'Posyandu dilaksanakan [hari, tanggal] pukul [jam] di [lokasi]. Layanan: [timbang balita, imunisasi, pemeriksaan]. Mohon membawa buku KIA/KMS.'),
  'lainnya': ('[Judul Informasi]',
      '[Tulis isi informasi: apa, kapan, di mana, dan siapa yang bisa dihubungi.]'),
};
