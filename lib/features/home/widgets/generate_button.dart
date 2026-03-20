import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_theme.dart';
import '../controller/home_controller.dart';

/// Animated generate button that shows loading state during generation.
/// Disabled when required inputs (image + prompt) are not provided.
class GenerateButton extends StatelessWidget {
  final HomeController controller;

  const GenerateButton({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isLoading = controller.isLoading;
      final canGenerate = controller.canGenerate;

      return AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        height: AppDimensions.buttonHeight,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLG),
          gradient: canGenerate || isLoading
              ? const LinearGradient(
                  colors: [AppTheme.primary, Color(0xFF9D97FF)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                )
              : null,
          color: canGenerate || isLoading ? null : AppTheme.divider,
          boxShadow: canGenerate
              ? [
                  BoxShadow(
                    color: AppTheme.primary.withOpacity(0.4),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: canGenerate ? controller.generateCatalogImages : null,
            borderRadius: BorderRadius.circular(AppDimensions.radiusLG),
            child: Center(
              child: isLoading
                  ? _LoadingContent()
                  : _IdleContent(canGenerate: canGenerate),
            ),
          ),
        ),
      );
    });
  }
}

class _IdleContent extends StatelessWidget {
  final bool canGenerate;

  const _IdleContent({required this.canGenerate});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.auto_awesome,
          color: canGenerate ? Colors.white : AppTheme.textSecondary,
          size: 20,
        ),
        const SizedBox(width: 10),
        Text(
          AppStrings.generateButton,
          style: TextStyle(
            color: canGenerate ? Colors.white : AppTheme.textSecondary,
            fontWeight: FontWeight.w700,
            fontSize: 16,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }
}

class _LoadingContent extends StatefulWidget {
  @override
  State<_LoadingContent> createState() => _LoadingContentState();
}

class _LoadingContentState extends State<_LoadingContent>
    with SingleTickerProviderStateMixin {
  late AnimationController _dotController;
  late Animation<double> _dot1;
  late Animation<double> _dot2;
  late Animation<double> _dot3;

  @override
  void initState() {
    super.initState();
    _dotController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();

    _dot1 = Tween(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _dotController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeInOut),
      ),
    );
    _dot2 = Tween(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _dotController,
        curve: const Interval(0.2, 0.8, curve: Curves.easeInOut),
      ),
    );
    _dot3 = Tween(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _dotController,
        curve: const Interval(0.4, 1.0, curve: Curves.easeInOut),
      ),
    );
  }

  @override
  void dispose() {
    _dotController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            valueColor: AlwaysStoppedAnimation(Colors.white),
          ),
        ),
        const SizedBox(width: 12),
        const Text(
          AppStrings.generating,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 16,
            letterSpacing: 0.3,
          ),
        ),
        const SizedBox(width: 4),
        // Animated dots
        AnimatedBuilder(
          animation: _dotController,
          builder: (context, _) {
            return Row(
              children: [
                _AnimatedDot(opacity: _dot1.value),
                _AnimatedDot(opacity: _dot2.value),
                _AnimatedDot(opacity: _dot3.value),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _AnimatedDot extends StatelessWidget {
  final double opacity;

  const _AnimatedDot({required this.opacity});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: opacity.clamp(0.0, 1.0),
      child: const Padding(
        padding: EdgeInsets.only(left: 2),
        child: Text(
          '.',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: 20,
          ),
        ),
      ),
    );
  }
}
