// [HIDDEN-FITUR] SELURUH FILE INI = Surat Online. Bukan bagian skripsi (aplikasi lanjutan).
// Hanya tampil setelah usap ke atas 2x di navbar. Lihat lib/core/feature_flags.dart
// ============================================================
// letter_view.dart — Surat Online
//   Warga : LetterHomeView (daftar + ajukan + unduh PDF)
//   Admin : cek berkas → teruskan ke Kades
//   Kades : setujui → surat terbit (PDF siap tanda tangan basah)
//   Staf  : CekSuratView (cek keaslian dari kode surat)
// ============================================================

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../controllers/auth_controller.dart';
import '../controllers/complaint_controller.dart';
import '../controllers/village_controller.dart';
import '../core/app_contact.dart';
import '../core/core.dart';
import '../core/models_extra.dart';
import '../core/ui_helpers.dart';
import 'verification_view.dart' show wajibVerifikasi;

// ─────────────────────────────────────────────────────────────
// PDF surat
// ─────────────────────────────────────────────────────────────
Future<Uint8List> buatPdfSurat(LetterModel l) async {
  final doc = pw.Document();
  final pw.Font biasa = pw.Font.times();
  final pw.Font tebalF = pw.Font.timesBold();
  pw.MemoryImage? logo;
  try {
    final bd = await rootBundle.load('assets/logo_desa.png');
    logo = pw.MemoryImage(bd.buffer.asUint8List());
  } catch (_) {}

  final pw.TextStyle tebal = pw.TextStyle(fontWeight: pw.FontWeight.bold);
  const pw.TextStyle kecil = pw.TextStyle(fontSize: 8);
  const String titik = '.................................';

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(56, 40, 56, 44),
      theme: pw.ThemeData.withFont(base: biasa, bold: tebalF),
      footer: (ctx) => pw.Container(
        padding: const pw.EdgeInsets.only(top: 6),
        decoration: const pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(width: 0.5))),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Expanded(
              child: pw.Text(
                  l.kode.isEmpty
                      ? 'Dibuat lewat aplikasi Halodesa Talagasari.'
                      : 'Kode surat: ${l.kode}  |  Dibuat lewat aplikasi Halodesa Talagasari. Keaslian dapat dicek petugas desa dengan kode surat.',
                  style: kecil),
            ),
            pw.Text('Hal. ${ctx.pageNumber}/${ctx.pagesCount}', style: kecil),
          ],
        ),
      ),
      build: (_) => [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.SizedBox(
              width: 64,
              height: 76,
              child: logo == null ? pw.SizedBox() : pw.Image(logo, fit: pw.BoxFit.contain),
            ),
            pw.Expanded(
              child: pw.Column(children: [
                pw.Text(AppContact.kopPemerintah.toUpperCase(),
                    style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                pw.Text(AppContact.kopKecamatan.toUpperCase(),
                    style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                pw.Text(AppContact.kopDesa.toUpperCase(),
                    style: pw.TextStyle(fontSize: 17, fontWeight: pw.FontWeight.bold)),
                pw.Text(AppContact.kopAlamat, style: const pw.TextStyle(fontSize: 10)),
              ]),
            ),
            pw.SizedBox(width: 64),
          ],
        ),
        pw.SizedBox(height: 6),
        pw.Divider(thickness: 2.5, height: 4),
        pw.SizedBox(height: 14),
        pw.Center(
          child: pw.Text(LetterModel.labelJenis(l.jenis).toUpperCase(),
              style: pw.TextStyle(
                  fontSize: 13, decoration: pw.TextDecoration.underline)),
        ),
        pw.Center(
            child: pw.Text('Nomor: ${l.nomor.isEmpty ? '.....................................' : l.nomor}',
                style: const pw.TextStyle(fontSize: 12))),
        pw.SizedBox(height: 16),
        pw.Text(
            'Yang bertanda tangan di bawah ini, Kepala Desa Talagasari, Kecamatan Cikupa, '
            'Kabupaten Tangerang, menerangkan dengan sebenarnya bahwa:',
            style: const pw.TextStyle(fontSize: 12)),
        pw.SizedBox(height: 10),
        for (int i = 0; i < l.butirData.length; i++)
          pw.Padding(
            padding: const pw.EdgeInsets.fromLTRB(26, 2, 0, 2),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.SizedBox(width: 18, child: pw.Text('${i + 1}.')),
                pw.SizedBox(width: 128, child: pw.Text(l.butirData[i][0])),
                pw.Text(': '),
                pw.Expanded(child: pw.Text(l.butirData[i][1])),
              ],
            ),
          ),
        pw.SizedBox(height: 8),
        pw.Padding(
          padding: const pw.EdgeInsets.fromLTRB(26, 2, 0, 2),
          child: pw.Row(children: [
            pw.SizedBox(width: 146, child: pw.Text('10. Keterangan Lain')),
            pw.Text(':'),
          ]),
        ),
        for (final k in l.keteranganLain)
          pw.Padding(
            padding: const pw.EdgeInsets.fromLTRB(44, 3, 0, 3),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.SizedBox(width: 14, child: pw.Text('•')),
                pw.Expanded(child: pw.Text(k, textAlign: pw.TextAlign.justify)),
              ],
            ),
          ),
        pw.SizedBox(height: 12),
        pw.Padding(
          padding: const pw.EdgeInsets.only(left: 12),
          child: pw.Text(
              'Demikian surat keterangan ini dibuat dengan sebenar-benarnya untuk dapat '
              'digunakan sebagaimana mestinya.'),
        ),
        pw.SizedBox(height: 22),
        pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text('Talagasari, .............................. 20....'),
        ),
        pw.SizedBox(height: 6),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.SizedBox(
                width: 190,
                child: pw.Column(children: [
                  pw.Text('Pemohon'),
                  pw.SizedBox(height: 66),
                  pw.Text('($titik)'),
                ])),
            pw.SizedBox(
                width: 190,
                child: pw.Column(children: [
                  pw.Text('Kepala Desa'),
                  pw.SizedBox(height: 66),
                  pw.Text('($titik)'),
                ])),
          ],
        ),
      ],
    ),
  );
  return doc.save();
}

