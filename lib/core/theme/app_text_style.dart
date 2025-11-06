import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppTextStyles {
    //text trắng
    static const TextStyle white = TextStyle(
        fontSize: 16,
        color: AppColors.textWhite,
    );
    
    //tiêu đề lớn
    static const TextStyle heading1 = TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.bold,
        color: AppColors.textWhite,
    );

    //tiêu đề trung bình
    static const TextStyle heading2 = TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: AppColors.textWhite,
    );

    //tiêu đề nhỏ
    static const TextStyle heading3 = TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w500,
        color: AppColors.textWhite,
    );

    //body text
    static const TextStyle body = TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.normal,
        color: AppColors.textWhite,
    );

    //mô tả nhỏ
    static const TextStyle caption = TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: AppColors.textWhite,
    );

}