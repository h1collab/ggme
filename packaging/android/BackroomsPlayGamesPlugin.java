package com.godot.game;

import android.app.Activity;
import android.content.Context;
import android.content.Intent;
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
    // All these collections and flags are read/written on Android's main thread only.
    private final Map<String, String> earned = new LinkedHashMap<>();
    private final Set<String> inFlight = new HashSet<>();
    private final Set<String> acknowledged = new HashSet<>();
    private boolean checkingAuth;
    private boolean opening;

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
            if (!usable(activity) || keyList == null || keyList.isEmpty()) return;
            for (String key : keyList.split(",")) {
                if (earned.containsKey(key) || !key.matches("[a-z][a-z0-9_]{1,39}") || key.equals("project_id")) continue;
                String resource = "backrooms_pgs_" + key;
                int id = activity.getResources().getIdentifier(resource, "string", activity.getPackageName());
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
                toast(activity, "Google Play Games is unavailable on this device.");
                return;
            }
            opening = true;
            PlayGames.getGamesSignInClient(activity).isAuthenticated().addOnCompleteListener(result -> {
                if (activity.isFinishing() || activity.isDestroyed()) { opening = false; return; }
                if (result.isSuccessful() && result.getResult().isAuthenticated()) {
                    showList(activity);
                    return;
                }
                // Sign-in/profile creation is explicit, never triggered by unlocking a reward.
                PlayGames.getGamesSignInClient(activity).signIn().addOnCompleteListener(signIn -> {
                    if (activity.isFinishing() || activity.isDestroyed()) { opening = false; return; }
                    if (signIn.isSuccessful() && signIn.getResult().isAuthenticated()) {
                        acknowledged.clear();
                        showList(activity);
                    } else {
                        opening = false;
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

    private void checkAndFlush(Activity activity) {
        if (checkingAuth || opening) return;
        boolean hasWork = earned.keySet().stream()
            .anyMatch(key -> !inFlight.contains(key) && !acknowledged.contains(key));
        if (!hasWork) return;
        checkingAuth = true;
        PlayGames.getGamesSignInClient(activity).isAuthenticated().addOnCompleteListener(result -> {
            checkingAuth = false;
            if (activity.isFinishing() || activity.isDestroyed()) return;
            if (result.isSuccessful() && result.getResult().isAuthenticated()) flush(activity);
            // No prompting or gameplay interruptions when authentication is unavailable.
        });
    }

    private void flush(Activity activity) {
        for (Map.Entry<String, String> reward : earned.entrySet()) {
            String key = reward.getKey();
            if (acknowledged.contains(key) || !inFlight.add(key)) continue;
            PlayGames.getAchievementsClient(activity).unlockImmediate(reward.getValue())
                .addOnCompleteListener(result -> {
                    inFlight.remove(key);
                    if (result.isSuccessful()) acknowledged.add(key);
                    // The save survives app restarts. A failed operation is retried on resume
                    // or by the Godot bridge's low-frequency sync; it is never marked earned here.
                });
        }
    }

    private void showList(Activity activity) {
        flush(activity);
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
            toast(activity, "Could not open Google Play Games. Your in-game achievements are still saved.");
        });
    }

    private static void toast(Context context, String message) {
        Toast.makeText(context.getApplicationContext(), message, Toast.LENGTH_SHORT).show();
    }
}
