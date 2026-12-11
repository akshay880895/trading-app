import 'package:flutter/material.dart';
import 'package:trading_app/app/app_scope.dart';
import 'package:trading_app/app/dependencies.dart';
import 'package:trading_app/core/theme.dart';
import 'package:trading_app/presentation/shell/home_shell.dart';

class TradingApp extends StatelessWidget {
  const TradingApp({super.key, required this.dependencies, this.home});

  final AppDependencies dependencies;
  final Widget? home;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      feed: dependencies.feed,
      watchlists: dependencies.watchlists,
      portfolio: dependencies.portfolio,
      shell: dependencies.shell,
      child: MaterialApp(
        title: 'Trading',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        builder: (context, child) {
          return ColoredBox(
            color: AppTheme.bg,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: child ?? const SizedBox.shrink(),
              ),
            ),
          );
        },
        home: home ?? const HomeShell(),
      ),
    );
  }
}
