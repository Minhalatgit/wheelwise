import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/features/home/domain/entities/oil_change_due.dart';

void main() {
  test('progress is the driven share of the interval, kept in 0..1', () {
    double progress(int kmLeft, [int interval = 1000]) =>
        OilChangeDue(kmLeft: kmLeft, intervalKm: interval).progress;

    expect(progress(250), 0.75);
    expect(progress(-100), 1);
    expect(progress(1200), 0);
    expect(progress(10, 0), 1);
  });
}
