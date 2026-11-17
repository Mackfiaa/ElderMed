import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:image_picker/image_picker.dart';

import 'demo_store.dart';
import 'models.dart';
import 'theme.dart';

void _message(BuildContext context, String text) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}

void _open(BuildContext context, Widget page) {
  Navigator.push(context, MaterialPageRoute(builder: (_) => page));
}

class ParentHome extends StatelessWidget {
  const ParentHome({super.key, required this.store, required this.onTab});
  final DemoStore store;
  final ValueChanged<int> onTab;

  @override
  Widget build(BuildContext context) {
    final today = store.occurrencesOn(DateTime.now());
    return pageList([
      PageHeading('Halo, ${store.userName}', subtitle: 'Profil Orang Tua · Jadwal hari ini'),
      SectionCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Kode Unik Anda', style: TextStyle(color: ElderColors.slate, fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        const Text('884-291', style: TextStyle(fontSize: 29, color: ElderColors.blueDark, fontWeight: FontWeight.w800)),
        const Text('Bagikan hanya kepada keluarga atau dokter yang Anda pilih.', style: TextStyle(fontSize: 12, color: ElderColors.slate)),
      ])),
      if (store.pendingLinks.isNotEmpty) SectionCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Permintaan Hubungan', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        for (final requester in store.pendingLinks) ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('${requester.label} meminta akses'),
          subtitle: const Text('Setujui hanya jika Anda mengenali peminta.'),
          trailing: TextButton(onPressed: () => store.approveLink(requester), child: const Text('Setujui')),
        ),
      ])),
      SectionCard(child: Column(children: [
        const MedicineIcon(size: 64),
        const SizedBox(height: 8),
        const Text('Kenali obat dari kemasannya', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        const Text('Ambil foto, lalu konfirmasi pilihan katalog.', textAlign: TextAlign.center,
          style: TextStyle(color: ElderColors.slate)),
        const SizedBox(height: 14),
        FullWidthButton('Scan Kemasan Obat', icon: Icons.camera_alt_outlined, onPressed: () => onTab(1)),
      ])),
      Row(children: [
        Expanded(child: _QuickAction('Jadwal', Icons.calendar_month_outlined, () => onTab(2))),
        const SizedBox(width: 8),
        Expanded(child: _QuickAction('Pengingat', Icons.notifications_active_outlined, () {
          final occurrence = store.createDemoReminder();
          _open(context, ReminderScreen(store: store, occurrence: occurrence));
        })),
        const SizedBox(width: 8),
        Expanded(child: _QuickAction('Riwayat', Icons.history, () => onTab(3))),
      ]),
      PageHeading('Jadwal Obat Hari Ini', subtitle: '${today.length} jadwal · Waktu lokal perangkat'),
      for (final occurrence in today) DoseCard(store: store, occurrence: occurrence,
        onTap: occurrence.status == DoseStatus.pending && !DateTime.now().isBefore(occurrence.dueAt)
            ? () => _open(context, ReminderScreen(store: store, occurrence: occurrence)) : null),
    ]);
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction(this.label, this.icon, this.onTap);
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          constraints: const BoxConstraints(minHeight: 86),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, color: ElderColors.blue, size: 28), const SizedBox(height: 6),
            Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12), textAlign: TextAlign.center),
          ]),
        ),
      );
}

class ChildHome extends StatefulWidget {
  const ChildHome({super.key, required this.store, required this.onTab});
  final DemoStore store;
  final ValueChanged<int> onTab;
  @override
  State<ChildHome> createState() => _ChildHomeState();
}

class _ChildHomeState extends State<ChildHome> {
  final code = TextEditingController();
  @override
  void dispose() { code.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => pageList([
        PageHeading('Halo, ${widget.store.userName}', subtitle: 'Pantau jadwal obat orang tua'),
        _LinkCard(store: widget.store, role: AppRole.child, code: code),
        if (widget.store.childLinked) SectionCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Daftar Orang Tua', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          const ListTile(contentPadding: EdgeInsets.zero, leading: CircleAvatar(child: Icon(Icons.person_outline)),
            title: Text('Ibu Sari Wijaya'), subtitle: Text('Kode: 884-291 · Terhubung')),
          FullWidthButton('Lihat Jadwal & Riwayat', onPressed: () => widget.onTab(2)),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _open(context, ScheduleScreen(store: widget.store, role: AppRole.child)),
            icon: const Icon(Icons.calendar_month_outlined),
            label: const Text('Lihat / Tambah Jadwal Manual'),
          ),
        ])),
        SectionCard(child: Column(children: [
          const MedicineIcon(), const SizedBox(height: 9),
          const Text('Scan Kemasan Obat', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const Text('Cek identitas dan informasi obat dari katalog demo.'),
          const SizedBox(height: 12),
          FullWidthButton('Scan', onPressed: () => widget.onTab(1)),
        ])),
      ]);
}

