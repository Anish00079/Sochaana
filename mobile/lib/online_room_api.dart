abstract interface class OnlineRoomApi {
  String? get userId;
  Future<Map<String, dynamic>> roomAction(
    String action, [
    Map<String, dynamic> data = const {},
  ]);
}
