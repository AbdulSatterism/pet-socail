import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/config/text_customfonts.dart';

class CustomButton extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  final bool? isLoading;
  final bool? isDisabled;

  const CustomButton({
    super.key,
    required this.text,
    required this.onTap,
    this.isLoading = false,
    this.isDisabled = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 15.h),
      padding: EdgeInsets.symmetric(horizontal: 18.sp, vertical: 10.sp),
      decoration: BoxDecoration(
        color: Color(0xFFB8AEE0),
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black12, // #000000 at 25%
            offset: const Offset(0, 6), // X=6, Y=6
            blurRadius: 5, // Blur=20
            spreadRadius: 0, // Spread=0
          ),
        ],
      ),
      child: InkWell(
        onTap: onTap,
        child: Center(
          child: CustomText(text, fontWeight: FontWeight.w400, fontSize: 16.sp),
        ),
      ),
    );
  }
}
