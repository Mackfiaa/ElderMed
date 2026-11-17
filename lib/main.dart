import 'dart:async';

import 'package:flutter/material.dart';

import 'demo_store.dart';
import 'models.dart';
import 'screens.dart';
import 'theme.dart';

void main() => runApp(const ElderMedApp());

/// Satu repository demo dibagikan ke semua layar. Nanti diganti repository API.
final demoStore = DemoStore();

class ElderMedApp extends StatefulWidget {
  const ElderMedApp({super.key});

  @override
  State<ElderMedApp> createState() => _ElderMedAppState();
}

class _ElderMedAppState extends State<ElderMedApp> {
  Timer? timer;

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 30), (_) => demoStore.refresh());
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'ElderMed',
        debugShowCheckedModeBanner: false,
        theme: elderTheme(),
        home: AnimatedBuilder(
          animation: demoStore,
          builder: (context, _) => demoStore.role == null
              ? LoginScreen(store: demoStore)
              : AppShell(key: ValueKey(demoStore.role), store: demoStore),
        ),
      );
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.store});
  final DemoStore store;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  AppRole selectedRole = AppRole.parent;
  final name = TextEditingController();
  final password = TextEditingController();

  @override
  void dispose() {
    name.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: ListView(
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(24, 48, 24, 70),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(colors: [ElderColors.blueDark, ElderColors.blue]),
                  borderRadius: BorderRadius.vertical(bottom: Radius.elliptical(220, 35)),
                ),
                child: Column(children: [
                  Container(
                    width: 72, height: 72,
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
                    child: const Icon(Icons.favorite_rounded, color: ElderColors.blue, size: 38),
                  ),
                  const SizedBox(height: 14),
                  const Text('ElderMed', style: TextStyle(color: Colors.white, fontSize: 29, fontWeight: FontWeight.w800)),
                  const Text('Pendamping Jadwal & Kesehatan Lansia', style: TextStyle(color: Colors.white, fontSize: 12)),
                  const SizedBox(height: 22),
                  const Wrap(spacing: 7, runSpacing: 7, alignment: WrapAlignment.center, children: [
                    _HeroChip('Tepat Jadwal', Icons.access_time),
                    _HeroChip('Panduan Suara', Icons.volume_up_outlined),
                    _HeroChip('Pantau Lansia', Icons.favorite_outline),
                  ]),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
                child: Transform.translate(
                  offset: const Offset(0, -30),
                  child: SectionCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const PageHeading('Masuk ke Akun', subtitle: 'Pilih peran untuk menjelajahi demo frontend'),
                    const SizedBox(height: 20),
                    DropdownButtonFormField<AppRole>(
                      initialValue: selectedRole,
                      decoration: const InputDecoration(labelText: 'Peran'),
                      items: AppRole.values.map((role) => DropdownMenuItem(value: role, child: Text(role.label))).toList(),
                      onChanged: (value) => setState(() => selectedRole = value ?? AppRole.parent),
                    ),
                    const SizedBox(height: 14),
                    TextField(controller: name, decoration: const InputDecoration(labelText: 'Nama atau email demo')),
                    const SizedBox(height: 14),
                    TextField(controller: password, obscureText: true,
                      decoration: const InputDecoration(labelText: 'Kata sandi (demo, tidak diverifikasi)')),
                    const SizedBox(height: 18),
                    FullWidthButton('Masuk Demo', onPressed: () => widget.store.login(selectedRole, name.text)),
                    const SizedBox(height: 12),
                    Center(child: TextButton(
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RegisterScreen(store: widget.store))),
                      child: const Text('Belum punya akun? Lihat formulir daftar'),
                    )),
                  ])),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 28),
                child: Text('Mode demo: belum ada autentikasi atau koneksi rumah sakit. Jangan masukkan data pribadi asli.',
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: ElderColors.slate)),
              ),
            ],
          ),
        ),
      );
}

class _HeroChip extends StatelessWidget {
  const _HeroChip(this.label, this.icon);
  final String label;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: .17), borderRadius: BorderRadius.circular(25)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: Colors.white, size: 15), const SizedBox(width: 5),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
        ]),
      );
}

