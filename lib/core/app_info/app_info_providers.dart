import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'app_info.dart';
import 'package_info_app_info_reader.dart';

part 'app_info_providers.g.dart';

@Riverpod(keepAlive: true)
AppInfoReader appInfoReader(Ref ref) {
  return const PackageInfoAppInfoReader();
}
