/// Discriminated union Result wrapper to eliminate uncaught exceptions in ViewModels.
sealed class Result<T> {
  const Result();

  bool get isSuccess => this is Success<T>;
  bool get isFailure => this is Failure<T>;

  T? get valueOrNull => switch (this) {
        Success<T>(value: final v) => v,
        Failure<T>() => null,
      };

  R fold<R>({
    required R Function(T value) onSuccess,
    required R Function(String message, String code) onFailure,
  }) =>
      switch (this) {
        Success<T>(value: final v) => onSuccess(v),
        Failure<T>(message: final m, code: final c) => onFailure(m, c),
      };
}

final class Success<T> extends Result<T> {
  const Success(this.value);
  final T value;
}

final class Failure<T> extends Result<T> {
  const Failure(this.message, {this.code = 'ERROR'});
  final String message;
  final String code;
}
