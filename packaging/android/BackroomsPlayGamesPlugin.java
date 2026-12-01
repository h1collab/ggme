package com.godot.game;

import android.app.Activity;
import android.content.Context;
import android.content.Intent;
import android.os.SystemClock;
import android.util.Log;
import android.widget.Toast;

import com.google.android.gms.common.GoogleApiAvailability;
import com.google.android.gms.common.ConnectionResult;
import com.google.android.gms.games.PlayGames;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.Set;

/** Native connection to Play Games Services v2. The game save, not Google, owns earned keys. */
public final class BackroomsPlayGamesPlugin extends GodotPlugin {
    private static final String LOG = "BackroomsPGS";
    private static final int REQUEST_ACHIEVEMENTS = 0x3168;
    private static final long PACE_MS = 1250;
    private static final long RETRY_MAX_MS = 60000;
    // All these collections and flags are read/written on Android's main thread only.
    private final Map<String, String> earned = new LinkedHashMap<>();
    private final Set<String> acknowledged = new HashSet<>();
    private boolean checkingAuth;
    private boolean opening;
    private boolean submitting;
    private long nextAttempt;
    private int failures;
    private volatile String status = "Checking sign-in";

    @UsedByGodot public String getStatus() {
        return status;
    }

    public BackroomsPlayGamesPlugin(Godot godot) {
        super(godot);
        // The SDK's merged PlayGamesInitProvider handles process-start initialization.
    }

    @Override public String getPluginName() {
        return "BackroomsPlayGamesNative";
    }

    @UsedByGodot public boolean isConfigured() {
        // This singleton is only registered when the build configuration validated every ID.
        return true;
    }

    @UsedByGodot public void syncUnlocked(String keyList) {
        Activity activity = getActivity();
        if (activity == null) return;
        activity.runOnUiThread(() -> {
            if (activity.isFinishing() || activity.isDestroyed() || keyList == null) return;
            for (String key : keyList.split(",")) {
                if (earned.containsKey(key)) continue;
                int id = BackroomsPlayGamesIds.resourceId(key);
                if (id != 0) earned.put(key, activity.getString(id));
            }
            checkAndFlush(activity);
        });
    }

    @UsedByGodot public void openAchievements() {
        Activity activity = getActivity();
        if (activity == null) return;
        activity.runOnUiThread(() -> {
            if (opening || activity.isFinishing() || activity.isDestroyed()) return;
            if (!usable(activity)) {
                status = "Google Play Games unavailable";
                toast(activity, "Google Play Games is unavailable on this device.");
                return;
            }
            if (!activity.hasWindowFocus()) return;
            opening = true;
            status = "Opening Google Play";
            PlayGames.getGamesSignInClient(activity).isAuthenticated().addOnCompleteListener(result -> {
                if (!foreground(activity)) { opening = false; return; }
                if (result.isSuccessful() && result.getResult().isAuthenticated()) {
                    showList(activity);
                    return;
                }
                // Sign-in/profile creation is explicit, never triggered by unlocking a reward.
                PlayGames.getGamesSignInClient(activity).signIn().addOnCompleteListener(signIn -> {
                    if (activity.isFinishing() || activity.isDestroyed()) { opening = false; return; }
                    if (signIn.isSuccessful() && signIn.getResult().isAuthenticated()) {
                        acknowledged.clear();
                        failures = 0;
                        nextAttempt = 0;
                        showList(activity);
                    } else {
                        opening = false;
                        status = "Not signed in - local progress saved";
                        toast(activity, "Not signed in. Your in-game achievements are still saved.");
                    }
                });
            });
        });
    }

    private boolean usable(Activity activity) {
        return !activity.isFinishing() && !activity.isDestroyed()
            && GoogleApiAvailability.getInstance().isGooglePlayServicesAvailable(activity)
                == ConnectionResult.SUCCESS;
    }

    private boolean foreground(Activity activity) {
        return !activity.isFinishing() && !activity.isDestroyed() && activity.hasWindowFocus();
    }

    private void checkAndFlush(Activity activity) {
        if (!foreground(activity) || checkingAuth || opening || submitting
                || SystemClock.elapsedRealtime() < nextAttempt) return;
        if (!usable(activity)) {
            status = "Google Play Games unavailable";
            nextAttempt = SystemClock.elapsedRealtime() + RETRY_MAX_MS;
            return;
        }
        checkingAuth = true;
        PlayGames.getGamesSignInClient(activity).isAuthenticated().addOnCompleteListener(result -> {
            checkingAuth = false;
            if (!foreground(activity) || opening) return;
            if (result.isSuccessful() && result.getResult().isAuthenticated()) {
                flushOne(activity);
            } else {
                status = result.isSuccessful() ? "Not signed in - local progress saved"
                    : "Could not check sign-in - will retry";
                backOff();
            }
            // Never prompt for sign-in from periodic sync or gameplay.
        });
    }

    private void flushOne(Activity activity) {
        if (!foreground(activity) || opening || submitting) return;
        for (Map.Entry<String, String> reward : earned.entrySet()) {
            String key = reward.getKey();
            if (acknowledged.contains(key)) continue;
            submitting = true;
            status = "Signed in - syncing achievements";
            PlayGames.getAchievementsClient(activity).unlockImmediate(reward.getValue())
                .addOnCompleteListener(result -> {
                    submitting = false;
                    if (result.isSuccessful()) {
                        acknowledged.add(key);
                        failures = 0;
                        nextAttempt = SystemClock.elapsedRealtime() + PACE_MS;
                        status = "Synced " + acknowledged.size() + " / " + earned.size();
                        if (acknowledged.size() < earned.size() && foreground(activity) && !opening) {
                            activity.getWindow().getDecorView().postDelayed(
                                () -> checkAndFlush(activity), PACE_MS);
                        }
                    } else {
                        status = "Sync failed - local progress saved; will retry";
                        backOff();
                    }
                });
            return;
        }
        status = earned.isEmpty() ? "Signed in - no in-game achievements yet"
            : "Synced " + acknowledged.size() + " / " + earned.size();
        nextAttempt = SystemClock.elapsedRealtime() + 15000;
    }

    private void backOff() {
        failures = Math.min(failures + 1, 5);
        nextAttempt = SystemClock.elapsedRealtime() + Math.min(RETRY_MAX_MS, 5000L << failures);
    }

    private void showList(Activity activity) {
        status = "Signed in - opening Google Play";
        PlayGames.getAchievementsClient(activity).getAchievementsIntent().addOnCompleteListener(result -> {
            opening = false;
            if (activity.isFinishing() || activity.isDestroyed()) return;
            if (result.isSuccessful() && result.getResult() != null) {
                try {
                    Intent intent = result.getResult();
                    activity.startActivityForResult(intent, REQUEST_ACHIEVEMENTS);
                    return;
                } catch (RuntimeException e) {
                    Log.w(LOG, "Achievement activity could not open", e);
                }
            }
            status = "Could not open Google Play";
            toast(activity, "Could not open Google Play Games. Your in-game achievements are still saved.");
        });
    }

    private static void toast(Context context, String message) {
        Toast.makeText(context.getApplicationContext(), message, Toast.LENGTH_SHORT).show();
    }
}
