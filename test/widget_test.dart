import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project02/app/app.dart';
import 'package:project02/app/app_shell.dart';
import 'package:project02/features/auth/sign_in_screen.dart';
import 'package:project02/features/feed/share_workout_screen.dart';
import 'package:project02/features/feed/workout_post_card.dart';
import 'package:project02/features/photos/photos_screen.dart';
import 'package:project02/features/photos/workout_photo.dart';
import 'package:project02/features/progress/workout_progress.dart';
import 'package:project02/features/workouts/exercise_edit_screen.dart';
import 'package:project02/features/workouts/log_screen.dart';
import 'package:project02/features/workouts/workout.dart';
import 'package:project02/features/workouts/workout_edit_screen.dart';

void main() {
  testWidgets('Photo loading errors offer a retry for the same source', (
    tester,
  ) async {
    const channel = MethodChannel('beast_mode/photos');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      if (calls.length == 1) {
        throw PlatformException(
          code: 'photo_read',
          message: 'Could not read image.',
        );
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(const MaterialApp(home: PhotosScreen()));

    await tester.tap(find.text('Choose Photo'));
    await tester.pumpAndSettle();
    expect(find.text('Could not read image.'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(calls, ['choosePhoto', 'choosePhoto']);
    expect(find.text('No photo selected.'), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets(
    'Account controls validate reset requests and end the preview session',
    (tester) async {
      await tester.pumpWidget(const BeastModeApp());
      await tester.enterText(find.byType(TextField).first, 'invalid');
      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();
      expect(find.text('Reset Password'), findsOneWidget);
      expect(find.text('invalid'), findsOneWidget);
      await tester.tap(find.text('Send Reset Link'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a valid email address.'), findsOneWidget);
      await tester.enterText(
        find.byType(TextFormField),
        'clarence@example.com',
      );
      await tester.tap(find.text('Send Reset Link'));
      await tester.pumpAndSettle();
      expect(
        find.text('Reset email delivery requires Firebase Auth.'),
        findsOneWidget,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Continue with Google'));
      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();
      expect(
        find.text('Google sign-in requires Firebase Auth.'),
        findsOneWidget,
      );
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Add Profile Photo'));
      await tester.tap(find.text('Add Profile Photo'));
      await tester.pumpAndSettle();
      expect(find.text('Profile Photo'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Sign Out'));
      await tester.tap(find.text('Sign Out'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(AppShell), findsOneWidget);
      await tester.tap(find.text('Sign Out'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Sign Out'));
      await tester.pumpAndSettle();
      expect(find.byType(SignInScreen), findsOneWidget);
      expect(find.byType(AppShell), findsNothing);
      expect(find.byType(BackButton), findsNothing);
    },
  );

  testWidgets('Post options let the viewer block and delete with undo', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AppShell()));

    await tester.tap(find.byTooltip('Post options'));
    await tester.pumpAndSettle();
    expect(find.text('Delete Post'), findsNothing);
    await tester.tap(find.text('Block User'));
    await tester.pumpAndSettle();
    expect(find.text('Beast 4721'), findsNothing);
    expect(find.text('No posts to show.'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Beast 4721'), findsOneWidget);

    await tester.tap(find.text('New Post'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'My update');
    await tester.pump();
    await tester.ensureVisible(find.text('Share Post'));
    await tester.tap(find.text('Share Post'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Post options'));
    await tester.pumpAndSettle();
    expect(find.text('Block User'), findsNothing);
    expect(find.text('Remove Photo'), findsNothing);
    await tester.tap(find.text('Delete Post'));
    await tester.pumpAndSettle();
    expect(find.text('My update'), findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('My update'), findsOneWidget);
  });

  testWidgets('Feed likes toggle and posted comments update the count', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AppShell()));

    await tester.tap(find.text('4 likes'));
    await tester.pumpAndSettle();
    expect(find.text('5 likes'), findsOneWidget);
    await tester.tap(find.text('5 likes'));
    await tester.pumpAndSettle();
    expect(find.text('4 likes'), findsOneWidget);

    await tester.tap(find.text('2 comments'));
    await tester.pumpAndSettle();
    expect(find.text('Comments'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '   ');
    await tester.pump();
    expect(
      tester.widget<IconButton>(find.byTooltip('Post comment')).onPressed,
      isNull,
    );
    await tester.enterText(find.byType(TextField), 'Great session!');
    await tester.pump();
    await tester.tap(find.byTooltip('Post comment'));
    await tester.pumpAndSettle();
    expect(find.text('Great session!'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('3 comments'), findsOneWidget);
    await tester.tap(find.text('3 comments'));
    await tester.pumpAndSettle();
    expect(find.text('Great session!'), findsOneWidget);
  });

  testWidgets(
    'A private workout photo appears only after explicit attachment',
    (tester) async {
      final photo = WorkoutPhoto(
        base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAAD0lEQVR4AQEEAPv/AFB4oAKEAWnAhDHNAAAAAElFTkSuQmCC',
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: ShareWorkoutScreen(
            author: 'Clarence',
            workouts: [
              Workout(
                performedAt: DateTime(2026, 12, 6),
                durationMinutes: 30,
                exercises: [
                  WorkoutExercise(
                    name: 'Squat',
                    photo: photo,
                    sets: const [
                      WorkoutSet(reps: 8, weight: 20, unit: WeightUnit.kg),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      );
      WorkoutPostCard preview() => tester.widget(find.byType(WorkoutPostCard));

      await tester.tap(find.byType(DropdownButtonFormField<Workout>));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Squat').last);
      await tester.pumpAndSettle();
      expect(preview().photo, isNull);

      await tester.ensureVisible(find.text('Add Photo'));
      await tester.tap(find.text('Add Photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Squat'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Use Photo'));
      await tester.tap(find.text('Use Photo'));
      await tester.pumpAndSettle();
      expect(preview().photo, same(photo));

      await tester.ensureVisible(find.text('Manage Photo'));
      await tester.tap(find.text('Manage Photo'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Remove Photo'));
      await tester.tap(find.text('Remove Photo'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Use Photo'));
      await tester.tap(find.text('Use Photo'));
      await tester.pumpAndSettle();
      expect(preview().photo, isNull);
    },
  );

  testWidgets('New Post preview only includes selected workout details', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ShareWorkoutScreen(
          author: 'Clarence',
          workouts: [
            Workout(
              performedAt: DateTime(2026, 12, 6),
              durationMinutes: 30,
              exercises: [
                WorkoutExercise(
                  name: 'Bench Press',
                  sets: const [
                    WorkoutSet(reps: 10, weight: 135, unit: WeightUnit.lb),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
    Finder inPreview(String text) => find.descendant(
      of: find.byType(WorkoutPostCard),
      matching: find.text(text),
    );

    await tester.tap(find.byType(DropdownButtonFormField<Workout>));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Bench Press').last);
    await tester.pumpAndSettle();
    expect(inPreview('Clarence'), findsOneWidget);
    expect(inPreview('Bench Press'), findsNothing);
    expect(inPreview('30 min'), findsNothing);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Share Post'))
          .onPressed,
      isNull,
    );

    await tester.enterText(find.byType(TextField), 'Today’s workout');
    await tester.tap(find.text('Exercise names'));
    await tester.pumpAndSettle();
    expect(inPreview('Today’s workout'), findsOneWidget);
    expect(inPreview('Bench Press'), findsOneWidget);
    expect(inPreview('10 reps'), findsNothing);

    await tester.tap(find.text('Sets and reps'));
    await tester.pumpAndSettle();
    expect(inPreview('10 reps'), findsOneWidget);
    expect(inPreview('10 reps × 135.0 lb'), findsNothing);

    await tester.ensureVisible(find.text('Weights'));
    await tester.tap(find.text('Weights'));
    await tester.pumpAndSettle();
    expect(inPreview('10 reps × 135.0 lb'), findsOneWidget);
    expect(inPreview('Preview · Only me'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Share Post'))
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('Profile assigns a name and saves edits across tabs', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AppShell()));

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.textContaining(RegExp(r'^Beast \d{4}$')), findsOneWidget);
    expect(find.text('Private'), findsOneWidget);

    await tester.tap(find.text('Edit Profile'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '  Clarence  ');
    final unitField = find.byType(DropdownButtonFormField<WeightUnit>);
    await tester.ensureVisible(unitField);
    await tester.tap(unitField);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kilograms (kg)').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save Profile'));
    await tester.tap(find.text('Save Profile'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Log'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New Workout'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Exercise'));
    await tester.pumpAndSettle();
    expect(find.text('kg'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Clarence'), findsOneWidget);
  });

  testWidgets('Sign-in preview opens the home tabs with empty fields', (
    tester,
  ) async {
    await tester.pumpWidget(const BeastModeApp());

    expect(find.byType(SignInScreen), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(find.byType(AppShell), findsOneWidget);
    expect(find.text('New Post'), findsOneWidget);
    expect(find.text('Beast 4721'), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);

    await tester.tap(find.text('New Post'));
    await tester.pumpAndSettle();
    expect(find.byType(ShareWorkoutScreen), findsOneWidget);
    expect(
      find.text('Save a workout in Log to include it in a post.'),
      findsOneWidget,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Log'));
    await tester.pumpAndSettle();
    expect(find.byType(LogScreen), findsOneWidget);

    await tester.tap(find.text('Next Workout'));
    await tester.pumpAndSettle();
    expect(find.text('Insufficient history'), findsOneWidget);
    expect(find.text('Start Blank Workout'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('New Workout'));
    await tester.pumpAndSettle();
    expect(find.byType(WorkoutEditScreen), findsOneWidget);

    await tester.tap(find.text('Save Workout'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a duration greater than zero.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '30');
    await tester.tap(find.text('Add Exercise'));
    await tester.pumpAndSettle();
    expect(find.byType(ExerciseEditScreen), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'Bench Press');
    await tester.enterText(find.byType(TextFormField).at(1), '8');
    await tester.enterText(find.byType(TextFormField).at(2), '135');
    await tester.ensureVisible(find.text('Done'));
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.byType(WorkoutEditScreen), findsOneWidget);
    expect(find.text('Bench Press'), findsOneWidget);
    expect(find.text('1 set'), findsOneWidget);

    await tester.tap(find.text('Bench Press'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Exercise'), findsOneWidget);
    expect(find.text('8'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(1), '10');
    await tester.ensureVisible(find.text('Done'));
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Save Workout'));
    await tester.tap(find.text('Save Workout'));
    await tester.pumpAndSettle();
    expect(find.byType(LogScreen), findsOneWidget);
    expect(find.text('30 min'), findsOneWidget);

    await tester.tap(find.text('Challenges'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Join Challenge'));
    await tester.pumpAndSettle();
    expect(find.text('0 / 3 workouts'), findsOneWidget);
    await tester.tap(find.text('Submit Workout'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('30 min · Bench Press'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 3 workouts'), findsOneWidget);
    expect(
      find.text('No eligible unsubmitted workouts in Log.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    expect(find.text('Total · 1'), findsOneWidget);
    await tester.tap(find.byType(DropdownButtonFormField<ProgressMetric>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Logged minutes').last);
    await tester.pumpAndSettle();
    expect(find.text('Total · 30 min'), findsOneWidget);

    await tester.tap(find.text('Next Workout'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Use Draft'));
    await tester.tap(find.text('Use Draft'));
    await tester.pumpAndSettle();
    expect(find.text('Bench Press'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), '35');
    await tester.ensureVisible(find.text('Save Workout'));
    await tester.tap(find.text('Save Workout'));
    await tester.pumpAndSettle();
    expect(find.text('Total · 65 min'), findsOneWidget);

    await tester.tap(find.text('Feed').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('New Post'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<Workout>));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('30 min').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Workout done');
    await tester.tap(find.text('Workout duration'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Share Post'));
    await tester.tap(find.text('Share Post'));
    await tester.pumpAndSettle();
    expect(find.byType(ShareWorkoutScreen), findsNothing);
    final card = find.byType(WorkoutPostCard);
    expect(
      find.descendant(of: card, matching: find.text('Workout done')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.text('30 min')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.text('Bench Press')),
      findsNothing,
    );
    expect(
      find.descendant(of: card, matching: find.textContaining('Only me')),
      findsOneWidget,
    );

    await tester.tap(find.text('Log'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('30 min'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Workout'), findsOneWidget);
    expect(find.text('30'), findsOneWidget);
    await tester.tap(find.text('Bench Press'));
    await tester.pumpAndSettle();
    expect(find.text('10'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '31');
    await tester.ensureVisible(find.text('Save Workout'));
    await tester.tap(find.text('Save Workout'));
    await tester.pumpAndSettle();

    final workoutTile = find.ancestor(
      of: find.text('31 min'),
      matching: find.byType(ListTile),
    );
    final menu = find.descendant(
      of: workoutTile,
      matching: find.byTooltip('Workout options'),
    );
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('View History'));
    await tester.pumpAndSettle();
    expect(find.text('Revision 2 · Edited'), findsOneWidget);
    await tester.tap(find.text('Revision 1 · Created'));
    await tester.pumpAndSettle();
    expect(find.textContaining('· 30 min'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete Workout'));
    await tester.pumpAndSettle();
    expect(find.text('31 min'), findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('31 min'), findsOneWidget);
  });
}