class _LinkCard extends StatelessWidget {
  const _LinkCard({required this.store, required this.role, required this.code});
  final DemoStore store;
  final AppRole role;
  final TextEditingController code;

  @override
  Widget build(BuildContext context) => SectionCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(role == AppRole.child ? 'Hubungkan Akun Orang Tua' : 'Tambah Pasien Baru',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text(store.isLinked(role) ? 'Hubungan telah disetujui.' : 'Masukkan kode enam digit dari Orang Tua.',
          style: const TextStyle(color: ElderColors.slate)),
        const SizedBox(height: 12),
        TextField(controller: code, keyboardType: TextInputType.number,
          maxLength: 7, decoration: const InputDecoration(labelText: 'Kode keluarga', hintText: '884291')),
        const SizedBox(height: 8),
        FullWidthButton('Minta Persetujuan', onPressed: store.isLinked(role) ? null : () {
          final ok = store.requestLink(role, code.text);
          _message(context, ok ? 'Permintaan dikirim. Buka peran Orang Tua untuk menyetujui.' : 'Kode tidak valid. Gunakan kode keluarga yang aktif.');
        }),
      ]));
}

class DoctorHome extends StatefulWidget {
  const DoctorHome({super.key, required this.store, required this.onTab});
  final DemoStore store;
  final ValueChanged<int> onTab;
  @override
  State<DoctorHome> createState() => _DoctorHomeState();
}

class _DoctorHomeState extends State<DoctorHome> {
  final code = TextEditingController();
  @override
  void dispose() { code.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => pageList([
        PageHeading(widget.store.userName, subtitle: 'Akun dokter demo · Verifikasi kredensial belum tersedia'),
        _LinkCard(store: widget.store, role: AppRole.doctor, code: code),
        if (widget.store.doctorLinked) SectionCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Daftar Pasien Aktif', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const ListTile(contentPadding: EdgeInsets.zero, leading: CircleAvatar(child: Icon(Icons.person_outline)),
            title: Text('Ibu Sari Wijaya'), subtitle: Text('Kode: 884-291')),
          Wrap(spacing: 8, children: [
            OutlinedButton(onPressed: () => widget.onTab(1), child: const Text('Atur Jadwal')),
            OutlinedButton(onPressed: () => widget.onTab(2), child: const Text('Riwayat')),
            OutlinedButton(onPressed: () => widget.onTab(3), child: const Text('Grafik')),
          ]),
        ])),
      ]);
}

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key, required this.store});
  final DemoStore store;
  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  XFile? photo;
  final selectedIds = <String>[];
  String? candidate;
  bool busy = false;

  Future<void> _pick(ImageSource source) async {
    setState(() => busy = true);
    try {
      final picked = await ImagePicker().pickImage(source: source, imageQuality: 80);
      if (!mounted) return;
      if (picked != null) setState(() => photo = picked);
    } catch (_) {
      if (mounted) _message(context, 'Kamera atau galeri tidak dapat dibuka. Periksa izin perangkat.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => pageList([
        const PageHeading('Scan Kemasan Obat', subtitle: 'Foto 1–2 kemasan, lalu konfirmasi identitas obat'),
        SectionCard(child: Column(children: [
          Container(
            width: double.infinity, height: 200,
            decoration: BoxDecoration(color: ElderColors.blueTint, borderRadius: BorderRadius.circular(18)),
            clipBehavior: Clip.antiAlias,
            child: photo == null
                ? const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.center_focus_strong, color: ElderColors.blue, size: 56),
                    SizedBox(height: 8), Text('Posisikan kemasan di area tengah'),
                  ])
                : Image.file(File(photo!.path), fit: BoxFit.cover),
          ),
          const SizedBox(height: 14),
          FullWidthButton(photo == null ? 'Ambil Foto Kemasan' : 'Ambil Ulang Foto',
            icon: Icons.camera_alt_outlined, onPressed: busy ? null : () => _pick(ImageSource.camera)),
          TextButton.icon(onPressed: busy ? null : () => _pick(ImageSource.gallery),
            icon: const Icon(Icons.photo_library_outlined), label: const Text('Pilih dari Galeri')),
        ])),
        SectionCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const StatusPill('AI belum terhubung', color: ElderColors.amber),
          const SizedBox(height: 9),
          const Text('Pilih dari Katalog', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const Text('Hasil foto belum dibaca otomatis. Pilih obat dan pastikan bahan aktif serta kekuatannya sesuai kemasan.',
            style: TextStyle(color: ElderColors.slate)),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: candidate,
            decoration: const InputDecoration(labelText: 'Nama obat'),
            items: widget.store.medicines.map((m) => DropdownMenuItem(value: m.id, child: Text(m.name))).toList(),
            onChanged: (value) => setState(() => candidate = value),
          ),
          const SizedBox(height: 10),
          FullWidthButton('Tambahkan Obat', icon: Icons.add, onPressed: selectedIds.length >= 2 ? null : () {
            if (candidate == null) { _message(context, 'Pilih obat dari katalog.'); return; }
            if (selectedIds.contains(candidate)) { _message(context, 'Obat ini sudah ditambahkan.'); return; }
            setState(() => selectedIds.add(candidate!));
          }),
          for (final id in selectedIds) ListTile(contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.medication_outlined, color: ElderColors.blue),
            title: Text(widget.store.medicine(id).name),
            subtitle: Text('${widget.store.medicine(id).ingredient} · ${widget.store.medicine(id).strength}'),
            trailing: IconButton(tooltip: 'Hapus', onPressed: () => setState(() => selectedIds.remove(id)), icon: const Icon(Icons.close))),
        ])),
        FullWidthButton('Konfirmasi & Lihat Informasi', onPressed: selectedIds.isEmpty ? null : () {
          _open(context, DrugInfoScreen(store: widget.store, medicine: widget.store.medicine(selectedIds.first),
            secondMedicine: selectedIds.length == 2 ? widget.store.medicine(selectedIds[1]) : null));
        }),
      ]);
}

