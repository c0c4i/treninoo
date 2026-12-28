import 'package:flutter/material.dart';
import 'package:treninoo/view/style/app_colors.dart';
import 'package:treninoo/view/style/typography.dart';

class NotDepartedChip extends StatelessWidget {
  const NotDepartedChip({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 8,
          vertical: 2,
        ),
        decoration: BoxDecoration(
          color: context.colors.chip,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          'Non partito',
          style: Typo.captionLight.copyWith(
            color: context.colors.onChip,
          ),
        ),
      ),
    );
  }
}
