import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/places_provider.dart';
import '../../theme/app_theme.dart';
import '../../services/api_service.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    // Jika sudah login, tampilkan profil
    if (auth.isLoggedIn) {
      return _ProfilePage(user: auth.user!);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Akun & Profil'),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppTheme.primary, AppTheme.secondary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        bottom: TabBar(
          controller: _tab,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          tabs: const [
            Tab(text: 'Masuk'),
            Tab(text: 'Daftar Baru'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tab,
        children: const [
          _LoginForm(),
          _RegisterForm(),
        ],
      ),
    );
  }
}

// ─── Login Form ───────────────────────────────────────────────
class _LoginForm extends StatefulWidget {
  const _LoginForm();

  @override
  State<_LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<_LoginForm> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final placesProv = context.read<PlacesProvider>();
    final navigator = Navigator.of(context);

    final ok = await context.read<AuthProvider>().login(
          _emailCtrl.text.trim(),
          _passCtrl.text,
        );
    
    if (ok) {
      placesProv.fetchFavorites();
      navigator.pop();
      messenger.showSnackBar(
        const SnackBar(content: Text('Login berhasil! Selamat datang.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Form(
        key: _formKey,
        child: Column(children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.school_rounded, size: 48, color: AppTheme.primary),
          ),
          const SizedBox(height: 16),
          const Text('Selamat Datang Kembali',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.textDark)),
          const SizedBox(height: 6),
          const Text('Masuk untuk mengakses rute, ulasan & tempat favorit.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textLight, fontSize: 12, fontWeight: FontWeight.w500, height: 1.4)),
          const SizedBox(height: 32),

          if (auth.error != null)
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: AppTheme.error.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.error.withValues(alpha: 0.15)),
              ),
              child: Row(children: [
                const Icon(Icons.error_outline_rounded,
                    color: AppTheme.error, size: 18),
                const SizedBox(width: 10),
                Expanded(
                    child: Text(auth.error!,
                        style: const TextStyle(
                            color: AppTheme.error, fontSize: 12, fontWeight: FontWeight.w600))),
              ]),
            ),

          TextFormField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Alamat Email',
              prefixIcon: Icon(Icons.email_outlined),
            ),
            validator: (v) =>
                v == null || !v.contains('@') ? 'Email tidak valid' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _passCtrl,
            obscureText: _obscure,
            decoration: InputDecoration(
              labelText: 'Kata Sandi',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                icon: Icon(
                    _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            validator: (v) =>
                v == null || v.length < 6 ? 'Min 6 karakter' : null,
          ),
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: auth.loading ? null : _submit,
              style: ElevatedButton.styleFrom(
                shadowColor: AppTheme.primary.withValues(alpha: 0.25),
                elevation: 4,
              ),
              child: auth.loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Text('Masuk'),
            ),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.accent.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.accent.withValues(alpha: 0.1)),
            ),
            child: Column(
              children: const [
                Text('Akun Percobaan (Admin):',
                    style: TextStyle(color: AppTheme.accent, fontSize: 11, fontWeight: FontWeight.w800)),
                SizedBox(height: 4),
                Text('admin@campus.ac.id  |  Admin@123',
                    style: TextStyle(
                        fontSize: 11,
                        color: AppTheme.textDark,
                        fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

// ─── Register Form ────────────────────────────────────────────
class _RegisterForm extends StatefulWidget {
  const _RegisterForm();

  @override
  State<_RegisterForm> createState() => _RegisterFormState();
}

class _RegisterFormState extends State<_RegisterForm> {
  final _formKey   = GlobalKey<FormState>();
  final _nameCtrl  = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final placesProv = context.read<PlacesProvider>();
    final navigator = Navigator.of(context);

    final ok = await context.read<AuthProvider>().register(
          _nameCtrl.text.trim(),
          _emailCtrl.text.trim(),
          _passCtrl.text,
        );

    if (ok) {
      placesProv.fetchFavorites();
      navigator.pop();
      messenger.showSnackBar(
        const SnackBar(content: Text('Registrasi berhasil! Selamat datang.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Form(
        key: _formKey,
        child: Column(children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.secondary.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.person_add_alt_1_rounded, size: 48, color: AppTheme.secondary),
          ),
          const SizedBox(height: 16),
          const Text('Buat Akun Baru',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.textDark)),
          const SizedBox(height: 6),
          const Text('Gabung sekarang untuk jelajahi fasilitas kampus terlengkap.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textLight, fontSize: 12, fontWeight: FontWeight.w500, height: 1.4)),
          const SizedBox(height: 32),

          if (auth.error != null)
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: AppTheme.error.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.error.withValues(alpha: 0.15)),
              ),
              child: Text(auth.error!,
                  style: const TextStyle(color: AppTheme.error, fontSize: 12, fontWeight: FontWeight.w600)),
            ),

          TextFormField(
            controller: _nameCtrl,
            decoration: const InputDecoration(
              labelText: 'Nama Lengkap',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
            validator: (v) =>
                v == null || v.trim().isEmpty ? 'Nama wajib diisi' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Alamat Email',
              prefixIcon: Icon(Icons.email_outlined),
            ),
            validator: (v) =>
                v == null || !v.contains('@') ? 'Email tidak valid' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _passCtrl,
            obscureText: _obscure,
            decoration: InputDecoration(
              labelText: 'Kata Sandi',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                icon: Icon(
                    _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            validator: (v) =>
                v == null || v.length < 6 ? 'Minimal 6 karakter' : null,
          ),
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: auth.loading ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.secondary,
                shadowColor: AppTheme.secondary.withValues(alpha: 0.25),
                elevation: 4,
              ),
              child: auth.loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Text('Buat Akun'),
            ),
          ),
        ]),
      ),
    );
  }
}

