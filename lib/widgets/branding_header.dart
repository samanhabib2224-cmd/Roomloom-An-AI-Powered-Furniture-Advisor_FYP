import 'package:flutter/material.dart';
import 'package:animated_text_kit/animated_text_kit.dart';

class BrandingHeader extends StatelessWidget {
  final Color color;
  const BrandingHeader({super.key, required this.color});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topLeft,
      child: Padding(
        padding: const EdgeInsets.only(left: 24, top: 40),
        child: Center(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // App name
              Text(
                "RoomLoom",
                style: TextStyle(
                  color: color,
                  fontSize: 24,
                  fontStyle: FontStyle.italic,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),

              // Typing animation subtitle
              Visibility(
                visible: true,
                child: AnimatedTextKit(
                  isRepeatingAnimation: false,
                  animatedTexts: [
                    TypewriterAnimatedText(
                      'An AI-Powered Furniture Advisor',
                      textStyle: TextStyle(
                        color: color,
                        fontSize: 18,
                        fontStyle: FontStyle.italic,
                      ),
                      speed: const Duration(milliseconds: 80),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
