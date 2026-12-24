import 'package:version/version.dart';

bool isUpdateAvailable({
  required String currentVersion,
  required String? latestVersion,
}) {
  if (latestVersion == null || latestVersion.trim().isEmpty) {
    return false;
  }

  try {
    return Version.parse(latestVersion.trim()) >
        Version.parse(currentVersion.trim());
  } on FormatException {
    return false;
  }
}
