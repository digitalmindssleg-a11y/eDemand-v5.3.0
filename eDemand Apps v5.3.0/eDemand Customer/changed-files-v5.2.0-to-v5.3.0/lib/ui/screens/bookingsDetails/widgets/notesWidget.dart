import 'package:e_demand/app/generalImports.dart';
import 'package:flutter/material.dart';

/// Titled card with a note. [title] is a translation key. Long notes collapse
/// behind "read more" when [isExpandable] is true.
class NotesWidget extends StatelessWidget {
  final String notes;
  final String title;
  final bool isExpandable;

  const NotesWidget({
    super.key,
    required this.notes,
    this.title = "notesLbl",
    this.isExpandable = false,
  });

  @override
  Widget build(BuildContext context) {
    return CustomContainer(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      color: context.colors.backgroundPrimary,
      borderRadius: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CustomText(
            title.translate(context: context),
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: context.colors.textPrimary,
          ),
          const CustomSizedBox(height: 12),
          CustomContainer(height: 1, color: context.colors.borderDefault),
          const CustomSizedBox(height: 12),
          if (isExpandable)
            CustomReadMoreTextContainer(
              text: notes,
              textStyle: TextStyle(
                color: context.colors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w400,
              ),
            )
          else
            CustomText(
              notes,
              color: context.colors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w400,
            ),
        ],
      ),
    );
  }
}
