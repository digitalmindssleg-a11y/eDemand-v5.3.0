import 'package:e_demand/app/generalImports.dart';
import 'package:e_demand/cubits/chat/deleteChatCubit.dart';
import 'package:e_demand/cubits/chat/unblockUserCubit.dart';
import 'package:e_demand/ui/widgets/bottomsheets/layouts/confirmActionBottomSheet.dart';
import 'package:flutter/material.dart';

void showUnblockUserSheet({
  required BuildContext context,
  required ChatUser chatUser,
  required ChatMessagesCubit chatMessagesCubit,
  required bool isBlockedByProvider,
}) {
  UiUtils.showBottomSheet(
    context: context,
    child: BlocProvider<UnblockUserCubit>(
      create: (context) => UnblockUserCubit(ChatRepository()),
      child: BlocConsumer<UnblockUserCubit, UnblockUserState>(
        listener: (bottomSheetContext, state) {
          if (state is UnblockUserSuccess) {
            chatMessagesCubit.updateBlockStatus(
              isBlockedByUser: false,
              isBlockedByProvider: isBlockedByProvider,
            );
            UiUtils.showMessage(
              bottomSheetContext,
              state.message,
              ToastificationType.success,
            );
            Navigator.pop(bottomSheetContext);
          }
          if (state is UnblockUserFailure) {
            UiUtils.showMessage(
              bottomSheetContext,
              state.errorMessage,
              ToastificationType.error,
            );
            Navigator.pop(bottomSheetContext);
          }
        },
        builder: (bottomSheetContext, state) {
          return ConfirmActionBottomSheet(
            titleText: 'unblockUserTitle'.translate(
              context: bottomSheetContext,
            ),
            questionText: 'unblockUserQuestion'.translate(
              context: bottomSheetContext,
            ),
            descriptionText: 'unblockUserWarning'.translate(
              context: bottomSheetContext,
            ),
            confirmButtonText: 'unblock'.translate(context: bottomSheetContext),
            closeButtonText: 'close'.translate(context: bottomSheetContext),
            isInProgress: state is UnblockUserInProgress,
            onTapClose: () {
              Navigator.pop(bottomSheetContext);
            },
            onTapConfirm: () async {
              if (state is UnblockUserInProgress) {
                return;
              }
              await bottomSheetContext.read<UnblockUserCubit>().unblockUser(
                chatUser.partnerId.toString(),
              );
            },
          );
        },
      ),
    ),
  );
}

void showDeleteChatSheet({
  required BuildContext context,
  required ChatUser chatUser,
  required ChatMessagesCubit chatMessagesCubit,
}) {
  UiUtils.showBottomSheet(
    context: context,
    child: BlocProvider<DeleteChatCubit>(
      create: (context) => DeleteChatCubit(ChatRepository()),
      child: BlocConsumer<DeleteChatCubit, DeleteChatState>(
        listener: (bottomSheetContext, state) {
          if (state is DeleteChatSuccess) {
            // chatMessagesCubit.clearChatMessages();
            // Remove user from chat list
            chatMessagesCubit.chatUserCubit?.removeUserFromList(chatUser);
            UiUtils.showMessage(
              bottomSheetContext,
              'chatDeletedSuccessfully'.translate(context: bottomSheetContext),
              ToastificationType.success,
            );
            Navigator.pop(bottomSheetContext);
            Navigator.pop(context);
          }
          if (state is DeleteChatFailure) {
            UiUtils.showMessage(
              bottomSheetContext,
              state.errorMessage,
              ToastificationType.error,
            );
            Navigator.pop(bottomSheetContext);
          }
        },
        builder: (bottomSheetContext, state) {
          return ConfirmActionBottomSheet(
            titleText: 'deleteChat'.translate(context: bottomSheetContext),
            questionText: 'deleteChatQuestion'.translate(
              context: bottomSheetContext,
            ),
            descriptionText: 'deleteChatWarning'.translate(
              context: bottomSheetContext,
            ),
            confirmButtonText: 'deleteChat'.translate(
              context: bottomSheetContext,
            ),
            closeButtonText: 'close'.translate(context: bottomSheetContext),
            isInProgress: state is DeleteChatInProgress,
            onTapClose: () {
              Navigator.pop(bottomSheetContext);
            },
            onTapConfirm: () async {
              if (state is DeleteChatInProgress) {
                return;
              }
              await bottomSheetContext.read<DeleteChatCubit>().deleteChat(
                chatUser.partnerId.toString(),
                chatUser.bookingId.toString(),
              );
            },
          );
        },
      ),
    ),
  );
}
