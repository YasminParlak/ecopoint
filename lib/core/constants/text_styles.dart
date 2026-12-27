import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'colors.dart';

class AppTextStyles {
  static TextStyle get h1 => GoogleFonts.manrope(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.textPrimary);
  static TextStyle get h2 => GoogleFonts.manrope(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textPrimary);
  static TextStyle get h3 => GoogleFonts.manrope(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary);
  static TextStyle get body => GoogleFonts.manrope(fontSize: 15, fontWeight: FontWeight.w500, color: AppColors.textPrimary);
  static TextStyle get bodySecondary => GoogleFonts.manrope(fontSize: 14, fontWeight: FontWeight.w400, color: AppColors.textSecondary);
  static TextStyle get caption => GoogleFonts.manrope(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textSecondary);
  static TextStyle get button => GoogleFonts.manrope(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white);
  static TextStyle get buttonSmall => GoogleFonts.manrope(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary);
}