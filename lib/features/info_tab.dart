import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/config/app_config.dart';
import '../core/strings.dart';

const infoCount = 4;

class InfoTab extends StatelessWidget {
  const InfoTab({super.key, required this.s});
  final S s;

  Future<void> _open(String url) => launchUrl(
    Uri.parse(url),
    mode: LaunchMode.externalApplication,
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(s.t('info_title'), style: theme.textTheme.titleLarge),
        const SizedBox(height: 12),
        for (var i = 1; i <= infoCount; i++)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.t('i${i}_t'), style: theme.textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Text(s.t('i${i}_b')),
                  if (i == 4) ...[
                    const SizedBox(height: 8),
                    for (final e in [
                      (s.t('src_goethe'), AppConfig.goetheUrl),
                      (s.t('src_telc'), AppConfig.telcUrl),
                      (s.t('src_dw'), AppConfig.dwLearnUrl),
                    ])
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          onPressed: () => _open(e.$2),
                          icon: const Icon(Icons.open_in_new, size: 18),
                          label: Text(e.$1),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        const SizedBox(height: 8),
        Text(s.t('own_note'), style: theme.textTheme.bodySmall),
      ],
    );
  }
}
