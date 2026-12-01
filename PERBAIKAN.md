# Daftar Perbaikan (belum dikompilasi — Flutter tidak tersedia saat review)

1. info_form_view.dart: hapus `const` yang berisi nilai non-konstan (2 tempat).
2. main.dart: tambah localizationsDelegates + supportedLocales.
3. data_controller.dart: muat ulang feed saat login/ganti akun, bersihkan saat logout, urutkan fallback.
4. firestore.rules (WAJIB Publish ulang): hapus komentar, get chat room baru, baca umpan_balik milik sendiri,
   retensi (hapus info kedaluwarsa & umpan_balik lama), pembuatan meta/retensi.
5. AndroidManifest.xml: hapus roundIcon.
6. pubspec.yaml: intl longgar, sdk >=3.6.0.
7. tools/import_nik.py + nik_seed.csv ditambahkan; README/SETUP dirapikan.
