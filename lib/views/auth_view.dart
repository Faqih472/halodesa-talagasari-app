// ============================================================
// auth_view.dart — AuthView (Masuk / Daftar / Akun tersimpan)
// ============================================================

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../core/core.dart';
import '../core/nik_service.dart';

// ============================================================
// auth_view.dart — REWRITE
// Halaman Login dan Register, dengan:
// - Animasi masuk (fade + slide) di header & form
// - Checkbox "Ingat saya di perangkat ini" (Login Cepat)
// - Pesan error HANYA muncul saat benar-benar gagal (bug fixed)
// ============================================================

class AuthView extends StatefulWidget {
  const AuthView({super.key});

  @override
  State<AuthView> createState() => _AuthViewState();
}

class _AuthViewState extends State<AuthView> {
  final AuthController _authController = Get.find<AuthController>();

  // 3 halaman: 0 = akun tersimpan (Login Cepat, tersembunyi: geser kiri→kanan),
  // 1 = masuk (awal), 2 = daftar (geser kanan→kiri)
  final PageController _page = PageController(initialPage: 1);

  // Form keys
  final _loginFormKey = GlobalKey<FormState>();
  final _registerFormKey = GlobalKey<FormState>();

  // Login controllers
  final _loginEmailCtrl = TextEditingController();
  final _loginPasswordCtrl = TextEditingController();

  // Register controllers
  final _regNamaCtrl = TextEditingController();
  final _regEmailCtrl = TextEditingController();
  final _regTeleponCtrl = TextEditingController();
  final _regNikCtrl = TextEditingController();
  final _regPasswordCtrl = TextEditingController();
  final _regConfirmPassCtrl = TextEditingController();

  // Visibility toggles
  bool _loginPasswordVisible = false;
  bool _regPasswordVisible = false;
  bool _regConfirmVisible = false;

  // Bubble akun tersimpan (Login Cepat di form login)
  final FocusNode _passwordFocus = FocusNode();
  String? _bukaUid; // uid bubble yang sedang dibuka (spinner)

