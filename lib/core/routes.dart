import 'package:flutter/material.dart';
import 'package:halal_app/screens/home_screen.dart';
import 'package:halal_app/screens/surahs_details_screen.dart';

class Routes {
  static const String initalRoute = HomeScreen.routeName;

  static final Map<String, Widget Function(BuildContext)> routes = {
    //Home Route
    HomeScreen.routeName: (context) => HomeScreen(),
    //Surah Details route
    SurahDetailsScreen.routeName: (context) {
      final int surahNumber = ModalRoute.of(context)!.settings.arguments as int;
      return SurahDetailsScreen(surahNumber: surahNumber);
    },
  };
}
