import 'api/dio_client.dart';
import 'auth/auth_session.dart';
import 'storage/share_preference.dart';

class Services {
  Services(this.dio, this.sharedPreference, this.session);

  final DioClient dio;
  final SharePreference sharedPreference;
  final AuthSession session;
}
