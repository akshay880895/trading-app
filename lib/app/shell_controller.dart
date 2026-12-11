import 'package:flutter/foundation.dart';

class ShellController extends ChangeNotifier {
  int index = 0;

  void select(int next) {
    if (next < 0 || next > 3 || next == index) return;
    index = next;
    notifyListeners();
  }
}