class DrugInfoScreen extends StatefulWidget {
  const DrugInfoScreen({super.key, required this.store, required this.medicine, this.secondMedicine});
  final DemoStore store;
  final Medicine medicine;
  final Medicine? secondMedicine;
  @override
  State<DrugInfoScreen> createState() => _DrugInfoScreenState();
}

class _DrugInfoScreenState extends State<DrugInfoScreen> {
  final tts = FlutterTts();
  bool speaking = false;

  Future<void> _speak() async {
    try {
      if (speaking) {
        await tts.stop();
        if (mounted) setState(() => speaking = false);
        return;
      }
      await tts.setLanguage('id-ID');
      await tts.setSpeechRate(.45);
      await tts.speak('${widget.medicine.name}. ${widget.medicine.description} ${widget.medicine.sideEffects}');
      if (mounted) setState(() => speaking = true);
    } catch (_) {
      if (mounted) _message(context, 'Suara tidak tersedia di perangkat ini. Informasi tertulis tetap dapat dibaca.');
    }
  }

  @override
  void dispose() { tts.stop(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Informasi Obat')),
        body: pageList([
          SectionCard(child: Row(children: [
            const MedicineIcon(size: 66), const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(widget.medicine.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              Text('${widget.medicine.ingredient} · ${widget.medicine.strength}', style: const TextStyle(color: ElderColors.slate)),
            ])),
          ])),
          SectionCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Penjelasan Suara', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const Text('Dengarkan ringkasan informasi katalog.'),
            const SizedBox(height: 12),
            FullWidthButton(speaking ? 'Hentikan Suara' : 'Putar Penjelasan Suara',
              icon: speaking ? Icons.stop_circle_outlined : Icons.volume_up_outlined, onPressed: _speak),
          ])),
          SectionCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Kandungan Aktif', style: TextStyle(fontWeight: FontWeight.w800)),
            Text('${widget.medicine.ingredient} ${widget.medicine.strength}'),
            const SizedBox(height: 14),
            const Text('Kegunaan Obat', style: TextStyle(fontWeight: FontWeight.w800)),
            Text(widget.medicine.description),
            const SizedBox(height: 14),
            const Text('Efek Samping / Perhatian', style: TextStyle(fontWeight: FontWeight.w800)),
            Text(widget.medicine.sideEffects),
            const SizedBox(height: 14),
            Text('Sumber: ${widget.medicine.source}', style: const TextStyle(fontSize: 12, color: ElderColors.slate)),
          ])),
          SectionCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const StatusPill('Belum dapat dinilai', color: ElderColors.amber),
            const SizedBox(height: 8),
            const Text('Pemeriksaan interaksi', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            Text(widget.secondMedicine == null
                ? 'Pemeriksaan perlu membandingkan obat ini dengan semua obat aktif pasien.'
                : 'Pasangan ${widget.medicine.name} dan ${widget.secondMedicine!.name} belum diperiksa oleh database aturan.'),
            const SizedBox(height: 6),
            const Text('Belum ada hasil klinis. Hubungi dokter atau apoteker untuk memastikan penggunaan obat.',
              style: TextStyle(color: ElderColors.slate)),
          ])),
          FullWidthButton('Kembali ke Scan', onPressed: () => Navigator.pop(context)),
        ]),
      );
}

