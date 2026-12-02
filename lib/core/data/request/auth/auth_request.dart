/// Why a WhatsApp code is sent (`otpType` of `POST auth/otp/send`).
enum OtpType {
  register('Register'),
  resetPassword('ResetPassword');

  final String apiValue;

  const OtpType(this.apiValue);
}

/// Body of `POST auth/login`. The backend signs in by phone number only.
class LoginRequest {
  final String phoneNumber;
  final String password;

  const LoginRequest({required this.phoneNumber, required this.password});

  Map<String, dynamic> toJson() => {
    'phoneNumber': phoneNumber,
    'password': password,
  };
}

/// Body of `POST auth/otp/send`.
class SendOtpRequest {
  final String phoneNumber;
  final OtpType type;

  const SendOtpRequest({required this.phoneNumber, required this.type});

  Map<String, dynamic> toJson() => {
    'phoneNumber': phoneNumber,
    'otpType': type.apiValue,
  };
}

/// Body of `POST auth/change-password` (signed in). Required on the first
/// login of employees and drivers (`mustChangePassword`).
class ChangePasswordRequest {
  final String currentPassword;
  final String newPassword;

  const ChangePasswordRequest({
    required this.currentPassword,
    required this.newPassword,
  });

  Map<String, dynamic> toJson() => {
    'currentPassword': currentPassword,
    'newPassword': newPassword,
  };
}

/// Body of `POST auth/reset-password`: the code is checked here, there is no
/// separate verify call.
class ResetPasswordRequest {
  final String phoneNumber;
  final String code;
  final String newPassword;

  const ResetPasswordRequest({
    required this.phoneNumber,
    required this.code,
    required this.newPassword,
  });

  Map<String, dynamic> toJson() => {
    'phoneNumber': phoneNumber,
    'code': code,
    'newPassword': newPassword,
  };
}
