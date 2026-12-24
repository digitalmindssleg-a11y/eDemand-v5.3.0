import 'package:e_demand/app/generalImports.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ChatMessagesList extends StatelessWidget {
  const ChatMessagesList({
    super.key,
    required this.chatUser,
    required this.scrollController,
    required this.currentUserId,
  });

  final ChatUser chatUser;
  final ScrollController scrollController;
  final String currentUserId;

  String _chatQuestionType() {
    switch (chatUser.chatUserType) {
      case ChatUserType.adminSupport:
        return 'customer_admin_support';
      case ChatUserType.providerBooking:
        return 'post_booking';
      case ChatUserType.providerEnquiry:
        return 'pre_booking';
    }
  }

  String? _resolveAvatarUrl(ChatMessage msg) {
    final profile = msg.senderDetails.profile;
    return profile.isNotEmpty ? profile : null;
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ChatMessagesCubit, ChatMessagesState>(
      builder: (context, state) {
        if (state is ChatMessagesFetchSuccess) {
          return Stack(
            children: [
              state.chatMessages.isEmpty
                  ? chatUser.isChatOpen
                        ? _emptyChatWidget(
                            context,
                            state.isBlockedByUser,
                            state.isBlockedByProvider,
                          )
                        : Center(
                            child: NoDataFoundWidget(
                              titleKey: "noChatHistoryFound".translate(
                                context: context,
                              ),
                              subtitleKey: "noChatHistoryFoundDescription"
                                  .translate(context: context),
                            ),
                          )
                  : _buildMessages(context, state),
              Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(top: 25),
                  child: state.moreChatMessageFetchProgress
                      ? _loadingMoreChatsWidget(context)
                      : state.moreChatMessageFetchError
                      ? _loadingMoreErrorWidget(
                          context,
                          onTapRetry: () {
                            context
                                .read<ChatMessagesCubit>()
                                .fetchMoreChatMessages();
                          },
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ],
          );
        }
        if (state is ChatMessagesFetchFailure) {
          return Center(
            child: ErrorContainer(
              errorMessage: state.errorMessage,
              onTapRetry: () {
                context.read<ChatMessagesCubit>().fetchChatMessages();
              },
            ),
          );
        }
        return _buildShimmerLoader();
      },
    );
  }

  Widget _buildMessages(BuildContext context, ChatMessagesFetchSuccess state) {
    return ListView.builder(
      controller: scrollController,
      reverse: true,
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: state.chatMessages.length,
      itemBuilder: (context, index) {
        final bool isOldestMessage = index == state.chatMessages.length - 1;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            //if it's 1st item - reverse scroll so last then show date label
            //or if an item's date is not the same as next item, show date label
            if (isOldestMessage ||
                !state.chatMessages[index].sendOrReceiveDateTime.isSameAs(
                  state.chatMessages[index + 1].sendOrReceiveDateTime,
                ))
              Padding(
                padding: const EdgeInsetsDirectional.only(top: 10, bottom: 5),
                child: Center(
                  child: _buildDateLabel(
                    context,
                    date: state.chatMessages[index].sendOrReceiveDateTime,
                  ),
                ),
              ),
            SingleChatMessageItem(
              key: ValueKey(state.chatMessages[index].id),
              senderId: currentUserId,
              showTime: true,
              chatMessage: state.chatMessages[index],
              isLoading: state.loadingIds.contains(
                state.chatMessages[index].id,
              ),
              isError: state.errorIds.contains(state.chatMessages[index].id),
              avatarUrl: _resolveAvatarUrl(state.chatMessages[index]),
              onRetry: (ChatMessage chatMessage) {
                context.read<ChatMessagesCubit>().sendChatMessage(
                  context: context,
                  chatMessage: chatMessage,
                  chattingWith: chatUser,
                  isRetry: true,
                );
              },
            ),
            if (index == 0) //padding to latest message
              const CustomSizedBox(height: 10),
          ],
        );
      },
    );
  }

  Widget _buildShimmerLoader() {
    return LayoutBuilder(
      builder: (context, boxConstraints) {
        return CustomSizedBox(
          height: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              children: List.generate(
                15,
                (index) => _buildOneChatShimmerLoader(boxConstraints),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildOneChatShimmerLoader(BoxConstraints boxConstraints) {
    final bool isStart = Random().nextBool();
    return Align(
      alignment: isStart
          ? AlignmentDirectional.centerStart
          : AlignmentDirectional.centerEnd,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: CustomShimmerLoadingContainer(
          height: 30,
          width: boxConstraints.maxWidth * 0.8,
          borderRadius: 12,
        ),
      ),
    );
  }

  Widget _buildDateLabel(BuildContext context, {required DateTime date}) {
    final String formattedDate = DateFormat('d MMMM').format(date);
    final String dayLabel;

    if (date.isToday()) {
      dayLabel = "today".translate(context: context);
    } else if (date.isYesterday()) {
      dayLabel = "yesterday".translate(context: context);
    } else {
      dayLabel = '';
    }

    final String labelText = dayLabel.isNotEmpty
        ? '$dayLabel, $formattedDate'
        : formattedDate;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: context.colors.backgroundTertiary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: CustomText(
        labelText,
        color: context.colors.textPrimary,
        fontSize: 12,
        fontWeight: FontWeight.w400,
      ),
    );
  }

  Widget _loadingMoreChatsWidget(BuildContext context) {
    return CustomContainer(
      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 10),
      borderRadius: 12,
      color: context.colors.surfacePrimary,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomSizedBox(
            width: 12,
            height: 12,
            child: CustomCircularProgressIndicator(
              color: context.colors.iconBrand,
            ),
          ),
          const CustomSizedBox(width: 10),
          Flexible(
            child: CustomText(
              "loadingMoreChats".translate(context: context),
              maxLines: 1,
              fontSize: 12,
              color: context.colors.textTertiary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _loadingMoreErrorWidget(
    BuildContext context, {
    required Function() onTapRetry,
  }) {
    return GestureDetector(
      onTap: onTapRetry,
      child: CustomContainer(
        padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 10),
        borderRadius: UiUtils.borderRadiusOf10,
        color: context.colors.surfacePrimary,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.refresh, size: 16, color: context.colors.iconBrand),
            const CustomSizedBox(width: 10),
            Flexible(
              child: CustomText(
                "errorLoadingMoreRetry".translate(context: context),
                maxLines: 1,
                fontSize: 12,
                color: context.colors.textError,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyChatWidget(
    BuildContext context,
    bool isBlockedByUser,
    bool isBlockedByProvider,
  ) {
    if (!isBlockedByUser && !isBlockedByProvider) {
      final chatQuestionsCubit = context.read<GetChatQuestionsCubit>();
      if (chatQuestionsCubit.state is GetChatQuestionsInitial) {
        Future.microtask(() {
          chatQuestionsCubit.fetchChatQuestions(type: _chatQuestionType());
        });
      }
    }
    return const SizedBox.shrink();
  }
}
