import 'dart:async';
import 'dart:math';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';

import '../features/challenges/challenges_screen.dart';
import '../features/feed/feed_repository.dart';
import '../features/feed/feed_screen.dart';
import '../features/feed/share_workout_screen.dart';
import '../features/feed/workout_post.dart';
import '../features/next_workout/next_workout_screen.dart';
import '../features/profile/profile_repository.dart';
import '../features/profile/profile_screen.dart';
import '../features/progress/progress_screen.dart';
import '../features/workouts/log_screen.dart';
import '../features/workouts/workout.dart';
import '../features/workouts/workout_history.dart';
import '../features/workouts/workout_repository.dart';
import '../services/notification_service.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, this.onSignOut});

  final VoidCallback? onSignOut;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const _feedTabIndex = 0;
  static const _logTabIndex = 1;
  static const _challengesTabIndex = 2;
  static const _progressTabIndex = 3;
  static const _profileTabIndex = 4;

  static const _destinations = [
    NavigationDestination(icon: Icon(Icons.dynamic_feed), label: 'Feed'),
    NavigationDestination(icon: Icon(Icons.fitness_center), label: 'Log'),
    NavigationDestination(icon: Icon(Icons.flag_outlined), label: 'Challenges'),
    NavigationDestination(icon: Icon(Icons.show_chart), label: 'Progress'),
    NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
  ];

  int _selectedIndex = _feedTabIndex;

  String _displayName = 'Beast ${1000 + Random().nextInt(9000)}';

  WeightUnit _preferredWeightUnit = WeightUnit.lb;

  final _profileRepository = ProfileRepository();
  final _workoutRepository = WorkoutRepository();
  final _feedRepository = FeedRepository();
  final _workoutHistory = WorkoutHistory();
  final _notificationService = NotificationService.instance;

  List<WorkoutPost> _posts = [];

  StreamSubscription<List<WorkoutRevision>>? _workoutSubscription;

  StreamSubscription<List<WorkoutPost>>? _feedSubscription;

  bool _isLoadingWorkouts = true;
  String? _workoutLoadError;

  @override
  void initState() {
    super.initState();

    _notificationService.requestedScreen.addListener(
      _handleNotificationNavigation,
    );

    _notificationService.foregroundMessage.addListener(
      _showForegroundNotification,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _handleNotificationNavigation();
      }
    });

    _loadProfile();
    _listenToWorkouts();
    _listenToFeed();
  }

  @override
  void dispose() {
    _notificationService.requestedScreen.removeListener(
      _handleNotificationNavigation,
    );

    _notificationService.foregroundMessage.removeListener(
      _showForegroundNotification,
    );

    _workoutSubscription?.cancel();
    _feedSubscription?.cancel();

    super.dispose();
  }

  void _handleNotificationNavigation() {
    final screen = _notificationService.requestedScreen.value;

    if (screen == null || !mounted) return;

    final index = switch (screen) {
      'feed' => _feedTabIndex,
      'challenges' => _challengesTabIndex,
      _ => null,
    };

    _notificationService.requestedScreen.value = null;

    if (index != null) {
      setState(() {
        _selectedIndex = index;
      });
    }
  }

  void _showForegroundNotification() {
    final notification = _notificationService.foregroundMessage.value;

    if (notification == null || !mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${notification.title}: ${notification.body}'),
        action: notification.screen == null
            ? null
            : SnackBarAction(
                label: 'View',
                onPressed: () {
                  _notificationService.requestedScreen.value =
                      notification.screen;
                },
              ),
      ),
    );
  }

  Future<void> _trackEvent(String name, Map<String, Object> parameters) async {
    try {
      await FirebaseAnalytics.instance.logEvent(
        name: name,
        parameters: parameters,
      );
    } catch (error) {
      debugPrint('Analytics event failed: $error');
    }
  }

  Future<void> _loadProfile() async {
    try {
      await _profileRepository.createProfileIfMissing();

      final profile = await _profileRepository.loadProfile();

      if (!mounted || profile == null) return;

      setState(() {
        _displayName = profile['displayName'] as String? ?? _displayName;

        _preferredWeightUnit = profile['preferredUnits'] == 'kg'
            ? WeightUnit.kg
            : WeightUnit.lb;
      });
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not load your profile.')),
      );
    }
  }

  Future<void> _listenToWorkouts() async {
    await _workoutSubscription?.cancel();

    if (!mounted) return;

    _workoutSubscription = _workoutRepository.watchRevisions().listen(
      (revisions) {
        if (!mounted) return;

        setState(() {
          _workoutHistory.loadRevisions(revisions);
          _isLoadingWorkouts = false;
          _workoutLoadError = null;
        });
      },
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('Workout synchronization failed: $error');

        if (!mounted) return;

        setState(() {
          _isLoadingWorkouts = false;
          _workoutLoadError =
              'Could not load workout history. Please try again.';
        });
      },
    );
  }

  void _retryLoadWorkouts() {
    if (_isLoadingWorkouts) return;

    setState(() {
      _isLoadingWorkouts = true;
      _workoutLoadError = null;
    });

    _listenToWorkouts();
  }

  void _listenToFeed() {
    _feedSubscription = _feedRepository.watchPosts().listen(
      (posts) {
        if (!mounted) return;

        setState(() {
          _posts = posts;
        });
      },
      onError: (Object error) {
        debugPrint('Feed synchronization failed: $error');

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not load the feed.')),
        );
      },
    );
  }

  Future<void> _deletePost(WorkoutPost post) async {
    try {
      await _feedRepository.delete(post);

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Post deleted.')));
    } catch (error) {
      debugPrint('Post deletion failed: $error');

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not delete post.')));
    }
  }

  void _removePostPhoto(WorkoutPost post) {
    final index = _posts.indexOf(post);

    if (index < 0 || post.photo == null || !post.hasTextContent) {
      return;
    }

    setState(() {
      _posts[index] = post.withoutPhoto();
    });
  }

  Future<void> _openNewPost() async {
    final post = await Navigator.of(context).push<WorkoutPost>(
      MaterialPageRoute<WorkoutPost>(
        builder: (_) => ShareWorkoutScreen(
          workouts: _workoutHistory.activeWorkouts,
          author: _displayName,
        ),
      ),
    );

    if (!mounted || post == null) return;

    try {
      await _feedRepository.create(post);

      unawaited(_trackEvent('post_shared', {'audience': post.audience.name}));

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Post shared successfully.')),
      );
    } catch (error) {
      debugPrint('Post sharing failed: $error');

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Could not share post.')));
    }
  }

  Future<void> _openNextWorkout() async {
    final workout = await Navigator.of(context).push<Workout>(
      MaterialPageRoute<Workout>(
        builder: (_) => NextWorkoutScreen(
          workouts: _workoutHistory.activeWorkouts,
          preferredWeightUnit: _preferredWeightUnit,
        ),
      ),
    );

    if (!mounted || workout == null) return;

    await _saveWorkout(workout, source: 'next_workout');
  }

  Future<void> _saveWorkout(Workout workout, {String source = 'log'}) async {
    final now = DateTime.now();

    final previousRevisions = _workoutHistory.revisionsFor(workout.id);

    final previewHistory = WorkoutHistory();
    previewHistory.loadRevisions(previousRevisions);
    previewHistory.save(workout, now);

    final updatedRevisions = previewHistory.revisionsFor(workout.id);

    if (updatedRevisions.length == previousRevisions.length) {
      return;
    }

    try {
      await _workoutRepository.saveRevision(updatedRevisions.last);

      if (!mounted) return;

      setState(() {
        _workoutHistory.save(workout, now);
      });

      unawaited(
        _trackEvent('workout_saved', {
          'source': source,
          'exercise_count': workout.exercises.length,
        }),
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Workout saved successfully!')),
      );
    } catch (error) {
      debugPrint('Workout save failed: $error');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save workout. Please try again.'),
        ),
      );
    }
  }

  Future<bool> _changeWorkoutStatus(int id, {required bool deleted}) async {
    final revisions = _workoutHistory.revisionsFor(id);

    if (revisions.isEmpty) return false;

    final isDeleted = revisions.last.change == WorkoutChange.deleted;

    if (isDeleted == deleted) return false;

    final now = DateTime.now();

    final revision = WorkoutRevision(
      workout: revisions.last.workout,
      change: deleted ? WorkoutChange.deleted : WorkoutChange.restored,
      recordedAt: now,
    );

    try {
      await _workoutRepository.saveRevision(revision);

      if (!mounted) return false;

      setState(() {
        if (deleted) {
          _workoutHistory.delete(id, now);
        } else {
          _workoutHistory.restore(id, now);
        }
      });

      return true;
    } catch (error) {
      debugPrint('Workout status update failed: $error');
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _destinations[_selectedIndex].label;
    final workouts = _workoutHistory.activeWorkouts;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (_selectedIndex == _feedTabIndex)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 12),
              child: TextButton.icon(
                onPressed: _openNewPost,
                icon: const Icon(Icons.add),
                label: const Text('New Post'),
              ),
            ),
        ],
      ),
      body: _isLoadingWorkouts
          ? const Center(child: CircularProgressIndicator())
          : _workoutLoadError != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_workoutLoadError!),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _retryLoadWorkouts,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            )
          : IndexedStack(
              index: _selectedIndex,
              children: [
                for (final (index, destination) in _destinations.indexed)
                  if (index == _feedTabIndex)
                    FeedScreen(
                      posts: _posts,
                      displayName: _displayName,
                      repository: _feedRepository,
                      onDeletePost: _deletePost,
                      onRemovePhoto: _removePostPhoto,
                    )
                  else if (index == _logTabIndex)
                    LogScreen(
                      history: _workoutHistory,
                      onWorkoutSaved: _saveWorkout,
                      onWorkoutDeleted: (id) =>
                          _changeWorkoutStatus(id, deleted: true),
                      onWorkoutRestored: (id) =>
                          _changeWorkoutStatus(id, deleted: false),
                      onNextWorkout: _openNextWorkout,
                      preferredWeightUnit: _preferredWeightUnit,
                    )
                  else if (index == _challengesTabIndex)
                    ChallengesScreen(workouts: workouts)
                  else if (index == _progressTabIndex)
                    ProgressScreen(
                      workouts: workouts,
                      weightUnit: _preferredWeightUnit,
                      onNextWorkout: _openNextWorkout,
                    )
                  else if (index == _profileTabIndex)
                    ProfileScreen(
                      displayName: _displayName,
                      onSignOut: widget.onSignOut,
                      onProfileSaved: (name, unit) {
                        setState(() {
                          _displayName = name;
                          _preferredWeightUnit = unit;
                        });
                      },
                    )
                  else
                    Center(child: Text('${destination.label} is coming soon.')),
              ],
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        destinations: _destinations,
      ),
    );
  }
}
