import 'package:equatable/equatable.dart';

enum AuthAction { login, sendOtp, resetPassword, changePassword }

enum AuthStatus { initial, loading, success, failure }

class AuthState extends Equatable {
  final AuthStatus status;
  final AuthAction? action;
  final String message;

  /// The successful response body (the whole envelope), when the screen
  /// needs more than the message.
  final dynamic data;

  const AuthState({
    this.status = AuthStatus.initial,
    this.action,
    this.message = '',
    this.data,
  });

  bool isLoading(AuthAction value) =>
      status == AuthStatus.loading && action == value;

  Map<String, dynamic>? get _payload {
    final body = data;
    final inner = body is Map ? body['data'] : null;
    return inner is Map<String, dynamic> ? inner : null;
  }

  /// `auth/otp/send`: how long to wait before the code can be resent.
  int? get resendAfterSeconds {
    final value = _payload?['resendAfterSeconds'];
    return value is int ? value : int.tryParse('${value ?? ''}');
  }

  /// `auth/otp/send` on the test server only: the code itself.
  String? get devCode => _payload?['devCode']?.toString();

  @override
  List<Object?> get props => [status, action, message, data];
}
