#!/usr/bin/env python3
"""Check configured/offline overlay against the actual installed Android template."""
import argparse
import json
from pathlib import Path
import tempfile
from unittest.mock import patch
import xml.etree.ElementTree as ET
import zipfile

from apply_backrooms_play_games import ACHIEVEMENTS, JAVA, JAVA_IDS, KEYS, PROJECT_ID, apply_overlay, load_config

ANDROID = "{http://schemas.android.com/apk/res/android}"
TEMPLATE_FILES = ("build.gradle", "src/main/AndroidManifest.xml", "res/values/themes.xml")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("template", type=Path, help="android_source.zip from the Godot export template")
    src = parser.parse_args().template
    # Inert, in-memory fixtures. No app is built, uploaded or signed with them.
    fixture_id = "123456789012"
    fixture_achievements = {key: f"FixtureCheck_{key}" for key in KEYS}
    with patch.dict("os.environ", {PROJECT_ID: fixture_id, ACHIEVEMENTS: json.dumps(fixture_achievements)}):
        project_id, ids = load_config()
    for bad_values in ({PROJECT_ID: fixture_id}, {ACHIEVEMENTS: json.dumps(fixture_achievements)},
                       {PROJECT_ID: fixture_id, ACHIEVEMENTS: '{"first_exit":"a","first_exit":"b"}'}):
        with patch.dict("os.environ", {PROJECT_ID: "", ACHIEVEMENTS: "", **bad_values}):
            try:
                load_config()
            except ValueError:
                pass
            else:
                raise AssertionError("partial/duplicate configuration accepted")

    with tempfile.TemporaryDirectory(prefix="backrooms-play-overlay-") as directory, zipfile.ZipFile(src) as archive:
        root = Path(directory)
        before = {name: archive.read(name) for name in TEMPLATE_FILES}
        for name, data in before.items():
            dest = root / name
            dest.parent.mkdir(parents=True, exist_ok=True)
            dest.write_bytes(data)
        java = root / "src/main/java/com/godot/game" / JAVA
        java.parent.mkdir(parents=True)
        java_ids = java.with_name(JAVA_IDS)
        resources = root / "res/values/backrooms_play_games.xml"
        apply_overlay(root, "", {})
        assert all((root / name).read_bytes() == data for name, data in before.items())
        apply_overlay(root, project_id, ids)
        gradle_file = root / TEMPLATE_FILES[0]
        manifest_file = root / TEMPLATE_FILES[1]
        gradle = gradle_file.read_bytes()
        manifest = manifest_file.read_bytes()
        assert gradle.count(b"play-services-games-v2:") == 1
        assert java.is_file()
        assert all(f"R.string.backrooms_pgs_{key};" in java_ids.read_text() for key in KEYS)
        metadata = {e.attrib[ANDROID + "name"]: e.attrib[ANDROID + "value"]
                    for e in ET.fromstring(manifest).findall("./application/meta-data")}
        assert metadata["org.godotengine.plugin.v2.BackroomsPlayGamesNative"] == "com.godot.game.BackroomsPlayGamesPlugin"
        assert metadata["com.google.android.gms.games.APP_ID"] == "@string/backrooms_pgs_project_id"
        assert metadata["com.google.android.gms.games.SUPPRESS_GAME_PROFILE_CREATION"] == "true"
        values = {e.attrib["name"].removeprefix("backrooms_pgs_"): e.text for e in ET.parse(resources).getroot()}
        assert values == {"project_id": fixture_id, **fixture_achievements}
        apply_overlay(root, project_id, ids)
        assert gradle == gradle_file.read_bytes() and manifest == manifest_file.read_bytes()
        apply_overlay(root, "", {})
        assert all((root / name).read_bytes() == data for name, data in before.items())
        assert not java.exists() and not java_ids.exists() and not resources.exists()
    print("PLAY_GAMES_OVERLAY_PASS: validates, injects all resources once, strips all native additions offline")


if __name__ == "__main__":
    main()
