import 'package:flutter/material.dart';

class MyColor {
  static Color get deafultColor => const Color(0xff979797);
  static Color get primaryColor => const Color(0xffEC1F27);
  static Color get pagesBgColor => const Color(0xffFFF7F7);
}


class AppGradients {

  AppGradients._();
  static const LinearGradient backgroundGradiant = LinearGradient(
    colors: [Color(0xFFCDD6FF), Color(0xFFE6D4FF)],
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
  );

  static const LinearGradient blueRed = LinearGradient(
    colors: [Color(0xFF5245E5), Color(0xFF9233E9)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    //stops: [.2]
  );

  static const LinearGradient redBlue = LinearGradient(
    colors: [Color(0xFF9432E8), Color(0xFFD9277A)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    //stops: [.2]
  );
  static const LinearGradient homeTop = LinearGradient(
    colors: [Color(0xFF5245E5), Color(0xFF9233E9)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    //stops: [.2]
  );

// Add more gradients as needed from Figma
}