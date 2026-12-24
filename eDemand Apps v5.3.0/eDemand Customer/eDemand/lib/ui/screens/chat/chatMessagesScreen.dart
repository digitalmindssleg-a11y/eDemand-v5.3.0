import 'package:e_demand/app/generalImports.dart';
import 'package:e_demand/cubits/chat/submitReportCubit.dart';
import 'package:e_demand/ui/widgets/reportReasonBottomSheet.dart';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'widgets/chatActionSheets.dart';
import 'widgets/chatBookingHeader.dart';
import 'widgets/chatBottomBar.dart';
import 'widgets/chatMessagesList.dart';
import 'widgets/chatMessagesMenu.dart';

class ChatMessagesScreen extends StatefulWidget {
  final ChatUser chatUser;

  const ChatMessagesScreen({super.key, required this.chatUser});

  @override
  State<ChatMessagesScreen> createState() => _ChatMessagesScreenState();

  static CupertinoPageRoute route(RouteSettings routeSettings) {
    final Map<String, dynamic> arguments =
        routeSettings.arguments as Map<String, dynamic>;

    return CupertinoPageRoute(
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (BuildContext context) {
              return ChatMessagesCubit(
                chatRepository: ChatRepository(),
                chatUserCubit: arguments['chatUsersCubit'] as ChatUsersCubit?,
                chatUser: arguments["chatUser"] ?? ChatUser.fromJson({}),
              );
            },
          ),
          BlocProvider(
            create: (context) => GetChatQuestionsCubit(ChatRepository()),
          ),
        ],
        child: ChatMessagesScreen(
          chatUser: arguments["chatUser"] ?? ChatUser.fromJson({}),
        ),
      ),
    );
  }
}

class _ChatMessagesScreenState extends State<ChatMessagesScreen> {
  final _chatMessageSendTextController = TextEditingController();

  late final ScrollController _scrollController = ScrollController()
    ..addListener(_notificationsScrollListener);

  late final currentUserId =
      context.read<UserDetailsCubit>().getUserDetails().id ?? "";

  void _notificationsScrollListener() {
    if (context.read<ChatMessagesCubit>().hasMore()) {
      // nextPageTrigger will have a value equivalent to 70% of the list size.
      final nextPageTrigger = 0.7 * _scrollController.position.maxScrollExtent;

      // _scrollController fetches the next paginated data when the current position of the user on the screen has surpassed
      if (_scrollController.position.pixels > nextPageTrigger) {
        if (mounted) {
          context.read<ChatMessagesCubit>().fetchMoreChatMessages();
        }
      }
    }
  }