class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key, required this.store, required this.role});
  final DemoStore store;
  final AppRole role;

  @override
  Widget build(BuildContext context) {
    if (role == AppRole.doctor && !store.doctorLinked) {
      return const Center(child: Padding(padding: EdgeInsets.all(24),
        child: Text('Hubungkan pasien dan tunggu persetujuan sebelum mengatur resep.', textAlign: TextAlign.center)));
    }
    final today = store.occurrencesOn(DateTime.now());
    return pageList([
      PageHeading(role == AppRole.doctor ? 'Jadwal Ibu Sari' : 'Jadwal Obat Hari Ini',
        subtitle: 'Resep dokter hanya dapat diubah oleh dokter'),
      SectionCard(child: Column(children: [
        const Icon(Icons.calendar_today_outlined, color: ElderColors.blue, size: 36),
        const SizedBox(height: 6),
        Text('Hari ini, ${formatDate(DateTime.now())}', style: const TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        FullWidthButton(role == AppRole.doctor ? 'Tambah Resep Obat' : 'Tambah Jadwal Manual',
          icon: Icons.add, onPressed: () => _open(context, ScheduleFormScreen(store: store, source: role == AppRole.doctor
            ? ScheduleSource.doctor : ScheduleSource.manual))),
      ])),
      for (final occurrence in today) DoseCard(store: store, occurrence: occurrence),
    ]);
  }
}

class ScheduleFormScreen extends StatefulWidget {
  const ScheduleFormScreen({super.key, required this.store, required this.source});
  final DemoStore store;
  final ScheduleSource source;
  @override
  State<ScheduleFormScreen> createState() => _ScheduleFormScreenState();
}

class _ScheduleFormScreenState extends State<ScheduleFormScreen> {
  String? medicineId;
  String mealRule = 'Sesudah makan';
  final dose = TextEditingController();
  final time = TextEditingController();

  @override
  void dispose() { dose.dispose(); time.dispose(); super.dispose(); }

  Future<void> _chooseTime() async {
    final picked = await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (picked == null) return;
    time.text = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.source == ScheduleSource.doctor ? 'Tambah Resep Obat' : 'Jadwal Manual')),
        body: pageList([
          PageHeading(widget.source == ScheduleSource.doctor ? 'Jadwal Resep Pasien' : 'Atur Jadwal Obat',
            subtitle: 'Pasien: Ibu Sari · Kode 884-291'),
          SectionCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            DropdownButtonFormField<String>(
              initialValue: medicineId,
              decoration: const InputDecoration(labelText: 'Nama obat'),
              items: widget.store.medicines.map((m) => DropdownMenuItem(value: m.id, child: Text(m.name))).toList(),
              onChanged: (value) => setState(() => medicineId = value),
            ),
            const SizedBox(height: 12),
            TextField(controller: dose, decoration: const InputDecoration(labelText: 'Dosis sesuai instruksi', hintText: 'Contoh: 1 tablet')),
            const SizedBox(height: 12),
            TextField(controller: time, readOnly: true, onTap: _chooseTime,
              decoration: const InputDecoration(labelText: 'Waktu minum', hintText: 'HH:mm', suffixIcon: Icon(Icons.access_time))),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: mealRule,
              decoration: const InputDecoration(labelText: 'Aturan makan'),
              items: const [
                DropdownMenuItem(value: 'Sesudah makan', child: Text('Sesudah makan')),
                DropdownMenuItem(value: 'Sebelum makan', child: Text('Sebelum makan')),
                DropdownMenuItem(value: 'Sesuai arahan dokter', child: Text('Sesuai arahan dokter')),
              ],
              onChanged: (value) => setState(() => mealRule = value ?? 'Sesudah makan'),
            ),
          ])),
          const Text('Pastikan dosis berasal dari resep atau petunjuk tenaga kesehatan. OCR tidak menentukan dosis.',
            style: TextStyle(color: ElderColors.slate, fontSize: 12)),
          FullWidthButton('Simpan Jadwal Obat', onPressed: () {
            final error = widget.store.addSchedule(
              medicineId: medicineId ?? '', dose: dose.text, time: time.text,
              mealRule: mealRule, source: widget.source,
            );
            if (error != null) { _message(context, error); return; }
            _message(context, 'Jadwal tersimpan untuk sesi demo ini.');
            Navigator.pop(context);
          }),
        ]),
      );
}

