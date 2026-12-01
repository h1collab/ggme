"""Generate Google Play Games import ZIP and an ID mapping sheet (no credentials)."""
from csv import writer
from io import StringIO
from pathlib import Path
from subprocess import run
from tempfile import TemporaryDirectory
from zipfile import ZIP_DEFLATED, ZipFile

data = [
    ("first_exit", "First Exit", "Find the first way out of Level 0.", "找到第一个出口", "找到 Level 0 的第一个出口。", False, 1000, "#e1b45f", '<path d="M170 353V154h178v199M218 350V191h85v159m-22-81h2"/>'),
    ("steel_door", "Steel Door", "Escape the red corridor through the steel door.", "穿过钢门", "穿过钢门逃离红色走廊。", False, 2000, "#ef7971", '<path d="M157 175h198v164H157zm99 4v158m-74-116h50m48 0h51m-151 84h52m48 0h52"/>'),
    ("power_restored", "Power Restored", "Reset all three breakers in Level 1.", "电力恢复", "重置 Level 1 的三个断路器。", False, 2000, "#ffd984", '<path d="m268 145-96 132h72l-1 90 96-132h-72z"/>'),
    ("on_the_air", "On the Air", "Activate all three relays in Level 94.", "信号上线", "激活 Level 94 的三个中继器。", False, 2000, "#add59b", '<path d="m216 355 40-120 40 120m-65-43h50m-72-111c-22 24-22 59 0 83m94-83c22 24 22 59 0 83m-130-117c-39 42-39 108 0 150m166-150c39 42 39 108 0 150"/><circle cx="256" cy="228" r="13"/>'),
    ("below_the_surface", "Below the Surface", "Prime both pumps in Level 37.", "水面之下", "启动 Level 37 的两台水泵。", False, 2000, "#8bd7d4", '<path d="M256 143c42 65 67 95 67 132a67 67 0 0 1-134 0c0-37 25-67 67-132zM153 365c35-21 67-21 103 0s68 21 103 0"/>'),
    ("floor_1000", "Floor 1000", "Complete the Floor 1000 ending.", "第 1000 层", "看完第 1000 层的结局。", False, 5000, "#efc783", '<path d="M168 194h176v156H168zm34 36h108m-54 0v118m-32-179 32-32 32 32"/>'),
    ("dont_look_back", "Don\x27t Look Back", "Turn toward the thing following you in the red corridor.", "不要回头", "在红色走廊回头看向跟着你的东西。", True, 3000, "#f19a63", '<path d="M321 338c-57 18-118-6-143-55-27-55 2-113 57-124m8-25 34 25-34 25m-2 82 35 33 51-60"/>'),
    ("that_door_wasnt_there", "That Door Wasn\x27t There", "Step inside the impossible room in House 01.", "这里不应该有门", "进入 01 号屋里不该存在的房间。", True, 5000, "#e09ba7", '<path d="M193 345V164h140m-116 181V193l81-34v169l-81 17m60-77h2m21-109 34 13v172H217"/>'),
    ("it_saw_you", "It Saw You", "Have your first encounter with a hostile entity.", "它看见你了", "第一次遇见危险实体。", True, 3000, "#dcb4ec", '<path d="M150 255c56-78 156-78 212 0-56 78-156 78-212 0z"/><circle cx="256" cy="255" r="32"/>'),
    ("you_never_left", "You Never Left", "Listen to the second call after the Floor 1000 ending.", "你从未离开", "听到第 1000 层结局后的第二次呼叫。", True, 10000, "#f5998a", '<path d="M299 254a44 44 0 1 1-43-44m0-45a91 91 0 1 0 91 91m0-32v34h-34m-57-52v55l31 15"/>'),
]
assert len(data) == 10 and all(row[6] % 500 == 0 for row in data)
assert sum(row[6] // 100 for row in data) <= 2000
out = Path("release-assets")

def csv_text(rows):
    sink = StringIO()
    writer(sink, lineterminator="\n").writerows(rows)
    return sink.getvalue()

with TemporaryDirectory() as tmp, ZipFile(out / "Exit-Protocol-Play-Achievements.zip", "w", ZIP_DEFLATED) as z:
    p = Path(tmp)
    z.writestr("AchievementsMetadata.csv", csv_text((en, desc, "False", "", "Hidden" if hidden else "Revealed", xp // 100, i * 10) for i, (_, en, desc, _, _, hidden, xp, _, _) in enumerate(data, 1)))
    z.writestr("AchievementsLocalizations.csv", csv_text((en, zh, zhdesc, "zh-CN") for _, en, _, zh, zhdesc, *rest in data))
    z.writestr("AchievementsIconsMappings.csv", csv_text((en, f"{key}.png") for key, en, *_ in data))
    for key, _, _, _, _, _, _, color, shape in data:
        svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">
<defs><radialGradient id="a"><stop stop-color="#503b2b"/><stop offset="1" stop-color="#101512"/></radialGradient><pattern id="b" width="8" height="8" patternUnits="userSpaceOnUse"><path d="M0 1h8" stroke="#181911" opacity=".22"/></pattern></defs>
<path d="M0 0h512v512H0z" fill="#121610"/><circle cx="256" cy="256" r="227" fill="url(#a)"/><circle cx="256" cy="256" r="227" fill="url(#b)"/>
<circle cx="256" cy="256" r="202" fill="none" stroke="{color}" stroke-width="2" opacity=".40"/><path d="M84 256h14m316 0h14M256 84v14m0 316v14" stroke="{color}" stroke-width="5" opacity=".5"/>
<g fill="none" stroke="{color}" stroke-width="15" stroke-linecap="round" stroke-linejoin="round">{shape}</g></svg>'''
        source = p / f"{key}.svg"
        image = p / f"{key}.png"
        source.write_text(svg, encoding="utf-8")
        run(["inkscape", str(source), "-o", str(image)], check=True, capture_output=True)
        z.write(image, image.name)
(out / "play-achievement-ids.csv").write_text(csv_text([("local_key", "play_console_name", "play_games_achievement_id")] + [(key, en, "") for key, en, *_ in data]), encoding="utf-8")
