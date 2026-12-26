import 'dart:core';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:treninoo/bloc/recent_solutions/recent_solutions.dart';
import 'package:treninoo/bloc/solutions/solutions.dart';
import 'package:treninoo/model/SolutionsInfo.dart';
import 'package:treninoo/utils/analytics.dart';
import 'package:treninoo/view/components/appbar.dart';
import 'package:treninoo/view/components/solutions/buy_ticket_intro.dart';
import 'package:treninoo/view/components/solutions/solutions_header.dart';
import 'package:treninoo/view/components/solutions/solutions_list.dart';
import 'package:treninoo/view/components/train_exist/train_handler.dart';
import 'package:treninoo/view/style/theme.dart';

class SolutionsResultPage extends StatefulWidget {
  final SolutionsInfo solutionsInfo;

  SolutionsResultPage({Key? key, required this.solutionsInfo})
      : super(key: key);

  @override
  _SolutionsResultPageState createState() => _SolutionsResultPageState();
}

class _SolutionsResultPageState extends State<SolutionsResultPage> {
  @override
  void initState() {
    super.initState();
    context
        .read<SolutionsBloc>()
        .add(SolutionsRequest(solutionsInfo: widget.solutionsInfo));
    context
        .read<RecentSolutionsBloc>()
        .add(AddRecentSolution(solutionsInfo: widget.solutionsInfo));
  }

  SolutionsSuccess? solutionsSuccess;

  // Checked once per search, on the first results with something to buy.
  bool _introChecked = false;
  bool _showBuyBanner = false;

  Future<void> _introduceBuying(SolutionsSuccess state) async {
    if (_introChecked) return;
    if (!state.solutions.solutions.any((s) => s.saleable && s.buyUrl != null)) {
      return;
    }
    _introChecked = true;
    final step = await BuyTicketIntro.next();
    if (!mounted) return;
    switch (step) {
      case BuyTicketIntroStep.sheet:
        logEvent('buy_intro_sheet');
        BuyTicketIntroSheet.show(context);
      case BuyTicketIntroStep.banner:
        logEvent('buy_intro_banner');
        setState(() => _showBuyBanner = true);
      case BuyTicketIntroStep.none:
        break;
    }
  }

  void _closeBuyBanner() {
    logEvent('buy_intro_banner_closed');
    setState(() => _showBuyBanner = false);
    BuyTicketIntro.done();
  }

  @override
  Widget build(BuildContext context) {
    return HandleExistBloc(
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: kPadding),
                child: BeautifulAppBar(
                  title: "Soluzioni",
                ),
              ),
              SizedBox(height: kPadding),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: kPadding),
                child: SolutionsDetails(
                  solutionsInfo: solutionsSuccess != null
                      ? solutionsSuccess!.solutionsInfo
                      : widget.solutionsInfo,
                ),
              ),
              SizedBox(height: 8),
              Expanded(
                child: BlocConsumer<SolutionsBloc, SolutionsState>(
                  listener: (context, state) {
                    if (state is SolutionsSuccess) {
                      setState(() {
                        solutionsSuccess = state;
                      });
                      _introduceBuying(state);
                    }
                  },
                  builder: (context, state) {
                    if (solutionsSuccess != null) {
                      return SolutionsList(
                        solutions: solutionsSuccess!.solutions,
                        trainInfos: solutionsSuccess!.trainInfos,
                        header: _showBuyBanner
                            ? BuyTicketBanner(onClose: _closeBuyBanner)
                            : null,
                        badgeFirstBuyable: _showBuyBanner,
                        onLoadPreviousSolutions: () async {
                          context.read<SolutionsBloc>().add(
                                SolutionsRequest(
                                  solutionsInfo: solutionsSuccess!.solutionsInfo
                                      .previousPage(),
                                ),
                              );

                          await context.read<SolutionsBloc>().stream.firstWhere(
                                (e) => e is! SolutionsLoading,
                                orElse: () => SolutionsInitial(),
                              );
                        },
                        onLoadNextSolutions: () async {
                          context.read<SolutionsBloc>().add(
                                SolutionsRequest(
                                  solutionsInfo: solutionsSuccess!.solutionsInfo
                                      .nextPage(),
                                ),
                              );

                          await context.read<SolutionsBloc>().stream.firstWhere(
                                (e) => e is! SolutionsLoading,
                                orElse: () => SolutionsInitial(),
                              );
                        },
                      );
                    }

                    if (state is SolutionsLoading)
                      return Container(
                        height: MediaQuery.of(context).size.height * 0.7,
                        child: Center(
                          child: CircularProgressIndicator(),
                        ),
                      );
                    return const SizedBox();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
