
const { onDocumentWritten, onDocumentCreated } = require("firebase-functions/v2/firestore");
const { initializeApp } = require("firebase-admin/app");
const { getFirestore, FieldValue } = require("firebase-admin/firestore");

initializeApp();

const db = getFirestore();

exports.updateWorkoutStatistics = onDocumentWritten(
  "users/{uid}/workouts/{workoutId}",
  async (event) => {
    const uid = event.params.uid;

    const workoutsSnapshot = await db
      .collection("users")
      .doc(uid)
      .collection("workouts")
      .where("deleted", "==", false)
      .get();

    let totalWorkouts = 0;
    let totalMinutes = 0;
    let totalExercises = 0;

    for (const workoutDoc of workoutsSnapshot.docs) {
      const workout = workoutDoc.data();

      totalWorkouts += 1;
      totalMinutes += workout.durationMinutes || 0;

      if (Array.isArray(workout.exercises)) {
        totalExercises += workout.exercises.length;
      }
    }

    await db
      .collection("users")
      .doc(uid)
      .collection("stats")
      .doc("summary")
      .set({
        totalWorkouts,
        totalMinutes,
        totalExercises,
        updatedAt: FieldValue.serverTimestamp(),
      });

    console.log(
      `Updated workout statistics for ${uid}: ${totalWorkouts} workouts`
    );
  }
);

exports.recordFeedActivity = onDocumentCreated(
  "posts/{postId}",
  async (event) => {
    const snapshot = event.data;

    if (!snapshot) {
      return;
    }

    const post = snapshot.data();
    const postId = event.params.postId;
    const uid = post.authorUid;

    if (!uid) {
      console.log("Post has no author UID.");
      return;
    }

    const activityRef = db
      .collection("users")
      .doc(uid)
      .collection("activity")
      .doc(postId);

    try {
      await activityRef.create({
        type: "post_shared",
        postId,
        audience: post.audience,
        createdAt: FieldValue.serverTimestamp(),
      });

      console.log(
        `Recorded feed activity for post ${postId}`
      );
    } catch (error) {
      if (error.code === 6 || error.code === "already-exists") {
        console.log("Feed activity already recorded.");
        return;
      }

      throw error;
    }
  }
);
