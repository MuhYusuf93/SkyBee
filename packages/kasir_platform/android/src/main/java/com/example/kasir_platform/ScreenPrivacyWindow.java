package com.example.kasir_platform;

import android.app.Activity;
import android.app.Application;
import android.os.Build;
import android.os.Bundle;
import android.view.Choreographer;
import android.view.WindowManager;
import java.util.HashSet;
import java.util.Set;

/** Owns capture protection for Flutter's Activity window on the UI thread. */
final class ScreenPrivacyWindow implements Application.ActivityLifecycleCallbacks {
    private final Set<String> leases = new HashSet<>();
    private Activity activity;
    private boolean paused;
    private boolean retained;
    private int revision;

    void attach(Activity window) {
        activity = window;
        window.getApplication().registerActivityLifecycleCallbacks(this);
        if (isProtected()) setSecure(window, true);
    }

    void detach() {
        if (activity == null) return;
        activity.getApplication().unregisterActivityLifecycleCallbacks(this);
        // The old window may still be used for an outgoing task snapshot.
        activity = null;
        revision++;
    }

    void update(String id, boolean sensitive, Runnable applied, Runnable unavailable) {
        if (sensitive) {
            leases.add(id);
            retained = true;
            revision++;
            Activity window = activity;
            if (window == null) {
                unavailable.run();
                return;
            }
            setSecure(window, true);
            // Let Android process the secure window attributes before Flutter paints the view.
            afterTraversal(() -> {
                if (window == activity && leases.contains(id)) applied.run();
                else unavailable.run();
            });
            return;
        }
        boolean ended = leases.remove(id);
        if (ended && leases.isEmpty()) releaseWhenSafe(applied);
        else applied.run();
    }

    private boolean isProtected() {
        return retained || !leases.isEmpty();
    }

    private void releaseWhenSafe(Runnable finished) {
        final int ticket = ++revision;
        final Activity window = activity;
        if (window == null || paused) {
            finished.run();
            return;
        }
        // Flutter has submitted the replacement frame. Keep the last protected
        // frame out of capture and don't clear during a concurrent task snapshot.
        afterTraversal(() -> {
            if (ticket == revision && window == activity && !paused && leases.isEmpty()) {
                retained = false;
                setSecure(window, false);
            }
            finished.run();
        });
    }

    private static void afterTraversal(Runnable action) {
        Choreographer frames = Choreographer.getInstance();
        frames.postFrameCallback(first -> frames.postFrameCallback(second -> action.run()));
    }

    private static void setSecure(Activity activity, boolean secure) {
        if (secure) activity.getWindow().addFlags(WindowManager.LayoutParams.FLAG_SECURE);
        else activity.getWindow().clearFlags(WindowManager.LayoutParams.FLAG_SECURE);
        if (Build.VERSION.SDK_INT >= 33) activity.setRecentsScreenshotEnabled(!secure);
    }

    @Override public void onActivityResumed(Activity window) {
        if (window != activity) return;
        paused = false;
        if (retained && leases.isEmpty()) releaseWhenSafe(() -> {});
    }

    @Override public void onActivityPaused(Activity window) {
        if (window == activity) paused = true;
    }

    @Override public void onActivityCreated(Activity window, Bundle state) {}
    @Override public void onActivityStarted(Activity window) {}
    @Override public void onActivityStopped(Activity window) {}
    @Override public void onActivitySaveInstanceState(Activity window, Bundle state) {}
    @Override public void onActivityDestroyed(Activity window) {}
}
