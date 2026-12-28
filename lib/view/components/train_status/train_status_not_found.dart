import 'package:flutter/material.dart';
import 'package:treninoo/bloc/train_status/trainstatus.dart';
import 'package:treninoo/view/components/buttons/action_button.dart';
import 'package:treninoo/view/style/app_colors.dart';
import 'package:treninoo/view/style/theme.dart';
import 'package:treninoo/view/style/typography.dart';

/// Full page shown when there is no status to show, not even an old one.
class TrainStatusNotFound extends StatelessWidget {
  final TrainStatusFailure failure;
  final VoidCallback onRetry;

  const TrainStatusNotFound({
    Key? key,
    required this.failure,
    required this.onRetry,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final dark = AppTheme.isDarkMode(context) ? '_dark' : '';
    final (image, title, description) = switch (failure) {
      TrainStatusFailure.notFound => (
          'assets/train_not_found$dark.png',
          "Treno non trovato",
          "Lo stato di questo treno non è ancora disponibile",
        ),
      TrainStatusFailure.offline => (
          'assets/train_offline$dark.png',
          "Connessione assente",
          "Controlla la connessione a internet e riprova",
        ),
      TrainStatusFailure.server => (
          'assets/train_error$dark.png',
          "Aggiornamento non riuscito",
          "C'è un problema con il servizio, riprova tra poco",
        ),
    };

    return Container(
      height: MediaQuery.of(context).size.height - 300,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Image(
            image: AssetImage(image),
            height: 140,
          ),
          SizedBox(height: 32),
          Text(
            title,
            style: Typo.headlineHeavy,
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 8),
          SizedBox(
            width: 200,
            child: Text(
              description,
              style:
                  Typo.subheaderLight.copyWith(color: context.colors.textMuted),
              textAlign: TextAlign.center,
            ),
          ),
          SizedBox(height: 32),
          ActionButton(
            title: "Riprova",
            width: 160,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}