class DoseCard extends StatelessWidget {
  const DoseCard({super.key, required this.store, required this.occurrence, this.onTap});
  final DemoStore store;
  final DoseOccurrence occurrence;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final schedule = store.schedule(occurrence.scheduleId);
    final medicine = store.medicine(schedule.medicineId);
    final (label, color) = switch (occurrence.status) {
      DoseStatus.onTime => ('Tepat Waktu', ElderColors.green),
      DoseStatus.missed => ('Terlewat', ElderColors.red),
      DoseStatus.pending => ('Menunggu', ElderColors.amber),
    };
    return SectionCard(child: InkWell(
      onTap: onTap,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const MedicineIcon(), const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(formatTime(occurrence.dueAt), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
            StatusPill(label, color: color),
          ]),
          const SizedBox(height: 4),
          Text(medicine.name, style: const TextStyle(fontWeight: FontWeight.w700)),
          Text('${schedule.dose} · ${schedule.mealRule}', style: const TextStyle(color: ElderColors.slate, fontSize: 12)),
          const SizedBox(height: 5),
          Text(schedule.source == ScheduleSource.doctor ? 'Resep dokter · hanya dokter dapat mengubah' : 'Jadwal manual',
            style: const TextStyle(color: ElderColors.blueDark, fontSize: 11)),
        ])),
      ]),
    ));
  }
}

class ReminderScreen extends StatefulWidget {
  const ReminderScreen({super.key, required this.store, required this.occurrence});
  final DemoStore store;
  final DoseOccurrence occurrence;
  @override
  State<ReminderScreen> createState() => _ReminderScreenState();
}

