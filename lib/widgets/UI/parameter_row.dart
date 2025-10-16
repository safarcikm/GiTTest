import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';

class ParameterRow extends StatefulWidget {
  final String name;
  final String? column;
  final void Function(String letter) onColumnSelected;

  const ParameterRow({
    super.key,
    required this.name,
    required this.column,
    required this.onColumnSelected,
  });

  @override
  State<ParameterRow> createState() => _ParameterRowState();
}

class _ParameterRowState extends State<ParameterRow> {
  bool _hover = false;
  List<String> get _letters =>
      List.generate(26, (i) => String.fromCharCode(65 + i));

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: _hover
              ? AppColors.surface.withValues(alpha: 0.95)
              : AppColors.surface.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: _hover
                ? AppColors.accent.withValues(alpha: 0.5)
                : AppColors.accent.withValues(alpha: 0.25),
          ),
        ),
        child: Row(
          children: [
            Expanded(child: Text(widget.name, style: AppText.subtitle)),
            DropdownButton<String>(
              value: widget.column,
              hint: Text('Column', style: AppText.subtitle),
              dropdownColor: AppColors.surface,
              items: _letters
                  .map((c) => DropdownMenuItem(
                        value: c,
                        child: Text(c,
                            style: AppText.subtitle
                                .copyWith(color: AppColors.accent)),
                      ))
                  .toList(),
              onChanged: (v) {
                if (v != null) widget.onColumnSelected(v);
              },
            ),
          ],
        ),
      ),
    );
  }
}
