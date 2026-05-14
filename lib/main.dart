import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'theme/app_theme.dart';
import 'theme/theme_provider.dart';

final RouteObserver<ModalRoute<dynamic>> routeObserver = RouteObserver<ModalRoute<dynamic>>();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const XiuxianApp());
}

class XiuxianApp extends StatefulWidget {
  const XiuxianApp({super.key});

  @override
  State<XiuxianApp> createState() => _XiuxianAppState();
}

class _XiuxianAppState extends State<XiuxianApp> {
  final ThemeProvider _themeProvider = ThemeProvider();

  @override
  void dispose() {
    _themeProvider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: _themeProvider,
      builder: (context, themeMode, _) {
        return MaterialApp(
          title: '运动修仙',
          debugShowCheckedModeBanner: false,
          themeMode: themeMode,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          navigatorObservers: [routeObserver],
          home: HomeScreen(themeProvider: _themeProvider),
        );
      },
    );
  }
}
