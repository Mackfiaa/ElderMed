import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../data/providers/repository_providers.dart';
import '../../../../domain/enums/clinical_enums.dart';
import '../../../../domain/models/patient_link.dart';
import '../../../../domain/enums/user_role.dart';

final patientLinksProvider = FutureProvider.autoDispose
    .family<List<PatientLink>, String>(
      (ref, id) => ref.watch(patientLinkRepositoryProvider).getLinksForUser(id),
    );

class LinkConsentPanel extends ConsumerWidget {
  const LinkConsentPanel({super.key, required this.patientId});
  final String patientId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = patientLinksProvider(patientId);
    Future<void> decide(
      PatientLink link,
      ConsentStatus status, {
      bool? scan,
      bool? schedules,
    }) async {
      try {
        await ref
            .read(patientLinkRepositoryProvider)
            .updateConsentStatus(
              linkId: link.id,
              status: status,
              canScan: scan,
              canManageSchedules: schedules,
            );
        if (context.mounted) ref.invalidate(provider);
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(e.toString())));
        }
      }
    }

    return ref
        .watch(provider)
        .when(
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => TextButton(
            onPressed: () => ref.invalidate(provider),
            child: const Text('Muat ulang permintaan tautan'),
          ),
          data: (links) => Column(
            children: [
              for (final link in links.where(
                (l) => l.isActive || l.consentStatus == ConsentStatus.pending,
              ))
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        title: Text(link.linkedUserName ?? link.relation),
                        subtitle: Text(
                          '${link.linkedRole.label} · ${link.consentStatus.label}',
                        ),
                      ),
                      if (!link.isActive)
                        Wrap(
                          children: [
                            TextButton(
                              onPressed: () =>
                                  decide(link, ConsentStatus.active),
                              child: const Text('Setujui tautan'),
                            ),
                            TextButton(
                              onPressed: () =>
                                  decide(link, ConsentStatus.rejected),
                              child: const Text('Tolak'),
                            ),
                          ],
                        )
                      else ...[
                        if (link.linkedRole == UserRole.anak) ...[
                          SwitchListTile(
                            title: const Text('Izinkan scan obat'),
                            value: link.canScan,
                            onChanged: (v) =>
                                decide(link, ConsentStatus.active, scan: v),
                          ),
                          SwitchListTile(
                            title: const Text(
                              'Izinkan mengelola jadwal mandiri',
                            ),
                            value: link.canManageSchedules,
                            onChanged: (v) => decide(
                              link,
                              ConsentStatus.active,
                              schedules: v,
                            ),
                          ),
                        ],
                        TextButton(
                          onPressed: () => decide(link, ConsentStatus.revoked),
                          child: const Text('Cabut tautan'),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        );
  }
}