class _ReminderScreenState extends State<ReminderScreen> {
  Timer? timer;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      widget.store.refresh();
      if (mounted) setState(() {});
    });
  }
  @override
  void dispose() { timer?.cancel(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final schedule = widget.store.schedule(widget.occurrence.scheduleId);
    final medicine = widget.store.medicine(schedule.medicineId);
    final remaining = widget.occurrence.deadlineAt.difference(DateTime.now());
    final seconds = remaining.inSeconds.clamp(0, 900);
    final countdown = '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
    return Scaffold(
      appBar: AppBar(title: const Text('Waktunya Minum Obat')),
      body: pageList([
        SectionCard(child: Column(children: [
          const Icon(Icons.notifications_active_rounded, size: 62, color: ElderColors.amber),
          const SizedBox(height: 12),
          Text(formatTime(widget.occurrence.dueAt), style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w800)),
          Text(medicine.name, textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
          Text('${schedule.dose} · ${schedule.mealRule}', style: const TextStyle(color: ElderColors.slate)),
        ])),
        SectionCard(child: Column(children: [
          const Text('SISA WAKTU KONFIRMASI', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: ElderColors.slate)),
          const SizedBox(height: 8),
          Text(countdown, style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w800, color: ElderColors.blueDark)),
          const Text('Batas 15 menit sejak jadwal tiba.'),
        ])),
        FullWidthButton('Sudah Minum Obat', icon: Icons.check_circle_outline,
          onPressed: widget.occurrence.status == DoseStatus.pending && !DateTime.now().isBefore(widget.occurrence.dueAt)
              ? () {
                  final taken = widget.store.takeDose(widget.occurrence);
                  _message(context, taken ? 'Tercatat tepat waktu.' : 'Konfirmasi tidak dapat dicatat. Periksa batas waktu.');
                  if (taken) Navigator.pop(context);
                } : null),
        if (widget.occurrence.status == DoseStatus.missed)
          const StatusPill('Terlewat · lewat batas 15 menit', color: ElderColors.red),
        const Text('Pengingat ini bekerja saat aplikasi aktif. Alarm layar penuh dan push akan dihubungkan pada tahap integrasi.',
          style: TextStyle(fontSize: 12, color: ElderColors.slate)),
      ]),
    );
  }
}

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.store, required this.role});
  final DemoStore store;
  final AppRole role;
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  DateTime date = DateTime.now().subtract(const Duration(days: 1));
  Future<void> _pickDate() async {
    final result = await showDatePicker(context: context, initialDate: date,
      firstDate: DateTime(2025), lastDate: DateTime.now());
    if (result != null) setState(() => date = result);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.role == AppRole.child && !widget.store.childLinked ||
        widget.role == AppRole.doctor && !widget.store.doctorLinked) {
      return const Center(child: Padding(padding: EdgeInsets.all(24),
        child: Text('Riwayat dapat dilihat setelah Orang Tua menyetujui hubungan akun.', textAlign: TextAlign.center)));
    }
    final items = widget.store.occurrencesOn(date);
    final onTime = items.where((item) => item.status == DoseStatus.onTime).length;
    final missed = items.where((item) => item.status == DoseStatus.missed).length;
    return pageList([
      PageHeading('Riwayat Minum Obat', subtitle: widget.role == AppRole.parent
        ? 'Catatan kepatuhan harian Anda' : 'Pasien: Ibu Sari · Kode 884-291'),
      SectionCard(child: Row(children: [
        const Icon(Icons.calendar_month_outlined, color: ElderColors.blue),
        const SizedBox(width: 10),
        Expanded(child: Text(formatDate(date), style: const TextStyle(fontWeight: FontWeight.w800))),
        TextButton(onPressed: _pickDate, child: const Text('Pilih Tanggal')),
      ])),
      Row(children: [
        StatusPill('$onTime Tepat Waktu', color: ElderColors.green),
        const SizedBox(width: 8),
        StatusPill('$missed Terlewat', color: ElderColors.red),
      ]),
      if (items.isEmpty) const SectionCard(child: Text('Belum ada jadwal pada tanggal ini.')),
      for (final item in items) DoseCard(store: widget.store, occurrence: item),
    ]);
  }
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key, required this.store});
  final DemoStore store;
  @override
  Widget build(BuildContext context) {
    if (!store.childLinked) {
      return const Center(child: Padding(padding: EdgeInsets.all(24),
        child: Text('Hubungkan akun Orang Tua untuk melihat notifikasi jadwal.', textAlign: TextAlign.center)));
    }
    final items = store.occurrencesOn(DateTime.now());
    return pageList([
      const PageHeading('Notifikasi Obat', subtitle: 'Pengingat jadwal obat orang tua'),
      const SectionCard(child: ListTile(contentPadding: EdgeInsets.zero,
        leading: Icon(Icons.notifications_outlined, color: ElderColors.blue),
        title: Text('Notifikasi perangkat belum aktif'),
        subtitle: Text('Push akan dihubungkan saat layanan FCM tersedia.'))),
      for (final item in items) SectionCard(child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.alarm, color: ElderColors.amber),
        title: Text('Jadwal ${formatTime(item.dueAt)} · Ibu Sari'),
        subtitle: Text('${store.medicine(store.schedule(item.scheduleId).medicineId).name} · '
          '${item.status == DoseStatus.onTime ? 'Tepat waktu' : item.status == DoseStatus.missed ? 'Terlewat' : 'Menunggu'}'),
      )),
    ]);
  }
}

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key, required this.store});
  final DemoStore store;
  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  int days = 7;

  @override
  Widget build(BuildContext context) {
    if (!widget.store.doctorLinked) {
      return const Center(child: Padding(padding: EdgeInsets.all(24),
        child: Text('Hubungkan pasien dan tunggu persetujuan untuk melihat statistik.', textAlign: TextAlign.center)));
    }
    final now = DateTime.now();
    final end = DateTime(now.year, now.month, now.day + 1);
    final start = end.subtract(Duration(days: days));
    final summary = widget.store.adherence(start, end);
    return pageList([
      const PageHeading('Statistik Kepatuhan', subtitle: 'Ibu Sari · Kode 884-291'),
      SegmentedButton<int>(
        segments: const [
          ButtonSegment(value: 1, label: Text('Harian')),
          ButtonSegment(value: 7, label: Text('Mingguan')),
          ButtonSegment(value: 30, label: Text('Bulanan')),
        ],
        selected: {days},
        onSelectionChanged: (value) => setState(() => days = value.first),
      ),
      if (summary.percentage == null)
        const SectionCard(child: Column(children: [
          Icon(Icons.bar_chart_outlined, size: 48, color: ElderColors.slate),
          SizedBox(height: 10),
          Text('Belum ada data pada periode ini', style: TextStyle(fontWeight: FontWeight.w800)),
          Text('Dosis yang belum jatuh tempo tidak dihitung.'),
        ]))
      else ...[
        SectionCard(child: Column(children: [
          const Text('Tingkat Kepatuhan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          SizedBox(width: 150, height: 150, child: Stack(alignment: Alignment.center, children: [
            SizedBox.expand(child: CircularProgressIndicator(
              value: summary.percentage! / 100,
              strokeWidth: 15,
              backgroundColor: ElderColors.red.withValues(alpha: .18),
              color: ElderColors.green,
            )),
            Text('${summary.percentage!.round()}%', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
          ])),
          const SizedBox(height: 14),
          Wrap(spacing: 12, children: [
            StatusPill('${summary.onTime} Tepat Waktu', color: ElderColors.green),
            StatusPill('${summary.missed} Terlewat', color: ElderColors.red),
          ]),
        ])),
        SectionCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Grafik Kepatuhan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          SizedBox(height: 172, child: Row(crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (days == 30)
                for (int group = 0; group < 5; group++)
                  Expanded(child: _DayBar(
                    date: start.add(Duration(days: group * 6)), daysSpan: 6,
                    label: 'P${group + 1}', store: widget.store,
                  ))
              else
                for (int offset = days - 1; offset >= 0; offset--)
                  Expanded(child: _DayBar(
                    date: DateTime(now.year, now.month, now.day - offset),
                    label: '${DateTime(now.year, now.month, now.day - offset).day}',
                    store: widget.store,
                  )),
            ],
          )),
          const SizedBox(height: 8),
          const Text('Hijau: tepat waktu · Merah: terlewat', style: TextStyle(fontSize: 12, color: ElderColors.slate)),
        ])),
      ],
      const Text('Persentase = dosis tepat waktu / semua dosis dengan status akhir pada periode yang sudah jatuh tempo.',
        style: TextStyle(fontSize: 12, color: ElderColors.slate)),
    ]);
  }
}

