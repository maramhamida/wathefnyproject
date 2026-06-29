import 'package:flutter/material.dart';
import 'add_jobcomppany.dart';
import 'home_company.dart';
import 'signup_screen.dart';
import 'jobseeker_screen.dart';
import 'splash_screen.dart';
import 'login_screen.dart';
import 'Home_Screen.dart';

class Routes {
  static const String splash = '/splash';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String jobseeker = '/jobseeker';
  static const String home = '/home';
  static const String homecompany = '/homescreen_company';

  static Map<String, WidgetBuilder> getRoutes() {
    return {
      splash: (context) => SplashScreenWidget(),
      login: (context) => LoginScreen(),
      signup: (context) => SignUpScreen(),
      jobseeker: (context) => JobSeekerScreen(),
      homecompany: (context) => homescreen_company(),

      home: (context) => HomeScreen(userName: "User"),
    };
  }
}
