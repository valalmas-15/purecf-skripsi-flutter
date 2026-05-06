import 'package:flutter/material.dart';
import 'dart:io';

/// A lightweight simulator wrapper for macOS Desktop development.
/// It provides an iPad Mini 6-like frame around the application.
class SimulatorWrapper extends StatelessWidget {
  final Widget child;
  final bool isEnabled;
  final bool isLandscape;

  const SimulatorWrapper({
    super.key,
    required this.child,
    this.isEnabled = true,
    this.isLandscape = true, // Default to landscape as requested
  });

  @override
  Widget build(BuildContext context) {
    // Only show the wrapper on macOS and if enabled
    if (!isEnabled || !Platform.isMacOS) {
      return child;
    }

    final double aspectRatio = isLandscape ? 1133 / 744 : 744 / 1133;

    return Material(
      color: Colors.black, // Background color of the "Simulator" window
      child: Center(
        child: AspectRatio(
          aspectRatio: aspectRatio,
          child: Container(
            margin: EdgeInsets.all(isLandscape ? 40 : 20), // More margin in landscape
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(40),
              boxShadow: [
                BoxShadow(
                  color: Colors.white.withValues(alpha: 0.1),
                  blurRadius: 20,
                  spreadRadius: 2,
                ),
              ],
              border: Border.all(
                color: const Color(0xFF1A1A1A), // Bezel color
                width: 12,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(30),
              child: Stack(
                children: [
                  // The actual application
                  child,

                  // Home Indicator Mock
                  Positioned(
                    bottom: 8,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        width: isLandscape ? 200 : 120, // Longer in landscape
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(2.5),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
