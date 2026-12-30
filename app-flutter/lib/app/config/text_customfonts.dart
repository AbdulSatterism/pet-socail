import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class CustomText extends StatelessWidget {
  final String text;
  final double? fontSize;
  final FontWeight? fontWeight;
  final FontStyle? fontStyle;
  final Color? color;
  final TextAlign? textAlign;
  final double? letterSpacing;
  final double? height;
  final TextOverflow? overflow;
  final int? maxLines;

  /// Pass a custom Google Font style builder
  final TextStyle Function({
  double? fontSize,
  FontWeight? fontWeight,
  FontStyle?fontStyle,
  Color? color,
  double? letterSpacing,
  double? height,
  })? fontFamily;

  const CustomText(
      this.text, {
        super.key,
        this.fontSize,
        this.fontWeight,
        this.color,
        this.textAlign,
        this.letterSpacing,
        this.height,
        this.overflow,
        this.maxLines,
        this.fontFamily,
        this.fontStyle,
      });

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: textAlign ?? TextAlign.start,
      maxLines: maxLines,
      overflow: overflow,
      style: (fontFamily ?? GoogleFonts.manrope)(
        fontSize: fontSize ?? 14,
        fontWeight: fontWeight ?? FontWeight.normal,
        color: color ?? Colors.black,
        letterSpacing: letterSpacing,
        fontStyle: fontStyle?? FontStyle.normal,

        height: height,

      ),
    );
  }
}
