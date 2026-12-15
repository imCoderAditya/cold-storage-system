/// An error that is safe to show to the client.
class ApiError implements Exception {
  ApiError(this.status, this.code, this.message);

  final int status;
  final String code;
  final String message;

  static ApiError invalid(String message) => ApiError(422, 'validation_failed', message);
  static ApiError unauthorized([String message = 'Sign in again']) =>
      ApiError(401, 'unauthorized', message);
  static ApiError forbidden([String message = 'You do not have permission']) =>
      ApiError(403, 'forbidden', message);
}
