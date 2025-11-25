# Create directories
$dirs = @(
    "lib/config",
    "lib/core/widgets",
    "lib/core/themes",
    "lib/core/utils",
    "lib/core/helpers",
    "lib/core/services",
    "lib/data/models",
    "lib/data/repositories",
    "lib/modules/auth",
    "lib/modules/home/widget",
    "lib/modules/comic/widget",
    "lib/modules/search",
    "lib/modules/library",
    "lib/modules/payment",
    "lib/modules/profile",
    "lib/modules/comment",
    "lib/state",
    "lib/routes"
)

foreach ($dir in $dirs) {
    New-Item -ItemType Directory -Force -Path $dir
}

# Create base config files
$files = @(
    "lib/main.dart",
    "lib/config/app_colors.dart",
    "lib/config/app_routes.dart",
    "lib/config/app_constants.dart",
    "lib/config/firebase_options.dart",
    "lib/core/utils/validators.dart",
    "lib/core/utils/formatters.dart",
    "lib/core/utils/logger.dart",
    "lib/core/services/auth_service.dart",
    "lib/core/services/firestore_service.dart",
    "lib/core/services/storage_service.dart",
    "lib/core/services/payment_service.dart",
    "lib/data/models/user_model.dart",
    "lib/data/models/comic_model.dart",
    "lib/data/models/chapter_model.dart",
    "lib/data/models/payment_model.dart",
    "lib/data/repositories/user_repository.dart",
    "lib/data/repositories/comic_repository.dart",
    "lib/data/repositories/chapter_repository.dart",
    "lib/data/repositories/payment_repository.dart",
    "lib/state/auth_controller.dart",
    "lib/state/home_controller.dart",
    "lib/state/comic_controller.dart",
    "lib/state/reader_controller.dart",
    "lib/state/payment_controller.dart",
    "lib/state/profile_controller.dart",
    "lib/routes/app_router.dart"
)

foreach ($file in $files) {
    Set-Content -Path $file -Value ""
}

# Scaffold screens for each module
$screenList = @{
    "auth/login_screen.dart" = "Login";
    "auth/register_screen.dart" = "Register";
    "auth/forgot_password_screen.dart" = "ForgotPassword";
    "home/home_screen.dart" = "Home";
    "comic/comic_detail_screen.dart" = "ComicDetail";
    "comic/chapters_screen.dart" = "Chapters";
    "comic/reader_screen.dart" = "Reader";
    "search/search_screen.dart" = "Search";
    "library/library_screen.dart" = "Library";
    "library/history_screen.dart" = "History";
    "payment/store_screen.dart" = "Store";
    "payment/vip_screen.dart" = "Vip";
    "payment/payment_history_screen.dart" = "PaymentHistory";
    "profile/profile_screen.dart" = "Profile";
    "profile/edit_profile_screen.dart" = "EditProfile";
    "comment/comment_screen.dart" = "Comment";
}

foreach ($screen in $screenList.GetEnumerator()) {
    $name = $screen.Value
    $path = "lib/modules/" + $screen.Key
    $content = @"
import 'package:flutter/material.dart';

class ${name}Screen extends StatelessWidget {
  const ${name}Screen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('$name')),
      body: const Center(
        child: Text('$name Screen'),
      ),
    );
  }
}
"@
    Set-Content -Path $path -Value $content
}

Write-Host "🎉 Flutter project full structure + scaffold generated successfully!"
