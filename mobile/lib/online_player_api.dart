import 'package:nepal_quiz_api/nepal_quiz_api.dart';

abstract class OnlinePlayerApi extends NepalQuizApi {
  OnlinePlayerApi(super.baseUrl);
  String? get userId;
  bool get isGuest => true;
  Future<Map<String, dynamic>> connectPlayer(String name, String province);
}