  // Gerbang awal: logo kampus besar. Ketuk layar untuk masuk ke halaman login.
  bool _gerbang = true;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _page.dispose();
    _regNikCtrl.dispose();
    _passwordFocus.dispose();
    _loginEmailCtrl.dispose();
    _loginPasswordCtrl.dispose();
    _regNamaCtrl.dispose();
    _regEmailCtrl.dispose();
    _regTeleponCtrl.dispose();
    _regPasswordCtrl.dispose();
    _regConfirmPassCtrl.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────────────────────────
  // ACTION: Login
  // ─────────────────────────────────────────────────────────
  Future<void> _doLogin() async {
    if (!_loginFormKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final bool success = await _authController.login(
      email: _loginEmailCtrl.text,
      password: _loginPasswordCtrl.text,
      rememberMe: true,
    );

    // Hanya tampilkan error jika BENAR-BENAR gagal — AuthController
    // sudah memverifikasi ulang sesi sebelum melaporkan kegagalan,
    // sehingga notifikasi "gagal" palsu padahal login berhasil tidak
    // akan muncul lagi.
    if (!success && _authController.errorMessage.isNotEmpty) {
      _showError(_authController.errorMessage.value);
    }
  }

  // ─────────────────────────────────────────────────────────
  // ACTION: Register
  // ─────────────────────────────────────────────────────────
  Future<void> _doRegister() async {
    if (!_registerFormKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final bool success = await _authController.register(
      nama: _regNamaCtrl.text,
      email: _regEmailCtrl.text,
      password: _regPasswordCtrl.text,
      nomorTelepon: _regTeleponCtrl.text,
      nik: _regNikCtrl.text,
      rememberMe: true,
    );

    if (success) {
      _showSuccess('Akun berhasil dibuat! Selamat datang di Talagasari Hub.');
    } else if (_authController.errorMessage.isNotEmpty) {
      _showError(_authController.errorMessage.value);
    }
  }

  // ─────────────────────────────────────────────────────────
  // ACTION: Lupa Password (jalur cadangan via email)
  // ─────────────────────────────────────────────────────────
  void _showForgotPassword() {
    final TextEditingController emailCtrl = TextEditingController(
      text: _loginEmailCtrl.text,
    );

    Get.dialog(
      AlertDialog(
        title: const Text('Reset Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Lupa total password Anda? Masukkan email untuk menerima tautan reset.\n\n'
              'Jika masih ingat password lama, Anda tidak perlu ini — gunakan '
              '"Ubah Password" langsung di menu Pengaturan setelah login.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Batal'),
          ),
          Obx(() => ElevatedButton(
            onPressed: _authController.isLoading.value
                ? null
                : () async {
              if (emailCtrl.text.isEmpty) return;
              final bool ok = await _authController.resetPassword(
                email: emailCtrl.text,
              );
              Get.back();
              if (ok) {
                _showSuccess('Email reset password telah dikirim!');
              } else {
                _showError(_authController.errorMessage.value);
              }
            },
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(80, 40),
            ),
            child: _authController.isLoading.value
                ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
                : const Text('Kirim'),
          )),
        ],
      ),
    );
  }

  void _ke(int i) => _page.animateToPage(i,
      duration: const Duration(milliseconds: 280), curve: Curves.easeOut);

  void _showError(String message) {
    Get.snackbar(
      'Gagal',
      message,
      backgroundColor: Colors.red.shade700,
      colorText: Colors.white,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
      icon: const Icon(Icons.error_outline, color: Colors.white),
    );
  }

  void _showSuccess(String message) {
    Get.snackbar(
      'Berhasil',
      message,
      backgroundColor: Colors.green.shade700,
      colorText: Colors.white,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
      icon: const Icon(Icons.check_circle_outline, color: Colors.white),
    );
  }

  // ─────────────────────────────────────────────────────────
  // BUILD
  // ─────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      switchInCurve: Curves.easeOut,
      child: _gerbang
          ? KeyedSubtree(key: const ValueKey('gerbang'), child: _buildGerbang())
          : KeyedSubtree(key: const ValueKey('login'), child: _buildHalamanLogin()),
    );
  }

  // ─────────────────────────────────────────────────────────
  // GERBANG: logo kampus besar + kredit pembuat. Ketuk → halaman login.
  // Tanpa kotak/latar: logo transparan menyatu dengan halaman.
  // ─────────────────────────────────────────────────────────
  Widget _buildGerbang() {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _gerbang = false),
        child: SafeArea(
          child: SizedBox.expand(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(flex: 3),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.85, end: 1.0),
                  duration: const Duration(milliseconds: 800),
                  curve: Curves.easeOutBack,
                  builder: (context, v, child) => Opacity(
                      opacity: v.clamp(0.0, 1.0),
                      child: Transform.scale(scale: v, child: child)),
                  child: Image.asset('assets/logo_mahasiswa.png',
                      width: 230, height: 230, fit: BoxFit.contain),
                ),
                const SizedBox(height: 26),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(children: [
                    Text('Dibuat oleh Mahasiswa',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary)),
                    const SizedBox(height: 4),
                    Text('Institut Teknologi dan Bisnis\nBina Sarana Global',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 14,
                            height: 1.35,
                            color: AppTheme.textSecondary)),
                  ]),
                ),
                const Spacer(flex: 3),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.3, end: 1.0),
                  duration: const Duration(milliseconds: 1100),
                  curve: Curves.easeInOut,
                  builder: (context, v, child) => Opacity(opacity: v, child: child),
                  child: Text('Ketuk untuk masuk',
                      style: TextStyle(
                          fontSize: 12.5,
                          letterSpacing: 0.6,
                          color: AppTheme.textSecondary)),
                ),
                const SizedBox(height: 34),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHalamanLogin() {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              FadeSlideIn(duration: const Duration(milliseconds: 550), child: _buildHeader()),
              SizedBox(
                height: MediaQuery.of(context).size.height * 0.85,
                child: PageView(
                  controller: _page,
                  children: [
                    _buildHalamanAkunTersimpan(),
                    _buildLoginForm(),
                    _buildRegisterForm(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────
  // WIDGET: Header dengan lingkaran dekoratif + logo animasi
  // ─────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return MotifHeader(
      role: 'warga',
      padding: const EdgeInsets.fromLTRB(24, 30, 24, 40),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.6, end: 1.0),
              duration: const Duration(milliseconds: 700),
              curve: Curves.elasticOut,
              builder: (context, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.22),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const LogoTalagasari(ukuran: 86),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              salamSunda(),
              style: TextStyle(
                fontSize: 13,
                letterSpacing: 0.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.emas.withOpacity(0.95),
              ),
            ),
            const SizedBox(height: 2),
            const Text(
              'Talagasari Hub',
              style: TextStyle(
                fontFamily: AppTheme.fontJudul,
                fontSize: 30,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Satu aplikasi untuk seluruh urusan desa',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────
  // WIDGET: Bubble akun tersimpan (Login Cepat, multi-akun)
  // Ketuk → masuk tanpa mengetik: sesi hidup dibuka langsung, sesi lain
  // login otomatis dengan password tersimpan (terenkripsi). Jika gagal,
  // email terisi dan kursor pindah ke kolom password.
  // ─────────────────────────────────────────────────────────
  Future<void> _masukDariBubble(Map<String, dynamic> akun) async {
    if (_bukaUid != null) return;
    final String uid = (akun['uid'] ?? '').toString();
    setState(() => _bukaUid = uid);

    final bool ok = await _authController.loginAkunTersimpan(uid);
    if (!mounted) return;

    if (ok) {
      // Navigasi ke Home ditangani AuthController; spinner dibiarkan
      // sampai halaman berganti (dengan batas waktu pengaman).
      await Future.delayed(const Duration(seconds: 10));
      if (mounted) setState(() => _bukaUid = null);
      return;
    }

    setState(() {
      _bukaUid = null;
      _loginEmailCtrl.text = (akun['email'] ?? '').toString();
    });
    _passwordFocus.requestFocus();
    if (_authController.errorMessage.isNotEmpty) {
      _showError(_authController.errorMessage.value);
    }
  }

  void _konfirmasiHapusBubble(Map<String, dynamic> akun) {
    final String nama = (akun['nama'] ?? 'akun ini').toString();
    Get.dialog(
      AlertDialog(
        title: const Text('Hapus Akun Tersimpan?'),
        content: Text(
          '$nama akan dihapus dari daftar Login Cepat di perangkat ini '
          '(termasuk password tersimpannya). Anda perlu memasukkan email & '
          'password lagi untuk menambahkannya kembali.',
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Get.back();
              await LocalStore.removeAccount((akun['uid'] ?? '').toString());
              if (mounted) setState(() {});
            },
            child: const Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  /// Halaman tersembunyi (geser dari kiri ke kanan di halaman Masuk).
  Widget _buildHalamanAkunTersimpan() {
    final akunList = LocalStore.savedAccounts;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Text('Login Cepat',
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary)),
          const SizedBox(height: 4),
          Text('Ketuk akun yang pernah masuk di perangkat ini.',
              style: TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
          const SizedBox(height: 20),
          if (akunList.isEmpty)
            Text('Belum ada akun tersimpan.',
                style: TextStyle(color: AppTheme.textSecondary))
          else
            ...akunList.map(_buildBubbleAkun),
          const SizedBox(height: 12),
          Center(
            child: TextButton.icon(
              onPressed: () => _ke(1),
              icon: const Icon(Icons.arrow_forward, size: 18),
              label: const Text('Masuk dengan akun lain'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBubbleAkun(Map<String, dynamic> akun) {
    final String uid = (akun['uid'] ?? '').toString();
    final String nama = (akun['nama'] ?? 'Pengguna').toString();
    final String foto = (akun['foto'] ?? '').toString();
    final Color warna =
        AppTheme.primaryColor((akun['role'] ?? 'warga').toString());
    final bool membuka = _bukaUid == uid;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: warna.withOpacity(0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: warna.withOpacity(0.35)),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _masukDariBubble(akun),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: warna,
                  backgroundImage: foto.isNotEmpty ? ImageUtil.provider(foto) : null,
                  child: foto.isEmpty
                      ? Text(
                          AppUtils.inisial(nama),
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.bold),
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nama,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        membuka
                            ? 'Membuka sesi...'
                            : 'Ketuk untuk masuk sebagai $nama',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 12, color: AppTheme.textSecondary),
                      ),
                    ],
                  ),
                ),
                membuka
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : IconButton(
                        icon: const Icon(Icons.close, size: 20),
                        tooltip: 'Hapus akun tersimpan',
                        onPressed: () => _konfirmasiHapusBubble(akun),
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────
  // WIDGET: Form Login
  // ─────────────────────────────────────────────────────────
  Widget _buildLoginForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _loginFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            Text(
              'Selamat Datang Kembali',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Masuk untuk mengakses informasi & layanan jasa desa.',
              style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 20),

            TextFormField(
              controller: _loginEmailCtrl,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              enableSuggestions: false,
              textCapitalization: TextCapitalization.none,
              validator: AppUtils.validateEmail,
              decoration: const InputDecoration(
                labelText: 'Email',
                hintText: 'contoh@email.com',
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _loginPasswordCtrl,
              focusNode: _passwordFocus,
              autocorrect: false,
              enableSuggestions: false,
              obscureText: !_loginPasswordVisible,
              validator: AppUtils.validatePassword,
              onFieldSubmitted: (_) => _doLogin(),
              decoration: InputDecoration(
                labelText: 'Password',
                hintText: 'Masukkan password Anda',
                prefixIcon: const Icon(Icons.lock_outlined),
                suffixIcon: IconButton(
                  icon: Icon(
                    _loginPasswordVisible
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                  onPressed: () {
                    setState(() {
                      _loginPasswordVisible = !_loginPasswordVisible;
                    });
                  },
                ),
              ),
            ),
            const SizedBox(height: 14),

            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _showForgotPassword,
                child: const Text('Lupa Password?'),
              ),
            ),
            const SizedBox(height: 8),

            Obx(() => BouncyTap(
              onTap: _authController.isLoading.value ? null : _doLogin,
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _authController.isLoading.value ? null : _doLogin,
                  child: _authController.isLoading.value
                      ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : const Text('Masuk'),
                ),
              ),
            )),
            const SizedBox(height: 16),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Belum punya akun?',
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
                TextButton(
                  onPressed: () => _ke(2),
                  child: const Text('Daftar sekarang'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────
  // WIDGET: Form Register
  // ─────────────────────────────────────────────────────────
  Widget _buildRegisterForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _registerFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            Text(
              'Buat Akun Baru',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Daftarkan diri sebagai warga Desa Talagasari.',
              style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 28),

            TextFormField(
              controller: _regNamaCtrl,
              keyboardType: TextInputType.name,
              textCapitalization: TextCapitalization.words,
              validator: (v) => AppUtils.validateRequired(v, label: 'Nama'),
              decoration: const InputDecoration(
                labelText: 'Nama Lengkap',
                hintText: 'Nama lengkap sesuai KTP',
                prefixIcon: Icon(Icons.person_outlined),
              ),
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _regEmailCtrl,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              enableSuggestions: false,
              validator: AppUtils.validateEmail,
              decoration: const InputDecoration(
                labelText: 'Email',
                hintText: 'contoh@email.com',
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _regTeleponCtrl,
              keyboardType: TextInputType.phone,
              validator: (v) =>
                  AppUtils.validateRequired(v, label: 'Nomor telepon'),
              decoration: const InputDecoration(
                labelText: 'Nomor Telepon / WhatsApp',
                hintText: '08xxxxxxxxxx',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _regNikCtrl,
              keyboardType: TextInputType.number,
              maxLength: 16,
              validator: (v) {
                final n = NikService.bersihkan(v ?? '');
                if (n.length != 16) return 'NIK harus 16 digit angka';
                if (!NikService.sah(n)) return 'NIK tidak terdaftar';
                return null;
              },
              decoration: const InputDecoration(
                labelText: 'NIK (wajib)',
                hintText: '16 digit NIK',
                prefixIcon: Icon(Icons.badge_outlined),
                counterText: '',
              ),
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _regPasswordCtrl,
              obscureText: !_regPasswordVisible,
              validator: AppUtils.validatePassword,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Password',
                hintText: 'Minimal 6 karakter',
                prefixIcon: const Icon(Icons.lock_outlined),
                suffixIcon: IconButton(
                  icon: Icon(
                    _regPasswordVisible
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                  onPressed: () {
                    setState(() {
                      _regPasswordVisible = !_regPasswordVisible;
                    });
                  },
                ),
              ),
            ),
            if (_regPasswordCtrl.text.isNotEmpty) ...[
              const SizedBox(height: 8),
              _buildKekuatanPassword(_regPasswordCtrl.text),
            ],
            const SizedBox(height: 16),

            TextFormField(
              controller: _regConfirmPassCtrl,
              obscureText: !_regConfirmVisible,
              validator: (v) => AppUtils.validatePasswordBaru(
                v,
                bandingkan: _regPasswordCtrl.text,
              ),
              decoration: InputDecoration(
                labelText: 'Konfirmasi Password',
                hintText: 'Ulangi password Anda',
                prefixIcon: const Icon(Icons.lock_outlined),
                suffixIcon: IconButton(
                  icon: Icon(
                    _regConfirmVisible
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                  onPressed: () {
                    setState(() {
                      _regConfirmVisible = !_regConfirmVisible;
                    });
                  },
                ),
              ),
            ),
            const SizedBox(height: 14),

            const SizedBox(height: 20),

            Obx(() => SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed:
                _authController.isLoading.value ? null : _doRegister,
                child: _authController.isLoading.value
                    ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
                    : const Text('Daftar Sekarang'),
              ),
            )),
            const SizedBox(height: 16),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Sudah punya akun?',
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
                TextButton(
                  onPressed: () => _ke(1),
                  child: const Text('Masuk'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKekuatanPassword(String value) {
    final skor = AppUtils.kekuatanPassword(value);
    final Color warna = skor < 0.4
        ? Colors.red
        : (skor < 0.75 ? Colors.orange : Colors.green);
    final String label =
        skor < 0.4 ? 'Lemah' : (skor < 0.75 ? 'Cukup' : 'Kuat');

    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: skor),
              duration: const Duration(milliseconds: 300),
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 6,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation(warna),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(label, style: TextStyle(fontSize: 11, color: warna, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
