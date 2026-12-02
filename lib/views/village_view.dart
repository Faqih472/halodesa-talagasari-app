// [HIDDEN-FITUR] SELURUH FILE INI = Layanan Desa (hub menu). Bukan bagian skripsi (aplikasi lanjutan).
// Hanya tampil setelah usap ke atas 2x di navbar. Lihat lib/core/feature_flags.dart
// ============================================================
// village_view.dart — Layanan Desa: Hub menu (Suara Warga di polling_view, Agenda di agenda_view)
// ============================================================

import '../controllers/complaint_controller.dart' show ComplaintController;
import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' show Marker;
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../controllers/auth_controller.dart';
import '../controllers/village_controller.dart';
import '../core/app_contact.dart';
import '../core/core.dart';
import '../core/feature_flags.dart' show ModeDeveloper;
import '../core/models_extra.dart';
import '../core/ui_helpers.dart';
import 'admin_tools_view.dart';
import 'agenda_view.dart' show AgendaListView;
import 'polling_view.dart' show PollListView;
import 'letter_view.dart';

// ============================================================
// HUB — kumpulan pintu masuk layanan di Beranda (menurut peran)
// ============================================================
class _Menu {
  final IconData icon;
  final String label;
  final Color warna;
  final VoidCallback onTap;
  final Query<Map<String, dynamic>>? q; // antrean live (staf)
  final int Function()? rx; // antrean dari controller (staf)
  _Menu(this.icon, this.label, this.warna, this.onTap, {this.q, this.rx});
}

/// Tanda antrean pada ikon menu (khusus staf): angka merah bila ada, centang hijau bila beres.
class _TileLencana extends StatelessWidget {
  final _Menu m;
  final Widget child;
  const _TileLencana({required this.m, required this.child});

  Widget _tanda(int n) => Positioned(
        right: -4,
        top: -4,
        child: n > 0
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                    color: Colors.red.shade600,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white, width: 1.5)),
                child: Text(n > 99 ? '99+' : '$n',
                    style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.bold)),
              )
            : Container(
                decoration: BoxDecoration(color: AppTheme.surface, shape: BoxShape.circle),
                child: Icon(Icons.check_circle, size: 17, color: Colors.green.shade500)),
      );

  @override
  Widget build(BuildContext context) {
    if (m.q != null) {
      return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: m.q!.snapshots(),
        builder: (_, snap) => Stack(clipBehavior: Clip.none, children: [
          child,
          if (snap.hasData) _tanda(snap.data!.size),
        ]),
      );
    }
    if (m.rx != null) {
      return Obx(() => Stack(clipBehavior: Clip.none, children: [child, _tanda(m.rx!())]));
    }
    return child;
  }
}

class LayananDesaSection extends StatelessWidget {
  const LayananDesaSection({super.key});

  @override
  Widget build(BuildContext context) {
    final AuthController auth = Get.find<AuthController>();

    return Obx(() {
      final u = auth.currentUser.value;
      if (u == null) return const SizedBox.shrink();
      final Color primary = AppTheme.primaryColor(u.role);
      final bool staf = u.role == 'admin';
      final bool dev = ModeDeveloper.gambarAktif; // kartu transparan di atas gambar

      // Menu ringkas: 4 untuk warga, 5 untuk staf.
      // (Statistik, Audit Log, Laporan Jasa ada di menu Akun.)
      final List<_Menu> menu = [
        _Menu(Icons.description_outlined, 'hub_letter'.tr, primary,
            () => Get.to(() => const LetterHomeView()),
            rx: staf ? () => Get.find<LetterController>().antrian.length : null),
        _Menu(Icons.how_to_vote_outlined, 'hub_poll'.tr, primary,
            () => Get.to(() => const PollListView()),
            q: staf ? FirebaseFirestore.instance.collection('usulan_polling').where('status', isEqualTo: 'baru').limit(99) : null),
        _Menu(Icons.event_outlined, 'hub_agenda'.tr, primary,
            () => Get.to(() => const AgendaListView()),
            q: staf ? FirebaseFirestore.instance.collection('usulan_agenda').where('status', isEqualTo: 'baru').limit(99) : null),
        if (staf)
          _Menu(Icons.map_outlined, 'hub_complaint_map'.tr, primary,
              () => Get.to(() => const ComplaintMapView()),
              rx: () => Get.find<ComplaintController>().antrian.length),
      ];

      return Container(
        decoration: dev
            ? BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white.withOpacity(0.35)))
            : kartuTalagasari(radius: 24),
        margin: const EdgeInsets.fromLTRB(16, 4, 16, 10),
        padding: const EdgeInsets.fromLTRB(6, 2, 6, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            JudulBagian('hub_title'.tr,
                warna: dev ? Colors.white : null,
                padding: const EdgeInsets.fromLTRB(10, 12, 10, 4)),
            LayoutBuilder(builder: (context, box) {
              final int kolom = menu.length > 4 ? 5 : 4;
              final double lebar = box.maxWidth / kolom;
              return Wrap(
                runSpacing: 4,
                children: menu
                    .map((m) => SizedBox(
                          width: lebar,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: m.onTap,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 2, vertical: 6),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _TileLencana(
                                    m: m,
                                    child: Container(
                                    width: 52,
                                    height: 52,
                                    decoration: BoxDecoration(
                                      gradient: dev ? null : LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          m.warna.withOpacity(0.16),
                                          m.warna.withOpacity(0.07),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                          color: dev
                                              ? Colors.white.withOpacity(0.4)
                                              : m.warna.withOpacity(0.22)),
                                    ),
                                    child: Icon(m.icon,
                                        color: dev ? Colors.white : m.warna, size: 25),
                                  )),
                                  const SizedBox(height: 6),
                                  Text(m.label,
                                      maxLines: 2,
                                      textAlign: TextAlign.center,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          fontSize: 11,
                                          height: 1.2,
                                          color: dev ? Colors.white : null,
                                          shadows: dev ? ModeDeveloper.bayangan : null)),
                                ],
                              ),
                            ),
                          ),
                        ))
                    .toList(),
              );
            }),
          ],
        ),
      );
    });
  }
}