  @override
  void initState() {
    Routes.currentRoute = chatMessages;

    Future.delayed(Duration.zero, () {
      fetchChatMessages();
    });

    //register user id with which the current user is talking with
    ChatNotificationsUtils.currentChattingUserHashCode =
        widget.chatUser.hashCode;

    super.initState();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_notificationsScrollListener);
    _scrollController.dispose();
    _chatMessageSendTextController.dispose();
    ChatRepository().markMessageAsRead(
      bookingId: widget.chatUser.bookingId,
      providerId: widget.chatUser.partnerId,
      toAdmin: widget.chatUser.chatUserType == ChatUserType.adminSupport,
    );
    super.dispose();
  }

  void fetchChatMessages() {
    context.read<ChatMessagesCubit>().fetchChatMessages();
  }

  Future<void> handleClick(int item) async {
    final chatMessagesCubit = context.read<ChatMessagesCubit>();
    switch (item) {
      case 0:
        // Check if user is already blocked
        final currentState = chatMessagesCubit.state;
        if (currentState is ChatMessagesFetchSuccess) {
          if (currentState.isBlockedByUser) {
            // Show unblock confirmation
            showUnblockUserSheet(
              context: context,
              chatUser: widget.chatUser,
              chatMessagesCubit: chatMessagesCubit,
              isBlockedByProvider: currentState.isBlockedByProvider,
            );
          } else {
            int reasonCount = 0;
            try {
              final reasons = await ChatRepository().getReportReasons();
              reasonCount = reasons.length;
            } catch (_) {}

            if (!mounted) return;

            if (reasonCount == 0) {
              context.read<SubmitReportCubit>().submitReport(
                providerId: widget.chatUser.partnerId ?? '',
                reasonId: '',
                additionalInfo: '',
              );
              chatMessagesCubit.updateBlockStatus(
                isBlockedByUser: true,
                isBlockedByProvider: currentState.isBlockedByProvider,
              );
              return;
            }

            // Show report reason bottom sheet
            UiUtils.showBottomSheet(
              context: context,
              child: ReportReasonBottomSheet(
                providerId: widget.chatUser.partnerId ?? '',
                isBlocked: currentState.isBlockedByUser,
                onBlockStatusChanged: (isBlocked) {
                  chatMessagesCubit.updateBlockStatus(
                    isBlockedByUser: isBlocked,
                    isBlockedByProvider: currentState.isBlockedByProvider,
                  );
                },
              ),
            );
          }
        }
        break;
      case 1:
        showDeleteChatSheet(
          context: context,
          chatUser: widget.chatUser,
          chatMessagesCubit: chatMessagesCubit,
        );
        break;
    }
  }

  Widget _buildTitle(BuildContext context) {
    final bool isAdminSupport =
        widget.chatUser.chatUserType == ChatUserType.adminSupport;
    return CustomSizedBox(
      width: double.maxFinite,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          if (!isAdminSupport) ...[
            CustomContainer(
              clipBehavior: Clip.antiAlias,
              height: 44,
              width: 44,
              shape: BoxShape.circle,
              child:
                  widget.chatUser.avatar.trim().isEmpty ||
                      widget.chatUser.avatar.toLowerCase() == "null"
                  ? const CustomSvgPicture(svgImage: AppAssets.user)
                  : CustomCachedNetworkImage(
                      networkImageUrl: widget.chatUser.avatar,
                      fit: BoxFit.cover,
                    ),
            ),
            const CustomSizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CustomText(
                  widget.chatUser.userName.translate(context: context),
                  color: context.colors.textPrimary,
                  fontWeight: FontWeight.w500,
                  fontSize: 16.0,
                ),
                if (!isAdminSupport)
                  if (widget.chatUser.chatUserType ==
                      ChatUserType.providerBooking) ...[
                    CustomText(
                      "# ${widget.chatUser.bookingId}",
                      color: context.colors.textBrand,
                      fontSize: 12.0,
                    ),
                  ] else ...[
                    CustomText(
                      "preBookingEnquiries".translate(context: context),
                      color: context.colors.textSecondary,
                      height: 1,
                      fontSize: 12.0,
                    ),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, _) {
        //removing currently talking user's id
        ChatNotificationsUtils.currentChattingUserHashCode = null;

        //clearing current route when going back to make the onTap of notification routing properly work
        Routes.currentRoute = '';
      },
      child: AnnotatedSafeArea(
        isAnnotated: true,
        applyBottomInset: false,
        child: Scaffold(
          appBar: AppBar(
            surfaceTintColor: context.colors.backgroundPrimary,
            automaticallyImplyLeading: false,
            toolbarHeight: MediaQuery.sizeOf(context).height * .08,
            elevation: 0,
            titleSpacing: 2,
            backgroundColor: context.colors.backgroundPrimary,
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1.5),
              child: Container(
                height: 1.5,
                color: context.colors.borderDefault,
              ),
            ),
            leading: UiUtils.getBackArrow(
              backgroundColor: context.colors.backgroundPrimary,
              context,
            ),
            actions: [
              if (widget.chatUser.chatUserType != ChatUserType.adminSupport)
                ChatMessagesMenu(
                  chatUser: widget.chatUser,
                  onSelected: handleClick,
                ),
            ],
            title: _buildTitle(context),
          ),
          bottomNavigationBar: ChatBottomBar(
            chatUser: widget.chatUser,
            textController: _chatMessageSendTextController,
            currentUserId: currentUserId,
          ),
          body: Column(
            children: [
              ChatBookingHeader(chatUser: widget.chatUser),
              Expanded(
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 8, end: 8),
                  child: ChatMessagesList(
                    chatUser: widget.chatUser,
                    scrollController: _scrollController,
                    currentUserId: currentUserId,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
