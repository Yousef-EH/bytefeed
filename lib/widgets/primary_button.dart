import 'package:flutter/material.dart';

import '../core/constants.dart';

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final duration =
        reduceMotion ? Duration.zero : AppConstants.animationDuration;

    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: isLoading ? null : onPressed,
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 54),
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 16,
          ),
          animationDuration: duration,
          disabledBackgroundColor: isLoading ? scheme.primaryContainer : null,
          disabledForegroundColor: isLoading ? scheme.onPrimaryContainer : null,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: theme.textTheme.labelLarge?.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
          ),
        ),
        icon: isLoading
            ? SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: scheme.primary,
                  semanticsLabel: 'Loading',
                ),
              )
            : Icon(
                icon ?? Icons.arrow_forward,
                size: 20,
              ),
        label: Text(
          label,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
