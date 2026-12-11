import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:trading_app/app/dependencies.dart';
import 'package:trading_app/app/trading_app.dart';
import 'package:trading_app/core/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: AppTheme.surface,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  final dependencies = await AppDependencies.load();
  runApp(TradingApp(dependencies: dependencies));
}
