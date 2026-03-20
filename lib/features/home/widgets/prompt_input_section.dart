import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_theme.dart';
import '../controller/home_controller.dart';

/// Prompt input section with a text field and predefined prompt chips.
/// Users can either type a custom prompt or select from quick suggestions.
class PromptInputSection extends StatelessWidget {
  final HomeController controller;

  const PromptInputSection({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.paddingMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section header
            const Row(
              children: [
                Icon(
                  Icons.edit_note_rounded,
                  color: AppTheme.primary,
                  size: 20,
                ),
                SizedBox(width: 8),
                Text(
                  AppStrings.promptTitle,
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Text field
            TextField(
              controller: controller.promptController,
              maxLines: 3,
              minLines: 2,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                hintText: AppStrings.promptHint,
                labelText: AppStrings.promptLabel,
                prefixIcon: Padding(
                  padding: EdgeInsets.only(left: 12, right: 8, top: 12),
                  child: Icon(
                    Icons.auto_awesome_outlined,
                    color: AppTheme.primary,
                    size: 20,
                  ),
                ),
                prefixIconConstraints: BoxConstraints(minWidth: 0, minHeight: 0),
              ),
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 12),

            // Divider with label
            Row(
              children: [
                Expanded(child: Divider(color: AppTheme.divider, height: 1)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    'Quick Styles',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Expanded(child: Divider(color: AppTheme.divider, height: 1)),
              ],
            ),
            const SizedBox(height: 10),

            // FIX: Read selectedChipIndex.value DIRECTLY inside the Obx closure.
            // GetX tracks observables by detecting .value access during the build.
            // If .value is read inside a child widget instead, GetX never registers
            // the subscription and throws "improper use of GetX/Obx".
            Obx(() {
              final selectedIndex = controller.selectedChipIndex.value;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: List.generate(
                  AppStrings.predefinedPrompts.length,
                      (index) => _PromptChip(
                    label: AppStrings.predefinedPrompts[index],
                    isSelected: selectedIndex == index,
                    onTap: () => controller.selectPromptChip(index),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

/// Individual prompt chip with selected/unselected states.
class _PromptChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _PromptChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.primary
              : AppTheme.primary.withOpacity(0.06),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? AppTheme.primary
                : AppTheme.primary.withOpacity(0.2),
            width: 1.5,
          ),
          boxShadow: isSelected
              ? [
            BoxShadow(
              color: AppTheme.primary.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isSelected) ...[
              const Icon(
                Icons.check_rounded,
                size: 14,
                color: Colors.white,
              ),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : AppTheme.primary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}