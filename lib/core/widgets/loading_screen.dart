import 'package:flutter/material.dart';

class LoadingScreen extends StatefulWidget {
    final double progress;
    final String? message;

    const LoadingScreen({
        super.key,
        required this.progress,
        this.message,
    });

    @override
    State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen> with SingleTickerProviderStateMixin {
    late AnimationController _controller;
    late Animation<double> _animation;

    @override
    void initState() {
        super.initState();
        _controller = AnimationController(
            duration: const Duration(milliseconds: 1500),
            vsync: this,
        )..repeat(reverse: true);

        _animation = Tween<double>(begin: 0.0, end: 1.0).animate(
            CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
        );
    }

    @override
    void dispose() {
        _controller.dispose();
        super.dispose();
    }

    @override
    Widget build(BuildContext context) {
        return Scaffold(
            backgroundColor: Colors.black.withOpacity(0.7),
            body: Center(
                child: Container(
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16)
                    ),
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                            //Đồng hồ cát lật qua lật lại
                            AnimatedBuilder(
                                animation: _animation,
                                builder: (context, child) {
                                    return Transform(
                                        alignment: Alignment.center,
                                        transform: Matrix4.identity()
                                        ..setEntry(3, 2, 0.001)
                                        ..rotateY(_animation.value * 3.14159), //180 độ
                                        child: Icon(
                                            Icons.hourglass_empty,
                                            size: 80,
                                            color: Theme.of(context).primaryColor,
                                        ),
                                    );
                                },
                            ),
                            const SizedBox(height: 24),
                            //progress bar
                            SizedBox(
                                width: 200,
                                child: LinearProgressIndicator(
                                    value: widget.progress / 100,
                                    backgroundColor: Colors.grey[300],
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                        Theme.of(context).primaryColor,
                                    ),
                                ),
                            ),
                            const SizedBox(height: 16),
                            //percentage text
                            Text(
                                '${widget.progress.toStringAsFixed(1)}%',
                                style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                ),
                            ),
                            if (widget.message != null) ...[
                                const SizedBox(height: 8),
                                Text(
                                    widget.message!,
                                    style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey[600],
                                    ),
                                ),
                            ],
                        ],
                    ),
                ),
            ),
        );
    }
}