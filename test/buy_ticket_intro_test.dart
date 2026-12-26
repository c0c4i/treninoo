import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:treninoo/view/components/solutions/buy_ticket_intro.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('sheet once, then the banner for 3 searches, then nothing', () async {
    final steps = [for (var i = 0; i < 6; i++) await BuyTicketIntro.next()];
    expect(steps, [
      BuyTicketIntroStep.sheet,
      BuyTicketIntroStep.banner,
      BuyTicketIntroStep.banner,
      BuyTicketIntroStep.banner,
      BuyTicketIntroStep.none,
      BuyTicketIntroStep.none,
    ]);
  });

  test('closing the banner or opening the buy page stops it', () async {
    await BuyTicketIntro.next(); // sheet
    await BuyTicketIntro.next(); // banner
    await BuyTicketIntro.done();
    expect(await BuyTicketIntro.next(), BuyTicketIntroStep.none);
  });

  test('buying before seeing the sheet skips it', () async {
    await BuyTicketIntro.done();
    expect(await BuyTicketIntro.next(), BuyTicketIntroStep.none);
  });
}
