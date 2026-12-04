import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'theme/app_theme.dart';
import 'viewmodels/explore_viewmodel.dart';
import 'viewmodels/garage_viewmodel.dart';
import 'views/home_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AutoSpecApp());
}

class AutoSpecApp extends StatelessWidget {
  final ExploreViewModel? exploreViewModel;
  final GarageViewModel? garageViewModel;

  const AutoSpecApp({
    super.key,
    this.exploreViewModel,
    this.garageViewModel,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ExploreViewModel>(
          create: (_) => exploreViewModel ?? ExploreViewModel(),
        ),
        ChangeNotifierProvider<GarageViewModel>(
          create: (_) => garageViewModel ?? (GarageViewModel()..loadGarage()),
        ),
      ],
      child: MaterialApp(
        title: 'AutoSpec Studio',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.dark,
        builder: (context, child) {
          final mediaQuery = MediaQuery.of(context);
          final clampedScale = mediaQuery.textScaler.clamp(
            minScaleFactor: 0.85,
            maxScaleFactor: 1.4,
          );
          return MediaQuery(
            data: mediaQuery.copyWith(textScaler: clampedScale),
            child: child!,
          );
        },
        home: const HomeShell(),
      ),
    );
  }
}