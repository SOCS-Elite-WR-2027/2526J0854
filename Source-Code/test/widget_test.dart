import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stocka/app.dart';

void main() {
  testWidgets('local account registration and sign-in unlock the dashboard', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const StockaApp(firebaseConfigured: false));
    await tester.pumpAndSettle();

    expect(find.text('Stocka'), findsOneWidget);
    expect(find.text('Emergency supplies, ready when needed.'), findsOneWidget);
    expect(find.textContaining('Offline mode'), findsOneWidget);
    expect(find.text('Supply inventory overview'), findsNothing);

    await tester.tap(find.text('Register'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('auth_username_field')),
      'Asha Kumar',
    );
    await tester.enterText(
      find.byKey(const Key('auth_email_field')),
      'asha@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('auth_password_field')),
      'password123',
    );
    await tester.enterText(
      find.byKey(const Key('auth_confirm_password_field')),
      'password123',
    );
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.text('Supply inventory overview'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out').last);
    await tester.pumpAndSettle();

    expect(find.text('Login'), findsWidgets);
    expect(find.text('Supply inventory overview'), findsNothing);

    await tester.enterText(
      find.byKey(const Key('auth_email_field')),
      'asha@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('auth_password_field')),
      'password123',
    );
    await tester.tap(find.text('Login').last);
    await tester.pumpAndSettle();

    expect(find.text('Supply inventory overview'), findsOneWidget);
  });

  testWidgets('wrong password shows an error and keeps the dashboard locked', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const StockaApp(firebaseConfigured: false));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Register'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('auth_username_field')),
      'Asha Kumar',
    );
    await tester.enterText(
      find.byKey(const Key('auth_email_field')),
      'asha@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('auth_password_field')),
      'password123',
    );
    await tester.enterText(
      find.byKey(const Key('auth_confirm_password_field')),
      'password123',
    );
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out').last);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('auth_email_field')),
      'asha@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('auth_password_field')),
      'wrongpassword',
    );
    await tester.tap(find.text('Login').last);
    await tester.pumpAndSettle();

    expect(find.text('The email or password is incorrect.'), findsOneWidget);
    expect(find.text('Supply inventory overview'), findsNothing);
  });
}
