import 'dart:async';
import 'dart:io';

import 'blocks.dart';
import '../ansi_cli_helper.dart' as ansi;

const int heightBoard = 20; // высота игровой доски
const int widthBoard = 10; // ширина игровой доски

// тип заполнения ячеек игровой доски
const int posFree = 0; // свободное место
const int posFilled = 1; // заполненное место
const int posBoarder = 2; // граница

late List<List<int>> mainBoard; // основная доска
late List<List<int>> mainCpy; // копия основной доски
late List<List<int>> mblock; // блок c фигурой
late List<List<int>> nextBlock; // следующая фигура
late int x; // координата x
late int y; // координата y
bool _isGameOver = false;
bool _isGameRunning = true; // игра окончена
int scoreGame = 0; // набранные очки
int timeforStep = 500;

// подписка на получение нажатия клавиш
StreamSubscription? _subscription;

void drawInitializeBoard() {
  scoreGame = 0; // обнуляем набранные очки
  timeforStep = 500; // сбрасываем скорость
  mainBoard = List.generate(
    heightBoard,
    (_) => List.filled(widthBoard, posFree),
  );
  mainCpy = List.generate(
    heightBoard,
    (_) => List.filled(widthBoard, posFree),
  );
  mblock = List.generate(
    4,
    (_) => List.filled(4, posFree),
  );
  nextBlock = getNewBlock(); // генерируем первую следующую фигуру
  
  initDraw();
}

// Функция для инициализации игры
void initGame() {
  drawInitializeBoard();
  controlUserInput();
}

// Функция для обработки нажатия клавиш
void controlUserInput() {
  _subscription?.cancel();
  stdin.echoMode = false;
  stdin.lineMode = false;
  _subscription = stdin.listen((data) {
    int key = data.first;
    
    switch (key) {
      case 119: // W – поворот фигуры
        rotateBlock();
        break;
      case 97: // A - влево
        if (!isFilledBlock(x - 1, y)) {
          moveBlock(x - 1, y);
        }
        break;
      case 115: // S - вниз
        if (!isFilledBlock(x, y + 1)) {
          moveBlock(x, y + 1);
        }
        break;
      case 100: // D - вправо
        if (!isFilledBlock(x + 1, y)) {
          moveBlock(x + 1, y);
        }
        break;
      case 101: // e - exit
        _exitGame();
        break;
      case 114: // r - restart
        _restartGame();
        break;
      case 32: // space - pause
        _isGameRunning = !_isGameRunning;
        break;
    }
  });
}

Future<void> _exitGame() async {
  _isGameOver = true;
  _subscription?.cancel();
  await Future.delayed(const Duration(seconds: 3));
  ansi.reset();
  exit(0);
}

void _restartGame() {
  _isGameOver = false;
  _isGameRunning = true;
  ansi.reset();
  ansi.hideCursor();
  drawInitializeBoard();
}

void savePresentBoardToCpy() {
  for (int i = 0; i < heightBoard - 1; i++) {
    for (int j = 0; j < widthBoard - 1; j++) {
      mainCpy[i][j] = mainBoard[i][j];
    }
  }
}

void timeReduction() {
  // Устанавливаем скорость в зависимости от набранных очков
  if (scoreGame >= 200) {
    timeforStep = 100;
  } else if (scoreGame >= 150) {
    timeforStep = 150;
  } else if (scoreGame >= 100) {
    timeforStep = 200;
  } else if (scoreGame >= 70) {
    timeforStep = 250;
  } else if (scoreGame >= 50) {
    timeforStep = 300;
  } else if (scoreGame >= 30) {
    timeforStep = 350;
  } else if (scoreGame >= 10) {
    timeforStep = 400;
  }
}

// Функция запуска игрового цикла
Future<void> start() async {
  while (true) { // Бесконечный цикл для поддержки рестартов
    _isGameOver = false;
    _isGameRunning = true;
    
    while (!_isGameOver) {
      if (_isGameRunning) {
        timeReduction(); 
        nextStep();
        await Future.delayed(Duration(milliseconds: timeforStep));
      } else {
        await Future.delayed(Duration(milliseconds: 200));
      }
    }

    ansi.setTextColor(ansi.yellowTColor);
    stdout.write('===============\n'
        '~~~Game Over~~~\n'
        'Press r to restart\n'
        'Press e to exit\n'
        '===============\n');
    ansi.setBackgroundColor(ansi.blueBgColor);
    stdout.writeln('Score: $scoreGame ');

    // Ждем рестарта или выхода
    while (_isGameOver) {
      await Future.delayed(Duration(milliseconds: 100));
    }
    
    // Если вышли из внутреннего цикла, значит игра перезапускается
    ansi.reset();
    ansi.hideCursor();
    drawInitializeBoard();
  }
}

void initDraw() {
  // Заполняем границу игровой зоны на основной 
  // и вспомогательной доске
  for (int i = 0; i <= heightBoard - 2; i++) {
    for (int j = 0; j <= widthBoard - 2; j++) {
      if (j == 0 || j == widthBoard - 2 || i == heightBoard - 2) {
        mainBoard[i][j] = posBoarder;
        mainCpy[i][j] = posBoarder;
      }
    }
  }

  newBlock();
  drawBoard();
}

