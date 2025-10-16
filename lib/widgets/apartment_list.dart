import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';
import '../data/apartment_model.dart';

class ApartmentListPage extends StatelessWidget {
  final List<Apartment> apartments;

  const ApartmentListPage({super.key, required this.apartments});

  @override
  Widget build(BuildContext context) {
    if (apartments.isEmpty) {
      return Center(
        child: Text(
          'No apartments loaded',
          style: AppText.subtitle.copyWith(color: AppColors.accent),
        ),
      );
    }

    return ListView.separated(
      itemCount: apartments.length,
      separatorBuilder: (_, __) => Divider(
        color: AppColors.accent.withValues(alpha: 0.1),
        height: 1,
      ),
      itemBuilder: (context, index) {
        final apt = apartments[index];

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: index.isEven
                ? AppColors.surface.withValues(alpha: 0.9)
                : AppColors.surface.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Expanded(
                flex: 2,
                child: Text(
                  apt.id, // <── was apt.name before
                  style: AppText.subtitle,
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  '${apt.price.toStringAsFixed(1)} M ISK',
                  style: AppText.subtitle,
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  '${apt.size.toStringAsFixed(1)} m²',
                  style: AppText.subtitle,
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  apt.status.isEmpty ? '-' : apt.status,
                  style: AppText.subtitle.copyWith(
                    color: apt.status.toLowerCase().contains('sold')
                        ? Colors.redAccent
                        : apt.status.toLowerCase().contains('booked')
                            ? Colors.orangeAccent
                            : Colors.greenAccent,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
