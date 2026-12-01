// ============================================================
// nik_service.dart — Verifikasi identitas berbasis NIK
// Hanya 20 NIK yang sah (0002 s.d. 0021). Satu NIK = satu akun.
// Penanda pemakaian disimpan di Firestore: nik_terpakai/{nik}
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';

class NikService {
  static const String _awalan = '360318080701';

  /// 3603180807010002 … 3603180807010021 (20 NIK)
  static final List<String> daftar = [
    for (int i = 2; i <= 21; i++) '$_awalan${i.toString().padLeft(4, '0')}',
  ];

  static String bersihkan(String nik) => nik.replaceAll(RegExp(r'\D'), '');

  static bool sah(String nik) => daftar.contains(bersihkan(nik));

  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Klaim NIK untuk [uid]. Mengembalikan null bila berhasil, atau pesan galat.
  static Future<String?> klaim({
    required String uid,
    required String nik,
    required String nama,
    required String email,
  }) async {
    final String n = bersihkan(nik);
    if (n.length != 16) return 'NIK harus 16 digit angka.';
    if (!sah(n)) return 'NIK tidak terdaftar. Gunakan NIK yang sudah disediakan.';
    try {
      final ref = _db.collection('nik_terpakai').doc(n);
      String? galat;
      await _db.runTransaction((tx) async {
        final snap = await tx.get(ref);
        if (snap.exists && (snap.data()?['uid'] ?? '') != uid) {
          galat = 'NIK ini sudah dipakai akun lain.';
          return;
        }
        if (!snap.exists) {
          tx.set(ref, {
            'uid': uid,
            'nama': nama,
            'email': email,
            'created_at': Timestamp.now(),
          });
        }
      });
      return galat;
    } catch (e) {
      return 'Gagal memeriksa NIK. Periksa koneksi internet. ($e)';
    }
  }

  /// NIK sah pertama yang belum dipakai (untuk akun lama yang sudah
  /// terverifikasi). Null bila semua sudah terpakai.
  static Future<String?> bebasPertama() async {
    final snap = await _db.collection('nik_terpakai').get();
    final pakai = snap.docs.map((d) => d.id).toSet();
    for (final n in daftar) {
      if (!pakai.contains(n)) return n;
    }
    return null;
  }
}