// ─────────────────────────────────────────────────────────────
// Beranda surat (tarik ke bawah untuk memuat ulang)
// ─────────────────────────────────────────────────────────────
class LetterHomeView extends StatefulWidget {
  const LetterHomeView({super.key});

  @override
  State<LetterHomeView> createState() => _LetterHomeViewState();
}

class _LetterHomeViewState extends State<LetterHomeView> {
  final LetterController _ctrl = Get.find<LetterController>();
  final AuthController _auth = Get.find<AuthController>();

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    if (_auth.isStaff) {
      await _ctrl.fetchAntrian();
    } else {
      await _ctrl.fetchMine();
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color primary = AppTheme.primaryColor(_auth.role);
    final bool staf = _auth.isStaff;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(staf ? 'letter_queue'.tr : 'letter_title'.tr),
        backgroundColor: primary,
        actions: [
          if (staf)
            IconButton(
              tooltip: 'hub_check_letter'.tr,
              icon: const Icon(Icons.verified_outlined),
              onPressed: () => Get.to(() => const CekSuratView()),
            ),
        ],
      ),
      floatingActionButton: staf
          ? null
          : FloatingActionButton.extended(
              backgroundColor: primary,
              onPressed: () => _ajukan(),
              icon: const Icon(Icons.add, color: Colors.white),
              label: Text('letter_request'.tr,
                  style: const TextStyle(color: Colors.white)),
            ),
      body: Obx(() {
        final list = staf ? _ctrl.antrian : _ctrl.mine;
        if (_ctrl.isLoading.value && list.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        return RefreshIndicator(
          onRefresh: _muat,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(top: 8, bottom: 90),
            children: [
              if (!staf) _PanduanBeranda(onPilih: _ajukan, warna: primary),
              if (!staf)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                  child: Text('Surat saya',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: primary)),
                ),
              if (list.isEmpty && staf) ...[
                const SizedBox(height: 80),
                EmptyState(
                    icon: Icons.description_outlined,
                    title: 'letter_empty'.tr,
                    subtitle: 'letter_empty_staff'.tr),
              ],
              if (list.isEmpty && !staf)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Text(
                      'Belum ada surat. Pilih jenis surat di atas lalu tekan "Ajukan Surat".',
                      style: TextStyle(
                          fontSize: 12.5, color: AppTheme.textSecondary)),
                ),
              ...list.map((l) => _kartuSurat(l, staf)),
            ],
          ),
        );
      }),
    );
  }

  Future<void> _ajukan([String jenis = 'domisili']) async {
    if (!await wajibVerifikasi()) return;
    await Get.to(() => AjukanSuratView(jenisAwal: jenis));
    _muat();
  }

  Widget _kartuSurat(LetterModel l, bool staf) {
    final bool kad = l.kadaluarsa;
    final Color w =
        kad ? Colors.red.shade700 : LetterModel.warnaStatus(l.status);
    return InkWell(
      onTap: () async {
        await Get.to(() => LetterDetailView(letter: l));
        _muat();
      },
      child: kartu(
        child: Row(
          children: [
            Icon(LetterModel.panduan(l.jenis).ikon, color: w),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(LetterModel.labelJenis(l.jenis),
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 2),
                  Text(
                      '${staf ? '${l.nama} • ' : ''}${AppUtils.formatRelatif(l.createdAt)}',
                      style: TextStyle(
                          fontSize: 12, color: AppTheme.textSecondary)),
                ],
              ),
            ),
            StatusBadge(
                text: kad ? 'letter_expired'.tr : LetterModel.labelStatus(l.status),
                color: w),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Panduan di beranda surat: apa itu surat online, cara kerja,
// dan pilihan surat lengkap dengan kegunaannya.
// ─────────────────────────────────────────────────────────────
class _PanduanBeranda extends StatelessWidget {
  final void Function(String jenis) onPilih;
  final Color warna;
  const _PanduanBeranda({required this.onPilih, required this.warna});

  @override
  Widget build(BuildContext context) {
    const langkah = [
      'Pilih surat & isi keperluan',
      'Admin desa memeriksa data',
      'Kepala Desa menyetujui',
      'Cetak PDF, tanda tangan di kantor desa',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        kartu(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Icon(Icons.info_outline, color: warna),
                const SizedBox(width: 8),
                const Text('Apa itu Surat Online?',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              ]),
              const SizedBox(height: 8),
              const Text(
                  'Anda bisa mengajukan surat keterangan dari desa lewat HP, tanpa antre di kantor. '
                  'Surat dicetak sendiri lalu cukup ditandatangani Kepala Desa di kantor desa.',
                  style: TextStyle(fontSize: 13, height: 1.45)),
              const SizedBox(height: 12),
              for (int i = 0; i < langkah.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(children: [
                    CircleAvatar(
                        radius: 11,
                        backgroundColor: warna,
                        child: Text('${i + 1}',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold))),
                    const SizedBox(width: 10),
                    Expanded(
                        child: Text(langkah[i],
                            style: const TextStyle(fontSize: 12.5))),
                  ]),
                ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Text('Pilih surat yang Anda butuhkan',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        ),
        for (final j in LetterModel.daftarJenis)
          InkWell(
            onTap: () => onPilih(j['value']!),
            child: kartu(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    backgroundColor: warna.withOpacity(0.12),
                    child: Icon(LetterModel.panduan(j['value']!).ikon, color: warna),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(j['label']!,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 14)),
                        const SizedBox(height: 3),
                        Text(LetterModel.panduan(j['value']!).singkat,
                            style: TextStyle(
                                fontSize: 12.5, color: AppTheme.textSecondary)),
                        const SizedBox(height: 6),
                        Text(
                            'Contoh: ${LetterModel.panduan(j['value']!).untuk.first}',
                            style: const TextStyle(fontSize: 12, height: 1.35)),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: AppTheme.textSecondary),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Form pengajuan berpanduan: pilih surat → baca kegunaannya →
// isi keperluan (ada contoh) → cek data → lihat pratinjau → kirim.
// ─────────────────────────────────────────────────────────────
class AjukanSuratView extends StatefulWidget {
  final String jenisAwal;
  final LetterModel? edit; // bila diisi: mengubah pengajuan yang sudah ada
  const AjukanSuratView({super.key, this.jenisAwal = 'domisili', this.edit});

  @override
  State<AjukanSuratView> createState() => _AjukanSuratViewState();
}

class _AjukanSuratViewState extends State<AjukanSuratView> {
  final LetterController _ctrl = Get.find<LetterController>();
  final AuthController _auth = Get.find<AuthController>();
  final _keperluanCtrl = TextEditingController();
  late String _jenis;
  String _agama = '';
  String _kawin = '';
  final Map<String, TextEditingController> _f = {};

  static const List<String> _daftarAgama = [
    'Islam', 'Kristen', 'Katolik', 'Hindu', 'Buddha', 'Konghucu'
  ];
  static const List<String> _daftarKawin = [
    'Belum Kawin', 'Kawin', 'Cerai Hidup', 'Cerai Mati'
  ];

  TextEditingController _c(String k) =>
      _f.putIfAbsent(k, () => TextEditingController()..addListener(() => setState(() {})));

  Map<String, String> _tambahan() => {
        'agama': _agama,
        'status_kawin': _kawin,
        for (final k in ['pekerjaan', 'tinggal_sejak', 'penghasilan', 'tanggungan',
          'nama_usaha', 'jenis_usaha', 'alamat_usaha', 'lama_usaha', 'instansi'])
          if (_f[k] != null)
            k: k == 'penghasilan'
                ? _f[k]!.text.replaceAll(RegExp(r'[^0-9]'), '')
                : _f[k]!.text.trim(),
      };

  /// Pesan galat bila data wajib belum lengkap, null bila lengkap.
  String? _cekWajib() {
    final t = _tambahan();
    String v(String k) => t[k] ?? '';
    if (_agama.isEmpty) return 'Pilih agama Anda.';
    if (_kawin.isEmpty) return 'Pilih status perkawinan Anda.';
    if (v('pekerjaan').length < 3) return 'Isi pekerjaan Anda (contoh: Pelajar/Mahasiswa, Karyawan Swasta, Wiraswasta, Belum Bekerja).';
    switch (_jenis) {
      case 'tidak_mampu':
        if (v('penghasilan').isEmpty) return 'Isi penghasilan per bulan (angka saja, isi 0 bila tidak ada).';
        if (v('tanggungan').isEmpty) return 'Isi jumlah tanggungan keluarga.';
        break;
      case 'usaha':
        if (v('nama_usaha').length < 3) return 'Isi nama usaha.';
        if (v('jenis_usaha').length < 3) return 'Isi jenis usaha (contoh: warung makan).';
        break;
      case 'pengantar':
        if (v('instansi').length < 3) return 'Isi instansi tujuan (contoh: Polres Metro Tangerang).';
        break;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _jenis = widget.edit?.jenis ?? widget.jenisAwal;
    final e = widget.edit;
    if (e != null) {
      _keperluanCtrl.text = e.keperluan;
      _agama = e.tambahan['agama'] ?? '';
      _kawin = e.tambahan['status_kawin'] ?? '';
      for (final k in e.tambahan.keys) {
        if (k != 'agama' && k != 'status_kawin') {
          final v = e.tambahan[k] ?? '';
          _c(k).text = k == 'penghasilan' && int.tryParse(v) != null
              ? RibuanFormatter.format(int.parse(v))
              : v;
        }
      }
    }
    _keperluanCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    for (final c in _f.values) {
      c.dispose();
    }
    _keperluanCtrl.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    if (_keperluanCtrl.text.trim().length < 10) {
      showSnack(false, '',
          'Keperluan terlalu singkat. Tulis tujuan dan tempat surat dipakai (minimal 10 huruf). Lihat contoh di atas kolom.');
      return;
    }
    final galat = _cekWajib();
    if (galat != null) {
      showSnack(false, '', galat);
      return;
    }
    final bool ok;
    if (widget.edit != null) {
      ok = await _ctrl.ubah(widget.edit!,
          jenis: _jenis, keperluan: _keperluanCtrl.text.trim(), tambahan: _tambahan());
    } else {
      ok = await _ctrl.ajukan(
          jenis: _jenis, keperluan: _keperluanCtrl.text.trim(), tambahan: _tambahan());
    }
    if (ok) Get.back();
    showSnack(ok, widget.edit != null ? 'Perubahan terkirim. Admin akan memeriksa ulang.' : 'letter_sent'.tr,
        _ctrl.errorMsg.value);
  }

  void _isiContoh(String teks) {
    _keperluanCtrl.text = teks;
    _keperluanCtrl.selection = TextSelection.collapsed(offset: teks.length);
  }

  Future<void> _lihatContoh(PanduanSurat g) async {
    final pakai = await Get.dialog<bool>(AlertDialog(
      title: const Text('Contoh isian lengkap'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.amber.shade200)),
            child: Text(g.contohIsian, style: const TextStyle(height: 1.4)),
          ),
          const SizedBox(height: 10),
          Text('Tips: ${g.tips}',
              style: const TextStyle(fontSize: 12.5, height: 1.4)),
          const SizedBox(height: 6),
          Text('Ini hanya contoh. Ganti dengan keperluan Anda yang sebenarnya.',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Tutup')),
        ElevatedButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Pakai contoh ini')),
      ],
    ));
    if (pakai == true) _isiContoh(g.contohIsian);
  }

  Widget _judul(String no, String teks, Color warna) => Padding(
        padding: const EdgeInsets.fromLTRB(0, 18, 0, 8),
        child: Row(children: [
          CircleAvatar(
              radius: 12,
              backgroundColor: warna,
              child: Text(no,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold))),
          const SizedBox(width: 10),
          Expanded(
              child: Text(teks,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.bold))),
        ]),
      );

  Widget _butir(List<String> isi, IconData ikon, Color warna) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final t in isi)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(ikon, size: 16, color: warna),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text(t,
                          style: const TextStyle(fontSize: 13, height: 1.4))),
                ],
              ),
            ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final Color primary = AppTheme.primaryColor(_auth.role);
    final u = _auth.currentUser.value;
    final ktp = Get.find<ComplaintController>().myKtp.value;
    final PanduanSurat g = LetterModel.panduan(_jenis);
    final int masa = LetterModel.masaBulan(_jenis);
    final String keperluan = _keperluanCtrl.text.trim();
    final bool dataKurang = ktp.nik.isEmpty || !(u?.punyaAlamat ?? false);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: Text('letter_request'.tr), backgroundColor: primary),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _judul('1', 'Pilih surat yang Anda butuhkan', primary),
            for (final j in LetterModel.daftarJenis)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setState(() => _jenis = j['value']!),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _jenis == j['value']
                          ? primary.withOpacity(0.08)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: _jenis == j['value']
                              ? primary
                              : Colors.grey.shade300,
                          width: _jenis == j['value'] ? 1.8 : 1),
                    ),
                    child: Row(children: [
                      Icon(LetterModel.panduan(j['value']!).ikon,
                          color: primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(j['label']!,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
                            Text(LetterModel.panduan(j['value']!).singkat,
                                style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary)),
                          ],
                        ),
                      ),
                      if (_jenis == j['value'])
                        Icon(Icons.check_circle, color: primary),
                    ]),
                  ),
                ),
              ),

            kartu(
              margin: const EdgeInsets.only(top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Surat ini cocok untuk:',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  _butir(g.untuk, Icons.check, primary),
                  const SizedBox(height: 12),
                  const Text('Yang perlu disiapkan:',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  _butir(g.siapkan, Icons.arrow_right, primary),
                  const SizedBox(height: 10),
                  Row(children: [
                    Icon(Icons.timer_outlined,
                        size: 16, color: AppTheme.textSecondary),
                    const SizedBox(width: 6),
                    Expanded(
                        child: Text(
                            'Setelah ditandatangani, surat berlaku $masa bulan.',
                            style: TextStyle(
                                fontSize: 12.5,
                                color: AppTheme.textSecondary))),
                  ]),
                ],
              ),
            ),

            _judul('2', 'Tulis keperluan Anda', primary),
            Text('Ketuk salah satu contoh untuk mengisi otomatis, lalu ubah sesuai kebutuhan:',
                style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 0,
              children: [
                for (final c in g.contohKeperluan)
                  ActionChip(
                    label: Text(c, style: const TextStyle(fontSize: 12)),
                    onPressed: () => _isiContoh(c),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _keperluanCtrl,
              maxLines: 3,
              maxLength: 160,
              decoration: InputDecoration(
                labelText: 'letter_purpose'.tr,
                hintText: 'Contoh: ${g.contohIsian}',
                hintMaxLines: 3,
                alignLabelWithHint: true,
                filled: true,
                fillColor: AppTheme.surface,
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _lihatContoh(g),
                icon: const Icon(Icons.lightbulb_outline, size: 18),
                label: const Text('Lihat contoh isian lengkap'),
              ),
            ),

            _judul('3', 'Lengkapi data surat', primary),
            Text('Data ini dicetak di surat. Isi sesuai KTP/keadaan sebenarnya.',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
            const SizedBox(height: 8),
            _pilih('Agama', _agama, _daftarAgama, (v) => setState(() => _agama = v)),
            _pilih('Status perkawinan', _kawin, _daftarKawin,
                (v) => setState(() => _kawin = v)),
            _isian('pekerjaan', 'Pekerjaan', 'Contoh: Pelajar/Mahasiswa'),
            if (_jenis == 'domisili')
              _isian('tinggal_sejak', 'Tinggal di desa sejak tahun (opsional)',
                  'Contoh: 2015', angka: true, maks: 4),
            if (_jenis == 'tidak_mampu') ...[
              _isian('penghasilan', 'Penghasilan keluarga per bulan (Rp)',
                  'Angka saja, contoh: 1500000', ribuan: true, maks: 13),
              _isian('tanggungan', 'Jumlah tanggungan keluarga (orang)',
                  'Contoh: 4', angka: true, maks: 2),
            ],
            if (_jenis == 'usaha') ...[
              _isian('nama_usaha', 'Nama usaha', 'Contoh: Warung Bu Sari'),
              _isian('jenis_usaha', 'Jenis usaha', 'Contoh: warung makan'),
              _isian('alamat_usaha', 'Alamat usaha (opsional)',
                  'Kosongkan bila sama dengan alamat rumah'),
              _isian('lama_usaha', 'Lama usaha (opsional)', 'Contoh: 2 tahun'),
            ],
            if (_jenis == 'pengantar')
              _isian('instansi', 'Instansi tujuan',
                  'Contoh: Polres Metro Tangerang'),

            _judul('4', 'Cek data Anda', primary),
            Text('letter_auto'.tr,
                style: TextStyle(
                    fontSize: 12, color: AppTheme.textSecondary)),
            kartu(
              margin: const EdgeInsets.only(top: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _info('profile_name'.tr, u?.nama ?? '-'),
                  _info('NIK', ktp.nik.isEmpty ? '-' : ktp.nik),
                  _info('addr_full'.tr,
                      (u?.alamatLengkap ?? '').isEmpty ? '-' : u!.alamatLengkap),
                ],
              ),
            ),
            if (dataKurang)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                    'Ada data yang masih kosong ("-"). Lengkapi lewat Akun → Verifikasi Identitas / Alamat agar surat tidak ditolak.',
                    style: TextStyle(fontSize: 12, color: Colors.orange.shade800)),
              ),

            _judul('5', 'Begini bunyi surat Anda nanti', primary),
            Text('Nama, tanggal, dan tanda tangan ditulis tangan saat surat dicetak.',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
            const SizedBox(height: 8),
            _kertas(LetterModel(
              id: '',
              uid: '',
              nama: ktp.nama.isNotEmpty ? ktp.nama : (u?.nama ?? ''),
              nik: ktp.nik,
              jenis: _jenis,
              keperluan: keperluan,
              alamat: u?.alamatLengkap ?? '',
              jenisKelamin: ktp.jenisKelamin,
              tanggalLahir: ktp.tanggalLahir,
              tempatLahir: ktp.tempatLahir,
              status: 'menunggu_review',
              createdAt: DateTime.now(),
              tambahan: _tambahan(),
            )),
            Text('Surat ini baru sah setelah ditandatangani Kepala Desa di kantor desa.',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),

            const SizedBox(height: 20),
            Obx(() => SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _ctrl.isSubmitting.value ? null : _kirim,
                    child: _ctrl.isSubmitting.value
                        ? loadingChild()
                        : Text('cmp_send'.tr),
                  ),
                )),
          ],
        ),
      ),
    );
  }

  /// Pratinjau berbentuk kertas — sama dengan hasil cetak PDF.
  Widget _kertas(LetterModel l) {
    const TextStyle st = TextStyle(
        fontFamily: 'Times New Roman',
        fontFamilyFallback: ['serif'],
        color: Colors.black,
        fontSize: 10.5,
        height: 1.35);
    TextStyle tb(double z) => st.copyWith(fontSize: z, fontWeight: FontWeight.bold);
    final butir = l.butirData;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        border: Border.all(color: Colors.grey.shade400),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 6)],
      ),
      child: DefaultTextStyle(
        style: st,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Image.asset('assets/logo_desa.png',
                  width: 38, height: 46, errorBuilder: (_, __, ___) => const SizedBox(width: 38)),
              Expanded(
                child: Column(children: [
                  Text(AppContact.kopPemerintah.toUpperCase(), style: tb(11.5), textAlign: TextAlign.center),
                  Text(AppContact.kopKecamatan.toUpperCase(), style: tb(11.5), textAlign: TextAlign.center),
                  Text(AppContact.kopDesa.toUpperCase(), style: tb(13.5), textAlign: TextAlign.center),
                  Text(AppContact.kopAlamat, style: st.copyWith(fontSize: 8.5), textAlign: TextAlign.center),
                ]),
              ),
              const SizedBox(width: 38),
            ]),
            const SizedBox(height: 4),
            Container(height: 2.2, color: Colors.black),
            const SizedBox(height: 10),
            Center(
                child: Text(LetterModel.labelJenis(l.jenis).toUpperCase(),
                    style: st.copyWith(
                        fontSize: 11.5, decoration: TextDecoration.underline))),
            const Center(child: Text('Nomor: .....................................')),
            const SizedBox(height: 10),
            const Text(
                'Yang bertanda tangan di bawah ini, Kepala Desa Talagasari, Kecamatan Cikupa, Kabupaten Tangerang, menerangkan dengan sebenarnya bahwa:'),
            const SizedBox(height: 8),
            for (int i = 0; i < butir.length; i++)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 1.5, 0, 1.5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 16, child: Text('${i + 1}.')),
                    SizedBox(width: 92, child: Text(butir[i][0])),
                    const Text(': '),
                    Expanded(child: Text(butir[i][1])),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            const Padding(
              padding: EdgeInsets.only(left: 14),
              child: Text('10. Keterangan Lain :'),
            ),
            for (final k in l.keteranganLain)
              Padding(
                padding: const EdgeInsets.fromLTRB(26, 2, 0, 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(width: 10, child: Text('•')),
                    Expanded(child: Text(k)),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            const Padding(
              padding: EdgeInsets.only(left: 8),
              child: Text(
                  'Demikian surat keterangan ini dibuat dengan sebenar-benarnya untuk dapat digunakan sebagaimana mestinya.'),
            ),
            const SizedBox(height: 12),
            const Align(
                alignment: Alignment.centerRight,
                child: Text('Talagasari, ................... 20....')),
            const SizedBox(height: 4),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(children: [
                  Text('Pemohon'),
                  SizedBox(height: 34),
                  Text('(...........................)'),
                ]),
                Column(children: [
                  Text('Kepala Desa'),
                  SizedBox(height: 34),
                  Text('(...........................)'),
                ]),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _pilih(String label, String nilai, List<String> opsi, void Function(String) ubah) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: DropdownButtonFormField<String>(
          value: nilai.isEmpty ? null : nilai,
          decoration: InputDecoration(
              labelText: label, filled: true, fillColor: AppTheme.surface),
          items: [for (final o in opsi) DropdownMenuItem(value: o, child: Text(o))],
          onChanged: (v) {
            if (v != null) ubah(v);
          },
        ),
      );

  Widget _isian(String k, String label, String hint,
          {bool angka = false, bool ribuan = false, int maks = 60}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(
          controller: _c(k),
          maxLength: maks,
          keyboardType: (angka || ribuan) ? TextInputType.number : TextInputType.text,
          inputFormatters: ribuan
              ? [FilteringTextInputFormatter.digitsOnly, RibuanFormatter()]
              : (angka ? [FilteringTextInputFormatter.digitsOnly] : null),
          decoration: InputDecoration(
              prefixText: ribuan ? 'Rp ' : null,
              labelText: label,
              hintText: hint,
              counterText: '',
              filled: true,
              fillColor: AppTheme.surface),
        ),
      );

  Widget _info(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
                width: 90,
                child: Text(k,
                    style: TextStyle(
                        fontSize: 12, color: AppTheme.textSecondary))),
            Expanded(child: Text(v, style: const TextStyle(fontSize: 13))),
          ],
        ),
      );
}

