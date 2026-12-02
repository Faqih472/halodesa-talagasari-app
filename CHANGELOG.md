## Keluar dari mode unlock tanpa logout
- Usap ke atas 2x di navbar sekarang bolak-balik: saat mode unlock aktif, usap 2x lagi kembali ke mode skripsi. Getar singkat sebagai penanda. Bila sedang di tab hidden (Jasa/Pengaduan/Tertunda) pengguna dipindah ke Beranda; tab skripsi tetap. Beranda kembali ke tabel pilihan.

## Jenis "Lainnya" kembali di mode unlock (hidden fitur)
- Mode unlock: setiap kelompok Jenis Info punya pilihan **Lainnya (<kelompok>)** di baris paling bawah. Warga/admin menulis sendiri nama jenisnya (tersimpan sebagai `custom:<nama>` + field `kelompok`). Berlaku di form Ajukan/Buat Info dan di pemilih Jenis Info Beranda (lengkap dengan jumlah info tayang).
- Mode skripsi: pilihan Lainnya tidak muncul sama sekali; info kategori kustom lama dikelompokkan ke Pengumuman.

## Pemilih Jenis Info ringkas, form langsung lengkap
- Pemilih Jenis Info: 6 tombol kelompok (3x2) di atas, daftar jenis hanya untuk kelompok terpilih (maks. 7 baris), jadi tidak perlu scroll panjang. Di Beranda tombol kelompok menampilkan total info tayang.
- Form Ajukan/Buat Info: semua kolom langsung tampil rapi. Jenis info tetap wajib dipilih (kartu di bagian atas); kolom khusus (harga, kontak, dst) muncul sesuai jenis. Kirim tanpa memilih jenis ditolak dengan pesan. Tombol Contoh meminta memilih jenis dulu.

## Jenis Info disatukan (tanpa Info Biasa dan Lainnya)
- Dua pilihan yang tumpang tindih (Jenis Postingan dan Kategori Desa) digabung menjadi SATU daftar **Jenis Info**: 30 pilihan spesifik dalam 6 kelompok. "Info Biasa" dan "Lainnya (tulis kategori sendiri)" dihapus dari pilihan; tiap jenis punya nama dan peruntukan yang jelas (file baru `lib/core/tipe_info.dart`).
- Form Ajukan/Buat Info: satu langkah "Pilih jenis info". Isian lain baru tampil setelah memilih. Kolom khusus (harga, kontak, waktu pemakaman, dst.), masa tayang awal, dan contoh mengikuti jenis otomatis.
- Beranda: baris tabel "Jenis Info" membuka daftar tunggal dengan angka jumlah info tayang per jenis.
- Data lama tetap terbaca (field `kategori` dan `jenis` tidak berubah). Info lama bertipe Info Biasa/kategori kustom dikelompokkan ke jenis terdekat saat disaring.

## Gerbang logo kampus di login, Beranda berupa tabel pilihan
- Login: layar awal berisi logo ITB Bina Sarana Global besar (transparan) + "Dibuat oleh Mahasiswa" + nama kampus. Ketuk layar untuk masuk ke halaman login. Kredit kecil di header login dihapus (sudah ada di gerbang).
- Beranda: tidak lagi menampilkan info langsung. Tampilan awal berupa tabel pilihan: **Info Saya**, **Jenis Info & Kategori**, **Tersimpan**. Info baru muncul setelah memilih. Ada bar kembali (dan tombol back Android) ke tabel pilihan.
- **Semua Info** tetap ada sebagai baris tabel, tetapi HIDDEN-FITUR (hanya mode lanjutan). Banner Beranda dan strip kabar duka juga hanya tampil di Semua Info.
- Pilihan jenis kini menyertakan **Info Biasa** (sebelumnya hanya terjangkau lewat Semua Info).

