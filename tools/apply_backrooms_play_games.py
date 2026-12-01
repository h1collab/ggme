#!/usr/bin/env python3
"""Overlay Google Play Games Services v2 on a Godot Android Gradle template.

Both Play Console inputs are optional as a pair. With neither, the Gradle
template remains offline: no SDK, provider, plugin registration or extra
permission. Reloading an existing template safely removes a previous overlay.
"""

import argparse
import json
import os
from pathlib import Path
import re
import sys
import xml.etree.ElementTree as ET

REPO = Path(__file__).resolve().parents[1]
KEYS = (
    "first_exit",
    "dont_look_back",
    "that_door_wasnt_there",
    "it_saw_you",
    "you_never_left",
    "steel_door",
    "power_restored",
    "on_the_air",
    "below_the_surface",
    "floor_1000",
)
PROJECT_ID = "BACKROOMS_PGS_PROJECT_ID"
ACHIEVEMENTS = "BACKROOMS_PGS_ACHIEVEMENT_IDS"
PGS_VERSION = "22.1.0"
JAVA = "BackroomsPlayGamesPlugin.java"
JAVA_IDS = "BackroomsPlayGamesIds.java"


def load_config() -> tuple[str, dict[str, str]]:
    project_id = os.environ.get(PROJECT_ID, "").strip()
    raw = os.environ.get(ACHIEVEMENTS, "").strip()
    if not project_id and not raw:
        return "", {}
    if not re.fullmatch(r"[1-9][0-9]{5,19}", project_id) or not raw:
        raise ValueError(f"{PROJECT_ID} must be a numeric Play Games project ID, with {ACHIEVEMENTS}")
    data = json.loads(raw, object_pairs_hook=reject_duplicate_keys)
    if not isinstance(data, dict) or set(data) != set(KEYS):
        raise ValueError(f"{ACHIEVEMENTS} must be a JSON object with exactly {', '.join(KEYS)}")
    if any(not isinstance(value, str) or not re.fullmatch(r"[A-Za-z0-9_-]{8,100}", value) for value in data.values()):
        raise ValueError(f"{ACHIEVEMENTS} must contain opaque Play Console achievement ID strings")
    if len(set(data.values())) != len(KEYS):
        raise ValueError("A Play Console achievement ID may map to only one local reward")
    return project_id, data


def reject_duplicate_keys(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError("Achievement config repeats a JSON key")
        result[key] = value
    return result


def unpatch(source: str, marker: str) -> str:
    pattern = rf"(?m)^[ \t]*(?:// |<!-- ){marker} BEGIN(?: -->)?\n.*?^[ \t]*(?:// |<!-- ){marker} END(?: -->)?\n"
    return re.sub(pattern, "", source, flags=re.DOTALL)


def require_replace(source: str, target: str, replacement: str) -> str:
    if source.count(target) != 1:
        raise ValueError(f"Unrecognized Godot Android template: expected one {target!r}")
    return source.replace(target, replacement, 1)


def apply_overlay(build: Path, project_id: str, achievement_ids: dict[str, str]) -> None:
    gradle = build / "build.gradle"
    manifest = build / "src/main/AndroidManifest.xml"
    java = build / "src/main/java/com/godot/game" / JAVA
    java_ids = java.with_name(JAVA_IDS)
    resources = build / "res/values/backrooms_play_games.xml"
    if not gradle.is_file() or not manifest.is_file() or not resources.parent.is_dir():
        raise ValueError("Godot's official android_source.zip must be extracted into android/build first")

    gradle_old = gradle.read_text(encoding="utf-8")
    manifest_old = manifest.read_text(encoding="utf-8")
    gradle_new = unpatch(gradle_old, "BACKROOMS PGS")
    manifest_new = unpatch(unpatch(manifest_old, "BACKROOMS PGS PERMISSION"), "BACKROOMS PGS")
    if project_id:
        gradle_new = require_replace(
            gradle_new,
            "\ndependencies {\n",
            "\ndependencies {\n"
            "    // BACKROOMS PGS BEGIN\n"
            f'    implementation "com.google.android.gms:play-services-games-v2:{PGS_VERSION}"\n'
            "    // BACKROOMS PGS END\n",
        )
        manifest_new = require_replace(
            manifest_new,
            "\n    <application\n",
            "\n    <!-- BACKROOMS PGS PERMISSION BEGIN -->\n"
            '    <uses-permission android:name="android.permission.INTERNET" />\n'
            "    <!-- BACKROOMS PGS PERMISSION END -->\n"
            "    <application\n",
        )
        manifest_new = require_replace(
            manifest_new,
            "\n        <profileable\n",
            "\n        <!-- BACKROOMS PGS BEGIN -->\n"
            '        <meta-data android:name="org.godotengine.plugin.v2.BackroomsPlayGamesNative"\n'
            '            android:value="com.godot.game.BackroomsPlayGamesPlugin" />\n'
            '        <meta-data android:name="com.google.android.gms.games.APP_ID"\n'
            '            android:value="@string/backrooms_pgs_project_id" />\n'
            '        <meta-data android:name="com.google.android.gms.games.SUPPRESS_GAME_PROFILE_CREATION"\n'
            '            android:value="true" />\n'
            "        <!-- BACKROOMS PGS END -->\n"
            "        <profileable\n",
        )
        values = ET.Element("resources")
        for key, value in (("project_id", project_id), *sorted(achievement_ids.items())):
            ET.SubElement(values, "string", name="backrooms_pgs_" + key, translatable="false").text = value
        ET.indent(values)
        java_source = (REPO / "packaging/android" / JAVA).read_text(encoding="utf-8")
        java.write_text(java_source, encoding="utf-8")
        # Use typed R references; resource-name optimization may remove getIdentifier names.
        cases = "\n".join(f'            case "{key}" -> R.string.backrooms_pgs_{key};' for key in sorted(achievement_ids))
        java_ids.write_text(
            "package com.godot.game;\n\n"
            "// Generated by tools/apply_backrooms_play_games.py. Do not edit.\n"
            "final class BackroomsPlayGamesIds {\n"
            "    private BackroomsPlayGamesIds() {}\n\n"
            "    static int resourceId(String key) {\n"
            "        return switch (key) {\n"
            f"{cases}\n"
            "            default -> 0;\n"
            "        };\n"
            "    }\n"
            "}\n",
            encoding="utf-8",
        )
        resources.write_bytes(ET.tostring(values, encoding="utf-8", xml_declaration=True) + b"\n")
    else:
        java.unlink(missing_ok=True)
        java_ids.unlink(missing_ok=True)
        resources.unlink(missing_ok=True)

    ET.fromstring(manifest_new)
    if gradle_new != gradle_old:
        gradle.write_text(gradle_new, encoding="utf-8")
    if manifest_new != manifest_old:
        manifest.write_text(manifest_new, encoding="utf-8")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build-dir", type=Path, default=REPO / "android/build")
    args = parser.parse_args()
    try:
        project_id, ids = load_config()
        apply_overlay(args.build_dir, project_id, ids)
    except (OSError, ValueError, ET.ParseError) as error:
        print(f"Play Games build configuration: {error}", file=sys.stderr)
        return 2
    print("Play Games Services v2 configured." if project_id else "Play Games not configured; achievements are local only.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