// ─────────────────────────────────────────────────────────────
// Detail surat + aksi
// ─────────────────────────────────────────────────────────────
class LetterDetailView extends StatelessWidget {
  final LetterModel letter;
  const LetterDetailView({super.key, required this.letter});

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();
    final ctrl = Get.find<LetterController>();
    final l = letter;
    final String role = auth.role;
    final Color primary = AppTheme.primaryColor(role);
    final bool adminReview = role == 'admin' &&
        (l.status == 'menunggu_review' || l.status == 'pending_kades');
    final bool kadesReview = false; // role Kades dihapus
    final bool adminTtd = role == 'admin' && l.menungguTtd;
    final Color w = l.kadaluarsa
        ? Colors.red.shade700
        : LetterModel.warnaStatus(l.status);

    Widget baris(String k, String v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                  width: 100,
                  child: Text(k,
                      style: TextStyle(
                          fontSize: 12, color: AppTheme.textSecondary))),
              Expanded(child: Text(v)),
            ],
          ),
        );

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: Text('letter_detail'.tr), backgroundColor: primary),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(LetterModel.labelJenis(l.jenis),
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              StatusBadge(
                  text: l.kadaluarsa
                      ? 'letter_expired'.tr
                      : LetterModel.labelStatus(l.status),
                  color: w),
            ],
          ),
          const SizedBox(height: 12),
          kartu(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                baris('profile_name'.tr, l.nama),
                baris('NIK', l.nik),
                baris('addr_full'.tr, l.alamat),
                baris('letter_purpose'.tr, l.keperluan),
                for (final e in LetterModel.labelTambahan.entries)
                  if (l.t(e.key).isNotEmpty)
                    baris(e.value, e.key == 'penghasilan' ? LetterModel.rupiah(l.t(e.key)) : l.t(e.key)),
                if (l.bisaCetak) baris('letter_number'.tr, l.nomor),
                if (l.bisaCetak) baris('letter_code'.tr, l.kode),
                if (l.sah && l.berlakuSampai != null)
                  baris('letter_valid_until'.tr,
                      AppUtils.formatTanggal(l.berlakuSampai!)),
              ],
            ),
          ),
          if (l.menungguTtd)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text('letter_sign_info'.tr,
                  style: TextStyle(color: Colors.blue.shade800, height: 1.4)),
            ),
          if (l.status == 'ditolak' && (l.alasan ?? '').isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text('${'cmp_reason'.tr}: ${l.alasan}',
                  style: TextStyle(color: Colors.red.shade700)),
            ),
          if (role == 'warga' && l.uid == auth.currentUser.value?.uid) ...[
            if (l.status == 'dibatalkan')
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text('Pengajuan ini Anda batalkan.', style: TextStyle(color: AppTheme.textSecondary)),
              ),
            if (l.bisaDiubahWarga)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 46)),
                  onPressed: () async {
                    await Get.to(() => AjukanSuratView(edit: l));
                    Get.back();
                  },
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Ubah pengajuan'),
                ),
              ),
            if (l.bisaDibatalkanWarga)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 46), foregroundColor: Colors.red.shade700),
                  onPressed: () async {
                    final y = await Get.dialog<bool>(AlertDialog(
                      title: const Text('Batalkan pengajuan?'),
                      content: Text(l.menungguTtd
                          ? 'Surat sudah diterbitkan dan menunggu tanda tangan. Bila dibatalkan, nomor surat ini tidak dipakai lagi dan Anda perlu mengajukan baru.'
                          : 'Pengajuan akan dibatalkan. Anda bisa mengajukan lagi kapan saja.'),
                      actions: [
                        TextButton(onPressed: () => Get.back(result: false), child: const Text('Kembali')),
                        ElevatedButton(
                            style: ElevatedButton.styleFrom(
                                minimumSize: const Size(100, 42), backgroundColor: Colors.red.shade700),
                            onPressed: () => Get.back(result: true),
                            child: const Text('Batalkan')),
                      ],
                    ));
                    if (y != true) return;
                    final ok = await ctrl.batalkan(l);
                    if (ok) Get.back();
                    showSnack(ok, 'Pengajuan dibatalkan.', ctrl.errorMsg.value);
                  },
                  icon: const Icon(Icons.cancel_outlined),
                  label: const Text('Batalkan pengajuan'),
                ),
              ),
            if (l.status == 'ditolak' || l.status == 'dibatalkan')
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: TextButton.icon(
                  onPressed: () async {
                    final ok = await ctrl.hapusRiwayat(l);
                    if (ok) Get.back();
                    showSnack(ok, 'Dihapus dari riwayat.', ctrl.errorMsg.value);
                  },
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Hapus dari riwayat'),
                ),
              ),
          ],
          const SizedBox(height: 20),
          if (l.bisaCetak && !l.kadaluarsa)
            SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                onPressed: () async {
                  final bytes = await buatPdfSurat(l);
                  await Printing.layoutPdf(
                      name: 'Surat_${l.nomor.replaceAll('/', '-')}',
                      onLayout: (_) async => bytes);
                },
                icon: const Icon(Icons.picture_as_pdf, color: Colors.white),
                label: Text('letter_pdf'.tr,
                    style: const TextStyle(color: Colors.white)),
              ),
            ),
          if (adminTtd) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                onPressed: () async {
                  final ok = await ctrl.tandaiDitandatangani(l);
                  if (ok) Get.back();
                  showSnack(ok, 'letter_signed_ok'.tr, ctrl.errorMsg.value);
                },
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade700),
                icon: const Icon(Icons.draw_outlined, color: Colors.white),
                label: Text('letter_mark_signed'.tr,
                    style: const TextStyle(color: Colors.white)),
              ),
            ),
          ],
          if (adminReview || kadesReview)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      final a = await pilihAlasanTolak('surat',
                          judul: 'Tolak pengajuan surat');
                      if (a == null) return;
                      final ok = await ctrl.tolak(l, a);
                      if (ok) Get.back();
                      showSnack(ok, 'cmp_rejected_ok'.tr, ctrl.errorMsg.value);
                    },
                    style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.red)),
                    child: Text('cmp_reject'.tr,
                        style: const TextStyle(color: Colors.red)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      final ok = await ctrl.terbitkan(l);
                      if (ok) Get.back();
                      showSnack(ok, 'letter_done_ok'.tr, ctrl.errorMsg.value);
                    },
                    child: Text(
                        'letter_issue'.tr,
                        style: const TextStyle(color: Colors.white)),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Cek keaslian surat — khusus Admin & Kades (dibuka dari halaman surat)
