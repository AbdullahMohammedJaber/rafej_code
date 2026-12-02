import 'package:bot_toast/bot_toast.dart';
import 'package:rafeg/util/widgets/app_loader.dart';
import 'package:rafeg/view/shared/widgets/app_toast.dart';

/// Shows a success ([value] = true) or error toast through [AppToast].
void showMessage(String message, {required bool value}) {
  if (value) {
    AppToast.success(message);
  } else {
    AppToast.error(message);
  }
}

showBoatToast() {
  BotToast.showCustomLoading(
    toastBuilder: (wid) {
      return const AppLoader.page();
    },
  );
}

closeAllLoading() {
  BotToast.closeAllLoading();
}
