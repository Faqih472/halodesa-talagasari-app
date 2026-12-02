// ============================================================
// home_view.dart — MainLayoutView + TabHomeView + NotificationView
// ============================================================

import 'hapus_info.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:intl/intl.dart';
import 'package:flutter_map/flutter_map.dart' show Marker;
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../controllers/auth_controller.dart';
import '../controllers/chat_controller.dart';
import '../controllers/complaint_controller.dart';
import '../controllers/data_controller.dart';
import '../core/core.dart';
import '../core/tema_app.dart' show TemaApp;
import '../core/feature_flags.dart';
import '../core/models.dart';
import 'admin_view.dart';
import 'chat_view.dart';
import 'complaint_view.dart' show TabPengaduanView;
import 'verification_view.dart';
import '../core/ui_helpers.dart';
import 'jasa_view.dart';
import 'account_view.dart';
import 'profile_view.dart';
import 'stats_view.dart';
import 'info_saya_view.dart' show InfoSayaView;
import 'info_jenis.dart';
import '../core/tipe_info.dart';
import 'agenda_view.dart' show AgendaListView;
import 'village_view.dart';
import 'letter_view.dart';
import 'admin_tools_view.dart';
import 'info_form_view.dart';
import 'info_sosial.dart';
import 'moderasi_view.dart' show PenjagaBekuan;
import '../controllers/village_controller.dart' show RetensiService;

// ============================================================
// main_layout_view.dart — REWRITE
// Kerangka utama: Dynamic Navbar (kini dengan animasi custom)
// + Dynamic Theme berdasarkan Role + auto-update lokasi GPS
// (Elisitasi #29: lokasi diperbarui otomatis tiap app dibuka).
// ============================================================

// Import semua tab views

class MainLayoutView extends StatefulWidget {
  const MainLayoutView({super.key});

  @override
  State<MainLayoutView> createState() => _MainLayoutViewState();
}

class _MainLayoutViewState extends State<MainLayoutView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authCtrl = Get.find<AuthController>();
      authCtrl.updateLokasiOtomatis();
      try {
        Get.find<ChatController>().listenMyRooms();
      } catch (_) {}
      // Pembersihan data kedaluwarsa (hanya berjalan di perangkat Admin/Kades,
      // maksimal sekali per ~20 jam untuk seluruh desa).
      RetensiService.jalankan();
      // Akun lama tanpa NIK: wajib verifikasi di Pengaturan
      _cekWajibNik(authCtrl);
      ever<bool>(authCtrl.perluNik, (v) {
        if (v) _cekWajibNik(authCtrl);
      });
    });
  }

  void _cekWajibNik(AuthController authCtrl) {
    if (!authCtrl.perluNik.value) return;
    Get.find<MainController>().goToSettings();
    tampilkanDialogNikWajib();
  }

  @override
  Widget build(BuildContext context) {
    final AuthController authCtrl = Get.find<AuthController>();
    final MainController mainCtrl = Get.find<MainController>();

    return PenjagaBekuan(child: Obx(() {
      final String role = authCtrl.role;
      final bool isStaff = authCtrl.isStaff;

      final List<Widget> pages = _pages(isStaff);

      return Theme(
        data: AppTheme.buildTheme(role),
        child: Stack(fit: StackFit.expand, children: [
          Scaffold(
          // Halaman di dalam sudah punya Scaffold sendiri yang menyesuaikan keyboard;
          // jangan diubah ukurannya dua kali dan sembunyikan menu bawah saat mengetik.
          resizeToAvoidBottomInset: false,
          body: Obx(
            () => IndexedStack(
              index: mainCtrl.currentIndex.value,
              children: pages,
            ),
          ),
          bottomNavigationBar: MediaQuery.of(context).viewInsets.bottom > 0
              ? null
              : _AnimatedBottomNav(
            mainCtrl: mainCtrl,
            role: role,
            isStaff: isStaff,
          ),
        ),
          // Layar sambutan Mode Developer: tampil sekali, hilang saat diketuk
          if (mainCtrl.splashDev.value)
            Positioned.fill(
              child: _DevSplash(onTap: () => mainCtrl.splashDev.value = false),
            ),
        ]),
      );
    }));
  }

  // Indeks halaman: 0 Beranda, 1 Jasa, 2 Pengaduan, 3 Notifikasi, 4 Akun,
  // 5 Kelola (admin), 6 Tertunda (admin). Tab yang tampil diatur MainController.
  // [HIDDEN-FITUR] index 1 (Jasa), 2 (Pengaduan), 5 (Kelola), 6 (Tertunda)
  // tidak muncul di navbar mode skripsi (lihat MainController.navEntries).
  List<Widget> _pages(bool isStaff) => [
        const TabHomeView(), // SKRIPSI
        const TabJasaView(), // [HIDDEN-FITUR]
        const TabPengaduanView(), // [HIDDEN-FITUR]
        const NotificationView(), // SKRIPSI (difilter: hanya info warga)
        const TabSettingsView(), // SKRIPSI
        if (isStaff) const TabManageView(), // SKRIPSI: kelola info warga (menu lain hidden)
        if (isStaff) const TabPendingView(), // [HIDDEN-FITUR]
      ];
}

// ─────────────────────────────────────────────────────────────
// Layar sambutan Mode Developer: gambar Astorias + teks besar.
// Muncul sekali setelah hidden fitur dibuka; ketuk untuk masuk.
// ─────────────────────────────────────────────────────────────
class _DevSplash extends StatelessWidget {
  final VoidCallback onTap;
  const _DevSplash({required this.onTap});

