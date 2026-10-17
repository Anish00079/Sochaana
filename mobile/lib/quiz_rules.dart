const maxRoundQuestions = 10;
const passMark = 60;

class RoundResult {
  const RoundResult(this.correct, this.total);
  final int correct, total;
  bool get passed => total > 0 && correct * 100 >= total * passMark;
  int get needed => (total * passMark + 99) ~/ 100;
  double get percentage => total == 0 ? 0 : correct * 100 / total;
  String get label => percentage.toStringAsFixed(percentage % 1 == 0 ? 0 : 1);
}
