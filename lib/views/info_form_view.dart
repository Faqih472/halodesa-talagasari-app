// ============================================================
// info_form_view.dart — Form Informasi Desa (satu form untuk 3 keadaan)
//   • Warga          : ajukan informasi  → menunggu Admin / Kades
//   • Admin / Kades  : buat informasi baru (di Beranda, tombol +)
//   • Admin / Kades  : ubah informasi yang sudah ada
// Aturan: masa berlaku WAJIB, foto opsional (1 foto, gratis).
// ============================================================

import 'hapus_info.dart' show konfirmasiHapusInformasi;
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' show Marker;
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import '../core/feature_flags.dart';

import '../controllers/auth_controller.dart';
import '../controllers/data_controller.dart';
import '../core/core.dart';
import '../core/models.dart';
import '../core/ui_helpers.dart';
import '../core/tipe_info.dart';
import 'info_jenis.dart';

Future<void> showFormInformasi({NewsModel? edit}) async {
  final auth = Get.find<AuthController>();
  final DataController dataCtrl = Get.find<DataController>();
  final String role = auth.role;
  final bool staf = auth.isStaff;
  final Color primary = AppTheme.primaryColor(role);
  final bool modeEdit = edit != null;

  final formKey = GlobalKey<FormState>();
  final alasanUbahCtrl = TextEditingController();
  final judulCtrl = TextEditingController(text: edit?.judul ?? '');
  final isiCtrl = TextEditingController(text: edit?.isi ?? '');
  final bool awalKustom = (edit?.kategori ?? '').startsWith('custom:');
  String kategori = awalKustom ? 'lainnya' : (edit?.kategori ?? 'pengumuman');
  final kategoriKustomCtrl = TextEditingController(
      text: awalKustom ? edit!.kategori.substring(7) : '');
  // Ditentukan otomatis oleh jenis info; "Lainnya" memakai nama tulisan sendiri.
  String kategoriFinal() => kategori == 'lainnya'
      ? AppUtils.kategoriKustom(kategoriKustomCtrl.text)
      : kategori;
  // Jenis info yang dipilih (satu pilihan, tanpa "Info Biasa"/"Lainnya").
  // Pembuatan baru: kosong dulu, form baru tampil setelah memilih.
  TipeInfo? tipe = edit != null ? tipeDariNews(edit) : null;
  DateTime? berlaku = edit?.berlakuSampai;
  bool simpanDraft = false;
  List<File> fotoBaru = [];
  bool pakaiLokasi = edit?.punyaLokasi ?? false;
  LatLng titikInfo = (edit?.punyaLokasi ?? false)
      ? LatLng(edit!.lat, edit.lng)
      : LatLng(Get.find<AuthController>().currentUser.value?.lokasiLat ?? -6.239265,
          Get.find<AuthController>().currentUser.value?.lokasiLng ?? 106.5302);
  final AlamatDesaCtrl almtInfo = AlamatDesaCtrl();
  if (edit != null && edit.lokasiNama.isNotEmpty) almtInfo.isiDari(jalanTeks: edit.lokasiNama);
  List<String> fotoLama = edit != null ? List<String>.from(edit.semuaFoto) : [];
  String jenis = edit?.jenis ?? 'biasa';
  String tema = edit?.tema ?? '';
  final Map<String, TextEditingController> ekstraCtrl = {
    for (final j in jenisInfo)
      for (final f in j.ekstra) '${j.id}.${f.key}': TextEditingController(),
  };
  // Mode ubah: isi kolom tambahan (harga, nomor, dll.) dengan data yang sudah ada
  if (edit != null) {
    edit.ekstra.forEach((k, v) {
      final c = ekstraCtrl['${edit.jenis}.$k'];
      if (c == null) return;
      c.text = v is List ? v.map((e) => '$e').join('\n') : '$v';
    });
  }
  // Contoh aktif: mengikuti pilihan terakhir (jenis ATAU kategori).
  // Hanya diisikan ke kolom saat tombol "Contoh" diketuk.
  String contohJudulAktif = ''; // terisi setelah jenis info dipilih
  String contohIsiAktif = '';
  int prioritas = edit?.prioritas ?? 0; // khusus Admin

  void terapkanTipe(TipeInfo t, void Function(void Function()) setSheet) {
    final j = jenisDari(t.jenis);
    final c = contohTipe(t);
    setSheet(() {
      tipe = t;
      jenis = t.jenis;
      kategori = t.kategori;
      contohJudulAktif = c.$1;
      contohIsiAktif = c.$2;
      berlaku = DateTime.now().add(Duration(days: j.hari));
      berlaku = DateTime(berlaku!.year, berlaku!.month, berlaku!.day, 23, 59);
    });
  }

  Widget bag(int n, String t, String sub, Color warna) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CircleAvatar(
              radius: 13,
              backgroundColor: warna,
              child: Text('$n', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold))),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
              if (sub.isNotEmpty)
                Text(sub, style: TextStyle(fontSize: 12, color: AppTheme.textSecondary, height: 1.3)),
            ]),
          ),
        ]),
      );

  if (tipe != null) {
    final c = contohTipe(tipe!);
    contohJudulAktif = c.$1;
    contohIsiAktif = c.$2;
  }

  // Isi kolom judul + isi dengan contoh. Bila sudah ada tulisan sendiri, tanya dulu.
  Future<void> isiContoh(void Function(void Function()) setSheet) async {
    if (tipe == null) {
      showSnack(false, '', 'Pilih jenis info dulu supaya contohnya sesuai.');
      return;
    }
    final adaTulisan =
        judulCtrl.text.trim().isNotEmpty || isiCtrl.text.trim().isNotEmpty;
    if (adaTulisan) {
      final ya = await Get.dialog<bool>(AlertDialog(
        title: const Text('Ganti dengan contoh?'),
        content: const Text('Judul dan isi yang sudah Anda tulis akan diganti dengan contoh.'),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: const Text('Batal')),
          TextButton(onPressed: () => Get.back(result: true), child: const Text('Ganti')),
        ],
      ));
      if (ya != true) return;
    }
    setSheet(() {
      judulCtrl.text = contohJudulAktif;
      isiCtrl.text = contohIsiAktif;
    });
  }
  await Get.bottomSheet(
    StatefulBuilder(
      builder: (ctx, setSheet) {
        final bool sensitif = AppUtils.isKategoriSensitif(kategori);
        final bool kirimKades = role == 'admin' && sensitif;

        String judulForm;
        String tombol;
        if (modeEdit && !staf) {
          judulForm = 'Ajukan Perubahan Info';
          tombol = 'Kirim Perubahan ke Admin';
        } else if (modeEdit) {
          judulForm = 'Ubah Informasi';
          tombol = 'Simpan Perubahan';
        } else if (!staf) {
          judulForm = 'Ajukan Informasi Desa';
          tombol = 'Kirim Pengajuan';
        } else {
          judulForm = 'Buat Informasi Baru';
          tombol = simpanDraft
              ? 'Simpan sebagai Draf'
              : (kirimKades ? 'Kirim ke Kades' : 'Publikasikan Sekarang');
        }

        return Container(
          padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 16,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [primary, primary.withOpacity(0.75)]),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(children: [
                      const Icon(Icons.edit_note, color: Colors.white, size: 30),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(judulForm,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white)),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    !staf
                        ? 'Informasi Anda akan diperiksa aparatur desa sebelum tayang.'
                        : (role == 'kades'
                            ? 'Sebagai Kepala Desa, informasi dapat langsung dipublikasikan.'
                            : 'Kategori biasa langsung tayang. Kategori sensitif dikirim ke Kepala Desa.'),
                    style: TextStyle(
                        fontSize: 12, color: AppTheme.textSecondary),
                  ),
                  bag(1, 'Pilih jenis info',
                      modeEdit
                          ? 'Jenis info hanya bisa diganti ke jenis yang isiannya sama.'
                          : 'Wajib dipilih. Kolom khusus (harga, kontak, dll) menyesuaikan.',
                      primary),
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () async {
                      final t = await pilihTipeInfo(sekarang: tipe?.id, staf: staf);
                      if (t == null) return;
                      if (modeEdit && t.jenis != jenis) {
                        showSnack(false, '',
                            'Jenis itu memakai isian berbeda. Buat info baru bila ingin jenis tersebut.');
                        return;
                      }
                      terapkanTipe(t, setSheet);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: (tipe == null ? primary : warnaTipe(tipe!)).withOpacity(0.08),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: tipe == null ? primary : warnaTipe(tipe!),
                            width: tipe == null ? 1.5 : 1),
                      ),
                      child: Row(children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: (tipe == null ? primary : warnaTipe(tipe!)).withOpacity(0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(tipe == null ? Icons.touch_app_outlined : ikonTipe(tipe!),
                              color: tipe == null ? primary : warnaTipe(tipe!)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                    tipe == null
                                        ? 'Ketuk untuk memilih jenis info'
                                        : AppUtils.labelKategoriForm(
                                            tipe!.kategori, tipe!.label, staf),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800, fontSize: 14.5)),
                                Text(
                                    tipe == null
                                        ? 'Contoh: Kehilangan, Kerja Bakti, Lowongan Kerja'
                                        : tipe!.untuk,
                                    style: TextStyle(
                                        fontSize: 11.5, color: AppTheme.textSecondary)),
                              ]),
                        ),
                        const Icon(Icons.expand_more),
                      ]),
                    ),
                  ),
                  // [HIDDEN-FITUR] Nama jenis sendiri untuk "Lainnya"
                  if (kategori == 'lainnya') ...[
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: kategoriKustomCtrl,
                      maxLength: 30,
                      validator: (v) => (v == null || v.trim().length < 3)
                          ? 'Tulis nama jenis info minimal 3 huruf'
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'Nama jenis info sendiri',
                        hintText: 'Contoh: Pemasangan Wifi',
                        prefixIcon: Icon(Icons.edit_outlined),
                      ),
                    ),
                  ],
                  if (staf && sensitif && role != 'kades') ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.orange.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline,
                              size: 16, color: Colors.orange.shade700),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Kategori ini memerlukan persetujuan Kepala Desa.',
                              style: TextStyle(
                                  fontSize: 11, color: Colors.orange.shade800),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  bag(2, 'Tulis infonya', modeEdit ? '' : 'Bingung menulisnya? Ketuk "Contoh" di bawah kolom isi.', primary),
                  TextFormField(
                    controller: judulCtrl,
                    validator: (v) =>
                        AppUtils.validateRequired(v, label: 'Judul'),
                    decoration: InputDecoration(
                      labelText: 'Judul',
                      hintText: contohJudulAktif.isEmpty ? 'Judul singkat dan jelas' : contohJudulAktif,
                      prefixIcon: Icon(Icons.title),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: isiCtrl,
                    maxLines: 5,
                    validator: (v) {
                      if (v == null || v.trim().length < 15) {
                        return 'Isi informasi minimal 15 huruf agar jelas.';
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      labelText: 'Isi Informasi',
                      hintText: contohIsiAktif.isEmpty ? 'Tulis isi informasi selengkap mungkin' : contohIsiAktif,
                      prefixIcon: Icon(Icons.description_outlined),
                      alignLabelWithHint: true,
                    ),
                  ),
                  if (!modeEdit)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => isiContoh(setSheet),
                        icon: const Icon(Icons.lightbulb_outline, size: 14),
                        label: const Text('Contoh', style: TextStyle(fontSize: 12)),
                        style: TextButton.styleFrom(
                          foregroundColor: primary,
                          backgroundColor: Colors.transparent,
                          minimumSize: Size.zero,
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    ),
                  for (final f in jenisDari(jenis).ekstra)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: TextFormField(
                          controller: ekstraCtrl['$jenis.${f.key}'],
                          maxLines: f.baris,
                          inputFormatters: kolomRupiah.contains(f.key) ? [RupiahInputFormatter()] : null,
                          decoration: InputDecoration(labelText: f.label, hintText: f.hint, prefixIcon: Icon(f.ikon)),
                        ),
                      ),
                  bag(3, 'Foto', jenisDari(jenis).fotoBantu ?? 'Opsional, sampai 3 foto.', primary),
                  FotoPicker(
                    maks: 3,
                    label: jenis == 'sebelum_sesudah'
                        ? 'Foto SEBELUM lalu SESUDAH (tepat 2)'
                        : 'Foto pendukung (opsional, sampai 3)',
                    bantuan:
                        'Gambar dikecilkan otomatis dan disimpan gratis. Dihapus bersama informasinya saat masa berlaku habis.',
                    fotoLama: fotoLama,
                    onChanged: (baru, lama) {
                      fotoBaru = baru;
                      fotoLama = lama;
                    },
                  ),
                  ...[
                    bag(4, 'Warna kartu', 'Pilih warna supaya info Anda menarik perhatian. "Otomatis" mengikuti jenis.', primary),
                    PilihTemaInfo(tema: tema, onPilih: (v) => setSheet(() => tema = v)),
                  ],
                  if (staf) ...[
                    bag(5, 'Tingkat kepentingan',
                        'Info Penting dan Sangat Penting tampil paling atas di Beranda.', primary),
                    PilihPrioritasInfo(
                        nilai: prioritas, onPilih: (v) => setSheet(() => prioritas = v)),
                  ],
                  bag(staf ? 6 : 5, 'Lokasi dan masa tayang', 'Lokasi opsional. Masa tayang wajib.', primary),
                  SwitchListTile(
                    value: pakaiLokasi,
                    onChanged: (v) => setSheet(() => pakaiLokasi = v),
                    title: const Text('Tambahkan lokasi (opsional)',
                        style: TextStyle(fontSize: 14)),
                    subtitle: Text(
                        FiturLanjutan.aktif
                            ? 'Untuk acara, kehilangan, atau kejadian di tempat tertentu. Tidak otomatis: Anda yang menentukan titiknya.'
                            : 'Untuk acara, kehilangan, atau kejadian di tempat tertentu. Tulis alamat atau nama tempatnya.',
                        style: const TextStyle(fontSize: 12)),
                    contentPadding: EdgeInsets.zero,
                  ),
                  if (pakaiLokasi) ...[
                    BlokAlamatDesa(c: almtInfo, wajib: false),
                    const SizedBox(height: 10),
                    // [HIDDEN-FITUR] Pemilih titik peta (OpenStreetMap).
                    // Mode skripsi: lokasi cukup berupa teks alamat di atas.
                    HiddenFitur(
                      child: Column(children: [
                        PemilihPeta(
                          titik: titikInfo,
                          onChanged: (p) => titikInfo = p,
                        ),
                        const SizedBox(height: 10),
                      ]),
                    ),
                  ],
                  ExpiryPicker(
                    key: ValueKey('exp_${kategori}_${jenis}_${berlaku?.millisecondsSinceEpoch}'),
                    initial: berlaku,
                    onChanged: (d) => berlaku = d,
                  ),
                  if (staf && !modeEdit && !kirimKades) ...[
                    const SizedBox(height: 6),
                    SwitchListTile(
                      value: simpanDraft,
                      onChanged: (v) => setSheet(() => simpanDraft = v),
                      title: const Text('Simpan sebagai draf dulu',
                          style: TextStyle(fontSize: 14)),
                      subtitle: const Text(
                          'Draf bisa diedit dan dipublikasikan nanti dari tab Tertunda.',
                          style: TextStyle(fontSize: 12)),
                      activeColor: primary,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ],
                  if (modeEdit && role == 'admin' && sensitif && edit!.status == 'published')
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Catatan: perubahan pada kategori sensitif oleh Admin perlu disetujui ulang Kepala Desa, sehingga informasi sementara tidak tampil di beranda.',
                        style: TextStyle(
                            fontSize: 11.5,
                            color: Colors.orange.shade800,
                            height: 1.4),
                      ),
                    ),
                  if (modeEdit && !staf) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(10)),
                      child: const Text(
                          'Info Anda yang sekarang TETAP tayang. Perubahan baru berlaku setelah disetujui Admin (atau Kepala Desa untuk kategori sensitif).',
                          style: TextStyle(fontSize: 12, height: 1.4)),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: alasanUbahCtrl,
                      maxLines: 2,
                      maxLength: 200,
                      decoration: const InputDecoration(
                          labelText: 'Apa yang Anda ubah dan kenapa? (wajib)',
                          hintText: 'Contoh: Tanggal acara diundur ke Minggu, foto diganti.'),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Obx(() => SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton.icon(
                          onPressed: dataCtrl.isSubmitting.value
                              ? null
                              : () async {
                                  if (tipe == null) {
                                    showSnack(false, '', 'Pilih jenis info dulu.');
                                    return;
                                  }
                                  if (!formKey.currentState!.validate()) return;
                                  if (berlaku == null) {
                                    showSnack(false, '', 'expiry_required'.tr);
                                    return;
                                  }

                                  final jn = jenisDari(jenis);
                                  if (!modeEdit && jn.fotoMin > 0) {
                                    final jml = fotoBaru.length + fotoLama.length;
                                    if (jml < jn.fotoMin || (jenis == 'sebelum_sesudah' && jml != 2)) {
                                      showSnack(false, '', jenis == 'sebelum_sesudah'
                                          ? 'Pilih tepat 2 foto: SEBELUM lalu SESUDAH.'
                                          : 'Pilih minimal ${jn.fotoMin} foto.');
                                      return;
                                    }
                                  }
                                  final Map<String, dynamic> ek = {};
                                  {
                                    for (final f in jn.ekstra) {
                                      final t = (ekstraCtrl['$jenis.${f.key}']?.text ?? '').trim();
                                      if (t.isEmpty) continue;
                                      if (jenis == 'polling_mini' && f.key == 'opsi') {
                                        ek['opsi'] = t.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).take(4).toList();
                                      } else {
                                        ek[f.key] = kolomRupiah.contains(f.key) ? rapikanRupiah(t) : t;
                                      }
                                    }
                                    if (jenis == 'polling_mini' && ((ek['opsi'] as List?)?.length ?? 0) < 2) {
                                      showSnack(false, '', 'Tulis minimal 2 pilihan jawaban (satu baris satu).');
                                      return;
                                    }
                                  }
                                  final Map<String, dynamic> tambahan = modeEdit
                                      ? {'tema': tema, 'ekstra': ek}
                                      : {
                                          'jenis': jenis,
                                          if (tipe!.lainnya) 'kelompok': tipe!.kelompok,
                                          if (tema.isNotEmpty) 'tema': tema,
                                          if (ek.isNotEmpty) 'ekstra': ek
                                        };
                                  // Titik peta hanya disimpan di mode lanjutan; mode skripsi: teks saja.
                                  final bool simpanTitik = pakaiLokasi && FiturLanjutan.aktif;
                                  final double? latI = simpanTitik ? titikInfo.latitude : null;
                                  final double? lngI = simpanTitik ? titikInfo.longitude : null;
                                  final String namaI = pakaiLokasi ? almtInfo.teks : '';
                                  bool ok;
                                  String pesan = 'Berhasil disimpan.';
                                  if (modeEdit && !staf) {
                                    if (alasanUbahCtrl.text.trim().length < 5) {
                                      showSnack(false, '', 'Tulis dulu apa yang Anda ubah (minimal 5 huruf).');
                                      return;
                                    }
                                    ok = await dataCtrl.ajukanRevisiInfo(
                                      edit!,
                                      judul: judulCtrl.text,
                                      isi: isiCtrl.text,
                                      kategori: kategoriFinal(),
                                      berlakuSampai: berlaku!,
                                      alasanUbah: alasanUbahCtrl.text,
                                      fotoLama: fotoLama,
                                      fotoBaruList: fotoBaru,
                                      lat: latI,
                                      lng: lngI,
                                      lokasiNama: namaI,
                                      ekstra: ek,
                                      tema: tema,
                                    );
                                    pesan = 'Perubahan dikirim. Info lama tetap tayang sampai disetujui.';
                                  } else if (modeEdit) {
                                    ok = await dataCtrl.editInformasi(
                                      edit!,
                                      judul: judulCtrl.text,
                                      isi: isiCtrl.text,
                                      kategori: kategoriFinal(),
                                      berlakuSampai: berlaku!,
                                      fotoLama: fotoLama,
                                      fotoBaruList: fotoBaru,
                                      lat: latI,
                                      lng: lngI,
                                      lokasiNama: namaI,
                                      ekstra: ek,
                                      tema: tema,
                                      prioritas: prioritas,
                                    );
                                    if (ok && dataCtrl.perluAccUlang) {
                                      pesan =
                                          'Perubahan disimpan dan dikirim ke Kepala Desa untuk ACC ulang.';
                                    } else {
                                      pesan = 'Informasi berhasil diperbarui.';
                                    }
                                  } else if (!staf) {
                                    ok = await dataCtrl.submitInformasi(
                                      judul: judulCtrl.text,
                                      isi: isiCtrl.text,
                                      kategori: kategoriFinal(),
                                      berlakuSampai: berlaku,
                                      fotos: fotoBaru,
                                      lat: latI,
                                      lng: lngI,
                                      lokasiNama: namaI,
                                      tambahan: tambahan,
                                    );
                                    pesan = sensitif
                                        ? 'Pengajuan dikirim ke Kepala Desa.'
                                        : 'Pengajuan dikirim ke Admin.';
                                  } else {
                                    ok = await dataCtrl.buatKontenStaff(
                                      judul: judulCtrl.text,
                                      isi: isiCtrl.text,
                                      kategori: kategoriFinal(),
                                      role: role,
                                      simpanDraft: simpanDraft,
                                      berlakuSampai: berlaku,
                                      fotos: fotoBaru,
                                      lat: latI,
                                      lng: lngI,
                                      lokasiNama: namaI,
                                      tambahan: tambahan,
                                      prioritas: prioritas,
                                    );
                                    pesan = simpanDraft
                                        ? 'Disimpan sebagai draf (lihat tab Tertunda).'
                                        : (kirimKades
                                            ? 'Dikirim ke Kepala Desa.'
                                            : 'Informasi dipublikasikan.');
                                  }
                                  if (ok) Get.back();
                                  showSnack(ok, pesan, dataCtrl.errorMsg.value);
                                },
                          icon: dataCtrl.isSubmitting.value
                              ? loadingChild()
                              : const Icon(Icons.send, color: Colors.white),
                          label: Text(
                              dataCtrl.isSubmitting.value
                                  ? 'Menyimpan...'
                                  : tombol,
                              style: const TextStyle(color: Colors.white)),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: primary),
                        ),
                      )),
                ],
              ),
            ),
          ),
        );
      },
    ),
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
  );
}


