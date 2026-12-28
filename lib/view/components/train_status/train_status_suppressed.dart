import 'package:flutter/material.dart';
import 'package:treninoo/view/style/app_colors.dart';
import 'package:treninoo/view/style/theme.dart';
import 'package:treninoo/view/style/typography.dart';

class TrainStatusSuppressed extends StatelessWidget {
  const TrainStatusSuppressed({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(kPadding / 2),
      margin: EdgeInsets.only(bottom: kPadding),
      decoration: BoxDecoration(
        color: context.colors.errorTint,
        borderRadius: BorderRadius.circular(kRadius / 1.5),
      ),
      child: Row(
        children: [
          Icon(
            Icons.warning_amber_rounded,
            color: context.colors.error,
          ),
          SizedBox(width: kPadding / 2),
          Expanded(
            child: Text(
              'Il treno è stato soppresso',
              style: Typo.bodyLight.copyWith(
                color: context.colors.error,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
