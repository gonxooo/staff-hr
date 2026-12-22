import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// ─── ADMIN (Dark) ─────────────────────────────────────────────
class A {
  static const bg       = Color(0xFF0D1117);
  static const surface  = Color(0xFF161B22);
  static const sidebar  = Color(0xFF010409);
  static const elevated = Color(0xFF1C2128);
  static const border   = Color(0xFF21262D);
  static const textHi   = Color(0xFFE6EDF3);
  static const textMid  = Color(0xFF7D8590);
  static const textLo   = Color(0xFF484F58);
  static const blue     = Color(0xFF0066FF);
  static const green    = Color(0xFF00E5A0);
  static const red      = Color(0xFFFF4757);
  static const orange   = Color(0xFFFFA502);
  static const purple   = Color(0xFF8B5CF6);
  static const double sw = 240, sc = 68, th = 64;

  static ThemeData get theme => ThemeData.dark(useMaterial3:true).copyWith(
    scaffoldBackgroundColor: bg,
    colorScheme: const ColorScheme.dark(primary:blue,secondary:green,error:red,surface:surface),
    textTheme: GoogleFonts.nunitoSansTextTheme(ThemeData.dark().textTheme).apply(bodyColor:textHi,displayColor:textHi),
    inputDecorationTheme: InputDecorationTheme(
      filled:true, fillColor:elevated,
      contentPadding: const EdgeInsets.symmetric(horizontal:14,vertical:12),
      border:            OutlineInputBorder(borderRadius:BorderRadius.circular(6),borderSide:const BorderSide(color:border)),
      enabledBorder:     OutlineInputBorder(borderRadius:BorderRadius.circular(6),borderSide:const BorderSide(color:border)),
      focusedBorder:     OutlineInputBorder(borderRadius:BorderRadius.circular(6),borderSide:const BorderSide(color:blue,width:1.5)),
      hintStyle: GoogleFonts.nunitoSans(color:textLo,fontSize:13),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(style:ElevatedButton.styleFrom(backgroundColor:blue,foregroundColor:Colors.white,elevation:0,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(6)),textStyle:GoogleFonts.nunitoSans(fontSize:14,fontWeight:FontWeight.w700))),
    cardTheme: CardTheme(color:surface,elevation:0,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(10),side:const BorderSide(color:border))),
  );
}

// ─── WORKER (Light) ───────────────────────────────────────────
class W {
  static const bg       = Color(0xFFF8F9FA);
  static const surface  = Color(0xFFFFFFFF);
  static const elevated = Color(0xFFF3F4F6);
  static const border   = Color(0xFFE5E7EB);
  static const textHi   = Color(0xFF111827);
  static const textMid  = Color(0xFF6B7280);
  static const textLo   = Color(0xFF9CA3AF);
  static const blue     = Color(0xFF2563EB);
  static const blueBg   = Color(0xFFEFF6FF);
  static const green    = Color(0xFF059669);
  static const greenBg  = Color(0xFFECFDF5);
  static const greenBdr = Color(0xFFA7F3D0);
  static const red      = Color(0xFFDC2626);
  static const redBg    = Color(0xFFFEF2F2);
  static const redBdr   = Color(0xFFFCA5A5);
  static const amber    = Color(0xFFD97706);
  static const amberBg  = Color(0xFFFFFBEB);
  static const amberBdr = Color(0xFFFCD34D);

  static ThemeData get theme => ThemeData.light(useMaterial3:true).copyWith(
    scaffoldBackgroundColor: bg,
    colorScheme: const ColorScheme.light(primary:blue,secondary:green,error:red,surface:surface),
    textTheme: GoogleFonts.interTextTheme(ThemeData.light().textTheme).apply(bodyColor:textHi,displayColor:textHi),
    inputDecorationTheme: InputDecorationTheme(
      filled:true, fillColor:surface,
      contentPadding: const EdgeInsets.symmetric(horizontal:14,vertical:12),
      border:        OutlineInputBorder(borderRadius:BorderRadius.circular(8),borderSide:BorderSide(color:border)),
      enabledBorder: OutlineInputBorder(borderRadius:BorderRadius.circular(8),borderSide:BorderSide(color:border)),
      focusedBorder: OutlineInputBorder(borderRadius:BorderRadius.circular(8),borderSide:BorderSide(color:blue,width:2)),
      hintStyle: GoogleFonts.inter(color:textLo,fontSize:14),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(style:ElevatedButton.styleFrom(backgroundColor:blue,foregroundColor:Colors.white,elevation:0,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(8)),textStyle:GoogleFonts.inter(fontSize:14,fontWeight:FontWeight.w600))),
    cardTheme: CardTheme(color:surface,elevation:0,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12),side:BorderSide(color:border))),
  );
}
