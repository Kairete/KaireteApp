import 'package:get/get.dart';

class BlogChangeSignal {
  static final revision = 0.obs;
  static void notify() => revision.value++;
}
