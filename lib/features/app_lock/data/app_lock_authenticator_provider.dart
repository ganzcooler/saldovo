import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../domain/app_lock_authenticator.dart';
import 'local_auth_app_lock_authenticator.dart';

part 'app_lock_authenticator_provider.g.dart';

@Riverpod(keepAlive: true)
AppLockAuthenticator appLockAuthenticator(Ref ref) {
  return LocalAuthAppLockAuthenticator();
}
