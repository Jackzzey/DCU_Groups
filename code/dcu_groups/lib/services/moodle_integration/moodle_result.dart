class MoodleResult<T> {
  final T? data;
  final String? error;

  MoodleResult({this.data, this.error});
  bool get ok => error == null;
}