## Tombol Contoh di Ajukan Info, tingkat kepentingan info
- Ajukan Info / Buat Info: judul dan isi tidak lagi terisi otomatis. Tombol kecil transparan **Contoh** di bawah kolom Isi mengisikan contoh judul + isi sesuai jenis atau kategori yang dipilih terakhir (semua jenis dan semua kategori punya contoh). Bila sudah ada tulisan, ditanya dulu sebelum diganti.
- Admin: pilihan **Tingkat kepentingan** (Biasa / Penting / Sangat Penting) di form buat/ubah info, di dialog Setujui & Publish, dan di menu titik tiga kartu Beranda. Info Penting tampil paling atas, lalu yang terbaru. Kartu diberi lencana PENTING / SANGAT PENTING. Perubahan tercatat di Log Keputusan.
- **Deploy ulang firestore.rules** (warga tidak boleh menyetel prioritas sendiri).

## Statistik hidden, umpan balik 2 sasaran, log keputusan mengikuti mode, kredit login
- Akun (admin): **Statistik Desa** hidden (muncul saat mode lanjutan). Umpan Balik Warga dan Log Keputusan tetap ada.
- Umpan balik: **Pelayanan Kepala Desa dihapus** (role hanya Admin & Warga). Warga bisa menilai **Aplikasi** atau **Pelayanan Admin Desa**; admin membaca keduanya.
- Log Keputusan: entri milik fitur hidden (Jasa, Lapak, Lowongan Jasa, Pengaduan, Surat, Suara Warga, Agenda) dan chip filternya disembunyikan; baru tampil saat mode lanjutan dibuka.
- Login: kredit "Dibuat oleh Mahasiswa – Institut Teknologi dan Bisnis Bina Sarana Global" dipindah ke header (langsung terlihat), tanpa kotak/latar, logo kecil menempel ke teks.

## Komentar bercabang, chat pribadi, notifikasi 2 tipe, profil mode skripsi
- Komentar info: balasan bercabang (Balas), foto profil, label Pemosting, tombol **Chat pribadi**, Suka, Laporkan, Hapus (hapus komentar utama ikut menghapus balasannya).
- Notifikasi info warga (tampil di mode skripsi): Komentar baru, Balasan komentar, Info baru, Chat pribadi. Ketuk komentar/info baru membuka postingannya.
- Notifikasi layanan (HIDDEN-FITUR): chat jasa/lapak (`chat_layanan`), jasa, pesanan, lapak, surat, agenda, suara warga, pengaduan. Daftar Obrolan di mode skripsi hanya chat pribadi.
- Profil publik: tombol **Chat Pribadi**; tab, lencana, dan data Jasa/Lapak/Lowongan hidden di mode skripsi, muncul saat fitur dibuka.

## Mode skripsi: notifikasi info, filter 4 tombol, Lowongan Kerja, peta hidden, logo
- Penanda fitur hidden: `lib/core/feature_flags.dart` + komentar `[HIDDEN-FITUR]` (cari dengan Ctrl+Shift+F). Fitur skripsi = info warga saja.
- Tombol Notifikasi tetap ada (navbar & Beranda). Mode skripsi hanya menampilkan notifikasi info warga (postingan, komentar, persetujuan). Notifikasi surat, suara warga, agenda, pengaduan, jasa, pesanan, lapak, lowongan jasa disembunyikan. Banner notifikasi cepat dihapus.
- Ajukan Info: jenis baru **Lowongan Kerja** (gambar, info lengkap, WhatsApp/telepon, email).
- Peta OpenStreetMap disembunyikan di mode skripsi; lokasi teks tetap tampil dan tersimpan.
- Filter Beranda: Info Saya | Semua Info | Tersimpan | Info Lainnya (bottom sheet jenis & kategori).
- Menu Akun: Jasa Saya dan Panduan Lapak UMKM hidden.
- Logo login: tanpa kotak putih, teks "Institut Teknologi dan Bisnis Bina Sarana Global".

