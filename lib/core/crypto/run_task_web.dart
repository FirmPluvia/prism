Future<T> runOffThread<T>(Future<T> Function() task) {
  return task();
}