void drawBoard() {
  ansi.gotoxy(0, 0); // устанавливаем курсор в начало
  
  // Отрисовка игрового поля
  for (int i = 0; i < heightBoard - 2; i++) {
    for (int j = 0; j < widthBoard - 1; j++) {
      switch (mainBoard[i][j]) {
        case posFree:
          stdout.write('⬛');
          break;
        case posFilled:
          stdout.write('⬜');
          break;
        case posBoarder:
          stdout.write('🟥');
          break;
      }
    }
    
    // Отрисовка области для следующей фигуры справа от игрового поля
    if (i >= 2 && i < 8) {
      stdout.write('   '); // отступ между полями
      for (int j = 0; j < 6; j++) {
        if (j == 0 || j == 5 || i == 2 || i == 7) {
          stdout.write('🟦'); // граница области следующей фигуры
        } else if (i >= 3 && i < 7 && j >= 1 && j < 5) {
          // Отрисовка следующей фигуры в центре области
          int blockRow = i - 3;
          int blockCol = j - 1;
          if (blockRow < 4 && blockCol < 4 && nextBlock[blockRow][blockCol] != 0) {
            stdout.write('🟨'); // следующая фигура желтым цветом
          } else {
            stdout.write('⬛'); // пустое место в области фигуры
          }
        } else {
          stdout.write('⬛');
        }
      }
    } else {
      // Заполняем оставшееся пространство справа
      stdout.write('   ${'⬛' * 6}');
    }
    
    stdout.write('\n');
  }
  
  // отрисовываем нижнюю границу
  stdout.write('🟥');
  stdout.write('${'🟥' * 8}');
  stdout.write('   ${'🟦' * 6}\n'); // нижняя граница области следующей фигуры

  // Подпись для следующей фигуры
  ansi.gotoxy(widthBoard * 2 + 3, 1);
  stdout.write('Next:');
  
  ansi.gotoxy(0, heightBoard);
  stdout.write('Score: $scoreGame    ');
  stdout.write('Press r to restart | Press e to exit');
}

// Функция генерации нового блока и добавления его на основную доску
void newBlock() {
  // начальные координаты новой фигуры
  x = 4;
  y = 0;

  // Используем заранее подготовленную следующую фигуру
  mblock = nextBlock;
  // Генерируем новую следующую фигуру
  nextBlock = getNewBlock();

  // добавляем новый блок на основную доску
  for (int i = 0; i < 4; i++) {
    for (int j = 0; j < 4; j++) {
      mainBoard[i][x + j] = mainCpy[i][x + j] + mblock[i][j];

      // проверка на пересечение
      if (mainBoard[i][x + j] > 1) {
        _isGameOver = true; // игра окончена
      }
    }
  }
}

// Функция перемещения фигуры по основной доске
void moveBlock(int x2, int y2) {
  // убираем фигуру с текущей позиции
  for (int i = 0; i < 4; i++) {
    for (int j = 0; j < 4; j++) {
      if (x + j >= 0) {
        mainBoard[y + i][x + j] -= mblock[i][j];
      }
    }
  }

  // устанавливаем новую позицию
  x = x2;
  y = y2;

  // добавляем фигуру на новую позицию
  for (int i = 0; i < 4; i++) {
    for (int j = 0; j < 4; j++) {
      if (x + j >= 0) {
        mainBoard[y + i][x + j] += mblock[i][j];
      }
    }
  }

  drawBoard();
}

// Функция обработки поворота блока
void rotateBlock() {
  // Временный блок с текущей фигурой
  List<List<int>> tmp = List.generate(4, (_) => List.filled(4, 0));

  // Заполняем временный блок
  for (int i = 0; i < 4; i++) {
    for (int j = 0; j < 4; j++) {
      tmp[i][j] = mblock[i][j];
    }
  }

  // Поворачиваем фигуру
  for (int i = 0; i < 4; i++) {
    for (int j = 0; j < 4; j++) {
      mblock[i][j] = tmp[3 - j][i];
    }
  }

  // Проверка на то, что фигура не пересекается с границей
  // или другими блоками ранее помещенных на доску фигур
  if (isFilledBlock(x, y)) {
    // если есть пересечения, то возвращаем старую фигуру
    for (int i = 0; i < 4; i++) {
      for (int j = 0; j < 4; j++) {
        mblock[i][j] = tmp[i][j];
      }
    }
  }

  // Обновляем основную доску
  for (int i = 0; i < 4; i++) {
    for (int j = 0; j < 4; j++) {
      // убираем старую фигуру
      mainBoard[y + i][x + j] -= tmp[i][j];

      // добавляем новую фигуру
      mainBoard[y + i][x + j] += mblock[i][j];
    }
  }

  drawBoard();
}

// Функция очистки заполненных строк
void clearLine() {
  for (int j = 0; j <= heightBoard - 3; j++) {
    // проверка заполненности строки
    int i = 1;
    while (i <= widthBoard - 3) {
      if (mainBoard[j][i] == posFree) {
        break;
      }
      i++;
    }

    if (i == widthBoard - 2) {
      // если строка заполнена
      // очистка строки и сдвиг строк игровой доски вниз
      for (int k = j; k > 0; k--) {
        for (int idx = 1; idx <= widthBoard - 3; idx++) {
          mainBoard[k][idx] = mainBoard[k - 1][idx];
        }
      }
      // увеличение очков
      scoreGame += 10;
    }
  }
}

// Функция проверки возможности сдвига блока в заданном направлении
bool isFilledBlock(int x2, int y2) {
  for (int i = 0; i < 4; i++) {
    for (int j = 0; j < 4; j++) {
      if (mblock[i][j] != 0 && mainCpy[y2 + i][x2 + j] != 0) {
        return true;
      }
    }
  }
  return false;
}

bool get isGameOver => _isGameOver;

// Функция обработки шага игрового цикла
void nextStep() {
  // можно сдвинуть фигуру?
  if (!isFilledBlock(x, y + 1)) {
    // да
    moveBlock(x, y + 1);
  } else {
    // нет
    clearLine();
    savePresentBoardToCpy();
    newBlock();
    drawBoard();
  }
}