## Login baru, NIK, fitur tersembunyi, role Admin & Warga saja
- Login: logo mahasiswa ITB Bina Sarana Global; geser kanan = Daftar, geser kiri = akun tersimpan (Login Cepat tersembunyi, otomatis untuk semua akun yang pernah login). Logout langsung ke halaman login tanpa animasi.
- Login: input dibersihkan (spasi/karakter tak terlihat) dan dicoba ulang dengan password yang dipangkas.
- Verifikasi identitas cukup NIK (20 NIK: 3603180807010002–3603180807010021, 1 NIK = 1 akun). Akun lama terverifikasi otomatis diberi NIK; yang belum terverifikasi wajib mengisi NIK di Pengaturan. **Deploy ulang firestore.rules.**
- Fitur tersembunyi: usap ke atas 2x di navbar membuka Jasa, Pengaduan, Kelola, Tertunda, Notifikasi, dan Layanan Desa di Beranda. Tersembunyi lagi saat logout / aplikasi dibuka ulang.
- Role Kades dihapus (hanya warga & admin); admin memegang semua hak, data Kades lama diperlakukan sebagai admin. SOS dihapus total.
- Nama panggilan dihapus; nama lengkap dipakai di mana-mana.

## Tampilan: foto Beranda penuh, lencana Layanan Desa, detail pengaduan, Suara Warga & Agenda
- Beranda: foto kartu selebar penuh (tanpa bingkai abu-abu), judul lebih tegas.
- Layanan Desa (staf): lencana angka merah / centang hijau pada Surat, Suara Warga, Agenda, SOS, Peta Pengaduan.
- Detail Pengaduan didesain ulang (kepala berwarna, kartu info, isi, foto penuh); teks selalu terbaca.
- Suara Warga dan Agenda: hero berwarna, kartu bergaris warna, formulir buat dengan hero.
- Jasa/Lowongan/Lapak: strip penjelas berwarna per tab.

## Usulan dengan alamat, peta, foto
- Usulan Suara Warga (foto maks 3) dan usulan Agenda (foto maks 1): alamat baku, titik peta, dan foto, semuanya opsional. Saat dijadikan agenda, lokasi, titik, dan foto terbawa; saat dijadikan polling, foto dan alamat terbawa.

## Alamat baku (Blok, No., Kode pos) dan titik ribuan
- Akun → Alamat dan Verifikasi Identitas memakai format baku: Blok, No. rumah, RT, RW, **Kode pos** (wajib), kampung dan jalan opsional. Wilayah Desa/Kec./Kab. terkunci.
- Alamat baku ikut ke surat online, pengaduan, jasa, lapak, dan lowongan (kode pos terbawa otomatis). Alamat lama tetap terbaca.
- Penghasilan di pengajuan surat diberi titik ribuan otomatis (4.000.000).

## Pengaduan & usulan: ubah/batal
- Pengaduan: selama "Menunggu Review" pelapor bisa **Ubah** dan **Batalkan** (dengan alasan; riwayat tetap ada). Setelah diproses, terkunci.
- Usulan Suara Warga/Agenda: warga bisa **Ubah** atau **Tarik kembali** selama "Menunggu".
- Staf menghapus polling/agenda wajib memilih alasan (dicatat di riwayat). **Deploy ulang firestore.rules.**

## Hapus lapak (ACC), surat bisa diubah/dibatalkan
- Lapak UMKM: pemilik mengajukan hapus dengan alasan siap pakai; Admin menyetujui atau menolak (Kelola Desa → Lapak UMKM, ada angka merah).
- Surat online: warga bisa **Ubah pengajuan** (selama belum disetujui Kades; kembali ke Admin), **Batalkan** (selama belum ditandatangani), dan **Hapus dari riwayat** (ditolak/dibatalkan). **Deploy ulang firestore.rules.**

## Hapus info dengan alasan, contoh per kategori, keyboard
- Hapus info wajib alasan (8 alasan siap pakai + kalimat contoh yang bisa diubah); pembuat diberi tahu alasannya.
- Warga dapat mengajukan hapus info miliknya (Info Saya); Admin/Kades menyetujui atau menolak di Kelola Desa → Hapus info. **Deploy ulang firestore.rules.**
- Ganti kategori Ajukan Info mengisi contoh judul/isi otomatis (27 kategori).
- Keyboard: menu bawah disembunyikan saat mengetik, tidak ada ubah ukuran ganda, ketuk area kosong menutup keyboard.

