import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:dio/dio.dart';

import '../../../../features/shared/auth/data/models/user_model.dart';
import '../../../../features/shared/auth/data/models/user_profile_model.dart';
import '../../../../features/shared/auth/data/models/volunteer_level_model.dart';
import '../../../network/local/cache/auth_cache.dart';
import '../../../network/local/cache/cache_helper.dart';
import '../../../network/remote/api/dio_helper.dart';
import '../../../storage/hive/hive_clear.dart';
import '../../../network/end_points.dart';

part 'app_states.dart';

class AppCubit extends Cubit<AppStates> {
  AppCubit() : super(AppInitialState());

  static AppCubit get(BuildContext context) => BlocProvider.of(context);

  UserModel? user;
  VolunteerLevelModel? volunteerLevel;

  /// True when the server explicitly says the token is not accepted.
  bool _isAuthRejected(int? statusCode) =>
      statusCode == 401 || statusCode == 403;

  // ================= GET USER =================
  Future<UserModel?> getUser() async {
    try {
      var accessToken = CacheHelper.get(CacheKeys.accessToken);

      if (accessToken == null || accessToken.toString().isEmpty) {
        return null;
      }

      Response response = await DioHelper.get(
        url: GET_USER,
        headers: {"Authorization": "Bearer $accessToken"},
      );

      // ================= TOKEN EXPIRED =================
      if (_isAuthRejected(response.statusCode)) {
        // If the refresh is rejected by the server, refreshToken()
        // already clears the dead session.
        final refreshed = await refreshToken();

        if (!refreshed) {
          return null;
        }

        accessToken = CacheHelper.get(CacheKeys.accessToken);

        final retryResponse = await DioHelper.get(
          url: GET_USER,
          headers: {"Authorization": "Bearer $accessToken"},
        );

        if (retryResponse.statusCode == 200) {
          response = retryResponse;
        } else {
          if (_isAuthRejected(retryResponse.statusCode)) {
            await clearSession();
          }

          return null;
        }
      }

      // ================= SUCCESS =================
      if (response.statusCode == 200) {
        user = UserModel.fromJson(response.data);

        // ================= GET VOLUNTEER LEVEL =================
        if (user?.profile is VolunteerProfileModel) {
          final profile = user!.profile as VolunteerProfileModel;
          volunteerLevel = profile.level;
        } else {
          volunteerLevel = null;
        }

        emit(UserLoaded(user!));

        return user;
      }
    } catch (e) {
      // Network / server (5xx) errors: keep the session, just fail this call.
      debugPrint("GET USER ERROR => $e");
    }

    return null;
  }

  // ================= REFRESH TOKEN =================
  Future<bool> refreshToken() async {
    try {
      final response = await DioHelper.post(url: REFRESH_TOKEN);

      if (response.statusCode == 200) {
        final access = response.data?["access"];

        if (access is String && access.isNotEmpty) {
          await CacheHelper.save(CacheKeys.accessToken, access);

          return true;
        }
      }

      // The server explicitly rejected the refresh (expired / missing cookie):
      // the session is dead, so remove the stale tokens.
      if (_isAuthRejected(response.statusCode) || response.statusCode == 400) {
        await clearSession();
      }
    } catch (e) {
      debugPrint("REFRESH TOKEN ERROR => $e");
    }

    return false;
  }

  // ================= CLEAR SESSION =================
  /// Removes tokens, cookies and cached data without emitting any state.
  Future<void> clearSession() async {
    await _clearLocalData();

    user = null;
    volunteerLevel = null;
  }

  // ================= LOG OUT =================
  Future<void> logOut() async {
    try {
      final token = CacheHelper.get(CacheKeys.accessToken);

      await DioHelper.post(
        url: LOG_OUT,
        headers: {"Authorization": "Bearer $token"},
      );
    } catch (e) {
      debugPrint("LOG OUT ERROR => $e");
    }

    await _clearLocalData();

    user = null;
    volunteerLevel = null;

    emit(UserLoggedOut());
  }

  // ================= DELETE ACCOUNT =================
  Future<bool> deleteAccount() async {
    try {
      final token = CacheHelper.get(CacheKeys.accessToken);

      final response = await DioHelper.delete(
        url: DELETE_ACCOUNT,
        headers: {"Authorization": "Bearer $token"},
      );

      if (response.statusCode == 204) {
        await _clearLocalData();

        user = null;
        volunteerLevel = null;

        emit(AccountDeleted());

        return true;
      }
    } catch (e) {
      debugPrint("DELETE ACCOUNT ERROR => $e");
    }

    return false;
  }

  // ================= CLEAR ALL LOCAL DATA =================
  Future<void> _clearLocalData() async {
    /// REMOVE TOKENS
    await CacheHelper.remove(CacheKeys.accessToken);
    await CacheHelper.remove(CacheKeys.refreshToken);
    await AuthCache.clearToken();

    /// REMOVE PROFILE & USER ID
    await CacheHelper.remove(CacheKeys.profileId);
    await CacheHelper.remove(CacheKeys.userId);

    /// CLEAR COOKIES
    await DioHelper.cookieJar.deleteAll();

    /// CLEAR HIVE CACHE
    await HiveClear.clear();
  }
}
