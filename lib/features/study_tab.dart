import 'package:material_ui/material_ui.dart';

import '../core/ads/ad_flow.dart';
import '../core/ads/inline_ad_card.dart';
import '../core/billing.dart';
import '../core/data.dart';
import '../core/free_gate.dart';
import '../core/store.dart';
import '../core/strings.dart';
import '../ui/paywall.dart';

class StudyTab extends StatefulWidget {
  const StudyTab({super.key, required this.store, required this.s});
  final Store store;
  final S s;
  @override
  State<StudyTab> createState() => _StudyTabState();
}

class _StudyTabState extends State<StudyTab> {
  int section = 0; // 0 sounds, 1 lessons, 2 dialogues, 3 words
  String? topic;
  S get s => widget.s;
  bool get ar => s.rtl;
  Pack get pack =>
      packs[widget.store.d('pack', 0).toInt().clamp(0, packs.length - 1)];

  Widget exTile(ThemeData theme, List<String> e) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          e[0],
          style: theme.textTheme.titleMedium,
          textDirection: TextDirection.ltr,
        ),
        Text(ar ? e[1] : e[2], style: theme.textTheme.bodyMedium),
      ],
    ),
  );

  Widget lockedCard(ThemeData theme, String label) => Card(
    child: ListTile(
      leading: const Icon(Icons.lock_outline),
      title: Text(label),
      trailing: const Icon(Icons.lock),
      onTap: () => showPaywall(context, s: s),
    ),
  );

  Future<void> _rewardLesson() async {
    final earned = await AdFlow.rewarded();
    if (!mounted) return;
    if (earned) {
      await Billing.addBonusLesson();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.t('rewardEarned'))),
        );
        setState(() {});
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.t('rewardFailed'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = pack;
    return ListenableBuilder(
      listenable: Billing.isPro,
      builder: (context, _) {
        final children = <Widget>[
          if (packs.length > 1)
            Wrap(
              spacing: 8,
              children: [
                for (var i = 0; i < packs.length; i++)
                  ChoiceChip(
                    label: Text(ar ? packs[i].nameAr : packs[i].nameEn),
                    selected: packs[i].id == p.id,
                    onSelected: (_) async {
                      await widget.store.setD('pack', i.toDouble());
                      setState(() {});
                    },
                  ),
              ],
            ),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (var i = 0; i < 4; i++)
                ChoiceChip(
                  label: Text(s.t('sec$i')),
                  selected: section == i,
                  onSelected: (_) => setState(() => section = i),
                ),
            ],
          ),
          const SizedBox(height: 8),
        ];
        if (section == 0) {
          children.add(
            Text(s.t('sounds_intro'), style: theme.textTheme.bodyMedium),
          );
          for (final l in p.letters) {
            children.add(
              Card(
                child: l.lo.isEmpty
                    ? ListTile(
                        title: Text(
                          ar && l.up.contains('|')
                              ? l.up.split('|')[1]
                              : l.up.split('|')[0],
                          style: theme.textTheme.titleMedium,
                        ),
                        subtitle: Text(
                          '${ar ? l.ar : l.en}\n${l.ex} · ${ar ? l.exAr : l.exEn}',
                        ),
                        isThreeLine: true,
                      )
                    : ListTile(
                        leading: Text(
                          '${l.up}${l.lo}',
                          style: theme.textTheme.headlineSmall,
                          textDirection: TextDirection.ltr,
                        ),
                        title: Text(ar ? l.ar : l.en),
                        subtitle: Text(
                          '${l.ex} · ${ar ? l.exAr : l.exEn}',
                          textDirection: TextDirection.ltr,
                        ),
                        isThreeLine: true,
                      ),
              ),
            );
          }
        } else if (section == 1) {
          final allowed = freeLimit(
            p.lessons.length,
            bonus: Billing.bonusLessons,
          );
          for (var i = 0; i < p.lessons.length; i++) {
            final l = p.lessons[i];
            if (i >= allowed) {
              children.add(
                lockedCard(theme, '${i + 1}. ${ar ? l.titleAr : l.titleEn}'),
              );
              continue;
            }
            children.add(
              Card(
                child: ExpansionTile(
                  title: Text('${i + 1}. ${ar ? l.titleAr : l.titleEn}'),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final t in (ar ? l.ar : l.en))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(t),
                      ),
                    const Divider(),
                    for (final e in l.ex) exTile(theme, e),
                  ],
                ),
              ),
            );
          }
          if (allowed < p.lessons.length) {
            children.add(
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        s.f('freeCounter', {
                          'n': '$allowed',
                          't': '${p.lessons.length}',
                        }),
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: _rewardLesson,
                        child: Text(s.t('watchAdLesson')),
                      ),
                      const SizedBox(height: 6),
                      FilledButton(
                        onPressed: () => showPaywall(context, s: s),
                        child: Text(s.t('unlockAll')),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
        } else if (section == 2) {
          final allowed = freeLimit(p.dialogues.length);
          for (var i = 0; i < p.dialogues.length; i++) {
            final d = p.dialogues[i];
            if (i >= allowed) {
              children.add(lockedCard(theme, ar ? d.titleAr : d.titleEn));
              continue;
            }
            children.add(
              Card(
                child: ExpansionTile(
                  title: Text(ar ? d.titleAr : d.titleEn),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [for (final e in d.lines) exTile(theme, e)],
                ),
              ),
            );
          }
        } else {
          final topics = <String>[];
          for (final w in p.words) {
            if (!topics.contains(w.topic)) topics.add(w.topic);
          }
          children.add(
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                ChoiceChip(
                  label: Text(s.t('all')),
                  selected: topic == null,
                  onSelected: (_) => setState(() => topic = null),
                ),
                for (final t in topics)
                  ChoiceChip(
                    label: Text(s.t('tp_$t')),
                    selected: topic == t,
                    onSelected: (_) => setState(() => topic = t),
                  ),
              ],
            ),
          );
          final list = [
            for (final w in p.words)
              if (topic == null || w.topic == topic) w,
          ];
          final allowed = freeLimit(list.length);
          children.add(
            Text(
              s.f('n_words', {'n': '${list.length}'}),
              style: theme.textTheme.bodySmall,
            ),
          );
          for (var i = 0; i < list.length; i++) {
            final w = list[i];
            if (i >= allowed) break;
            children.add(
              Card(
                child: ListTile(
                  title: Text(w.t, textDirection: TextDirection.ltr),
                  subtitle: Text(ar ? w.ar : w.en),
                  trailing: Text(
                    ar ? w.en : w.ar,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ),
            );
          }
          if (allowed < list.length) {
            children.add(
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        s.f('freeCounter', {
                          'n': '$allowed',
                          't': '${list.length}',
                        }),
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 8),
                      FilledButton(
                        onPressed: () => showPaywall(context, s: s),
                        child: Text(s.t('unlockAll')),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
          children.add(const SizedBox(height: 8));
          children.add(InlineAdCard(s: s));
        }
        children.add(const SizedBox(height: 8));
        children.add(Text(s.t('own_note'), style: theme.textTheme.bodySmall));
        return ListView(padding: const EdgeInsets.all(16), children: children);
      },
    );
  }
}
