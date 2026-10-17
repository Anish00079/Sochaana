import 'firebase_quiz.dart';
import 'online_player_page.dart';

class FirebasePlayerPage extends OnlinePlayerPage {
  FirebasePlayerPage({
    super.key,
    required List<Map<String, dynamic>> categories,
    required super.onConnected,
    required super.onDisconnect,
    super.player,
  }) : super(openApi: () => FirebaseQuizApi.open(categories));
}
