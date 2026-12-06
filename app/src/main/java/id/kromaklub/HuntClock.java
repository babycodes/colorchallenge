package id.kromaklub;

/** Monotonic time keeps the same camera gate across Activity recreation. */
final class HuntClock {
    static final int UNLOCK_SECONDS = 10;

    static long remaining(long deadline, long now) {
        return Math.max(0, deadline - now);
    }

    static boolean cameraAvailable(long deadline, int durationSeconds, long now) {
        return deadline > 0 && now >= cameraUnlockAt(deadline, durationSeconds);
    }

    static long cameraUnlockAt(long deadline, int durationSeconds) {
        return deadline - (durationSeconds - UNLOCK_SECONDS) * 1000L;
    }

    private HuntClock() {}
}
