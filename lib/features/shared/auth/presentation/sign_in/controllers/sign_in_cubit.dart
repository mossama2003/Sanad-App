import 'package:easy_localization/easy_localization.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sanad_app/features/shared/auth/data/repos/sign_in/sign_in_repo.dart';
import 'package:sanad_app/features/volunteer/home/presentation/screens/volunteer_home_body.dart';

import '../../../../../../core/helper/app_navigator.dart';
import '../../../../../../core/helper/app_toast.dart';
import '../../../../../../core/network/local/cache/auth_cache.dart';
import '../../../../../../core/network/local/cache/cache_helper.dart';
import '../../../../../../core/network/remote/api/dio_helper.dart';
import '../../../../../../core/shared/controllers/user/app_cubit.dart';
import '../../../../../organization/home/presentation/screens/organization_home_body.dart';
import '../../../data/params/sign_in_param.dart';

part 'sign_in_state.dart';

class SignInCubit extends Cubit<SignInState> {
  SignInCubit(this.repo) : super(SignInInitial());

  final SignInRepo repo;

  static SignInCubit get(BuildContext context) => BlocProvider.of(context);

  final formKey = GlobalKey<FormState>();

  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool obscurePassword = true;

  void updateObscurePassword() {
    obscurePassword = !obscurePassword;
    emit(UpdateObscurePassword());
  }

  /// Removes any leftover token / cookie from a previous (dead) session.
  Future<void> _clearStaleSession() async {
    try {
      await CacheHelper.removeList([
        CacheKeys.accessToken,
        CacheKeys.refreshToken,
        CacheKeys.profileId,
        CacheKeys.userId,
      ]);

      await AuthCache.clearToken();

      await DioHelper.cookieJar.deleteAll();
    } catch (e) {
      debugPrint('CLEAR STALE SESSION ERROR => $e');
    }
  }

  /// Shared post-auth flow: save tokens → fetch user → navigate by role.
  Future<void> _handleAuthSuccess(String accessToken) async {
    final appCubit = AppCubit.get(AppNavigator.context);

    await CacheHelper.save(CacheKeys.accessToken, accessToken);

    final user = await appCubit.getUser();

    if (user == null) {
      emit(Error());
      AppToast.error('shared.sign_in.user_not_found'.tr());
      return;
    }

    if (user.profile?.id != null) {
      await CacheHelper.save(CacheKeys.profileId, user.profile!.id!);
    }

    if (user.id != null) {
      await CacheHelper.save(CacheKeys.userId, user.id!);
    }

    emit(Success());

    AppToast.success('shared.sign_in.account_signed_in'.tr());

    final role = user.role;

    if (role == null) {
      AppToast.error('shared.sign_in.user_role_not_found'.tr());
      return;
    }

    switch (role) {
      case 'volunteer':
        AppNavigator.remove(const VolunteerHomeBody());
        break;

      case 'organization':
        AppNavigator.remove(const OrganizationHomeBody());
        break;

      default:
        AppToast.error('shared.sign_in.unknown_role'.tr());
    }
  }

  Future<void> signIn() async {
    if (!formKey.currentState!.validate()) return;

    emit(Loading());

    await _clearStaleSession();

    final api = await repo.signIn(
      SignInParam(
        email: emailController.text.trim(),
        password: passwordController.text,
      ),
    );

    api.fold(
      (failure) {
        emit(Error());
        AppToast.error(failure.errMessage);
      },
      (auth) async {
        if (auth.access == null || auth.access!.isEmpty) {
          emit(Error());
          AppToast.error('shared.sign_in.user_not_found'.tr());
          return;
        }
        await _handleAuthSuccess(auth.access!);
      },
    );
  }

  Future<void> signInWithGoogle() async {
    try {
      emit(Loading());

      await _clearStaleSession();

      // 1. فتح Google picker
      final googleSignIn = GoogleSignIn(scopes: ['email', 'profile']);
      final account = await googleSignIn.signIn();

      if (account == null) {
        // المستخدم أغلق النافذة
        emit(SignInInitial());
        return;
      }

      // 2. الحصول على idToken
      final auth = await account.authentication;
      final idToken = auth.idToken;

      if (idToken == null || idToken.isEmpty) {
        emit(Error());
        AppToast.error('shared.sign_in.google_token_error'.tr());
        return;
      }

      // 3. إرسال idToken للـ backend
      final api = await repo.signInWithGoogle(idToken);

      api.fold(
        (failure) {
          emit(Error());
          AppToast.error(failure.errMessage);
        },
        (authResponse) async {
          if (authResponse.access == null || authResponse.access!.isEmpty) {
            emit(Error());
            AppToast.error('shared.sign_in.user_not_found'.tr());
            return;
          }
          await _handleAuthSuccess(authResponse.access!);
        },
      );
    } catch (e) {
      debugPrint('GOOGLE SIGN IN ERROR => $e');
      emit(Error());
      AppToast.error('shared.sign_in.google_sign_in_failed'.tr());
    }
  }

  @override
  Future<void> close() {
    emailController.dispose();
    passwordController.dispose();
    return super.close();
  }
}
