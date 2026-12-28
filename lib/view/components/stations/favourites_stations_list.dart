import 'package:flutter/material.dart';
import 'package:treninoo/view/style/app_colors.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:treninoo/bloc/stations/stations.dart';
import 'package:treninoo/model/SavedStation.dart';
import 'package:treninoo/model/Station.dart';
import 'package:treninoo/view/components/beautiful_card.dart';
import 'package:treninoo/view/components/dialog/remove_favourite_station_dialog.dart';
import 'package:treninoo/view/components/stations/station_card.dart';
import 'package:treninoo/view/style/typography.dart';

class FavouritesStationsList extends StatelessWidget {
  FavouritesStationsList({
    super.key,
    required this.onSelected,
  });

  final Function(Station) onSelected;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<StationsBloc, StationsState>(
      builder: (context, state) {
        if (state is StationsSuccess && state.stations.isNotEmpty) {
          List<SavedStation> favouriteStations =
              state.stations.where((element) => element.isFavourite).toList();

          return Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                Text(
                  "Stazioni preferite",
                  style: Typo.bodyHeavy.copyWith(
                    color: context.colors.textMuted,
                  ),
                ),
                SizedBox(height: 8),
                Flexible(
                  child: BeautifulCard(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: favouriteStations.length,
                      physics: ClampingScrollPhysics(),
                      separatorBuilder: (context, index) =>
                          Divider(thickness: 1, height: 1),
                      itemBuilder: (context, index) {
                        return StationCard(
                          station: favouriteStations[index].station,
                          isFavourite: favouriteStations[index].isFavourite,
                          onPressed: () {
                            onSelected(favouriteStations[index].station);
                          },
                          onLongPress: () async {
                            bool confirm =
                                await RemoveFavouriteStationDialog.show(
                              context,
                              savedStation: favouriteStations[index],
                            );

                            if (!confirm) return;

                            context.read<StationsBloc>().add(
                                  UpdateFavorite(
                                    savedStation: favouriteStations[index],
                                  ),
                                );
                          },
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return SizedBox();
      },
    );
  }
}
