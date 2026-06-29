import 'package:flutter/material.dart';
import 'routes.dart';
import 'package:flutter_quill/flutter_quill.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      localizationsDelegates: const [FlutterQuillLocalizations.delegate],
      supportedLocales: const [Locale('en')],

      title: 'وظفني',
      debugShowCheckedModeBanner: false,
      initialRoute: Routes.splash,
      routes: Routes.getRoutes(),
    );
  }
}
