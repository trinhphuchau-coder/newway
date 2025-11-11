import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_text_style.dart';

class AppTheme {
    static ThemeData lightTheme = ThemeData(
        useMaterial3: true,

        colorScheme: ColorScheme.fromSeed(
            seedColor: AppColors.primary,
            primary: AppColors.primary,
            secondary: AppColors.secondary,
            background: AppColors.background,
        ),

        scaffoldBackgroundColor: AppColors.background,

        appBarTheme: const AppBarTheme(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.textWhite,
            elevation: 0,
            centerTitle: true,
        ),

        textTheme: const TextTheme(
            headlineLarge: AppTextStyles.heading1,
            headlineMedium: AppTextStyles.heading2,
            headlineSmall: AppTextStyles.heading3,
            // Đổi bodyLarge sang đen để TextField dùng màu chữ đen
            bodyLarge: TextStyle(
              color: Colors.black,
              fontSize: 16,
              fontWeight: FontWeight.normal,
            ),
            // Giữ bodyMedium/caption nếu bạn đang dùng nơi khác
            bodyMedium: AppTextStyles.caption,
            // (tuỳ chọn) titleMedium nếu bạn đã thêm trước đó vẫn giữ nguyên
        ),

        elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.textWhite,
                textStyle: AppTextStyles.white,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(10)),
                ),
            ),
        ),

        inputDecorationTheme: const InputDecorationTheme(
            labelStyle: TextStyle(color: Colors.black87),
            hintStyle: TextStyle(color: Colors.black45),
            //có thể thêm focusedBorder/enabledBorder nếu cần
            enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Colors.black26, width: 1.2),
                borderRadius: BorderRadius.all(Radius.circular(8)),
            ),
            focusedBorder: OutlineInputBorder(
                borderSide: BorderSide(color: AppColors.secondary, width: 2),
                borderRadius: BorderRadius.all(Radius.circular(8)),
            )
        ),
        textSelectionTheme: const TextSelectionThemeData(
            cursorColor: Colors.black,
            selectionColor: Colors.black12,
            selectionHandleColor: Colors.black,
        ),
    );
}