// ─────────────────────────────────────────────────────────────
class CekSuratView extends StatefulWidget {
  const CekSuratView({super.key});

  @override
  State<CekSuratView> createState() => _CekSuratViewState();
}

class _CekSuratViewState extends State<CekSuratView> {
  final _kodeCtrl = TextEditingController();
  Map<String, dynamic>? _hasil;
  bool _sudahCek = false;
  bool _loading = false;

  @override
  void dispose() {
    _kodeCtrl.dispose();
    super.dispose();
  }

  Future<void> _cek() async {
    if (_kodeCtrl.text.trim().isEmpty) return;
    setState(() => _loading = true);
    final h = await Get.find<LetterController>().cekKode(_kodeCtrl.text);
    if (!mounted) return;
    setState(() {
      _hasil = h;
      _sudahCek = true;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final Color primary =
        AppTheme.primaryColor(Get.find<AuthController>().role);
    final h = _hasil;
    final DateTime? sampai = (h?['berlaku_sampai'] as Timestamp?)?.toDate();
    final bool sah = h?['status'] == 'sah';
    final bool kadaluarsa =
        sah && sampai != null && DateTime.now().isAfter(sampai);

    String judul = 'letter_real'.tr;
    String sub = '';
    Color warna = Colors.green.shade700;
    IconData ikon = Icons.verified;
    if (h != null && !sah) {
      judul = 'letter_not_signed'.tr;
      warna = Colors.orange.shade800;
      ikon = Icons.hourglass_top;
    } else if (kadaluarsa) {
      judul = 'letter_expired'.tr.toUpperCase();
      warna = Colors.red.shade700;
      ikon = Icons.event_busy;
      sub = '${'letter_valid_until'.tr}: ${AppUtils.formatTanggal(sampai)}';
    } else if (sah && sampai != null) {
      sub = '${'letter_valid_until'.tr}: ${AppUtils.formatTanggal(sampai)}';
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: Text('hub_check_letter'.tr), backgroundColor: primary),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('letter_check_info'.tr,
              style: TextStyle(
                  fontSize: 13, color: AppTheme.textSecondary, height: 1.5)),
          const SizedBox(height: 12),
          TextField(
            controller: _kodeCtrl,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(labelText: 'letter_code'.tr),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 48,
            child: ElevatedButton(
              onPressed: _loading ? null : _cek,
              child: _loading ? loadingChild() : Text('letter_check'.tr),
            ),
          ),
          const SizedBox(height: 16),
          if (_sudahCek && h == null)
            kartu(
              margin: EdgeInsets.zero,
              child: Row(children: [
                Icon(Icons.cancel, color: Colors.red.shade700),
                const SizedBox(width: 10),
                Expanded(child: Text('letter_fake'.tr)),
              ]),
            ),
          if (h != null)
            kartu(
              margin: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Icon(ikon, color: warna),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(judul,
                          style: TextStyle(
                              color: warna, fontWeight: FontWeight.bold)),
                    ),
                  ]),
                  if (sub.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(sub, style: TextStyle(color: warna)),
                    ),
                  const SizedBox(height: 10),
                  Text('${h['jenis'] ?? ''}',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text('${'letter_number'.tr}: ${h['nomor'] ?? ''}'),
                  Text('${'profile_name'.tr}: ${h['nama_samar'] ?? ''}'),
                  Text('${'letter_signer'.tr}: ${h['penandatangan'] ?? ''}'),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