/// Form registrasi visual; Supabase Auth dan verifikasi dokter menyusul.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.store});
  final DemoStore store;
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  AppRole selectedRole = AppRole.parent;
  final fullName = TextEditingController();
  final email = TextEditingController();
  final phone = TextEditingController();
  final credential = TextEditingController();
  final password = TextEditingController();
  final formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    for (final controller in [fullName, email, phone, credential, password]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Daftar Akun')),
        body: Form(
          key: formKey,
          child: pageList([
            const PageHeading('Buat akun baru', subtitle: 'Pilih peran Anda. Data ini hanya berlaku selama sesi demo.'),
            SegmentedButton<AppRole>(
              segments: const [
                ButtonSegment(value: AppRole.parent, label: Text('Orang Tua')),
                ButtonSegment(value: AppRole.child, label: Text('Anak')),
                ButtonSegment(value: AppRole.doctor, label: Text('Dokter')),
              ],
              selected: {selectedRole},
              onSelectionChanged: (value) => setState(() => selectedRole = value.first),
            ),
            SectionCard(child: Column(children: [
              TextFormField(controller: fullName, decoration: InputDecoration(labelText: selectedRole == AppRole.doctor ? 'Nama lengkap & gelar' : 'Nama lengkap'),
                validator: (value) => value == null || value.trim().isEmpty ? 'Nama wajib diisi' : null),
              const SizedBox(height: 12),
              TextFormField(controller: email, keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
                validator: (value) => value == null || !value.contains('@') ? 'Masukkan email yang valid' : null),
              const SizedBox(height: 12),
              TextFormField(controller: phone, keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Nomor telepon')),
              if (selectedRole == AppRole.doctor) ...[
                const SizedBox(height: 12),
                TextFormField(controller: credential, decoration: const InputDecoration(labelText: 'Nomor STR / SIP')),
                const SizedBox(height: 12),
                const InputDecorator(decoration: InputDecoration(labelText: 'Rumah sakit mitra'), child: Text('Perlu verifikasi saat backend tersedia')),
              ],
              const SizedBox(height: 12),
              TextFormField(controller: password, obscureText: true,
                decoration: const InputDecoration(labelText: 'Kata sandi'),
                validator: (value) => value == null || value.length < 6 ? 'Minimal 6 karakter' : null),
            ])),
            FullWidthButton('Lanjutkan ke Demo', onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(context);
              widget.store.login(selectedRole, fullName.text);
            }),
            const Text('Registrasi belum membuat akun sungguhan. Verifikasi STR/SIP dokter memerlukan layanan backend.',
              style: TextStyle(fontSize: 12, color: ElderColors.slate)),
          ]),
        ),
      );
}

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.store});
  final DemoStore store;
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    final role = widget.store.role!;
    final destinations = switch (role) {
      AppRole.parent => const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Beranda'),
          NavigationDestination(icon: Icon(Icons.document_scanner_outlined), label: 'Scan Obat'),
          NavigationDestination(icon: Icon(Icons.event_note_outlined), label: 'Jadwal'),
          NavigationDestination(icon: Icon(Icons.history), label: 'Riwayat'),
        ],
      AppRole.child => const [
          NavigationDestination(icon: Icon(Icons.people_outline), label: 'Orang Tua'),
          NavigationDestination(icon: Icon(Icons.document_scanner_outlined), label: 'Scan Obat'),
          NavigationDestination(icon: Icon(Icons.history), label: 'Riwayat'),
          NavigationDestination(icon: Icon(Icons.notifications_outlined), label: 'Notifikasi'),
        ],
      AppRole.doctor => const [
          NavigationDestination(icon: Icon(Icons.people_outline), label: 'Pasien'),
          NavigationDestination(icon: Icon(Icons.event_note_outlined), label: 'Atur Jadwal'),
          NavigationDestination(icon: Icon(Icons.history), label: 'Riwayat'),
          NavigationDestination(icon: Icon(Icons.bar_chart_outlined), label: 'Grafik'),
        ],
      AppRole.admin => const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), label: 'Beranda'),
          NavigationDestination(icon: Icon(Icons.people_outline), label: 'Pengguna'),
          NavigationDestination(icon: Icon(Icons.medication_outlined), label: 'Katalog'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), label: 'Log'),
        ],
    };
    final pages = switch (role) {
      AppRole.parent => [
          ParentHome(store: widget.store, onTab: (i) => setState(() => index = i)),
          ScanScreen(store: widget.store),
          ScheduleScreen(store: widget.store, role: role),
          HistoryScreen(store: widget.store, role: role),
        ],
      AppRole.child => [
          ChildHome(store: widget.store, onTab: (i) => setState(() => index = i)),
          ScanScreen(store: widget.store),
          HistoryScreen(store: widget.store, role: role),
          NotificationsScreen(store: widget.store),
        ],
      AppRole.doctor => [
          DoctorHome(store: widget.store, onTab: (i) => setState(() => index = i)),
          ScheduleScreen(store: widget.store, role: role),
          HistoryScreen(store: widget.store, role: role),
          StatsScreen(store: widget.store),
        ],
      AppRole.admin => [
          AdminHome(store: widget.store, onTab: (i) => setState(() => index = i)),
          AdminUsers(store: widget.store),
          AdminCatalog(store: widget.store),
          const Center(child: Text('Audit log akan tersedia setelah backend terhubung.')),
        ],
    };
    final title = switch (role) {
      AppRole.parent => ['ElderMed', 'Scan Kemasan Obat', 'Jadwal Obat', 'Riwayat Minum Obat'][index],
      AppRole.child => ['Pendamping Keluarga', 'Scan Kemasan Obat', 'Riwayat Minum Obat', 'Notifikasi Obat'][index],
      AppRole.doctor => ['Pasien', 'Atur Jadwal Obat', 'Riwayat Kepatuhan', 'Statistik Kepatuhan'][index],
      AppRole.admin => ['Dashboard Admin', 'Kelola Pengguna', 'Katalog Obat', 'Log Sistem'][index],
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Akun demo',
            icon: const Icon(Icons.account_circle_outlined),
            onSelected: (value) {
              if (value == 'logout') widget.store.logout();
            },
            itemBuilder: (_) => [
              PopupMenuItem(enabled: false, child: Text('${widget.store.userName} · ${role.label}')),
              const PopupMenuItem(value: 'logout', child: Text('Ganti peran demo')),
            ],
          ),
        ],
      ),
      body: pages[index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (value) => setState(() => index = value),
        destinations: destinations,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        height: 74,
      ),
    );
  }
}
