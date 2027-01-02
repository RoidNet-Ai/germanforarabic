import 'package:material_ui/material_ui.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/calc.dart';
import '../core/config.dart';
import '../core/config/app_config.dart';
import '../core/store.dart';
import '../core/strings.dart';
import '../core/widgets/roidnet_settings_section.dart';

class SettingsTab extends StatefulWidget {
  const SettingsTab({
    super.key,
    required this.store,
    required this.s,
    required this.onChanged,
  });
  final Store store;
  final S s;
  final VoidCallback onChanged;
  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  late final ctrls = {
    for (final d in AppValues.settings)
      d.key: TextEditingController(
        text: fmt(widget.store.d(d.key, d.def), d.dec),
      ),
  };
  String version = '';

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((info) {
      if (mounted) setState(() => version = info.version);
    }).catchError((_) {});
  }

  @override
  void dispose() {
    for (final c in ctrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  S get s => widget.s;

  Future<void> _open(String url) =>
      launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  Future<void> _rate() async {
    final review = InAppReview.instance;
    if (await review.isAvailable()) {
      await review.requestReview();
    } else {
      await _open(AppConfig.playStoreUrl);
    }
  }

  Future<void> _share() async {
    final box = context.findRenderObject() as RenderBox?;
    await SharePlus.instance.share(
      ShareParams(
        text: '${s.t('share_text')}\n${AppConfig.playStoreUrl}',
        sharePositionOrigin: box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final store = widget.store;
    final isAr = s.rtl;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(s.t('language'), style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final l in kLocales)
              ChoiceChip(
                label: Text(localeNames[l]!),
                selected: store.locale == l,
                onSelected: (_) async {
                  await store.setLocale(l);
                  widget.onChanged();
                },
              ),
          ],
        ),
        const Divider(height: 32),
        for (final d in AppValues.settings)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TextField(
              controller: ctrls[d.key],
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: s.t(d.label),
                border: const OutlineInputBorder(),
              ),
              onChanged: (t) async {
                final v = num_(t);
                if (v != null && v >= d.min && v <= d.max) {
                  await store.setD(d.key, v);
                  widget.onChanged();
                }
              },
            ),
          ),
        Text(s.t('defaults_note'), style: theme.textTheme.bodySmall),
        const Divider(height: 32),
        ListTile(
          leading: const Icon(Icons.star_rate_rounded),
          title: Text(s.t('settings_rate')),
          onTap: _rate,
        ),
        ListTile(
          leading: const Icon(Icons.share),
          title: Text(s.t('settings_share')),
          onTap: _share,
        ),
        if (isAr)
          ListTile(
            leading: const Icon(Icons.chat),
            title: Text(s.t('settings_whatsapp')),
            onTap: () => _open(AppConfig.getWhatsappUrl('ar')),
          )
        else
          ListTile(
            leading: const Icon(Icons.email_outlined),
            title: Text(s.t('settings_email')),
            subtitle: const Text(AppConfig.supportEmail),
            onTap: () => _open('mailto:${AppConfig.supportEmail}'),
          ),
        const Divider(height: 32),
        Text(s.t('privacy'), style: theme.textTheme.titleMedium),
        const SizedBox(height: 6),
        Text(s.t('privacy_note')),
        const SizedBox(height: 8),
        const RoidnetSettingsSection(
          skip: {'rate', 'share', 'privacy', 'terms'},
        ),
        const Divider(height: 32),
        Text(s.t('disclaimer')),
        if (s.code == 'ar') ...[
          const SizedBox(height: 6),
          Text(s.t('ar_note'), style: theme.textTheme.bodySmall),
        ],
        const SizedBox(height: 16),
        if (version.isNotEmpty)
          Text(
            '${s.t('settings_version')} $version',
            style: theme.textTheme.bodySmall,
          ),
      ],
    );
  }
}
