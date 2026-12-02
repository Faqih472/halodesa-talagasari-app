// ============================================================
// feature_flags.dart — PUSAT PENANDA "HIDDEN FITUR"
// ============================================================
// KONSEP
//   Skripsi hanya memakai fitur INFO WARGA. Fitur lain adalah aplikasi
//   lanjutan, jadi disembunyikan (hidden) dan baru muncul setelah
//   pengguna usap ke atas 2x di navbar (MainController.fiturTerbuka).
//   Tersembunyi lagi saat logout / aplikasi dibuka ulang.
//
// CARA MENANDAI DI KODE (cari dengan Ctrl+Shift+F: HIDDEN-FITUR)
//   // [HIDDEN-FITUR] ...  -> baris/blok yang hanya tampil di mode lanjutan
//   HiddenFitur(child: ...) -> pembungkus widget yang disembunyikan
//   FiturLanjutan.aktif     -> cek di logika (bukan widget)
//
// FITUR SKRIPSI (SELALU TAMPIL)
//   Beranda info warga, Ajukan Info (termasuk jenis Lowongan Kerja),
//   komentar, Info Saya, Tersimpan, Notifikasi info warga, Akun,
//   Kelola info warga (admin: Info baru, Perubahan info, Hapus info),
//   lokasi berupa TEKS.
//
// FITUR HIDDEN (APLIKASI LANJUTAN)
//   Jasa (cari jasa, butuh pekerja, lowongan jasa), Lapak UMKM,
//   Pengaduan, Surat Online, Suara Warga (polling), Agenda Desa,
//   Tertunda (tab admin), menu Kelola selain info warga, notifikasi milik fitur-fitur itu,
//   dan SEMUA peta OpenStreetMap (flutter_map).
// ============================================================
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/auth_controller.dart' show MainController;
import '../controllers/data_controller.dart' show DataController;

class FiturLanjutan {
  FiturLanjutan._();

  /// true = mode lanjutan (hidden fitur terbuka). Panggil di dalam Obx
  /// agar tampilan ikut berubah saat fitur dibuka / ditutup.
  static bool get aktif {
    try {
      return Get.find<MainController>().fiturTerbuka.value;
    } catch (_) {
      return false;
    }
  }

  /// Tipe notifikasi milik fitur hidden. Notifikasi dengan tipe ini
  /// TIDAK ditampilkan di mode skripsi.
  /// Yang tetap tampil: info (postingan baru, komentar, persetujuan info),
  /// chat, sistem, profil.
  static const Set<String> tipeNotifHidden = {
    'jasa',
    'pesanan',
    'lapak',
    'lowongan', // lowongan di fitur Jasa (BUKAN info lowongan di Beranda)
    'surat',
    'agenda',
    'polling', // Suara Warga
    'chat_layanan', // chat jasa/lapak/pesanan (BUKAN chat pribadi)
    'pengaduan',
    'status', // status pengaduan
    'sos',
    'domisili',
  };

  static bool notifTampil(String tipe) => aktif || !tipeNotifHidden.contains(tipe);
}

/// Bungkus widget yang termasuk HIDDEN FITUR.
/// Di mode skripsi diganti [pengganti] (default: kosong).
class HiddenFitur extends StatelessWidget {
  final Widget child;
  final Widget? pengganti;
  const HiddenFitur({super.key, required this.child, this.pengganti});

  @override
  Widget build(BuildContext context) => Obx(() => FiturLanjutan.aktif
      ? child
      : (pengganti ?? const SizedBox.shrink()));
}

/// MODE DEVELOPER (tampilan unlock hidden fitur).
/// Gambar Astorias hanya tampil di Beranda, pada tampilan awal (tabel pilihan),
/// saat hidden fitur terbuka. Begitu jenis info dipilih (daftar info tampil),
/// gambar hilang. Panggil di dalam Obx agar ikut berubah.
class ModeDeveloper {
  ModeDeveloper._();

  static const String gambar = 'assets/astorias.jpg';

  static bool get gambarAktif {
    try {
      final main = Get.find<MainController>();
      if (!main.fiturTerbuka.value) return false;
      if (main.currentIndex.value != MainController.idxBeranda) return false;
      if (!Get.isRegistered<DataController>()) return true;
      final String f = Get.find<DataController>().filterKategori.value;
      return f == 'menu';
    } catch (_) {
      return false;
    }
  }

  /// Bayangan teks agar tetap terbaca di atas gambar.
  static const List<Shadow> bayangan = [
    Shadow(color: Color(0xCC000000), blurRadius: 6, offset: Offset(0, 1)),
    Shadow(color: Color(0x99000000), blurRadius: 14),
  ];
}
