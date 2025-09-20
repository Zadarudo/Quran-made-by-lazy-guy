import 'package:flutter/material.dart';
import 'package:halal_app/core/routes.dart';
import 'package:halal_app/core/themes/text_theme.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Quran App Alraiggth',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        textTheme: CostumTextTheme.theme 
      ),
      initialRoute: Routes.initalRoute,
      routes: Routes.routes,
    );
  }
}