// ─── Profile Page ─────────────────────────────────────────────
class _ProfilePage extends StatelessWidget {
  final dynamic user; // User model
  const _ProfilePage({required this.user});

  void _showChangePasswordDialog(BuildContext context) {
    final oldCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final api = ApiService();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 24,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Ubah Password',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.textDark),
              ),
              const SizedBox(height: 18),
              TextField(
                controller: oldCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password Lama',
                  prefixIcon: Icon(Icons.lock_open_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: newCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password Baru (min 6 karakter)',
                  prefixIcon: Icon(Icons.lock_outline_rounded),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final navigator = Navigator.of(ctx);
                    if (oldCtrl.text.isEmpty || newCtrl.text.length < 6) {
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('Password baru minimal 6 karakter'),
                          backgroundColor: AppTheme.error,
                        ),
                      );
                      return;
                    }
                    try {
                      await api.changePassword(oldCtrl.text, newCtrl.text);
                      navigator.pop();
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('Password berhasil diperbarui!'),
                          backgroundColor: AppTheme.success,
                        ),
                      );
                    } catch (e) {
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('Gagal mengubah password. Pastikan password lama benar.'),
                          backgroundColor: AppTheme.error,
                        ),
                      );
                    }
                  },
                  child: const Text('Simpan Password'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.school_rounded, color: AppTheme.primary, size: 24),
            SizedBox(width: 10),
            Text('Campus Directory', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Versi 1.0.0', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primary)),
            SizedBox(height: 10),
            Text(
              'Campus Directory adalah aplikasi panduan peta dan fasilitas kampus terlengkap untuk membantu mahasiswa menemukan kafe, kantin, ATM, area parkir, kesehatan, dan kos-kosan di sekitar lingkungan universitas.',
              style: TextStyle(height: 1.5, fontSize: 13, fontWeight: FontWeight.w500),
            ),
            SizedBox(height: 16),
            Text('© 2026 - Advanced Agentic Coding Team', style: TextStyle(fontSize: 11, color: AppTheme.textLight, fontWeight: FontWeight.w600)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  void _showHelpDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Bantuan & FAQ', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text('Q: Bagaimana cara menyimpan tempat favorit?', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppTheme.primary)),
              SizedBox(height: 2),
              Text('A: Masuk ke akun Anda, lalu klik ikon hati (❤) pada kartu atau halaman detail tempat.', style: TextStyle(fontSize: 12, height: 1.4, fontWeight: FontWeight.w500)),
              SizedBox(height: 14),
              Text('Q: Mengapa jarak rute tidak muncul?', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppTheme.primary)),
              SizedBox(height: 2),
              Text('A: Pastikan GPS perangkat Anda aktif dan Anda telah memberikan izin akses lokasi.', style: TextStyle(fontSize: 12, height: 1.4, fontWeight: FontWeight.w500)),
              SizedBox(height: 14),
              Text('Q: Bagaimana cara menulis ulasan?', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppTheme.primary)),
              SizedBox(height: 2),
              Text('A: Buka detail tempat, gulir ke bagian Ulasan, klik "Tulis Ulasan", lalu masukkan rating bintang dan komentar Anda.', style: TextStyle(fontSize: 12, height: 1.4, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil Saya'),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppTheme.primary, AppTheme.secondary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        children: [
          // Profile Card with soft diagonal gradient
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.primary, AppTheme.secondary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primary.withValues(alpha: 0.25),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 36,
                      backgroundColor: Colors.white.withValues(alpha: 0.2),
                      child: Text(
                        user.initials,
                        style: const TextStyle(
                            fontSize: 28,
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.name,
                            style: const TextStyle(
                                fontSize: 18,
                                color: Colors.white,
                                fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            user.email,
                            style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                fontWeight: FontWeight.w600),
                          ),
                          if (user.isAdmin) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppTheme.accent,
                                borderRadius: BorderRadius.circular(100),
                              ),
                              child: const Text(
                                'ADMINISTRATOR',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 8,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Container(
                  height: 1.5,
                  color: Colors.white.withValues(alpha: 0.15),
                ),
                const SizedBox(height: 16),
                // Statistics Row
                Consumer<PlacesProvider>(
                  builder: (ctx, prov, _) => Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _StatItem(
                        count: '${prov.favorites.length}',
                        label: 'Favorit Saya',
                      ),
                      _StatItem(
                        count: user.isAdmin ? 'Admin' : 'Mahasiswa',
                        label: 'Status Peran',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),
          const Text(
            'AKUN & KEAMANAN',
            style: TextStyle(
                fontSize: 11, fontWeight: FontWeight.w800, color: AppTheme.textLight, letterSpacing: 0.8),
          ),
          const SizedBox(height: 8),
          Card(
            elevation: 8,
            shadowColor: const Color(0xFF0F172A).withValues(alpha: 0.04),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: Color(0xFFF1F5F9)),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.favorite_rounded, color: AppTheme.secondary),
                  title: const Text('Favorit Saya', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppTheme.textDark)),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                  onTap: () => Navigator.pop(context),
                ),
                const Divider(height: 1, indent: 56, color: Color(0xFFF1F5F9)),
                ListTile(
                  leading: const Icon(Icons.vpn_key_rounded, color: AppTheme.primary),
                  title: const Text('Ubah Password', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppTheme.textDark)),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                  onTap: () => _showChangePasswordDialog(context),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),
          const Text(
            'INFORMASI LAINNYA',
            style: TextStyle(
                fontSize: 11, fontWeight: FontWeight.w800, color: AppTheme.textLight, letterSpacing: 0.8),
          ),
          const SizedBox(height: 8),
          Card(
            elevation: 8,
            shadowColor: const Color(0xFF0F172A).withValues(alpha: 0.04),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: Color(0xFFF1F5F9)),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.help_center_rounded, color: AppTheme.accent),
                  title: const Text('Bantuan & FAQ', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppTheme.textDark)),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                  onTap: () => _showHelpDialog(context),
                ),
                const Divider(height: 1, indent: 56, color: Color(0xFFF1F5F9)),
                ListTile(
                  leading: const Icon(Icons.info_rounded, color: Colors.teal),
                  title: const Text('Tentang Aplikasi', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppTheme.textDark)),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                  onTap: () => _showAboutDialog(context),
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),
          Card(
            elevation: 8,
            shadowColor: const Color(0xFF0F172A).withValues(alpha: 0.04),
            color: Colors.red.shade50,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: Colors.red.shade100),
            ),
            child: ListTile(
              leading: const Icon(Icons.logout_rounded, color: AppTheme.error),
              title: const Text('Keluar dari Akun',
                  style: TextStyle(color: AppTheme.error, fontWeight: FontWeight.w800, fontSize: 13)),
              onTap: () async {
                final authProvider = context.read<AuthProvider>();
                final placesProvider = context.read<PlacesProvider>();
                final navigator = Navigator.of(context);
                final messenger = ScaffoldMessenger.of(context);

                await authProvider.logout();
                placesProvider.clearFavorites();
                navigator.pop();
                messenger.showSnackBar(
                  const SnackBar(content: Text('Berhasil logout.')),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String count;
  final String label;
  const _StatItem({required this.count, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          count,
          style: const TextStyle(
              color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
