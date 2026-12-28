import 'dart:math';
import 'package:treninoo/view/style/app_colors.dart';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:treninoo/view/components/dialog/trenitalia_login.dart';
import 'package:treninoo/view/style/colors/primary.dart';
import 'package:treninoo/view/style/theme.dart';
import 'package:treninoo/view/style/typography.dart';

enum BuyTicketIntroStep { sheet, banner, none }

/// Introduces in-app ticket buying: a sheet the first time buyable solutions
/// show up, then a banner on the next [bannerSearches] searches, until the
/// user closes it or opens the buy page.
class BuyTicketIntro {
  static const bannerSearches = 3;
  static const _seenKey = 'buy_ticket_intro_seen';
  static const _bannerLeftKey = 'buy_ticket_banner_left';

  /// What to show for this search; counts it.
  static Future<BuyTicketIntroStep> next() async {
    final prefs = await SharedPreferences.getInstance();
    if (!(prefs.getBool(_seenKey) ?? false)) {
      await prefs.setBool(_seenKey, true);
      return BuyTicketIntroStep.sheet;
    }
    final left = prefs.getInt(_bannerLeftKey) ?? bannerSearches;
    if (left <= 0) return BuyTicketIntroStep.none;
    await prefs.setInt(_bannerLeftKey, left - 1);
    return BuyTicketIntroStep.banner;
  }

  /// The user found the feature (or dismissed the banner): stop the banner.
  /// Also skips the sheet if they got to buying first.
  static Future<void> done() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_seenKey, true);
    await prefs.setInt(_bannerLeftKey, 0);
  }
}

/// First-time sheet: buy here, same price, it supports Treninoo.
class BuyTicketIntroSheet {
  static Future<void> show(BuildContext context) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(25.0)),
        ),
        builder: (context) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              kPadding * 1.5,
              kPadding * 2,
              kPadding * 1.5,
              kPadding,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const _TicketHeart(),
                SizedBox(height: kPadding * 1.25),
                Semantics(
                  header: true,
                  child: Text(
                    'Compra il biglietto qui e sostieni Treninoo',
                    style: Typo.headlineHeavy,
                    textAlign: TextAlign.center,
                  ),
                ),
                SizedBox(height: kPadding / 2),
                Text(
                  'Ora puoi acquistarlo direttamente nell’app. Costa come su '
                  'Trenitalia, ma per Treninoo fa una grande differenza.',
                  style: Typo.subheaderLight
                      .copyWith(color: context.colors.textMuted),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: kPadding * 1.5),
                SheetButton(
                  title: 'Ho capito',
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
        ),
      );
}

/// A red ticket, slightly tilted, with a heart badge on its corner.
class _TicketHeart extends StatelessWidget {
  const _TicketHeart();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: 132,
        height: 96,
        child: Stack(
          children: [
            Positioned(
              left: 8,
              top: 12,
              child: Transform.rotate(
                angle: -8 * pi / 180,
                child: Container(
                  width: 96,
                  height: 64,
                  decoration: BoxDecoration(
                    color: kPrimaryColor,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.confirmation_number_outlined,
                    color: Colors.white,
                    size: 34,
                  ),
                ),
              ),
            ),
            Positioned(
              right: 4,
              bottom: 0,
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  shape: BoxShape.circle,
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x29000000),
                      blurRadius: 16,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.favorite_rounded,
                  color: context.colors.brandText,
                  size: 26,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Banner above the solutions on the searches after the sheet.
class BuyTicketBanner extends StatelessWidget {
  const BuyTicketBanner({super.key, required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: kPadding / 2),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kRadius),
        side: BorderSide(color: Primary.lighter),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(kPadding * 0.875, 12, 4, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: CircleAvatar(
                radius: 20,
                backgroundColor: context.colors.brandTint,
                child: Icon(
                  Icons.confirmation_number_outlined,
                  color: context.colors.brandText,
                  size: 22,
                ),
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Novità: il biglietto lo compri qui',
                      style: Typo.subheaderHeavy,
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Tocca il prezzo verde. Paghi a Trenitalia, stesso '
                      'prezzo.',
                      style: Typo.bodyLight
                          .copyWith(color: context.colors.textMuted),
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              onPressed: onClose,
              tooltip: 'Chiudi',
              icon: Icon(
                Icons.close_rounded,
                color: context.colors.textMuted,
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small "NUOVO" pill next to the first buyable price while the banner shows.
class NewBadge extends StatelessWidget {
  const NewBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: kPrimaryColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        'NUOVO',
        style: Typo.captionHeavy.copyWith(
          color: Colors.white,
          fontSize: 11,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}
