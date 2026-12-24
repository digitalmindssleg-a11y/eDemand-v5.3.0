import 'package:e_demand/app/generalImports.dart';
import 'package:flutter/material.dart';

Widget _menuRow(
  final BuildContext context, {
  required final Widget icon,
  required final String label,
}) {
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        CustomContainer(
          color: context.colors.backgroundSecondary,
          shape: BoxShape.circle,
          padding: const EdgeInsets.all(8),
          child: icon,
        ),
        CustomText(label, fontSize: 14, color: context.colors.textPrimary),
      ],
    ),
  );
}

/// Opens the share / bookmark popup menu just under the button that carries
/// [buttonKey]. [onShare] runs when "share" is picked.
void showProviderMenu({
  required final BuildContext context,
  required final GlobalKey buttonKey,
  required final Providers providerDetails,
  required final VoidCallback onShare,
}) {
  final RenderBox? button =
      buttonKey.currentContext?.findRenderObject() as RenderBox?;
  final RenderBox overlay =
      Overlay.of(context).context.findRenderObject()! as RenderBox;
  if (button == null) {
    return;
  }
  final RelativeRect position = RelativeRect.fromRect(
    Rect.fromPoints(
      button.localToGlobal(
        Offset(0, button.size.height + 8),
        ancestor: overlay,
      ),
      button.localToGlobal(
        button.size.bottomRight(const Offset(0, 8)),
        ancestor: overlay,
      ),
    ),
    Offset.zero & overlay.size,
  );

  showMenu<int>(
    context: context,
    position: position,
    color: context.colors.backgroundPrimary,
    elevation: 4,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    items: [
      PopupMenuItem<int>(
        value: 0,
        padding: EdgeInsets.zero,
        child: _menuRow(
          context,
          icon: CustomSvgPicture(
            svgImage: AppAssets.drShare,
            width: 24,
            height: 24,
            color: context.colors.textPrimary,
            avoideResponsive: true,
          ),
          label: 'share'.translate(context: context),
        ),
      ),
      PopupMenuItem<int>(
        enabled: false,
        height: 1,
        padding: EdgeInsets.zero,
        child: Container(height: 1, color: context.colors.borderMuted),
      ),
      PopupMenuItem<int>(
        padding: EdgeInsets.zero,
        child: _menuRow(
          context,
          icon: SizedBox(
            width: 24,
            height: 24,
            child: BookMarkIcon(providerData: providerDetails),
          ),
          label: 'bookmark'.translate(context: context),
        ),
      ),
    ],
  ).then((final value) {
    if (value == 0) {
      onShare();
    }
  });
}
