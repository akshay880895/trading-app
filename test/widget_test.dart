import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/app/dependencies.dart';
import 'package:trading_app/app/trading_app.dart';

void main() {
  testWidgets('app opens on the default watchlist', (tester) async {
    final deps = AppDependencies.inMemory();
    addTearDown(deps.feed.dispose);
    await tester.pumpWidget(TradingApp(dependencies: deps));
    expect(find.text('My Watchlist'), findsOneWidget);
    expect(find.text('RELIANCE'), findsOneWidget);
  });
}
