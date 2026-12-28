import 'package:flutter/material.dart';
import 'package:treninoo/view/style/app_colors.dart';
import 'package:treninoo/view/style/theme.dart';

class BeautifulBackButton extends StatelessWidget {
  const BeautifulBackButton({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 60,
      height: 60,
      child: Semantics(
        label: "Indietro",
        excludeSemantics: true,
        button: true,
        child: TextButton(
          onPressed: () => Navigator.pop(context),
          child: Center(
            child: Icon(
              Icons.arrow_back_ios_rounded,
              color: context.colors.brandText,
            ),
          ),
          style: TextButton.styleFrom(
            backgroundColor: context.colors.brandTint,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(kRadius),
            ),
          ),
        ),
      ),
    );
  }
}