  @override
  Widget build(BuildContext context) {
    const List<Shadow> bayangan = [
      Shadow(color: Color(0xCC000000), blurRadius: 8, offset: Offset(0, 2)),
      Shadow(color: Color(0x99000000), blurRadius: 20),
    ];
    return PopScope(
      canPop: false,
      onPopInvoked: (_) => onTap(),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 700),
        builder: (context, v, child) => Opacity(opacity: v, child: child),
        child: Material(
          color: Colors.black,
          child: InkWell(
            onTap: onTap,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  'assets/astorias.jpg',
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Text(
                      'MODE\nDEVELOPER',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 40,
                        height: 1.15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 5,
                        color: Colors.white.withOpacity(0.8),
                        shadows: bayangan,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 48,
                  child: SafeArea(
                    top: false,
                    child: Text(
                      'Ketuk untuk masuk',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withOpacity(0.85),
                        shadows: bayangan,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Bottom Navigation Bar kustom dengan indikator "pill" bergeser
// dan ikon yang membesar-mengecil (bouncy) saat dipilih.
// ─────────────────────────────────────────────────────────────
class _AnimatedBottomNav extends StatelessWidget {
  final MainController mainCtrl;
  final String role;
  final bool isStaff;

  const _AnimatedBottomNav({
    required this.mainCtrl,
    required this.role,
    required this.isStaff,
  });

  @override
  Widget build(BuildContext context) {
    final Color primaryColor = AppTheme.primaryColor(role);
    return Obx(() {
      final items = mainCtrl.navEntries;
      final int active = mainCtrl.currentIndex.value;
      final int notifUnread = _unreadNotifBadge();

      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragEnd: _onUsap,
        child: Container(
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF8A7A4A).withOpacity(0.18),
              blurRadius: 18,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const PitaBatik(tinggi: 6),
              SafeArea(
          top: false,
          child: SizedBox(
            height: 62,
            child: Row(
              children: List.generate(items.length, (i) {
                final bool isActive = items[i].page == active;
                int badge = 0;
                final int pg = items[i].page;
                if (pg == MainController.idxNotif) {
                  badge = notifUnread;
                } else if (pg == MainController.idxJasa) {
                  badge = _orderBadge();
                } else if (pg == MainController.idxManage) {
                  badge = _kelolaBadge();
                }
                final bool showChatBadge = badge > 0;

                return Expanded(
                  child: InkWell(
                    onTap: () => mainCtrl.changeTab(items[i].page),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.center,
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOut,
                              padding: EdgeInsets.symmetric(
                                horizontal: isActive ? (items.length > 5 ? 8 : 18) : 6,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: isActive
                                    ? primaryColor.withOpacity(0.13)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: AnimatedScale(
                                scale: isActive ? 1.12 : 1.0,
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOut,
                                child: IconTheme(
                                  data: IconThemeData(
                                    color: isActive
                                        ? primaryColor
                                        : AppTheme.textSecondary,
                                    size: 23,
                                  ),
                                  child: Icon(isActive
                                      ? items[i].activeIcon
                                      : items[i].icon),
                                ),
                              ),
                            ),
                            if (showChatBadge)
                              Positioned(
                                top: -2,
                                right: 4,
                                child: Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: const BoxDecoration(
                                    color: Colors.red,
                                    shape: BoxShape.circle,
                                  ),
                                  constraints: const BoxConstraints(
                                    minWidth: 14,
                                    minHeight: 14,
                                  ),
                                  child: Text(
                                    badge > 9 ? '9+' : '$badge',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 8,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 220),
                          style: TextStyle(
                            fontSize: isActive ? 11 : 10.5,
                            fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                            color: isActive ? primaryColor : AppTheme.textSecondary,
                          ),
                          child: Text(items[i].label),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
            ],
          ),
        ),
      ));
    });
  }

  /// Usap ke atas 2x (dalam 3 detik) pada navbar → buka fitur tersembunyi.
  /// Usap 2x lagi saat sudah terbuka → kembali ke mode skripsi (tanpa logout).
  static int _usapKe = 0;
  static DateTime _usapTerakhir = DateTime.fromMillisecondsSinceEpoch(0);

  void _onUsap(DragEndDetails d) {
    if ((d.primaryVelocity ?? 0) > -250) return; // bukan usap ke atas
    final now = DateTime.now();
    if (now.difference(_usapTerakhir) > const Duration(seconds: 3)) _usapKe = 0;
    _usapTerakhir = now;
    _usapKe++;
    if (_usapKe >= 2) {
      _usapKe = 0;
      HapticFeedback.mediumImpact();
      if (mainCtrl.fiturTerbuka.value) {
        mainCtrl.kunciFitur();
        // Beranda kembali ke tabel pilihan (tampilan "Semua Info"/"Lainnya" ikut hilang)
        try {
          Get.find<DataController>().setFilter('menu');
        } catch (_) {}
      } else {
        mainCtrl.bukaFitur();
      }
    }
  }

  /// Pesanan jasa yang menunggu tindakan saya (sebagai penyedia / pemesan)
  /// Jumlah antrean di tab Kelola (info, pengaduan, KTP, jasa, lowongan, foto, hapus)
  int _kelolaBadge() {
    // Mode skripsi: hanya antrean info warga.
    if (!FiturLanjutan.aktif) {
      try {
        return Get.find<DataController>().pendingList.length;
      } catch (_) {
        return 0;
      }
    }
    try {
      final svc = Get.find<ServiceController>();
      final cmp = Get.find<ComplaintController>();
      final low = Get.find<LowonganController>();
      return Get.find<DataController>().pendingList.length +
          cmp.antrian.length +
          cmp.ktpMenunggu.length +
          svc.pendingVerifikasi.length +
          low.antrian.length +
          svc.antrianHapus.length +
          low.antrianHapus.length;
    } catch (_) {
      return 0;
    }
  }

  int _orderBadge() {
    try {
      return Get.find<OrderController>().badgeTotal;
    } catch (_) {
      return 0;
    }
  }

  int _unreadNotifBadge() {
    try {
      return Get.find<NotificationController>().unreadTampil;
    } catch (_) {
      return 0;
    }
  }

}


// ============================================================
// tab_home_view.dart - TAHAP 2
// Beranda: List informasi desa + form pengajuan warga
// ============================================================

class TabHomeView extends StatelessWidget {
  const TabHomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final AuthController authCtrl = Get.find<AuthController>();
    if (!Get.isRegistered<DataController>()) {
      Get.put(DataController());
    }
    final DataController dataCtrl = Get.find<DataController>();

    return Obx(() {
      final user = authCtrl.currentUser.value;
      final String role = user?.role ?? 'warga';
      final Color primaryColor = AppTheme.primaryColor(role);

      // Back saat daftar info tampil → kembali ke tabel pilihan (bukan keluar).
      final bool dimenu = _filterAktif(dataCtrl) == 'menu';
      final bool tabBeranda = Get.find<MainController>().currentIndex.value == 0;
      return PopScope(
        canPop: dimenu || !tabBeranda,
        onPopInvoked: (didPop) {
          if (!didPop) dataCtrl.setFilter('menu');
        },
        child: Scaffold(
        appBar: AppBar(
          backgroundColor: primaryColor,
          toolbarHeight: FiturLanjutan.aktif ? 62 : null,
          title: Row(
            children: [
              LogoTalagasari(ukuran: 34, warna: primaryColor),
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Talagasari'),
                        const SizedBox(width: 5),
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text('HUB',
                              style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 10.5,
                                  letterSpacing: 2,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.emas)),
                        ),
                      ],
                    ),
                    if (FiturLanjutan.aktif)
                      Text('Mode Developer',
                          style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 10,
                              height: 1.1,
                              letterSpacing: 0.6,
                              fontWeight: FontWeight.w500,
                              color: Colors.white.withOpacity(0.85))),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            _buildBellIcon(),
            const ChatAction(),
          ],
        ),
        // Warga: ajukan info. Admin/Kades: buat info (pindahan dari tab Tertunda
        // — membuat informasi memang pekerjaan Beranda, bukan "Tertunda").
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: primaryColor,
          onPressed: () async {
            if (role == 'warga' && !await wajibVerifikasi()) return;
            await showFormInformasi();
          },
          icon: const Icon(Icons.add, color: Colors.white),
          label: Text(role == 'warga' ? 'Ajukan Info' : 'Buat Info',
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w600)),
        ),
        body: RefreshIndicator(
          color: primaryColor,
          onRefresh: () => dataCtrl.fetchPublishedNews(),
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                  child: _buildWelcomeBanner(
                      user?.panggilan ?? '', role, primaryColor)),
              // Banner & strip duka hanya di tampilan "Semua Info" (HIDDEN-FITUR).
              // Mode skripsi: Beranda tidak menampilkan info acak, hanya tabel pilihan.
              SliverToBoxAdapter(
                child: Obx(() {
                  if (_filterAktif(dataCtrl) != 'semua') return const SizedBox.shrink();
                  final ban = dataCtrl.publishedNews.where((n) => n.banner && n.jenis != 'duka').take(5).toList();
                  final duka = dataCtrl.publishedNews
                      .where((n) =>
                          n.jenis == 'duka' &&
                          DateTime.now().difference(n.publishedAt ?? n.createdAt).inDays < 3)
                      .toList();
                  return Column(children: [
                    StripDuka(daftar: duka, onTap: (n) => _showDetailBerita(context, n, primaryColor)),
                    BannerBeranda(daftar: ban, onTap: (n) => _showDetailBerita(context, n, primaryColor)),
                  ]);
                }),
              ),
              // [HIDDEN-FITUR] Layanan Desa (surat, suara warga, agenda, peta pengaduan)
              SliverToBoxAdapter(
                  child: Obx(() => Get.find<MainController>().fiturTerbuka.value
                      ? const LayananDesaSection()
                      : const SizedBox.shrink())),
              // Tabel pilihan (awal) atau bar "kembali" saat info ditampilkan
              SliverToBoxAdapter(
                  child: Obx(() => _filterAktif(dataCtrl) == 'menu'
                      ? _buildTabelPilihan(dataCtrl, primaryColor)
                      : _buildBarFilter(dataCtrl, primaryColor))),
              Obx(() {
                if (_filterAktif(dataCtrl) == 'menu') {
                  return const SliverToBoxAdapter(child: SizedBox.shrink());
                }
                if (dataCtrl.isLoadingNews.value) {
                  return SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => const ShimmerCard(),
                      childCount: 4,
                    ),
                  );
                }
                final berita = dataCtrl.filteredNews;
                if (berita.isEmpty) {
                  return SliverToBoxAdapter(
                      child: _buildKosong(primaryColor));
                }
                return SliverList(
                  delegate: SliverChildBuilderDelegate(
                        (context, index) => FadeSlideIn(
                          key: ValueKey(berita[index].id),
                          delay: Duration(milliseconds: 60 * (index % 8)),
                          child: _buildNewsCard(
                              berita[index], primaryColor, context),
                        ),
                    childCount: berita.length,
                  ),
                );
              }),
              const SliverToBoxAdapter(child: SizedBox(height: 80)),
            ],
          ),
        ),
      ));
    });
  }

  Widget _buildBellIcon() {
    final notifCtrl = Get.find<NotificationController>();
    // Tombol notifikasi SELALU tampil. Isinya difilter di NotificationView
    // (mode skripsi hanya notifikasi info warga).
    return Obx(() {
      final int unread = notifCtrl.unreadTampil;
      return Stack(
        alignment: Alignment.center,
        children: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined, color: Colors.white),
            onPressed: () => Get.find<MainController>().goToNotif(),
          ),
          if (unread > 0)
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
                constraints:
                    const BoxConstraints(minWidth: 16, minHeight: 16),
                child: Text(
                  unread > 9 ? '9+' : '$unread',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.bold),
                ),
              ),
            ),
        ],
      );
    });
  }

  Widget _buildWelcomeBanner(
      String nama, String role, Color primaryColor) {
    final String tanggal =
        DateFormat('EEEE, d MMMM y', 'id').format(DateTime.now());
    return MotifHeader(
      role: role,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 54),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            salamSunda(),
            style: TextStyle(
              fontSize: 13,
              letterSpacing: 0.4,
              color: AppTheme.emas.withOpacity(0.95),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            nama.isEmpty ? 'Warga Talagasari' : nama,
            maxLines: 3,
            softWrap: true,
            style: TextStyle(
              fontFamily: AppTheme.fontJudul,
              fontSize: nama.length > 22 ? 22 : (nama.length > 14 ? 26 : 30),
              height: 1.15,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(tanggal,
              style: const TextStyle(fontSize: 12, color: Colors.white70)),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.16),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(0.25)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.eco_outlined, size: 14, color: Colors.white),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                      role == 'warga'
                          ? 'Kabar terkini Desa Talagasari • tekan + untuk mengajukan info'
                          : 'Kabar terkini Desa Talagasari • tekan + untuk membuat info',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style:
                          const TextStyle(fontSize: 11, color: Colors.white)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Filter yang berlaku. "Semua Info" hanya sah di mode lanjutan (HIDDEN-FITUR);
  // di mode skripsi nilainya dianggap 'menu' supaya tidak ada info acak.
  String _filterAktif(DataController dataCtrl) {
    final String f = dataCtrl.filterKategori.value;
    if (f == 'semua' && !FiturLanjutan.aktif) return 'menu';
    return f;
  }

  // TABEL PILIHAN (tampilan awal Beranda):
  //   Info Saya | Jenis Info & Kategori | Tersimpan | [HIDDEN-FITUR] Semua Info
  Widget _buildTabelPilihan(DataController dataCtrl, Color primaryColor) {
    Widget baris(IconData ikon, String judul, String sub, VoidCallback onTap) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: primaryColor.withOpacity(0.28)),
            ),
            child: Row(children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(ikon, color: primaryColor, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(judul,
                        style: const TextStyle(
                            fontSize: 15.5, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(sub,
                        style: TextStyle(
                            fontSize: 12, height: 1.3, color: AppTheme.textSecondary)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: AppTheme.textSecondary),
            ]),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Mau lihat info apa?',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text('Pilih salah satu, lalu info yang sudah tayang akan muncul.',
              style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary)),
          const SizedBox(height: 14),
          baris(Icons.person_outline, 'Info Saya',
              'Info yang pernah Anda ajukan dan statusnya',
              () => Get.to(() => const InfoSayaView())),
          baris(Icons.tune, 'Jenis Info',
              'Pilih jenis info, misalnya Kehilangan, Kerja Bakti, Lowongan Kerja',
              () => _bukaJenisInfo(dataCtrl)),
          baris(Icons.bookmark_border, 'Tersimpan',
              'Info yang Anda simpan',
              () => dataCtrl.setFilter('tersimpan')),
          // [HIDDEN-FITUR] Semua Info (semua jenis sekaligus)
          HiddenFitur(
            child: baris(Icons.dashboard_outlined, 'Semua Info',
                'Seluruh info yang sudah tayang',
                () => dataCtrl.setFilter('semua')),
          ),
        ],
      ),
    );
  }

  // Bar di atas daftar info: kembali ke tabel pilihan + ganti jenis/kategori.
  Widget _buildBarFilter(DataController dataCtrl, Color primaryColor) {
    final String f = _filterAktif(dataCtrl);
    final bool bisaGanti = f.startsWith('tipe:');
    return Container(
      color: AppTheme.surface,
      padding: const EdgeInsets.fromLTRB(4, 4, 8, 4),
      child: Row(children: [
        IconButton(
          tooltip: 'Kembali ke pilihan info',
          icon: Icon(Icons.arrow_back, color: primaryColor),
          onPressed: () => dataCtrl.setFilter('menu'),
        ),
        Expanded(
          child: Text(_labelFilter(f),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w700, color: primaryColor)),
        ),
        if (bisaGanti)
          TextButton(
            onPressed: () => _bukaJenisInfo(dataCtrl),
            child: const Text('Ganti'),
          ),
      ]),
    );
  }

  String _labelFilter(String f) {
    if (f == 'semua') return 'Semua Info';
    if (f == 'tersimpan') return 'Tersimpan';
    if (f.startsWith('tipe:')) return tipeDariId(f.substring(5)).label;
    if (f.startsWith('jenis:')) return jenisDari(f.substring(6)).label;
    if (f.startsWith('grp:')) {
      final id = f.substring(4);
      for (final g in NewsModel.kelompokInfo) {
        if (g['id'] == id) return g['label'] as String;
      }
    }
    return f;
  }

  /// Pilih jenis info (satu daftar tunggal). Angka = jumlah info yang sedang tayang.
  Future<void> _bukaJenisInfo(DataController dataCtrl) async {
    final Map<String, int> jumlah = {for (final t in semuaTipe) t.id: 0};
    for (final n in dataCtrl.publishedNews) {
      final id = tipeDariNews(n).id;
      jumlah[id] = (jumlah[id] ?? 0) + 1;
    }
    final String f = dataCtrl.filterKategori.value;
    final t = await pilihTipeInfo(
      sekarang: f.startsWith('tipe:') ? f.substring(5) : null,
      jumlah: jumlah,
      judul: 'Pilih jenis info',
      sub: 'Angka di kanan = jumlah info yang sedang tayang.',
    );
    if (t != null) dataCtrl.setFilter('tipe:${t.id}');
  }

  void _dialogPrioritas(NewsModel news) {
    int p = news.prioritas;
    Get.dialog(StatefulBuilder(
      builder: (ctx, setD) => AlertDialog(
        title: const Text('Tingkat kepentingan'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PilihPrioritasInfo(nilai: p, onPilih: (v) => setD(() => p = v)),
            const SizedBox(height: 10),
            Text('Info Penting dan Sangat Penting tampil paling atas di Beranda.',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary, height: 1.4)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              Get.back();
              final dc = Get.find<DataController>();
              final ok = await dc.ubahPrioritas(news, p);
              showSnack(ok, 'Tingkat kepentingan: ${NewsModel.labelPrioritas(p)}.',
                  'Gagal. Kategori sensitif hanya dapat diubah Kepala Desa.');
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    ));
  }

  Widget _menuStaff(NewsModel news) {
    return PopupMenuButton<String>(
      padding: EdgeInsets.zero,
      iconSize: 20,
      icon: Icon(Icons.more_vert, color: AppTheme.textSecondary),
      onSelected: (v) {
        if (v == 'ubah') {
          showFormInformasi(edit: news);
        } else if (v == 'prioritas') {
          _dialogPrioritas(news);
        } else if (v == 'perpanjang') {
          dialogPerpanjang(news);
        } else if (v == 'banner') {
          FirebaseFirestore.instance
              .collection('announcements')
              .doc(news.id)
              .update({'banner': !news.banner}).then((_) {
            Get.find<DataController>().fetchPublishedNews();
            showSnack(true, news.banner ? 'Dilepas dari banner Beranda.' : 'Info dijadikan banner Beranda.', '');
          }).catchError((_) {
            showSnack(false, '', 'Gagal. Kategori sensitif hanya dapat diubah Kepala Desa.');
          });
        } else {
          konfirmasiHapusInformasi(news);
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(
            value: 'prioritas',
            child: Row(children: [
              const Icon(Icons.priority_high_rounded, size: 18),
              const SizedBox(width: 10),
              Text('Tingkat kepentingan (${NewsModel.labelPrioritas(news.prioritas)})')
            ])),
        PopupMenuItem(
            value: 'banner',
            child: Row(children: [
              const Icon(Icons.view_carousel_outlined, size: 18),
              const SizedBox(width: 10),
              Text(news.banner ? 'Lepas dari banner' : 'Jadikan banner Beranda')
            ])),
        const
        PopupMenuItem(
            value: 'perpanjang',
            child: Row(children: [
              Icon(Icons.update, size: 18),
              SizedBox(width: 10),
              Text('Perpanjang masa berlaku')
            ])),
        PopupMenuItem(
            value: 'ubah',
            child: Row(children: [
              Icon(Icons.edit_outlined, size: 18),
              SizedBox(width: 10),
              Text('Ubah')
            ])),
        PopupMenuItem(
            value: 'hapus',
            child: Row(children: [
              Icon(Icons.delete_outline, size: 18, color: Colors.red),
              SizedBox(width: 10),
              Text('Hapus', style: TextStyle(color: Colors.red))
            ])),
      ],
    );
  }

  String _labelBerlaku(NewsModel n) {
    if (n.berlakuSampai == null) return '';
    final h = n.sisaHari;
    if (h <= 0) return 'Berakhir hari ini';
    if (h == 1) return 'Berakhir besok';
    if (h <= 7) return 'Berakhir $h hari lagi';
    return 'Berlaku s/d ${AppUtils.formatTanggal(n.berlakuSampai!)}';
  }

  Widget _buildNewsCard(
      NewsModel news, Color primaryColor, BuildContext context) {
    final kategoriColor = warnaAksen(news) ?? _kategoriColor(news.kategori);
    final kategoriIcon = news.jenis != 'biasa' ? jenisDari(news.jenis).ikon : _kategoriIcon(news.kategori);
    final bool staf = Get.find<AuthController>().isStaff;
    return Container(
      // Selebar layar: tanpa margin kiri-kanan, tanpa sudut membulat
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: TemaApp.warnaKartu,
        border: Border.symmetric(
            horizontal: BorderSide(color: AppTheme.kremTua, width: 1)),
      ),
      child: ClipRect(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // garis warna kategori di tepi atas
            Container(height: news.jenis == 'biasa' && news.tema.isEmpty ? 4 : 8, color: kategoriColor),
            if (news.semuaFoto.isNotEmpty) _fotoKartu(news, penuh: true),
            InkWell(
              onTap: () => _showDetailBerita(context, news, primaryColor),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BadgePrioritas(prioritas: news.prioritas),
                    LabelJenisInfo(n: news),
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: kategoriColor.withOpacity(0.14),
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Icon(kategoriIcon,
                              size: 20, color: kategoriColor),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                NewsModel.labelKategori(news.kategori),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 12.5,
                                    color: kategoriColor,
                                    fontWeight: FontWeight.w700),
                              ),
                              Text(
                                news.publishedAt != null
                                    ? AppUtils.formatRelatif(news.publishedAt!)
                                    : AppUtils.formatRelatif(news.createdAt),
                                style: TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        if (staf)
                          SizedBox(
                              width: 32, height: 28, child: _menuStaff(news)),
                      ],
                    ),

                    const SizedBox(height: 12),
                    Text(news.judul,
                        style: TextStyle(
                            fontFamily: AppTheme.fontJudul,
                            fontSize: 18,
                            height: 1.25,
                            fontWeight: FontWeight.w400,
                            color: AppTheme.textPrimary),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 6),
                    Text(news.isi,
                        style: TextStyle(
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                            height: 1.5),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis),
                    EkstraInfo(n: news),
                    if (news.jenis == 'polling_mini') PollingMini(n: news),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: news.sisaHari <= 2
                                ? Colors.red.shade50
                                : AppTheme.kremTua.withOpacity(0.7),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.schedule,
                                  size: 12,
                                  color: news.sisaHari <= 2
                                      ? Colors.red.shade700
                                      : AppTheme.textSecondary),
                              const SizedBox(width: 4),
                              Text(_labelBerlaku(news),
                                  style: TextStyle(
                                      fontSize: 10.5,
                                      color: news.sisaHari <= 2
                                          ? Colors.red.shade700
                                          : AppTheme.textSecondary)),
                            ],
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('Baca selengkapnya',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: primaryColor,
                                    fontWeight: FontWeight.w600)),
                            Icon(Icons.arrow_forward_rounded,
                                size: 15, color: primaryColor),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 4),
              child: InfoAksi(news: news),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fotoKartu(NewsModel n, {double tinggi = 220, bool penuh = false}) {
    final f = n.semuaFoto;
    final double r = penuh ? 0 : 14;
    if (n.jenis == 'sebelum_sesudah' && f.length >= 2) {
      return SebelumSesudah(sebelum: f[0], sesudah: f[1], radius: r);
    }
    if (n.jenis == 'galeri' && f.length >= 2) return GaleriMosaik(foto: f, radius: r);
    if (penuh && f.length == 1) {
      // satu foto: penuh selebar kartu, dipotong rapi (tidak ada bingkai abu-abu)
      return GestureDetector(
        onTap: () => tampilkanFoto(f.first),
        child: ColoredBox(
          color: Colors.grey.shade100,
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: Get.height * 0.75),
              child: ImageUtil.image(f.first,
                  width: double.infinity, fit: BoxFit.fitWidth),
            ),
          ),
        ),
      );
    }
    return GaleriFoto(foto: f, tinggi: penuh ? 260 : tinggi, radius: r);
  }

  Widget _buildKosong(Color primaryColor) {
    return Container(
      padding: const EdgeInsets.all(48),
      child: Column(
        children: [
          Icon(Icons.inbox_outlined,
              size: 64, color: primaryColor.withOpacity(0.3)),
          const SizedBox(height: 16),
          Text('Belum ada informasi',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary)),
          const SizedBox(height: 8),
          Text(
              'Informasi desa akan muncul di sini setelah disetujui oleh aparatur desa.',
              style:
              TextStyle(fontSize: 13, color: AppTheme.textSecondary),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }

  void _showDetailBerita(
      BuildContext context, NewsModel news, Color primaryColor) {
    catatDilihat(news.id);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        minChildSize: 0.5,
        builder: (_, scrollCtrl) => Container(
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius:
            BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: _kategoriColor(news.kategori)
                              .withOpacity(0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          NewsModel.labelKategori(news.kategori),
                          style: TextStyle(
                              fontSize: 12,
                              color: _kategoriColor(news.kategori),
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(news.judul,
                          style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.calendar_today_outlined,
                              size: 14, color: AppTheme.textSecondary),
                          const SizedBox(width: 4),
                          Text(
                            news.publishedAt != null
                                ? AppUtils.formatTanggalWaktu(
                                news.publishedAt!)
                                : AppUtils.formatTanggalWaktu(
                                news.createdAt),
                            style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary),
                          ),
                        ],
                      ),
                      if (news.berlakuSampai != null) ...[
                        const SizedBox(height: 4),
                        Row(children: [
                          Icon(Icons.schedule,
                              size: 14, color: AppTheme.textSecondary),
                          const SizedBox(width: 4),
                          Text(_labelBerlaku(news),
                              style: TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textSecondary)),
                        ]),
                      ],
                      const Divider(height: 24),
                      LabelJenisInfo(n: news),
                      if (news.semuaFoto.isNotEmpty) ...[
                        _fotoKartu(news, tinggi: 300),
                        const SizedBox(height: 14),
                      ],
                      Text(news.isi,
                          style: TextStyle(
                              fontSize: 15,
                              color: AppTheme.textPrimary,
                              height: 1.6)),
                      EkstraInfo(n: news),
                      if (news.jenis == 'polling_mini') PollingMini(n: news),
                      // Lokasi berupa TEKS selalu tampil.
                      if (news.lokasiNama.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Icon(Icons.place_outlined, size: 18),
                          const SizedBox(width: 6),
                          Expanded(child: Text(news.lokasiNama, style: const TextStyle(fontSize: 13, height: 1.4))),
                        ]),
                      ],
                      // [HIDDEN-FITUR] Peta OpenStreetMap + rute hanya di mode lanjutan.
                      if (news.punyaLokasi)
                        HiddenFitur(
                          child: Column(children: [
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: PetaDenganLokasi(
                                pusat: LatLng(news.lat, news.lng),
                                tinggi: 180,
                                penanda: [
                                  Marker(
                                    point: LatLng(news.lat, news.lng),
                                    width: 40,
                                    height: 40,
                                    alignment: Alignment.topCenter,
                                    child: Icon(Icons.location_on, size: 40, color: Colors.red.shade700),
                                  ),
                                ],
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () => bukaUri(uriPeta(news.lat, news.lng)),
                              icon: const Icon(Icons.directions_outlined, size: 16),
                              label: const Text('Buka rute di aplikasi peta'),
                            ),
                          ]),
                        ),
                      const SizedBox(height: 10),
                      InfoAksi(news: news),
                      if (Get.find<AuthController>().isStaff) ...[
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.pop(context);
                              dialogPerpanjang(news);
                            },
                            icon: const Icon(Icons.update, size: 18),
                            label: const Text('Perpanjang masa berlaku'),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.pop(context);
                                konfirmasiHapusInformasi(news);
                              },
                              icon: const Icon(Icons.delete_outline,
                                  size: 18, color: Colors.red),
                              label: const Text('Hapus',
                                  style: TextStyle(color: Colors.red)),
                              style: OutlinedButton.styleFrom(
                                  side: const BorderSide(color: Colors.red)),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () {
                                Navigator.pop(context);
                                showFormInformasi(edit: news);
                              },
                              icon: const Icon(Icons.edit_outlined,
                                  size: 18, color: Colors.white),
                              label: const Text('Ubah',
                                  style: TextStyle(color: Colors.white)),
                            ),
                          ),
                        ]),
                      ],
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _kategoriColor(String kategori) {
    switch (kategori) {
      case 'kesehatan':
        return Colors.red.shade600;
      case 'ketenagakerjaan':
        return Colors.blue.shade600;
      case 'bantuan_sosial':
        return Colors.purple.shade600;
      case 'kegiatan':
        return Colors.orange.shade600;
      case 'layanan_jasa':
        return Colors.indigo.shade500;
      case 'usaha_umkm':
        return Colors.amber.shade800;
      case 'pendidikan':
        return Colors.cyan.shade700;
      case 'keagamaan':
        return Colors.green.shade700;
      case 'olahraga_pemuda':
        return Colors.deepOrange.shade500;
      case 'lingkungan':
        return Colors.lightGreen.shade700;
      case 'infrastruktur':
        return Colors.brown.shade500;
      case 'keamanan':
        return Colors.blueGrey.shade600;
      case 'kehilangan':
        return Colors.pink.shade400;
      default:
        switch (NewsModel.idKelompok(kategori)) {
          case 'kabar':
            return Colors.teal.shade600;
          case 'kegiatan':
            return Colors.orange.shade700;
          case 'sosial':
            return Colors.pink.shade500;
          case 'aman':
            return Colors.blueGrey.shade600;
          case 'ekonomi':
            return Colors.amber.shade800;
          case 'didik':
            return Colors.cyan.shade700;
          default:
            return Colors.teal.shade600;
        }
    }
  }

  IconData _kategoriIcon(String kategori) {
    switch (kategori) {
      case 'kesehatan':
        return Icons.health_and_safety_outlined;
      case 'ketenagakerjaan':
        return Icons.work_outline;
      case 'bantuan_sosial':
        return Icons.volunteer_activism_outlined;
      case 'kegiatan':
        return Icons.event_outlined;
      case 'layanan_jasa':
        return Icons.build_circle_outlined;
      case 'usaha_umkm':
        return Icons.storefront_outlined;
      case 'pendidikan':
        return Icons.school_outlined;
      case 'keagamaan':
        return Icons.mosque_outlined;
      case 'olahraga_pemuda':
        return Icons.sports_soccer_outlined;
      case 'lingkungan':
        return Icons.eco_outlined;
      case 'infrastruktur':
        return Icons.construction_outlined;
      case 'keamanan':
        return Icons.shield_outlined;
      case 'kehilangan':
        return Icons.search;
      case 'rapat':
        return Icons.groups_outlined;
      case 'layanan_kantor':
        return Icons.badge_outlined;
      case 'transparansi':
        return Icons.account_balance_outlined;
      case 'kerja_bakti':
        return Icons.handshake_outlined;
      case 'acara_budaya':
        return Icons.celebration_outlined;
      case 'kabar_duka':
        return Icons.sentiment_dissatisfied_outlined;
      case 'kabar_bahagia':
        return Icons.cake_outlined;
      case 'galang_bantuan':
        return Icons.favorite_border;
      case 'peringatan':
        return Icons.warning_amber_outlined;
      case 'jual_beli':
        return Icons.sell_outlined;
      case 'pasar_murah':
        return Icons.local_offer_outlined;
      case 'beasiswa':
        return Icons.workspace_premium_outlined;
      default:
        return Icons.campaign_outlined;
    }
  }
}


