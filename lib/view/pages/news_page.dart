import 'package:flutter/material.dart';
import 'package:treninoo/view/style/app_colors.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:treninoo/bloc/news/news_bloc.dart';
import 'package:treninoo/repository/train.dart';
import 'package:treninoo/view/components/appbar.dart';
import 'package:treninoo/view/components/news_card.dart';
import 'package:treninoo/view/components/strike_card.dart';
import 'package:treninoo/view/components/train_exist/train_handler.dart';
import 'package:treninoo/view/style/theme.dart';
import 'package:treninoo/view/style/typography.dart';

class NewsPage extends StatefulWidget {
  const NewsPage({Key? key}) : super(key: key);

  static Route route() {
    return MaterialPageRoute<void>(
      builder: (_) => BlocProvider(
        create: (context) => NewsBloc(
          context.read<TrainRepository>(),
        ),
        child: const NewsPage(),
      ),
    );
  }

  @override
  _NewsPageState createState() => _NewsPageState();
}

class _NewsPageState extends State<NewsPage>
    with SingleTickerProviderStateMixin {
  _NewsPageState() : super();

  late TabController _tabController;

  @override
  void initState() {
    context.read<NewsBloc>().add(FetchNews());
    _tabController = TabController(length: 3, vsync: this);

    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return HandleExistBloc(
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: kPadding),
            child: Column(
              children: <Widget>[
                BeautifulAppBar(
                  title: "Notizie",
                ),
                SizedBox(height: kPadding * 2),
                TabBar(
                  controller: _tabController,
                  indicator: BoxDecoration(
                    borderRadius: BorderRadius.circular(kRadius),
                    color: context.colors.brandTint,
                  ),
                  // indicatorPadding: EdgeInsets.all(16),
                  overlayColor: WidgetStateProperty.all(Colors.transparent),
                  labelColor: context.colors.brandText,
                  unselectedLabelColor: Theme.of(context).colorScheme.onSurface,
                  tabs: [
                    Tab(
                      child: Text(
                        "Notizie Infomobilità",
                        style: Typo.bodyHeavy,
                      ),
                    ),
                    Tab(
                      child: Text(
                        "Modifiche Programmate",
                        style: Typo.bodyHeavy,
                      ),
                    ),
                    Tab(
                      child: Text(
                        "Scioperi",
                        style: Typo.bodyHeavy,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: kPadding),
                Expanded(
                  child: BlocBuilder<NewsBloc, NewsState>(
                    builder: (context, state) {
                      if (state is NewsLoaded) {
                        return TabBarView(
                          controller: _tabController,
                          children: [
                            RefreshIndicator(
                              onRefresh: () async {
                                context.read<NewsBloc>().add(FetchNews());
                              },
                              child: ListView.builder(
                                itemCount: state.news.newsInfomobilita.length,
                                itemBuilder: (context, index) {
                                  return NewsCard(
                                    news: state.news.newsInfomobilita[index],
                                  );
                                },
                              ),
                            ),
                            RefreshIndicator(
                              onRefresh: () async {
                                context.read<NewsBloc>().add(FetchNews());
                              },
                              child: ListView.builder(
                                itemCount:
                                    state.news.newsModificheProgrammate.length,
                                itemBuilder: (context, index) {
                                  return NewsCard(
                                    news: state
                                        .news.newsModificheProgrammate[index],
                                  );
                                },
                              ),
                            ),
                            RefreshIndicator(
                              onRefresh: () async {
                                context.read<NewsBloc>().add(FetchNews());
                              },
                              child: state.news.strikes.isNotEmpty
                                  ? ListView.builder(
                                      itemCount: state.news.strikes.length,
                                      itemBuilder: (context, index) {
                                        return StrikeCard(
                                          strike: state.news.strikes[index],
                                        );
                                      },
                                    )
                                  : Center(
                                      child: Text(
                                        'Nessuno sciopero previsto',
                                      ),
                                    ),
                            ),
                          ],
                        );
                      }

                      if (state is NewsLoading)
                        return Container(
                          height: MediaQuery.of(context).size.height * 0.7,
                          child: Center(
                            child: CircularProgressIndicator(),
                          ),
                        );

                      if (state is NewsError) {
                        return Center(
                          child: TextButton(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.refresh),
                                SizedBox(width: 8),
                                Text(
                                  'Riprova',
                                  style: Typo.bodyHeavy,
                                ),
                                SizedBox(width: 8),
                              ],
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: context.colors.brandText,
                              backgroundColor: context.colors.brandTint,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(kRadius),
                              ),
                            ),
                            onPressed: () {
                              context.read<NewsBloc>().add(FetchNews());
                            },
                          ),
                        );
                        // return Center(
                        //   child: Text('Error'),
                        // );
                      }

                      return Container();
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
