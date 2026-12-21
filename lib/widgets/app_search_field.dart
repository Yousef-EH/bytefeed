import 'package:flutter/material.dart';

class AppSearchField extends StatelessWidget {
  final TextEditingController controller;

  final ValueChanged<String> onChanged;

  final VoidCallback onClear;

  final ValueChanged<String>? onSubmitted;

  final bool isLoading;

  final String hintText;

  final bool autofocus;

  const AppSearchField({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onClear,
    this.onSubmitted,
    this.isLoading = false,
    this.hintText = 'Search tech stories...',
    this.autofocus = false,
  });

  void _clearSearch(BuildContext context) {
    controller.clear();

    onClear();

    FocusScope.of(context).unfocus();
  }

  void _submitSearch(
    BuildContext context,
    String value,
  ) {
    FocusScope.of(context).unfocus();

    onSubmitted?.call(value.trim());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final scheme = theme.colorScheme;

    final borderRadius = BorderRadius.circular(16);

    return TextField(
      controller: controller,
      autofocus: autofocus,
      onChanged: onChanged,
      onSubmitted: (value) {
        _submitSearch(context, value);
      },
      textInputAction: TextInputAction.search,
      keyboardType: TextInputType.text,
      textCapitalization: TextCapitalization.none,
      autocorrect: false,
      enableSuggestions: true,
      maxLines: 1,
      cursorColor: scheme.primary,
      style: theme.textTheme.bodyLarge?.copyWith(
        color: scheme.onSurface,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: theme.textTheme.bodyLarge?.copyWith(
          color: scheme.onSurfaceVariant,
          fontWeight: FontWeight.w400,
        ),
        filled: true,
        // White field so it stands out on the light grey feed background.
        fillColor: scheme.surfaceContainerLowest,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        prefixIcon: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            child: isLoading
                ? SizedBox(
                    key: const ValueKey('search-loading'),
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.3,
                      color: scheme.primary,
                      semanticsLabel: 'Searching stories',
                    ),
                  )
                : Icon(
                    Icons.search_rounded,
                    key: const ValueKey('search-icon'),
                    size: 24,
                    color: scheme.onSurfaceVariant,
                  ),
          ),
        ),
        prefixIconConstraints: const BoxConstraints(
          minWidth: 52,
          minHeight: 48,
        ),
        suffixIcon: ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, child) {
            if (value.text.isEmpty) {
              return const SizedBox.shrink();
            }

            return IconButton(
              tooltip: 'Clear search',
              onPressed: () {
                _clearSearch(context);
              },
              icon: const Icon(
                Icons.close_rounded,
                size: 21,
              ),
              color: scheme.onSurfaceVariant,
            );
          },
        ),
        border: OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: BorderSide(
            color: scheme.outlineVariant,
            width: 0.8,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: BorderSide(
            color: scheme.primary,
            width: 1.8,
          ),
        ),
      ),
    );
  }
}