/// Dialog "Perpanjang masa berlaku" (Admin & Kades).
/// Sisa masa berlaku ditambah bulan pilihan, total sisa maksimal 12 bulan.
Future<void> dialogPerpanjang(NewsModel n) async {
  final DataController dataCtrl = Get.find<DataController>();
  final Color primary = AppTheme.primaryColor(Get.find<AuthController>().role);
  int bulan = 1;
  DateTime? kustom;

  await Get.dialog(StatefulBuilder(builder: (ctx, setD) {
    final DateTime hasil = kustom ?? hitungPerpanjang(n.berlakuSampai, bulan);
    final bool penuh = n.berlakuSampai != null &&
        !hasil.isAfter(n.berlakuSampai!);
    Widget chip(int b) {
      final aktif = kustom == null && bulan == b;
      return ChoiceChip(
        label: Text('+$b bulan',
            style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: aktif ? Colors.white : Colors.black87)),
        selected: aktif,
        showCheckmark: false,
        selectedColor: primary,
        backgroundColor: Colors.grey.shade200,
        onSelected: (_) => setD(() {
          bulan = b;
          kustom = null;
        }),
      );
    }

    return AlertDialog(
      title: const Text('Perpanjang masa berlaku'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(n.judul,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(
                n.berlakuSampai == null
                    ? 'Belum ada masa berlaku.'
                    : 'Sekarang: sampai ${AppUtils.formatTanggal(n.berlakuSampai!)} (${labelSisaWaktu(n.berlakuSampai!)}${n.kadaluarsa ? '' : ' lagi'})',
                style: const TextStyle(fontSize: 12.5)),
            const SizedBox(height: 12),
            Wrap(spacing: 6, runSpacing: 4, children: [
              for (final b in [1, 2, 3, 6, 9, 12]) chip(b),
              ChoiceChip(
                label: Text('Kustom...',
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: kustom != null ? Colors.white : Colors.black87)),
                selected: kustom != null,
                showCheckmark: false,
                selectedColor: primary,
                backgroundColor: Colors.grey.shade200,
                onSelected: (_) async {
                  final now = DateTime.now();
                  final p = await showDatePicker(
                    context: ctx,
                    initialDate: hasil.isBefore(now) ? now : hasil,
                    firstDate: now,
                    lastDate: batasMaksBerlaku(),
                  );
                  if (p != null) {
                    setD(() => kustom = DateTime(p.year, p.month, p.day, 23, 59));
                  }
                },
              ),
            ]),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: (penuh ? Colors.red : primary).withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                penuh
                    ? 'Sudah maksimal. Masa berlaku tidak bisa lebih dari 12 bulan dari hari ini.'
                    : 'Menjadi: sampai ${AppUtils.formatTanggal(hasil)} (${labelSisaWaktu(hasil)} lagi).\nSisa lama ditambah bulan baru, total maksimal 12 bulan.',
                style: const TextStyle(fontSize: 12.5, height: 1.4),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Get.back(), child: const Text('Batal')),
        ElevatedButton(
          onPressed: penuh
              ? null
              : () async {
                  final ok = await dataCtrl.perpanjangInformasi(n,
                      bulan: bulan, sampai: kustom);
                  Get.back();
                  showSnack(ok, 'Masa berlaku diperpanjang.', dataCtrl.errorMsg.value);
                },
          child: const Text('Perpanjang', style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }));
}
