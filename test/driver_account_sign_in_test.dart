// A partner's driver account is limited to the Velix Driver app: the customer app stops it at
// sign-in with a message, rather than letting it in to be refused on every screen.
import 'package:flutter_test/flutter_test.dart';
import 'package:velix_core/velix_core.dart';
import 'package:velix_user/providers/user_app_providers.dart';

class FakeAuth implements IAuthRepository {
  FakeAuth({this.role = UserRole.user, this.saved});
  final UserRole role;
  final UserModel? saved;
  int signOuts = 0;

  static UserModel user(UserRole role) =>
      UserModel(id: 'u1', fullName: 'Tunde Bello', email: 'tunde@example.com', phone: '+2348000000000', role: role);

  @override
  Future<UserModel?> getCurrentUser({bool refresh = false}) async => saved;
  @override
  Future<UserModel> signIn({required String email, required String password}) async => user(role);
  @override
  Future<void> signOut() async => signOuts++;
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

void main() {
  test('a customer signs in', () async {
    final auth = FakeAuth();
    final n = AuthNotifier(auth);
    await n.ready;
    expect(await n.signIn('a@example.com', 'secret'), isTrue);
    expect(auth.signOuts, 0);
  });

  test('a driver account is refused, signed out, and told to use the driver app', () async {
    final auth = FakeAuth(role: UserRole.driver);
    final n = AuthNotifier(auth);
    await n.ready;
    expect(await n.signIn('tunde@example.com', 'secret'), isFalse);
    expect(n.state.isAuthenticated, isFalse);
    expect(n.state.error, AuthNotifier.driverAccountMessage);
    expect(auth.signOuts, 1);
  });

  test('a saved driver session is signed out at launch', () async {
    final auth = FakeAuth(saved: FakeAuth.user(UserRole.driver));
    final n = AuthNotifier(auth);
    await n.ready;
    expect(n.state.isAuthenticated, isFalse);
    expect(auth.signOuts, 1);
  });

  test('DRIVER from the server parses as a driver, and survives a save and load', () {
    final u = UserModel.fromJson({'id': 'u1', 'email': 'd@example.com', 'user_type': 'driver'});
    expect(u.role, UserRole.driver);
    expect(UserModel.fromJson(u.toJson()).role, UserRole.driver);
  });
}