class _DayBar extends StatelessWidget {
  const _DayBar({required this.date, required this.store, required this.label, this.daysSpan = 1});
  final DateTime date;
  final DemoStore store;
  final String label;
  final int daysSpan;

  @override
  Widget build(BuildContext context) {
    final summary = store.adherence(date, date.add(Duration(days: daysSpan)));
    final total = summary.total == 0 ? 1 : summary.total;
    final greenHeight = 115.0 * summary.onTime / total;
    final redHeight = 115.0 * summary.missed / total;
    return Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Container(height: greenHeight, decoration: const BoxDecoration(
          color: ElderColors.green, borderRadius: BorderRadius.vertical(top: Radius.circular(5)))),
        Container(height: redHeight, color: ElderColors.red),
        const SizedBox(height: 7),
        Text(label, style: const TextStyle(fontSize: 11, color: ElderColors.slate)),
      ],
    ));
  }
}

class AdminHome extends StatelessWidget {
  const AdminHome({super.key, required this.store, required this.onTab});
  final DemoStore store;
  final ValueChanged<int> onTab;

  @override
  Widget build(BuildContext context) => pageList([
        const PageHeading('Pusat pengelolaan ElderMed', subtitle: 'Data demo lokal · Perubahan belum tersimpan di server'),
        Row(children: [
          Expanded(child: _MetricCard('1', 'Pasien demo', Icons.person_outline)),
          const SizedBox(width: 8),
          Expanded(child: _MetricCard('${store.medicines.length}', 'Katalog', Icons.medication_outlined)),
        ]),
        const PageHeading('Menu Pengelolaan Sistem'),
        _AdminMenu('Data Pengguna', 'Kelola akun dan hubungan keluarga', Icons.people_outline, () => onTab(1)),
        _AdminMenu('Katalog Obat & Suara', 'Informasi obat dan naskah suara', Icons.medication_outlined, () => onTab(2)),
        _AdminMenu('Log Sistem', 'Audit log menunggu layanan backend', Icons.receipt_long_outlined, () => onTab(3)),
      ]);
}

class _MetricCard extends StatelessWidget {
  const _MetricCard(this.value, this.label, this.icon);
  final String value;
  final String label;
  final IconData icon;
  @override
  Widget build(BuildContext context) => SectionCard(child: Column(children: [
        Icon(icon, color: ElderColors.blue),
        Text(value, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: ElderColors.blueDark)),
        Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: ElderColors.slate)),
      ]));
}

