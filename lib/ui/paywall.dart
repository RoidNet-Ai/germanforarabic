import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/billing.dart';
import '../core/config/app_config.dart';
import '../core/iap_config.dart';
import '../core/strings.dart';

/// The first wall, then the real discount, then home.
///
/// Closing the paywall the first time is not a dead end: the discount offer
/// opens straight away with its own products and the prices the store returns.
/// Closing the discount takes the person back to the home tab. Neither screen
/// invents a price: when the store has nothing, both say so.
Future<void> showPaywall(BuildContext context, {required S s}) async {
  final bought = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => PaywallSheet(s: s),
  );
  if (bought == true) return;
  final prefs = await SharedPreferences.getInstance();
  final seen = prefs.getBool(_discountSeenKey) ?? false;
  if (seen) return;
  await prefs.setBool(_discountSeenKey, true);
  if (!context.mounted) return;
  await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => DiscountSheet(s: s),
  );
}

const String _discountSeenKey = 'discount_seen';

class _SheetShell extends StatelessWidget {
  const _SheetShell({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.92,
        ),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check_circle, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: theme.textTheme.bodyLarge)),
        ],
      ),
    );
  }
}

class PaywallSheet extends StatefulWidget {
  const PaywallSheet({super.key, required this.s});
  final S s;

  @override
  State<PaywallSheet> createState() => _PaywallSheetState();
}

class _PaywallSheetState extends State<PaywallSheet> {
  List<Package> _packages = const [];
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final packages = await Billing.packages();
    if (!mounted) return;
    setState(() {
      _packages = packages;
      _loading = false;
    });
  }

  Future<void> _buy(Package package) async {
    setState(() => _busy = true);
    final ok = await Billing.purchase(package);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.s.t('proThanks'))),
      );
    }
  }

  Future<void> _restore() async {
    setState(() => _busy = true);
    final ok = await Billing.restore();
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final theme = Theme.of(context);
    return _SheetShell(
      children: [
        Text(s.t('proTitle'), style: theme.textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(s.t('proBody'), style: theme.textTheme.bodyLarge),
        const SizedBox(height: 12),
        _Benefit(text: s.t('proBenefit1')),
        _Benefit(text: s.t('proBenefit2')),
        _Benefit(text: s.t('proBenefit3')),
        _Benefit(text: s.t('proBenefit4')),
        const SizedBox(height: 16),
        if (_loading)
          const Center(child: CircularProgressIndicator())
        else if (_packages.isEmpty) ...[
          Text(
            s.t('proUnavailable'),
            style: theme.textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          for (final id in IapConfig.productIds)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                '${IapConfig.intendedPrices[id] ?? id} · ${s.t('pricePending')}',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
            ),
        ] else
          for (final package in _packages)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: FilledButton(
                onPressed: _busy ? null : () => _buy(package),
                child: Text(
                  '${package.storeProduct.title} · ${package.storeProduct.priceString}',
                ),
              ),
            ),
        TextButton(
          onPressed: _busy ? null : _restore,
          child: Text(s.t('proRestore')),
        ),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            TextButton(
              onPressed: () => launchUrl(
                Uri.parse(AppConfig.termsOfUseUrl),
                mode: LaunchMode.externalApplication,
              ),
              child: Text(s.t('settings_terms')),
            ),
            TextButton(
              onPressed: () => launchUrl(
                Uri.parse(AppConfig.privacyPolicyUrl),
                mode: LaunchMode.externalApplication,
              ),
              child: Text(s.t('settings_privacy')),
            ),
          ],
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(s.t('notNow')),
        ),
      ],
    );
  }
}

/// The discount that follows the first paywall. Its products come from the
/// welcome offering, so the price on the button is the store's price for the
/// product the person will actually buy.
class DiscountSheet extends StatefulWidget {
  const DiscountSheet({super.key, required this.s});
  final S s;

  @override
  State<DiscountSheet> createState() => _DiscountSheetState();
}

class _DiscountSheetState extends State<DiscountSheet> {
  List<Package> _packages = const [];
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final packages = await Billing.packagesFor(IapConfig.discountOfferingId);
    if (!mounted) return;
    setState(() {
      _packages = packages;
      _loading = false;
    });
  }

  Future<void> _buy(Package package) async {
    setState(() => _busy = true);
    final ok = await Billing.purchase(package);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final theme = Theme.of(context);
    return _SheetShell(
      children: [
        Text(s.t('discountTitle'), style: theme.textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(s.t('discountBody'), style: theme.textTheme.bodyLarge),
        const SizedBox(height: 16),
        if (_loading)
          const Center(child: CircularProgressIndicator())
        else if (_packages.isEmpty) ...[
          Text(
            s.t('proUnavailable'),
            style: theme.textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          for (final id in [IapConfig.yearlyDiscount, IapConfig.lifetimeDiscount])
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                '${IapConfig.intendedPrices[id] ?? id} · ${s.t('pricePending')}',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
            ),
        ] else
          for (final package in _packages)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: FilledButton(
                onPressed: _busy ? null : () => _buy(package),
                child: Text(
                  '${package.storeProduct.title} · ${package.storeProduct.priceString}',
                ),
              ),
            ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(s.t('notNow')),
        ),
      ],
    );
  }
}