// ============================================================
// notification_view.dart
// Pusat notifikasi realtime: persetujuan informasi, verifikasi
// jasa, ulasan baru, dan pesan chat masuk.
// ============================================================

class NotificationView extends StatelessWidget {
  const NotificationView({super.key});

  @override
  Widget build(BuildContext context) {
    final AuthController authCtrl = Get.find<AuthController>();
    final NotificationController notifCtrl = Get.find<NotificationController>();
    final Color primaryColor = AppTheme.primaryColor(authCtrl.role);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: primaryColor,
        title: Text('notif_title'.tr),
        actions: [
          IconButton(
            tooltip: 'Hapus yang sudah dibaca',
            icon: const Icon(Icons.delete_sweep_outlined, color: Colors.white),
            onPressed: () async {
              final n = await notifCtrl.hapusYangDibaca();
              showSnack(true, '$n notifikasi dibaca dihapus.', '');
            },
          ),
          Obx(() => notifCtrl.unreadTampil > 0
              ? TextButton(
                  onPressed: notifCtrl.tandaiSemuaDibaca,
                  child: Text('notif_mark_all'.tr,
                      style: const TextStyle(color: Colors.white)),
                )
              : const SizedBox.shrink()),
        ],
      ),
      body: Obx(() {
        final list = notifCtrl.daftarTampil;
        if (list.isEmpty) {
          return EmptyState(
            icon: Icons.notifications_none,
            title: 'notif_empty_title'.tr,
            subtitle: 'notif_empty_sub'.tr,
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: list.length + 1,
          itemBuilder: (context, i) {
            if (i == list.length) {
              return Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                    'Notifikasi dihapus otomatis: sudah dibaca > 14 hari, atau semua > 30 hari.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 11, color: AppTheme.textSecondary)),
              );
            }
            final n = list[i];
            return FadeSlideIn(
              key: ValueKey(n.id),
              delay: Duration(milliseconds: 40 * (i % 10)),
              dy: 12,
              child: _buildTile(context, n, notifCtrl, primaryColor, authCtrl),
            );
          },
        );
      }),
    );
  }

  Color _warnaTipe(String tipe, Color primary) {
    switch (tipe) {
      case 'jasa':
      case 'pesanan':
        return const Color(0xFFE65100);
      case 'chat':
      case 'chat_layanan':
        return const Color(0xFF1565C0);
      case 'komentar':
        return const Color(0xFF00897B);
      case 'pengaduan':
        return const Color(0xFFC62828);
      case 'sistem':
        return AppTheme.statusDraft;
      default:
        return primary;
    }
  }

  /// Buka postingan dari notifikasi komentar / info baru.
  Future<void> _bukaPostDariNotif(
      BuildContext context, AppNotification n, Color primary) async {
    final id = n.targetId ?? '';
    if (id.isEmpty) return;
    try {
      final d = await FirebaseFirestore.instance.collection('announcements').doc(id).get();
      if (!d.exists) {
        showSnack(false, '', 'Info ini sudah tidak tersedia.');
        return;
      }
      final news = NewsModel.fromFirestore(d);
      if (n.tipe == 'komentar') {
        await bukaKomentar(news);
      } else {
        const TabHomeView()._showDetailBerita(context, news, primary);
      }
    } catch (_) {
      showSnack(false, '', 'Gagal membuka info.');
    }
  }

  Widget _buildTile(BuildContext context, AppNotification n,
      NotificationController notifCtrl, Color primaryColor, AuthController authCtrl) {
    final Color c = _warnaTipe(n.tipe, primaryColor);
    return Dismissible(
      key: ValueKey('dismiss_${n.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: Colors.green.shade600,
        child: const Icon(Icons.done_all, color: Colors.white),
      ),
      confirmDismiss: (_) async {
        await notifCtrl.tandaiDibaca(n.id);
        return false; // hanya tandai dibaca, item tetap ada
      },
      child: Container(
        color: n.dibaca ? Colors.transparent : primaryColor.withOpacity(0.06),
        child: Material(color: Colors.transparent, child: ListTile(
          onTap: () {
            notifCtrl.tandaiDibaca(n.id);
            // Navigasi ringan sesuai tipe
            if (n.tipe == 'komentar' || n.tipe == 'info_baru') {
              _bukaPostDariNotif(context, n, primaryColor);
            } else if (n.tipe == 'chat' || n.tipe == 'chat_layanan') {
              final c = Get.find<ChatController>();
              c.listenMyRooms();
              Get.to(() => const ChatListView());
            } else if (n.tipe == 'pengaduan') {
              try {
                final m = Get.find<MainController>();
                authCtrl.isStaff ? m.goToManage() : m.goToMyRequest();
              } catch (_) {}
            } else if (n.tipe == 'surat') {
              Get.to(() => const LetterHomeView());
            } else if (n.tipe == 'agenda') {
              Get.to(() => const AgendaListView());
            } else if (n.tipe == 'pesanan') {
              final id = n.targetId ?? '';
              if (id.isEmpty) {
                Get.to(() => const PesananSayaView());
              } else {
                Get.to(() => PesananDetailView(orderId: id));
              }
            } else if (n.tipe == 'jasa') {
              try {
                final m = Get.find<MainController>();
                authCtrl.isStaff ? m.goToManage() : m.goToJasa();
              } catch (_) {}
            } else if (n.tipe == 'info' && authCtrl.isStaff) {
              try {
                final m = Get.find<MainController>();
                FiturLanjutan.aktif ? m.goToPending() : m.goToManage();
              } catch (_) {}
            }
          },
          leading: CircleAvatar(
            backgroundColor: c.withOpacity(0.12),
            child: Icon(n.icon, color: c, size: 22),
          ),
          title: Text(
            n.judul,
            style: TextStyle(
              fontSize: 14,
              fontWeight: n.dibaca ? FontWeight.w500 : FontWeight.bold,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(
              n.isi,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5, height: 1.35),
            ),
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(AppUtils.formatRelatif(n.createdAt),
                  style: TextStyle(
                      fontSize: 10.5, color: AppTheme.textSecondary)),
              const SizedBox(height: 6),
              if (!n.dibaca)
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(color: c, shape: BoxShape.circle),
                ),
            ],
          ),
        )),
      ),
    );
  }
}
