import 'package:equatable/equatable.dart';
import 'package:treninoo/model/TrainSolution.dart';

class Solution extends Equatable {
  final List<TrainSolution> trains;
  final double? price;
  final bool saleable;
  final String? buyUrl;

  Solution({
    required this.trains,
    required this.price,
    required this.saleable,
    this.buyUrl,
  });

  factory Solution.fromJson(Map<String, dynamic> json) {
    return Solution(
      trains: (json['trains'] as List)
          .map((f) => TrainSolution.fromJson(f))
          .toList(),
      price: json['price'] != null
          ? num.parse("${json['price']}").toDouble()
          : null,
      saleable: json['saleable'] ?? false,
      buyUrl: json['buyUrl'],
    );
  }

  @override
  List<Object?> get props => [trains, price, saleable, buyUrl];
}
