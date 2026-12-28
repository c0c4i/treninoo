import 'package:flutter/cupertino.dart';
import 'package:treninoo/view/style/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:treninoo/view/style/theme.dart';
import 'package:treninoo/view/style/typography.dart';

class MenuButtonSwitch extends StatelessWidget {
  const MenuButtonSwitch({
    Key? key,
    required this.title,
    required this.description,
    required this.value,
    required this.onChanged,
    this.padding = const EdgeInsets.all(kPadding),
  }) : super(key: key);

  final String title;
  final String description;
  final bool value;
  final void Function(bool) onChanged;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16), // if you need this
        side: BorderSide(
          color: context.colors.outlineSoft,
          width: 1,
        ),
      ),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: padding,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Typo.subheaderHeavy,
                  ),
                  Text(
                    description,
                    style: Typo.bodyLight.copyWith(
                      color: context.colors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            CupertinoSwitch(
              value: value,
              onChanged: onChanged,
              activeTrackColor: kPrimaryColor,
            ),
          ],
        ),
      ),
    );
  }
}
