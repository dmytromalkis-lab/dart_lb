import 'dart:isolate';

/// Рахує прості числа не більші за [limit] повільним перебором дільників.
///
/// Свідомо «важке» синхронне обчислення для демонстрації ізолятів.
int countPrimes(int limit) {
  var count = 0;
  for (var n = 2; n <= limit; n++) {
    if (_isPrime(n)) {
      count++;
    }
  }
  return count;
}

bool _isPrime(int n) {
  for (var d = 2; d * d <= n; d++) {
    if (n % d == 0) {
      return false;
    }
  }
  return n >= 2;
}

/// Виконує [countPrimes] в окремому ізоляті.
///
/// Замикання захоплює лише число [limit], яке можна безпечно передати.
Future<int> countPrimesInIsolate(int limit) {
  return Isolate.run(() => countPrimes(limit));
}

/// Глобальна змінна для демонстрації ізоляції пам'яті ізолятів.
int globalCounter = 0;

/// Збільшує [globalCounter] усередині ізолята й повертає її значення там.
Future<int> incrementGlobalInIsolate() {
  return Isolate.run(() {
    globalCounter += 100;
    return globalCounter;
  });
}
