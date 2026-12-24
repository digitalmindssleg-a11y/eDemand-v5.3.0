import 'package:e_demand/app/generalImports.dart';
import 'package:flutter/material.dart';

/// White rounded card with a title row (optional trailing widget) and a
/// divider above [child]. Used for every section of the request service form.
class RequestFormCard extends StatelessWidget {
  const RequestFormCard({
    required this.title,
    required this.child,
    this.trailingHeader,
    super.key,
  });

  final String title;
  final Widget? trailingHeader;
  final Widget child;

  @override
  Widget build(final BuildContext context) => CustomContainer(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    color: context.colors.surfacePrimary,
    borderRadius: 12,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: CustomText(
                title,
                fontSize: 14,
                fontWeight: FontWeight.w500,
                maxLines: 1,
                color: context.colors.textPrimary,
              ),
            ),
            if (trailingHeader != null) ...[
              const CustomSizedBox(width: 8),
              trailingHeader!,
            ],
          ],
        ),
        const CustomSizedBox(height: 8),
        Divider(height: 1, color: context.colors.borderMuted),
        const CustomSizedBox(height: 8),
        child,
      ],
    ),
  );
}
