import 'package:e_demand/cubits/authentication/authenticationCubit.dart';
import 'package:e_demand/cubits/bookmarkCubits/bookmarkCubit.dart';
import 'package:e_demand/cubits/cart/getCartCubit.dart';
import 'package:e_demand/cubits/userDetailsCubit.dart' show UserDetailsCubit;
import 'package:e_demand/data/repository/authenticationRepository.dart';
import 'package:e_demand/core/analytics/analytics_events.dart';
import 'package:e_demand/core/analytics/clarity_service.dart';
import 'package:e_demand/utils/appQuickActions.dart';
import 'package:e_demand/utils/uiUtils.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

abstract class LogoutState {}

class LogoutInitial extends LogoutState {}

class LogoutLoading extends LogoutState {}

class LogoutSuccess extends LogoutState {}

class LogoutFailure extends LogoutState {}

class LogoutCubit extends Cubit<LogoutState> {
  final AuthenticationRepository authRepository;

  LogoutCubit(this.authRepository) : super(LogoutInitial());

  Future<void> logout(BuildContext context) async {
    try {
      emit(LogoutLoading());
      String fcmId = '';
      try {
        fcmId = await FirebaseMessaging.instance.getToken() ?? '';
      } catch (e) {
        debugPrint('Error getting FCM token during logout: $e');
      }

      AuthenticationCubit? authCubit;
      UserDetailsCubit? userDetailsCubit;
      CartCubit? cartCubit;
      BookmarkCubit? bookmarkCubit;

      try {
        authCubit = context.read<AuthenticationCubit>();
        userDetailsCubit = context.read<UserDetailsCubit>();
        cartCubit = context.read<CartCubit>();
        bookmarkCubit = context.read<BookmarkCubit>();
      } catch (e) {
        debugPrint('Error reading cubit references in logout: $e');
      }

      bool userDataCleared = false;
      try {
        final serverLogoutFailed = await authRepository.logoutUser(
          fcmId: fcmId,
        );
        if (serverLogoutFailed) {
          debugPrint('Server reported an error while logging out.');
        }
      } catch (e) {
        debugPrint('Server logout request failed; clearing local session: $e');
      } finally {
        userDataCleared = await UiUtils.clearUserData();

        authCubit?.checkStatus();
        userDetailsCubit?.clearCubit();
        cartCubit?.clearCartCubit();
        bookmarkCubit?.clearBookMarkCubit();
      }

      if (!userDataCleared) {
        emit(LogoutFailure());
        return;
      }

      try {
        ClarityService.logAction(ClarityActions.logout);
      } catch (e) {
        debugPrint('Error logging logout analytics event: $e');
      }
      try {
        AppQuickActions.createAppQuickActions();
      } catch (e) {
        debugPrint('Error updating app quick actions after logout: $e');
      }

      emit(LogoutSuccess());
    } catch (e) {
      debugPrint('Error in logout method: $e');
      emit(LogoutFailure());
    }
  }
}
