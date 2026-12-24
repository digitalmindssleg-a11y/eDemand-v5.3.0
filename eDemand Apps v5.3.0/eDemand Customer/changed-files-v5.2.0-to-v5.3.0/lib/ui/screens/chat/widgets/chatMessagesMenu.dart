import 'package:e_demand/app/generalImports.dart';
import 'package:flutter/material.dart';

class ChatMessagesMenu extends StatelessWidget {
  const ChatMessagesMenu({
    super.key,
    required this.chatUser,
    required this.onSelected,
  });

  final ChatUser chatUser;
  final ValueChanged<int> onSelected;

  Widget _menuRow(
    BuildContext context, {
    required Color iconBackground,
    required String svgImage,
    required double iconSize,
    required Color iconColor,
    required String label,
    required Color labelColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          CustomContainer(
            color: iconBackground,
            shape: BoxShape.circle,
            padding: const EdgeInsets.all(8),
            child: CustomSvgPicture(
              svgImage: svgImage,
              width: iconSize,
              height: iconSize,
              color: iconColor,
              avoideResponsive: true,
            ),
          ),
          CustomText(label, fontSize: 14, color: labelColor),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<int>(
      color: context.colors.backgroundPrimary,
      elevation: 4,
      padding: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      onSelected: onSelected,
      itemBuilder: (_) {
        final bool canBlock = chatUser.isChatOpen;
        final bool canDelete =
            (context.read<ChatMessagesCubit>().state
                    as ChatMessagesFetchSuccess)
                .chatMessages
                .isNotEmpty;
        return [
          if (canBlock)
            PopupMenuItem<int>(
              value: 0,
              padding: EdgeInsets.zero,
              child: BlocProvider.value(
                value: context.read<ChatMessagesCubit>(),
                child: BlocBuilder<ChatMessagesCubit, ChatMessagesState>(
                  builder: (context, state) {
                    final bool isBlocked =
                        state is ChatMessagesFetchSuccess &&
                        state.isBlockedByUser;
                    return _menuRow(
                      context,
                      iconBackground: context.colors.backgroundSecondary,
                      svgImage: AppAssets.blockUserScreen,
                      iconSize: 24,
                      iconColor: context.colors.iconPrimary,
                      label: isBlocked
                          ? 'unblock'.translate(context: context)
                          : 'block&Report'.translate(context: context),
                      labelColor: context.colors.textPrimary,
                    );
                  },
                ),
              ),
            ),
          if (canBlock && canDelete)
            PopupMenuItem<int>(
              enabled: false,
              height: 1,
              padding: EdgeInsets.zero,
              child: Container(height: 1, color: context.colors.borderMuted),
            ),
          if (canDelete)
            PopupMenuItem<int>(
              value: 1,
              padding: EdgeInsets.zero,
              child: _menuRow(
                context,
                iconBackground: context.colors.backgroundErrorSubtle,
                svgImage: AppAssets.drDeleteAccount,
                iconSize: 20,
                iconColor: context.colors.iconError,
                label: 'deleteChat'.translate(context: context),
                labelColor: context.colors.textError,
              ),
            ),
        ];
      },
    );
  }
}
