import 'dart:async';
import 'dart:io';

import 'ansi_cli_helper/ansi_cli_helper.dart';
import 'blocks/blocks.dart';
import 'board.dart';

final class Game {
  late Board _board;
  StreamSubscription? _subscription;
  late Block currentBlock; // текущий блок
  late Block nextBlock; // следующий блок
  AnsiCliHelper ansiCliHelper;
  bool _isGameOver = false;
  int score = 0;
  int timeforStep = 500;
  bool _isPaused = false;

  Game(this.ansiCliHelper) {
    currentBlock = getNewRandomBlock();
    nextBlock = getNewRandomBlock();

    _board = Board(
      currentBlock: currentBlock,
      newBlockFunc: newBlock,
      updateScore: updateScore,
      updateBlock: updateBlock,
      gameOver: gameOver,
      ansiCliHelper: ansiCliHelper,
    );
    keyboardEventHandler();
  }

  // Метод обновления блока фигуры
  void updateBlock(Block block) {
    currentBlock = block;
  }

  // Метод обновления счета
  void updateScore() {
    score += 10;
  }

  // Метод генерации новой фигуры
  Block newBlock() {
    currentBlock = nextBlock;
    nextBlock = getNewRandomBlock();
    return currentBlock;
  }

  // Метод для установки прослушивания нажатий клавиш
  // и передачи ASCII-кода нажатой клавиши на уровень ниже
  void keyboardEventHandler() {
    stdin.echoMode = false;
    stdin.lineMode = false;
    _subscription = stdin.listen((data) {
      int key = data.first;

      // 112 == 'p' – пауза/продолжение
      if (key == 112) {
        _isPaused = !_isPaused;
        _drawPauseState();
        return;
      }

      // Во время паузы управление блоком игнорируем
      if (_isPaused) return;

      _board.keyboardEventHandler(key);
    });
  }

  // Метод запуска игры
  Future<bool> start() async {
    // Запускаем игровой цикл
    while (!isGameOver) {
      if (_isPaused) {
        await Future.delayed(const Duration(milliseconds: 100));
        continue;
      }
      nextStep();
      printScore();
      await Future.delayed(Duration(milliseconds: timeforStep));
    }

    // завершаем прослушивание нажатий клавиш
    _subscription?.cancel();
    stdin.echoMode = true;
    stdin.lineMode = true;

    ansiCliHelper.setTextColor(AnsiTextColor.yellow);
    ansiCliHelper.gotoxy(0, 22);
    stdout.write('===============\n'
        '~~~Game Over~~~\n'
        '===============\n');
    ansiCliHelper.setBackgroundColor(AnsiBackgroundColor.blue);
    stdout.writeln('Score: $score ');
    await Future.delayed(const Duration(seconds: 5));
    ansiCliHelper.reset();

    stdout.write('Press r to restart or any other key to quit: ');
    final answer = stdin.readLineSync();

    ansiCliHelper.reset();

    return answer?.trim().toLowerCase() == 'r';
  }

  // Метод вывода текущего счета в игре
  void printScore() {
    ansiCliHelper.gotoxy(30, 10);
    ansiCliHelper.setTextColor(AnsiTextColor.red);
    ansiCliHelper.write('Score:   $score');
    ansiCliHelper.setTextColor(AnsiTextColor.white);
  }

  bool get isGameOver => _isGameOver;

  void gameOver() {
    _isGameOver = true;
    _isPaused = false;
  }

  // Метод обработки шага игрового цикла
  void nextStep() {
    var x = currentBlock.x;
    var y = currentBlock.y;

    if (!_board.isFilledBlock(x, y + 1)) {
      _board.moveBlock(x, y + 1);
    } else {
      _board.clearLine();
      _board.savePresentBoardToCpy();
      _board.newBlock();
      _board.drawBoard();
    }
  }

  void _drawPauseState() {
    ansiCliHelper.gotoxy(30, 8);
    ansiCliHelper.setTextColor(AnsiTextColor.yellow);
    if (_isPaused) {
      ansiCliHelper.write('PAUSED (P to resume)');
    } else {
      ansiCliHelper.write(' ' * 22);
    }
    ansiCliHelper.setTextColor(AnsiTextColor.white);
  }
}