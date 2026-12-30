// lib/app/theme/app_text_styles.dart
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTextStyles {
  static TextStyle title = GoogleFonts.nunito(
    fontWeight: FontWeight.w400,
    fontSize: 16.sp,
  );

  static TextStyle body = GoogleFonts.nunito(
    fontSize: 12.sp,
    fontWeight: FontWeight.w400,
    color: Colors.black87,
  );

  static TextStyle button = GoogleFonts.nunito(
    fontSize: 12.sp,
    fontWeight: FontWeight.w500,
    color: Colors.white,
  );

  static TextStyle hint = GoogleFonts.nunito(
    fontSize: 12.sp,
    fontWeight: FontWeight.w400,
    color: Colors.black45,
  );
}
