import 'package:url_launcher/url_launcher.dart';

Future<void> openMoMo(String deeplink) async {
  final uri = Uri.parse(deeplink);

  // Try to open using external application mode.
  // launchUrl returns a bool indicating whether the URL was launched.
  try {
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched) {
      print('Không mở được MoMo (launchUrl trả về false). Hãy kiểm tra xem MoMo đã cài chưa hoặc cập nhật AndroidManifest/Info.plist để cho phép scheme "momo".');
    }
  } catch (e) {
    print('Không mở được MoMo: $e');
  }
}