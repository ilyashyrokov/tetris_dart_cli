import 'package:tetris_oop/src/game.dart';
import 'package:tetris_oop/src/ansi_cli_helper/ansi_cli_helper.dart';

Future<void> main(List<String> arguments) async {
  final ansi = AnsiCliHelper();
  ansi.reset();
  ansi.hideCursor();

  var restart = true;
  while (restart) {
    final game = Game(ansi);
    restart = await game.start();
  }

  ansi.reset();
}