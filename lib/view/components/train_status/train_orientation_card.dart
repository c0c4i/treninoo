import 'package:flutter/material.dart';
import 'package:treninoo/view/style/app_colors.dart';
import 'package:treninoo/view/style/theme.dart';
import 'package:treninoo/view/style/typography.dart';

class TrainOrientationCard extends StatelessWidget {
  const TrainOrientationCard({super.key, required this.orientation});

  final String orientation;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: kPadding / 2,
        vertical: kPadding / 2,
      ),
      margin: EdgeInsets.only(bottom: kPadding),
      decoration: BoxDecoration(
        color: context.colors.accentTint,
        borderRadius: BorderRadius.circular(kRadius / 1.5),
        // border: Border.all(color: Accent.lighter),
      ),
      child: Row(
        children: [
          Icon(
            Icons.north_east_rounded,
            color: context.colors.accent,
            size: 22,
          ),
          SizedBox(width: kPadding / 2),
          Expanded(
            child: Text(
              orientation,
              style: Typo.subheaderLight.copyWith(
                color: context.colors.accent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
