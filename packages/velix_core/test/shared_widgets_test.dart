// Shared widgets: the orange button never overflows a long label; the countdown ticks down and
// tells the screen once when the deadline passes.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:velix_core/velix_core.dart';

void main() {
  testWidgets('PartnerOrangeButton shrinks a long label on a narrow screen instead of overflowing', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(width: 280, child: PartnerOrangeButton(text: 'Confirm & Hand Over Vehicle To The Customer')),
        ),
      ),
    ));
    expect(tester.takeException(), isNull);
    expect(find.text('Confirm & Hand Over Vehicle To The Customer'), findsOneWidget);
  });

  Widget countdown(DateTime until, void Function() onDone) => MaterialApp(
        home: Countdown(
          until: until,
          onDone: onDone,
          builder: (left) => Text(left == null ? 'none' : '${left.inMinutes}m', textDirection: TextDirection.ltr),
        ),
      );

  testWidgets('Countdown shows the time left before the deadline, without calling onDone', (tester) async {
    var done = 0;
    await tester.pumpWidget(countdown(DateTime.now().add(const Duration(minutes: 10, seconds: 30)), () => done++));
    expect(find.text('10m'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(done, 0);
  });

  testWidgets('Countdown at a passed deadline shows zero and calls onDone exactly once', (tester) async {
    var done = 0;
    await tester.pumpWidget(countdown(DateTime.now().subtract(const Duration(seconds: 5)), () => done++));
    await tester.pump();
    expect(find.text('0m'), findsOneWidget);
    expect(done, 1);
    await tester.pump(const Duration(seconds: 3)); // keeps ticking, never fires again
    expect(done, 1);
  });

  test('formatDuration reads naturally', () {
    expect(formatDuration(const Duration(hours: 1, minutes: 52)), '1h 52m');
    expect(formatDuration(const Duration(minutes: 14, seconds: 30)), '14 min');
    expect(formatDuration(const Duration(seconds: 40)), 'less than a minute');
  });
}
