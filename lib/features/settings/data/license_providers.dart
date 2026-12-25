import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../domain/app_license.dart';
import 'flutter_license_repository.dart';

part 'license_providers.g.dart';

@Riverpod(keepAlive: true)
AppLicenseRepository appLicenseRepository(Ref ref) {
  return const FlutterLicenseRepository();
}

@Riverpod(keepAlive: true)
Future<List<AppLicenseEntry>> appLicenses(Ref ref) {
  return ref.watch(appLicenseRepositoryProvider).loadLicenses();
}
