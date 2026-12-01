// ============================================================
// verification_view.dart — Verifikasi Identitas (1x untuk semua fitur)
//   Warga : KtpVerifikasiView (cukup NIK)
//   Admin : KtpStaffTab (daftar NIK terpakai)
//   Helper: wajibVerifikasi(), VerifiedBadge
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../controllers/complaint_controller.dart';
import '../core/core.dart';
import '../core/models.dart';
import '../core/ui_helpers.dart';
import '../core/nik_service.dart';

/// Pagar fitur: kembalikan true bila akun sudah terverifikasi (atau staf).
/// Bila belum, tampilkan dialog yang mengarahkan ke form verifikasi.
Future<bool> wajibVerifikasi() async {
  final auth = Get.find<AuthController>();
  if (auth.isStaff) return true;
  final c = Get.find<ComplaintController>();
  await c.fetchMyKtp();
  if (c.ktpOk) return true;
  final ke = await Get.dialog<bool>(AlertDialog(
    title: Text('need_verified_title'.tr),
    content: Text('need_verified'.tr),
    actions: [
      TextButton(
          onPressed: () => Get.back(result: false), child: Text('cancel'.tr)),
      ElevatedButton(
          onPressed: () => Get.back(result: true),
          child: Text('verify_now'.tr,
              style: const TextStyle(color: Colors.white))),
    ],
  ));
  if (ke == true) await Get.to(() => const KtpVerifikasiView());
  return false;
}

/// Lencana "Terverifikasi"
class VerifiedBadge extends StatelessWidget {
  final bool onDark;
  const VerifiedBadge({super.key, this.onDark = false});

  @override
  Widget build(BuildContext context) {
    final Color c = onDark ? Colors.white : Colors.green.shade700;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: c.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.verified, size: 13, color: c),
          const SizedBox(width: 4),
          Text('verified'.tr,
              style: TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w600, color: c)),
        ],
      ),
    );
  }
}

// ============================================================
// Verifikasi identitas = cukup NIK (16 digit, dari 20 NIK yang disediakan)
// ============================================================
class _NikForm extends StatefulWidget {
  final bool wajib; // true = dialog wajib untuk akun lama (tanpa tombol batal)
  const _NikForm({this.wajib = false});

  @override
  State<_NikForm> createState() => _NikFormState();
}

class _NikFormState extends State<_NikForm> {
  final AuthController _auth = Get.find<AuthController>();
  final _nikCtrl = TextEditingController();
  String? _galat;
  bool _proses = false;

  @override
  void dispose() {
    _nikCtrl.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    final String n = NikService.bersihkan(_nikCtrl.text);
    if (n.length != 16) {
      setState(() => _galat = 'NIK harus 16 digit angka.');
      return;
    }
    setState(() {
      _proses = true;
      _galat = null;
    });
    final String? g = await _auth.verifikasiNik(n);
    if (!mounted) return;
    if (g != null) {
      setState(() {
        _proses = false;
        _galat = g;
      });
      return;
    }
    Get.back();
    showSnack(true, 'Verifikasi NIK berhasil.', '');
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.wajib
              ? 'Akun Anda belum terverifikasi. Masukkan NIK untuk melanjutkan memakai aplikasi.'
              : 'Masukkan NIK Anda (16 digit) untuk verifikasi identitas.',
          style: TextStyle(fontSize: 13, color: AppTheme.textSecondary, height: 1.4),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _nikCtrl,
          keyboardType: TextInputType.number,
          maxLength: 16,
          decoration: InputDecoration(
            labelText: 'NIK',
            prefixIcon: const Icon(Icons.badge_outlined),
            errorText: _galat,
            errorMaxLines: 3,
          ),
          onSubmitted: (_) => _kirim(),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: ElevatedButton(
            onPressed: _proses ? null : _kirim,
            child: _proses
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text('Verifikasi'),
          ),
        ),
      ],
    );
  }
}

/// Halaman verifikasi NIK (dibuka dari Pengaturan → Verifikasi Identitas).
class KtpVerifikasiView extends StatelessWidget {
  const KtpVerifikasiView({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();
    final Color primary = AppTheme.primaryColor(auth.role);
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Verifikasi Identitas'), backgroundColor: primary),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Obx(() {
          final u = auth.currentUser.value;
          if (u != null && u.nik.isNotEmpty) {
            return Row(children: [
              Icon(Icons.verified, color: Colors.green.shade700),
              const SizedBox(width: 10),
              Expanded(
                  child: Text('Terverifikasi dengan NIK ${u.nik}',
                      style: TextStyle(color: Colors.green.shade700))),
            ]);
          }
          return const SingleChildScrollView(child: _NikForm());
        }),
      ),
    );
  }
}

/// Dialog WAJIB (tidak bisa ditutup) untuk akun lama yang belum punya NIK.
bool _dialogNikTampil = false;
Future<void> tampilkanDialogNikWajib() async {
  if (_dialogNikTampil) return;
  _dialogNikTampil = true;
  await Get.dialog(
    PopScope(
      canPop: false,
      child: AlertDialog(
        title: const Text('Verifikasi Wajib'),
        content: const SingleChildScrollView(child: _NikForm(wajib: true)),
        actions: [
          TextButton(
            onPressed: () => Get.find<AuthController>().logout(),
            child: const Text('Keluar'),
          ),
        ],
      ),
    ),
    barrierDismissible: false,
  );
  _dialogNikTampil = false;
}

// ============================================================
// ADMIN — daftar NIK yang sudah dipakai (pengganti pemeriksaan foto KTP)
// ============================================================
class KtpStaffTab extends StatelessWidget {
  const KtpStaffTab({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('nik_terpakai').snapshots(),
      builder: (_, snap) {
        final pakai = <String, Map<String, dynamic>>{
          for (final d in snap.data?.docs ?? []) d.id: d.data()
        };
        return ListView(
          padding: const EdgeInsets.all(12),
          children: [
            for (final nik in NikService.daftar)
              Card(
                child: ListTile(
                  leading: Icon(
                      pakai.containsKey(nik)
                          ? Icons.verified
                          : Icons.radio_button_unchecked,
                      color: pakai.containsKey(nik)
                          ? Colors.green.shade700
                          : Colors.grey),
                  title: Text(nik),
                  subtitle: Text(pakai.containsKey(nik)
                      ? '${pakai[nik]!['nama'] ?? '-'} • ${pakai[nik]!['email'] ?? ''}'
                      : 'Belum dipakai'),
                ),
              ),
          ],
        );
      },
    );
  }
}
