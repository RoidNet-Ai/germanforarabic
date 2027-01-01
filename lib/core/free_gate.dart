import 'dart:math';

import 'billing.dart';

/// Free tier (RoidNet standard): 35% of each section, capped at 100 items per
/// section, whichever limit is reached first. A rewarded ad unlocks 10 more
/// questions or 1 more lesson; Pro unlocks everything.
const double kFreeShare = 0.35;
const int kFreeCap = 100;
const int kRewardQuestions = 10;

/// How many items of one section a free user may open.
int freeLimit(int total, {int bonus = 0}) {
  if (Billing.isPro.value) return total;
  final base = min((total * kFreeShare).ceil(), kFreeCap);
  return min(total, base + bonus);
}

/// True when the section is at least partly locked for a free user.
bool sectionGated(int total, {int bonus = 0}) =>
    !Billing.isPro.value && freeLimit(total, bonus: bonus) < total;
