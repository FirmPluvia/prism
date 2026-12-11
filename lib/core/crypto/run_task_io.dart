import 'dart:isolate';

Future<T> runOffThread<T>(Future<T> Function() task) {
  return Isolate.run(task);
}
