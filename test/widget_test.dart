import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project02/app/app.dart';
import 'package:project02/app/app_shell.dart';
import 'package:project02/features/auth/sign_in_screen.dart';
import 'package:project02/features/workouts/log_screen.dart';
import 'package:project02/features/workouts/workout_edit_screen.dart';

void main() {
  testWidgets('Sign-in preview opens the home tabs with empty fields', (
    tester,
  ) async {
    await tester.pumpWidget(const BeastModeApp());

    expect(find.byType(SignInScreen), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(find.byType(AppShell), findsOneWidget);
    expect(find.text('Feed is coming soon.'), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);

    await tester.tap(find.text('Log'));
    await tester.pumpAndSettle();
    expect(find.byType(LogScreen), findsOneWidget);

    await tester.tap(find.text('New Workout'));
    await tester.pumpAndSettle();
    expect(find.byType(WorkoutEditScreen), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(LogScreen), findsOneWidget);
  });
}
