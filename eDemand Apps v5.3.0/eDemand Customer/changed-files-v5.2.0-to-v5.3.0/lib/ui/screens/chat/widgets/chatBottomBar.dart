import 'package:e_demand/app/generalImports.dart';
import 'package:flutter/material.dart';

class ChatBottomBar extends StatelessWidget {
  const ChatBottomBar({
    super.key,
    required this.chatUser,
    required this.textController,
    required this.currentUserId,
  });

  final ChatUser chatUser;
  final TextEditingController textController;
  final String currentUserId;

  static const BorderRadius _topRounded = BorderRadius.only(
    topLeft: Radius.circular(8),
    topRight: Radius.circular(8),
  );

  @override
  Widget build(BuildContext context) {
    if (!chatUser.isChatOpen) return _buildClosedNotice(context);

    return BlocBuilder<ChatMessagesCubit, ChatMessagesState>(
      builder: (context, state) {
        if (state is! ChatMessagesFetchSuccess) {
          return const SizedBox.shrink();
        }
        if (state.isBlockedByUser || state.isBlockedByProvider) {
          return _buildBlockedNotice(context, state);
        }
        final systemSettingCubit = context.read<SystemSettingCubit>();
        final showAttachmentButton =
            systemSettingCubit.isChatImageUploadEnabled ||
            systemSettingCubit.isChatFileUploadEnabled;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (state.chatMessages.isEmpty) _buildQuickReplyChips(),
            CustomContainer(
              padding: EdgeInsetsDirectional.only(
                bottom: MediaQuery.viewInsetsOf(context).bottom,
              ),
              borderRadiusStyle: _topRounded,
              color: context.colors.backgroundPrimary,
              child: ChatMessageSendingWidget(
                showAttachmentButton: showAttachmentButton,
                onMessageSend: () => _sendText(context),
                onAttachmentTap: () => _openAttachmentSheet(context),
                textController: textController,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildClosedNotice(BuildContext context) {
    return CustomContainer(
      color: context.colors.backgroundPrimary,
      padding: const EdgeInsets.all(
        16,
      ).copyWith(bottom: 16 + MediaQuery.viewPaddingOf(context).bottom),
      borderRadiusStyle: _topRounded,
      child: CustomContainer(
        color: context.colors.backgroundBrandSubtle,
        padding: const EdgeInsets.all(8),
        borderRadius: UiUtils.borderRadiusOf8,
        child: CustomText(
          "youCantMessageToProvider".translate(context: context),
          color: context.colors.textBrand,
          fontSize: 12,
          height: 16 / 12,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  Widget _buildBlockedNotice(
    BuildContext context,
    ChatMessagesFetchSuccess state,
  ) {
    return CustomContainer(
      borderRadius: 12,
      padding: const EdgeInsets.all(10),
      margin: EdgeInsets.fromLTRB(
        15,
        10,
        15,
        10 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      color: context.colors.backgroundBrand.withValues(alpha: 0.3),
      child: CustomText(
        state.isBlockedByUser
            ? "youHaveBlockedThisProvider".translate(context: context)
            : "youHaveBeenBlockedByProvider".translate(context: context),
        color: context.colors.textBrand,
        fontSize: 12,
        textAlign: TextAlign.center,
      ),
    );
  }

  void _sendText(BuildContext context) {
    if (textController.text.trim().isNotEmpty) {
      context.read<ChatMessagesCubit>().sendChatMessage(
        context: context,
        chatMessage: ChatMessage(
          messageType: ChatMessageType.textMessage,
          files: [],
          message: textController.text.trim(),
          isLocallyStored: true,
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          sendOrReceiveDateTime: DateTime.now(),
          receiverId: chatUser.partnerId ?? '0',
          senderId: currentUserId,
          senderDetails: SenderDetails.fromJson({}),
        ),
        chattingWith: chatUser,
      );
      textController.clear();
    }
  }

  void _openAttachmentSheet(BuildContext context) {
    final systemSettingCubit = context.read<SystemSettingCubit>();
    UiUtils.showBottomSheet(
      context: context,
      child: AttachmentDialogWidget(
        enableImageUpload: systemSettingCubit.isChatImageUploadEnabled,
        enableFileUpload: systemSettingCubit.isChatFileUploadEnabled,
        onCancel: () {
          Navigator.pop(context);
        },
        onItemSelected: (selectedFilePaths, isImage) {
          Navigator.pop(context);
          context.read<ChatMessagesCubit>().sendChatMessage(
            context: context,
            chatMessage: ChatMessage(
              messageType: isImage
                  ? ChatMessageType.imageMessage
                  : ChatMessageType.fileMessage,
              message: '',
              files: selectedFilePaths.map((e) {
                return MessageDocument(
                  fileName: e.fileName,
                  fileSize: e.fileSize,
                  fileType: e.fileType,
                  fileUrl: e.fileUrl,
                );
              }).toList(),
              isLocallyStored: true,
              id: DateTime.now().microsecondsSinceEpoch.toString(),
              sendOrReceiveDateTime: DateTime.now(),
              receiverId: chatUser.partnerId,
              senderId: currentUserId,
              senderDetails: SenderDetails.fromJson({}),
            ),
            chattingWith: chatUser,
          );
        },
      ),
    );
  }

  Widget _buildQuickReplyChips() {
    return BlocBuilder<GetChatQuestionsCubit, GetChatQuestionsState>(
      builder: (context, state) {
        if (state is! GetChatQuestionsSuccess || state.questions.isEmpty) {
          return const SizedBox.shrink();
        }
        return CustomContainer(
          color: context.colors.backgroundPrimary,
          padding: const EdgeInsets.all(16),
          border: Border(
            bottom: BorderSide(color: context.colors.borderDefault),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  CustomSvgPicture(
                    svgImage: AppAssets.preBooking,
                    height: 16,
                    width: 16,
                    color: context.colors.iconPrimary,
                    avoideResponsive: true,
                  ),
                  CustomText(
                    (chatUser.chatUserType == ChatUserType.providerBooking
                            ? 'postBookingQA'
                            : 'preBookingQA')
                        .translate(context: context),
                    fontSize: 12,
                    color: context.colors.textPrimary,
                  ),
                ],
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  spacing: 8,
                  children: state.questions
                      .map(
                        (final q) => _buildPredefinedMessage(
                          context,
                          message: q.question,
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPredefinedMessage(
    BuildContext context, {
    required String message,
  }) {
    return CustomInkWellContainer(
      borderRadius: BorderRadius.circular(UiUtils.borderRadiusOf8),
      onTap: () {
        context.read<ChatMessagesCubit>().sendChatMessage(
          context: context,
          chatMessage: ChatMessage(
            messageType: ChatMessageType.textMessage,
            files: [],
            message: message,
            isLocallyStored: true,
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            sendOrReceiveDateTime: DateTime.now(),
            receiverId: chatUser.partnerId,
            senderId: currentUserId,
            senderDetails: SenderDetails.fromJson({}),
          ),
          chattingWith: chatUser,
        );
      },
      child: CustomContainer(
        color: context.colors.backgroundSecondary,
        borderRadius: UiUtils.borderRadiusOf8,
        padding: const EdgeInsets.all(8),
        child: CustomText(
          message,
          color: context.colors.textPrimary,
          maxLines: 1,
          fontSize: 12,
        ),
      ),
    );
  }
}

class ChatMessageSendingWidget extends StatelessWidget {
  final Function() onMessageSend;
  final Function() onAttachmentTap;
  final TextEditingController textController;
  final bool showAttachmentButton;

  const ChatMessageSendingWidget({
    super.key,
    required this.onMessageSend,
    required this.textController,
    required this.onAttachmentTap,
    this.showAttachmentButton = true,
  });

  @override
  Widget build(BuildContext context) {
    return CustomContainer(
      color: context.colors.backgroundPrimary,
      borderRadiusStyle: const BorderRadius.only(
        topLeft: Radius.circular(8),
        topRight: Radius.circular(8),
      ),
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.paddingOf(context).bottom + 16,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        spacing: 12,
        children: [
          Expanded(
            child: CustomContainer(
              borderRadius: UiUtils.borderRadiusOf8,
              color: context.colors.backgroundSecondary,
              padding: const EdgeInsets.all(12),
              child: Row(
                spacing: 12,
                children: [
                  Expanded(
                    child: TextField(
                      controller: textController,
                      maxLines: 5,
                      minLines: 1,
                      maxLength: max(
                        context
                                .read<SystemSettingCubit>()
                                .chatSettings
                                ?.maxCharactersInATextMessage ??
                            500,
                        1,
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText: "chatSendHint".translate(context: context),
                        counterText: '',
                        hintStyle: TextStyle(
                          color: context.colors.textTertiary,
                          fontSize: 12,
                        ),
                      ),
                      onSubmitted: (value) {
                        onMessageSend();
                      },
                      cursorColor: context.colors.textPrimary,
                      style: TextStyle(
                        color: context.colors.textPrimary,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  if (showAttachmentButton)
                    CustomInkWellContainer(
                      onTap: onAttachmentTap,
                      child: Icon(
                        Icons.add,
                        size: 24,
                        color: context.colors.iconPrimary,
                      ),
                    ),
                ],
              ),
            ),
          ),
          CustomInkWellContainer(
            onTap: onMessageSend,
            child: CustomContainer(
              borderRadius: 48,
              padding: const EdgeInsets.all(8),
              color: context.colors.backgroundBrand,
              child: CustomSvgPicture(
                svgImage: AppAssets.sendMessage,
                boxFit: BoxFit.contain,
                width: 32,
                height: 32,
                color: context.colors.iconInverseLight,
                avoideResponsive: true,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