## Tema warna & kartu Jasa
- **Tema Aplikasi** (menu Akun): 19 tema (Hijau Desa bawaan, Crimson Aurora, Inferno Bloom, Solar Flare, Emerald Mist, Blue Nebula, Neon Frost, Oceanic Void, Purple Eclipse, Pink Stardust, Magenta Rift, Aqua Genesis, Toxic Bloom, Terra Ember, Golden Cosmos, White Nova, Midnight Phantom, Titanium Storm, Lunar Steel). Pilihan tersimpan.
- Kartu Cari Jasa, Butuh Pekerja, dan Lapak UMKM dirombak (garis warna, tarif/upah menonjol).

## Jenis info + Beranda lebih menarik
- Ajukan Info dirombak: langkah bernomor, 10 jenis (Biasa, Kehilangan, Ditemukan, Dijual, Bantuan, Kabar Duka, Syukuran, Sebelum-Sesudah, Galeri, Tanya Cepat). Judul dan isi contoh terisi otomatis, bisa diubah. Pilih warna kartu.
- Beranda: banner geser (Admin: menu titik tiga > Jadikan banner), strip Kabar Duka (3 hari), filter cepat per jenis, kartu khusus (foto digeser sebelum-sesudah, mosaik galeri, polling mini, kolom harga/kontak/waktu).
- firestore.rules berubah (subkoleksi announcements/pilih): WAJIB deploy ulang.

## Alamat Blok/No, Suara Warga & Agenda, Kelola Desa, README
- Alamat: Blok + No. rumah + RT/RW wajib; nama jalan dan kampung opsional (lowongan, lapak, pengaduan, jasa, pesanan jasa). Info desa: semua kolom opsional.
- Suara Warga: tab terbaca (putih), usulan topik 4 langkah dengan kartu kategori + contoh, tidak lag lagi (notifikasi paralel di latar belakang), perbaikan error layar Buat Suara Warga.
- Agenda: warga bisa Usulkan Kegiatan (tab Usulan); Admin menjadikan agenda atau menolak dengan alasan.
- Kelola Desa: tab geser diganti halaman kotak dengan angka merah per bagian + lencana di menu bawah.
- README baru. firestore.rules berubah (usulan_agenda): WAJIB deploy ulang.

## Contoh syarat lowongan + lisensi
- Formulir lowongan: 3 contoh syarat (dasar, lengkap, pemula) yang menyesuaikan bidang dan jenis kerja; contoh lowongan ikut mengisi syarat. Tersedia juga saat ubah lowongan.
- Tambah berkas LICENSE (MIT).

## Info Saya, ubah info dengan ACC admin, perbaikan foto, README
- Beranda: tombol 'Info Saya' (cari + filter status). Warga bisa Ajukan perubahan info (alasan wajib); info lama tetap tayang sampai disetujui.
- Admin/Kades: tab 'Revisi Info' (Sebelum -> Sesudah, Setujui/Tolak dengan alasan). Kategori sensitif hanya Kades.
- Perbaikan: foto/peta di formulir tidak hilang lagi saat digulir (keep-alive).
- README baru lengkap dengan gambar (docs/img). firestore.rules berubah: WAJIB deploy ulang.

## Suara Warga (polling) & Agenda Desa dirombak, peta daftar
- Polling lama diganti 'Suara Warga': kategori, tipe pilihan, template contoh, sasaran RW/kampung, suara rahasia, hasil per RW, diskusi, keputusan desa, usulan dari warga, panduan.
- Agenda Desa baru: 11 jenis kegiatan + contoh, kalender bulanan, kegiatan rutin, konfirmasi Hadir/Mungkin/Tidak, kuota, check-in, diskusi, batal dengan alasan, peta opsional, panduan.
- Tab Lapak dan Butuh Pekerja: toggle Daftar/Peta (hanya yang memasang lokasi tampil).
- firestore.rules: aturan polling (suara rahasia, penghitung), usulan_polling, agenda (rsvp, komentar). WAJIB deploy ulang.

