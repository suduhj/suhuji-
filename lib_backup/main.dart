import 'package:flutter/material.dart';
import 'screens/home_screen.dart';

final RouteObserver<ModalRoute<dynamic>> routeObserver = RouteObserver<ModalRoute<dynamic>>();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const XiuxianApp());
}

class XiuxianApp extends StatelessWidget {
  const XiuxianApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '运动修仙',
      debugShowCheckedModeBanner: false,
      navigatorObservers: [routeObserver],
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFFD700),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}