class _AdminMenu extends StatelessWidget {
  const _AdminMenu(this.title, this.subtitle, this.icon, this.onTap);
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => SectionCard(child: ListTile(
        contentPadding: EdgeInsets.zero, onTap: onTap,
        leading: Icon(icon, color: ElderColors.blue, size: 30),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text(subtitle), trailing: const Icon(Icons.chevron_right),
      ));
}

class AdminUsers extends StatelessWidget {
  const AdminUsers({super.key, required this.store});
  final DemoStore store;

  @override
  Widget build(BuildContext context) => pageList([
        const PageHeading('Kelola Pengguna', subtitle: 'Akun dan hubungan demo'),
        _userCard('Ibu Sari Wijaya', 'Orang Tua', 'Kode: 884-291 · Pasien demo'),
        _userCard('Raka Pratama', 'Anak', store.childLinked ? 'Terhubung ke Ibu Sari' : 'Belum terhubung'),
        _userCard('dr. Hendra Wijaya', 'Dokter', store.doctorLinked ? 'Terhubung ke Ibu Sari' : 'Belum terhubung'),
        const Text('Operasi pengguna dan audit log memerlukan otorisasi admin di backend.',
          style: TextStyle(fontSize: 12, color: ElderColors.slate)),
      ]);

  Widget _userCard(String name, String role, String detail) => SectionCard(child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const CircleAvatar(child: Icon(Icons.person_outline)),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text('$role · $detail'),
      ));
}

class AdminCatalog extends StatelessWidget {
  const AdminCatalog({super.key, required this.store});
  final DemoStore store;

  @override
  Widget build(BuildContext context) => pageList([
        const PageHeading('Katalog Obat', subtitle: 'Kelola informasi obat dan panduan suara demo'),
        FullWidthButton('Tambah Data Obat', icon: Icons.add,
          onPressed: () => _open(context, AdminMedicineForm(store: store))),
        for (final medicine in store.medicines) SectionCard(child: ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const MedicineIcon(),
          title: Text(medicine.name, style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text('${medicine.ingredient} · ${medicine.strength}'),
          onTap: () => _open(context, DrugInfoScreen(store: store, medicine: medicine)),
          trailing: const Icon(Icons.chevron_right),
        )),
        const Text('Informasi baru hanya tersimpan selama sesi demo. Verifikasi konten dan audit trail memerlukan backend.',
          style: TextStyle(fontSize: 12, color: ElderColors.slate)),
      ]);
}

class AdminMedicineForm extends StatefulWidget {
  const AdminMedicineForm({super.key, required this.store});
  final DemoStore store;
  @override
  State<AdminMedicineForm> createState() => _AdminMedicineFormState();
}

class _AdminMedicineFormState extends State<AdminMedicineForm> {
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController();
  final ingredient = TextEditingController();
  final strength = TextEditingController();
  final description = TextEditingController();
  final effects = TextEditingController();
  final source = TextEditingController();

  @override
  void dispose() {
    for (final item in [name, ingredient, strength, description, effects, source]) {
      item.dispose();
    }
    super.dispose();
  }

  Widget _field(TextEditingController controller, String label, {int lines = 1}) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(controller: controller, maxLines: lines,
      decoration: InputDecoration(labelText: label),
      validator: (value) => value == null || value.trim().isEmpty ? '$label wajib diisi' : null),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Tambah Data Obat')),
        body: Form(key: formKey, child: pageList([
          const PageHeading('Data & Suara', subtitle: 'Isi sumber informasi agar konten dapat ditelusuri'),
          SectionCard(child: Column(children: [
            _field(name, 'Nama obat'),
            _field(ingredient, 'Kandungan aktif'),
            _field(strength, 'Kekuatan'),
            _field(description, 'Manfaat & kegunaan', lines: 3),
            _field(effects, 'Efek samping / perhatian', lines: 3),
            _field(source, 'Sumber informasi'),
          ])),
          FullWidthButton('Simpan Data Obat', onPressed: () {
            if (!formKey.currentState!.validate()) return;
            widget.store.addMedicine(Medicine(
              id: 'demo-${DateTime.now().microsecondsSinceEpoch}', name: name.text.trim(),
              ingredient: ingredient.text.trim(), strength: strength.text.trim(),
              description: description.text.trim(), sideEffects: effects.text.trim(),
              source: source.text.trim(),
            ));
            Navigator.pop(context);
          }),
        ])),
      );
}
