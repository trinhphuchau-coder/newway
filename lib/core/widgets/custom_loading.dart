import 'package:flutter/material.dart';

class CustomLoading extends StatelessWidget {
    final String? message;
    const CustomLoading({super.key, this.message});

    @override
    Widget build(BuildContext context) {
        return Center(
            child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                    const CircularProgressIndicator(),
                    if (message != null) ... [
                        const SizedBox(height: 12),
                        Text(message!),
                    ],
                ],
            ),
        );
    }
}