"""Build ScaleShade's paint catalogue (paints_catalog.json).

Base: Arcturus5404/miniature-paints (MIT), filtered to scale-model ranges.
Gaps filled from manufacturer pages and cross-checked retailer lists.
Usage: python3 -I build_catalog.py <arcturus_paints_dir> <out_dir>
"""

import json
import re
import sys
from collections import Counter
from pathlib import Path

SRC_DIR = Path(sys.argv[1])
OUT_DIR = Path(sys.argv[2])

# Arcturus set name -> ScaleShade range name. Sets not listed are skipped.
# Range names match lib/core/database/starter_catalog.dart where they exist.
RANGES = {
    "Tamiya": {
        "Acrylics Mini Flat": "Acrylic Mini",
        "Acrylics Mini Gloss": "Acrylic Mini",
        "Lacquer Paint": "Lacquer (LP)",
        "Tamiya Spray": "Spray (TS)",
        "Aircraft Spray": "Aircraft Spray (AS)",
    },
    "Vallejo": {
        r: r
        for r in [
            "Model Air",
            "Model Color",
            "Game Color",
            "Game Air",
            "Mecha Color",
            "Premium Airbrush Color",
            "Xpress Color",
            "Panzer Aces",
            "Hobby Paint",
            "Weathering FX",
            "Surface Primer",
            "Wash FX",
            "Metal Color",
            "Liquid Gold",
        ]
    },
    "MrHobby": {
        "Mr Color": "Mr. Color",
        "Aqueous Hobby Color": "Aqueous Hobby Color",
        "Acrysion": "Acrysion",
        "Mr Color Spray": "Mr. Color Spray",
        "Mr Metallic Color GX": "Mr. Color GX",
        "Mr Clear Color GX": "Mr. Color GX",
        "Mr Color GX": "Mr. Color GX",
        "Mr Metal Color": "Mr. Metal Color",
        "Mr Crystal Color": "Mr. Crystal Color",
        "Mr Color Super Metallic 2": "Mr. Super Metallic",
        "Mr Color Super Metallic": "Mr. Super Metallic",
    },
}
BRAND_NAME = {"Tamiya": "Tamiya", "Vallejo": "Vallejo", "MrHobby": "Mr. Hobby"}
# Not paints: thinners, mediums.
SKIP_CODES = {("Tamiya", "X-20A")}

STD_RE = re.compile(
    r"\b(FS ?\d{5}|RAL ?\d{4}|RLM ?\d{2}|BS ?\d{3}|ANA ?\d{3})\b", re.IGNORECASE
)


def std_refs(name):
    refs = []
    for m in STD_RE.findall(name):
        m = m.upper().replace(" ", "")
        refs.append(re.sub(r"^([A-Z]+)", r"\1 ", m))
    return refs


def read_table(path):
    rows = []
    header = None
    for line in path.read_text(encoding="utf-8").splitlines():
        if not line.startswith("|"):
            continue
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if header is None:
            header = cells
            continue
        if set(cells[0]) <= {"-"}:
            continue
        rows.append(dict(zip(header, cells)))
    return rows


def hex_of(row):
    return "#{:02X}{:02X}{:02X}".format(int(row["R"]), int(row["G"]), int(row["B"]))


paints = []


def add(
    brand, rng, code, name, hex_, src, est=False, refs=None, finish=None, added=False
):
    # Three Tamiya names of the source end with a file extension.
    name = re.sub(r"\.(jpe?g|png|webp|gif)$", "", name, flags=re.I)
    p = {"brand": brand, "range": rng, "code": code, "name": name, "hex": hex_}
    if finish:
        p["finish"] = finish
    p["refs"] = refs if refs is not None else std_refs(name)
    p["source"] = src
    if est:
        p["colorEstimated"] = True
    if added:
        p["addedVsArcturus"] = True
    paints.append(p)


# 1. Arcturus base -----------------------------------------------------------
for key, mapping in RANGES.items():
    for row in read_table(SRC_DIR / f"{key}.md"):
        rng = mapping.get(row.get("Set", ""))
        code = row.get("Code", "")
        if not rng or not code or (BRAND_NAME[key], code) in SKIP_CODES:
            continue
        if key == "MrHobby" and rng == "Mr. Color" and code.isdigit():
            code = f"C{code}"
        add(BRAND_NAME[key], rng, code, row["Name"], hex_of(row), "arcturus")

# 2. Gaps confirmed on manufacturer / retailer pages ---------------------------
# Hex values here are estimates for the swatch only.
GAPS = [
    # Tamiya: tamiya.com product pages 81792/81793, 82184/82185.
    (
        "Tamiya",
        "Acrylic Mini",
        "XF-92",
        "Yellow-Brown (DAK 1941)",
        "#9C8556",
        "tamiya.com",
    ),
    (
        "Tamiya",
        "Acrylic Mini",
        "XF-93",
        "Light Brown (DAK 1942)",
        "#B08A5C",
        "tamiya.com",
    ),
    ("Tamiya", "Lacquer (LP)", "LP-84", "Camouflage Gray", "#6E7275", "tamiya.com"),
    ("Tamiya", "Lacquer (LP)", "LP-85", "Medium Air Gray", "#8A8F93", "tamiya.com"),
    # Mr. Color: retailer listing (scalemodelshop.co.uk), within the official C301~397 range.
    ("Mr. Hobby", "Mr. Color", "C394", "Dark Grey FS36176", "#4E5357", "retailer"),
    ("Mr. Hobby", "Mr. Color", "C395", "Medium Grey FS36251", "#8D8F92", "retailer"),
    # Vallejo Model Color: mech9.com range list.
    ("Vallejo", "Model Color", "70.747", "Faded Red", "#A8443A", "mech9"),
    ("Vallejo", "Model Color", "70.748", "Light Pink", "#E8B4B4", "mech9"),
    ("Vallejo", "Model Color", "70.753", "Light Blue Green", "#8FB8B0", "mech9"),
    ("Vallejo", "Model Color", "70.755", "Light Emerald", "#3FA57A", "mech9"),
    ("Vallejo", "Model Color", "70.757", "Pacific Green", "#2F6F6A", "mech9"),
    ("Vallejo", "Model Color", "70.758", "Bright Green", "#3E9A3A", "mech9"),
    ("Vallejo", "Model Color", "70.761", "Old Wood", "#8A7558", "mech9"),
    ("Vallejo", "Model Color", "70.765", "Desert Tan", "#C2A57A", "mech9"),
    # Vallejo Model Air: mech9.com range list (71.412 from retailer lists).
    ("Vallejo", "Model Air", "71.240", "Sulfur Yellow", "#E8D33A", "mech9"),
    ("Vallejo", "Model Air", "71.241", "Mint Green", "#9FD3B0", "mech9"),
    ("Vallejo", "Model Air", "71.400", "UK Desert Pink", "#C9A08A", "mech9"),
    ("Vallejo", "Model Air", "71.401", "UK BSC 28 Silver Grey", "#A9ACA4", "mech9"),
    (
        "Vallejo",
        "Model Air",
        "71.402",
        "UK BSC 49 Light Purple Brown",
        "#6E4A4A",
        "mech9",
    ),
    ("Vallejo", "Model Air", "71.403", "Light Green", "#A3B48A", "mech9"),
    ("Vallejo", "Model Air", "71.404", 'No.1 Sky "Duck Egg Blue"', "#B9C9B2", "mech9"),
    ("Vallejo", "Model Air", "71.405", "BS Dark Sea Grey", "#535B5E", "mech9"),
    ("Vallejo", "Model Air", "71.406", "Light Slate Grey", "#6F7A6A", "mech9"),
    ("Vallejo", "Model Air", "71.407", "Sky Grey", "#B7BCB6", "mech9"),
    ("Vallejo", "Model Air", "71.408", "PRU Pink", "#DDBFB8", "mech9"),
    ("Vallejo", "Model Air", "71.409", "Zashchitnyi Khaki", "#6B6644", "mech9"),
    (
        "Vallejo",
        "Model Air",
        "71.410",
        "AII Zashchitnyi Camouflage Green",
        "#5E6B45",
        "mech9",
    ),
    ("Vallejo", "Model Air", "71.411", "A-19F Grass Green", "#6F8350", "mech9"),
    ("Vallejo", "Model Air", "71.412", "VVS Grey Blue", "#6F7F8A", "retailer"),
    ("Vallejo", "Model Air", "71.413", "A-18F Light Blue", "#9DB7C8", "mech9"),
    ("Vallejo", "Model Air", "71.414", "AEH-9 Light Grey", "#A9ADAA", "mech9"),
    ("Vallejo", "Model Air", "71.415", "A-21 Light Greyish Brown", "#8F7E66", "mech9"),
    ("Vallejo", "Model Air", "71.416", "IJA Dark Beige", "#9C8A68", "mech9"),
    (
        "Vallejo",
        "Model Air",
        "71.417",
        '"Aotake" Translucent Green',
        "#4E8A6A",
        "mech9",
    ),
    ("Vallejo", "Model Air", "71.418", "IJN Medium Brown", "#6A5440", "mech9"),
    ("Vallejo", "Model Air", "71.419", '"Aotake" Translucent Blue', "#3F6A8A", "mech9"),
    ("Vallejo", "Model Air", "71.420", "No.17 Earth Yellow", "#B59A5E", "mech9"),
]
for brand, rng, code, name, hex_, src in GAPS:
    add(brand, rng, code, name, hex_, src, est=True, added=True)

# 3. Revell Email Color: official numbers + RAL (content.revell.de) joined to
#    Arcturus names/RGB by (name, finish). Code = plain number, as on manuals.
REVELL = [
    # number, official name, RAL or None, finish, Arcturus (name, finish)
    (1, "Clear", None, "Gloss", ("Clear", "Gloss")),
    (4, "White", "RAL 9010", "Gloss", ("White", "Gloss")),
    (7, "Black", "RAL 9005", "Gloss", ("Black", "Gloss")),
    (12, "Yellow", "RAL 1018", "Gloss", ("Yellow", "Gloss")),
    (30, "Orange", "RAL 2004", "Gloss", ("Orange", "Gloss")),
    (31, "Fiery Red", "RAL 3000", "Gloss", ("Fiery Red", "Gloss")),
    (34, "Italian Red", None, "Gloss", ("Italian Red", "Gloss")),
    (50, "Light Blue", "RAL 5012", "Gloss", ("Light Blue", "Gloss")),
    (51, "Ultramarine Blue", "RAL 5002", "Gloss", ("Ultramarine Blue", "Gloss")),
    (52, "Blue", "RAL 5005", "Gloss", ("Blue", "Gloss")),
    (54, "Night Blue", "RAL 5022", "Gloss", ("Night Blue", "Gloss")),
    (61, "Emerald Green", "RAL 6029", "Gloss", ("Emerald Green", "Gloss")),
    (62, "Sea Green", "RAL 6005", "Gloss", ("Sea Green", "Gloss")),
    (80, "Mud Brown", "RAL 8003", "Gloss", ("Mud Brown", "Gloss")),
    (90, "Silver", None, "Metallic", ("Silver", "Metallic")),
    (91, "Steel", None, "Metallic", ("Steel", "Metallic")),
    (92, "Brass", None, "Metallic", ("Brass", "Metallic")),
    (93, "Copper", None, "Metallic", ("Copper", "Metallic")),
    (94, "Gold", None, "Metallic", ("Gold", "Metallic")),
    (95, "Bronze", None, "Metallic", ("Bronze", "Metallic")),
    (99, "Aluminium", None, "Metallic", ("Aluminium", "Metallic")),
    (2, "Clear", None, "Matt", ("Clear", "Matt")),
    (5, "White", "RAL 9001", "Matt", ("White", "Matt")),
    (6, "Tar Black", "RAL 9021", "Matt", ("Tar Black", "Matt")),
    (8, "Black", "RAL 9011", "Matt", ("Black", "Matt")),
    (9, "Anthracite Grey", "RAL 7021", "Matt", ("Anthracite Grey", "Matt")),
    (15, "Yellow", "RAL 1017", "Matt", ("Yellow", "Matt")),
    (16, "Sandy Yellow", "RAL 1024", "Matt", ("Sandy Yellow", "Matt")),
    (17, "Africa Brown", None, "Matt", ("Africa Brown", "Matt")),
    (25, "Luminous Orange", None, "Matt", ("Luminous Orange", "Matt")),
    (35, "Flesh", None, "Matt", ("Flesh", "Matt")),
    (36, "Carmine Red", "RAL 3002", "Matt", ("Carmine Red", "Matt")),
    (37, "Reddish Brown", "RAL 3009", "Matt", ("Reddish Brown", "Matt")),
    (39, "Dark Green", None, "Matt", ("Dark Green", "Matt")),
    (40, "Black Green", None, "Matt", ("Black Green", "Matt")),
    (42, "Olive Yellow", None, "Matt", ("Olive Yellow", "Matt")),
    (43, "Grey (USAF)", None, "Matt", ("Grey (USAF)", "Matt")),
    (45, "Light Olive", "RAL 7003", "Matt", ("Light Olive", "Matt")),
    (46, "NATO Olive", "RAL 7013", "Matt", ("NATO Olive", "Matt")),
    (47, "Mouse Grey", "RAL 7005", "Matt", ("Mouse Grey", "Matt")),
    (48, "Sea Green", "RAL 6028", "Matt", ("Sea Green", "Matt")),
    (49, "Light Blue", None, "Matt", ("Light Blue", "Matt")),
    (55, "Light Green", "RAL 6027", "Matt", ("Light Green", "Matt")),
    (56, "Blue", "RAL 5000", "Matt", ("Blue", "Matt")),
    (57, "Grey", "RAL 7000", "Matt", ("Grey", "Matt")),
    (59, "Sky (RAF)", None, "Matt", ("Sky (RAF)", "Matt")),
    (65, "Bronze Green", "RAL 6031", "Matt", ("Bronze Green", "Matt")),
    (66, "Olive Grey", "RAL 7010", "Matt", ("Olive Grey", "Matt")),
    (67, "Greenish Grey", "RAL 7009", "Matt", ("Greenish Grey", "Matt")),
    (68, "Dark Green (RAF)", None, "Matt", ("Dark Green (RAF)", "Matt")),
    (69, "Granite Grey", "RAL 7026", "Matt", ("Granite Grey", "Matt")),
    (74, "Gunship Grey", None, "Matt", ("Gunship Grey", "Matt")),
    (75, "Stone Grey", "RAL 7030", "Matt", ("Stone Grey", "Matt")),
    (76, "Light Grey (USAF)", None, "Matt", ("Light Grey (USAF)", "Matt")),
    (77, "Dust Grey", "RAL 7012", "Matt", ("Dust Grey", "Matt")),
    (78, "Tank Grey", "RAL 7024", "Matt", ("Tank Grey", "Matt")),
    (79, "Greyish Blue", "RAL 7031", "Matt", ("Greyish Blue", "Matt")),
    (82, "Dark Earth (RAF)", None, "Matt", ("Dark Earth (RAF)", "Matt")),
    (83, "Rust", None, "Matt", ("Rust", "Matt")),
    (84, "Leather Brown", "RAL 8027", "Matt", ("Leather Brown", "Matt")),
    (85, "Brown", "RAL 8023", "Matt", ("Brown", "Matt")),
    (86, "Olive Brown", "RAL 7008", "Matt", ("Olive Brown", "Matt")),
    (87, "Earth Brown", "RAL 7006", "Matt", ("Earth Brown", "Matt")),
    (88, "Ochre Brown", "RAL 1011", "Matt", ("Ochre Brown", "Matt")),
    (89, "Beige", "RAL 1019", "Matt", ("Beige", "Matt")),
    (301, "White", "RAL 9010", "Silk", ("White", "Silk")),
    (302, "Black", "RAL 9005", "Silk", ("Black", "Silk")),
    (310, "Lufthansa Yellow", "RAL 1028", "Silk", ("Yellow", "Silk")),
    (312, "Luminous Yellow", "RAL 1026", "Silk", ("Luminous Yellow", "Silk")),
    (314, "Beige", "RAL 1001", "Silk", ("Beige", "Silk")),
    (330, "Fiery Red", "RAL 3000", "Silk", ("Fiery Red", "Silk")),
    (331, "Purple Red", "RAL 3004", "Silk", ("Purple Red", "Silk")),
    (332, "Luminous Red", "RAL 3026", "Silk", ("Luminous Red", "Silk")),
    (350, "Lufthansa Blue", "RAL 5013", "Silk", ("Dark Blue", "Silk")),
    (360, "Fern Green", "RAL 6025", "Silk", ("Green", "Silk")),
    (361, "Olive Green", "RAL 6003", "Silk", ("Olive Green", "Silk")),
    (362, "Greyish Green", "RAL 6013", "Silk", ("Greyish Green", "Silk")),
    (363, "Dark Green", "RAL 6020", "Silk", ("Dark Green", "Silk")),
    (364, "Leaf Green", "RAL 6001", "Silk", ("Leaf Green", "Silk")),
    (365, "Patina Green", "RAL 6000", "Silk", ("Patina Green", "Silk")),
    (371, "Light Grey", "RAL 7035", "Silk", ("Light Grey", "Silk")),
    (374, "Grey", "RAL 7001", "Silk", ("Grey", "Silk")),
    (378, "Dark Grey", "RAL 7012", "Silk", ("Dark Grey", "Silk")),
    (381, "Brown", "RAL 8025", "Silk", ("Brown", "Silk")),
    (382, "Wood Brown", "RAL 8001", "Silk", ("Wood Brown", "Silk")),
    (730, "Clear Orange", None, "Clear", ("Clear Orange", "Gloss")),
    (731, "Clear Red", None, "Clear", ("Clear Red", "Gloss")),
    (752, "Clear Blue", None, "Clear", ("Clear Blue", "Gloss")),
]
# Arcturus RGB that are clearly wrong (copy of another colour): replaced by an
# estimate from the RAL reference.
REVELL_RGB_FIX = {301: "#EEEDE6", 77: "#7D7F7B", 62: "#1F3F33"}

arc_revell = {}
for row in read_table(SRC_DIR / "Revell.md"):
    finish = row["Set"].replace("Email Color - ", "")
    arc_revell[(row["Name"], finish)] = hex_of(row)

missing = []
for num, name, ral, finish, key in REVELL:
    hex_ = arc_revell.get(key)
    if hex_ is None:
        missing.append(key)
        continue
    est = num in REVELL_RGB_FIX
    add(
        "Revell",
        "Email Color",
        str(num),
        name,
        REVELL_RGB_FIX.get(num, hex_),
        "revell.de+arcturus",
        est=est,
        refs=[ral] if ral else [],
        finish=finish,
        added=True,
    )
assert not missing, missing
assert len(REVELL) == 88

# 3 bis. Citadel (Games Workshop, "Warhammer Colour" since 2026). Pots and
#    painting guides name the colour, not a number: code = name. The GW SKU
#    (CIT21-xx...) is kept in "sku". Current lines from the Wheels & Wings
#    complete listings (citadel_web.txt next to this script); RGB from Arcturus,
#    estimated by hand for colours Arcturus lacks. Discontinued lines
#    (Foundation, Glaze, gloss shades) are left out.
CITADEL_RANGES = [
    "Base",
    "Layer",
    "Shade",
    "Contrast",
    "Dry",
    "Technical",
    "Air",
    "Spray",
]
CITADEL_RENAMED = {  # Arcturus name -> current name
    "Bugman Glow": "Bugman's Glow",
    "Catachan Fleshtone": "Catachan Flesh",
    "Emperor Children": "Emperor's Children",
    "Gehenna Gold": "Gehenna's Gold",
    "Cassandora Yellow": "Casandora Yellow",
}
CITADEL_NEW_HEX = {
    "Bad Moon Yellow": "#E8C21A",
    "Ironjawz Yellow": "#F2B51A",
    "Magmadroth Flame": "#E0611E",
    "Baal Red": "#A3161E",
    "Doomfire Magenta": "#B8186A",
    "Dreadful Visage": "#4A4452",
    "Luxion Purple": "#6A2F86",
    "Sigvald Burgundy": "#6B1F3A",
    "Asurmen Blue": "#1F4F9A",
    "Celestium Blue": "#3A6E9E",
    "Briar Queen Chill": "#8FA8B0",
    "Frostheart": "#6CA9D6",
    "Pylar Glacier": "#2E7FB8",
    "Mantis Warriors Green": "#4E8A2A",
    "Karandras Green": "#3E5F3A",
    "Striking Scorpion Green": "#3F7A2E",
    "Aeldari Emerald": "#0F6E4E",
    "Kroxigor Scales": "#2F7A7A",
    "Stormfiend": "#5A5148",
    "Garaghak's Sewer": "#6A6A30",
    "Ratling Grime": "#4A4638",
    "Gutrippa Flesh": "#8A6A3A",
    "Imperial Fist": "#F2C21A",
    # Shades: colour as seen over white, like the Arcturus shades.
    "Kroak Green": "#8FA06A",
    "Berserker Bloodshade": "#A86A6A",
    "Targor Rageshade": "#9A7A8A",
    "Mortarion Grime": "#A8A27A",
    "Tyran Blue": "#7A8EB0",
    "Soulblight Grey": "#A0A4AE",
    "Poxwalker": "#C2B07A",
}


def _norm(name):
    return re.sub(r"[^a-z0-9]", "", name.lower())


web = {}  # range -> {norm name: (sku, name)}
for line in (Path(__file__).parent / "citadel_web.txt").read_text().splitlines():
    rng, sku, name = line.split("|")
    web.setdefault(rng, {})[_norm(name)] = (sku, name)

arc_citadel = {}
for row in read_table(SRC_DIR / "Citadel_Colour.md"):
    if row.get("Set") in CITADEL_RANGES:
        name = CITADEL_RENAMED.get(row["Name"], row["Name"])
        arc_citadel.setdefault(row["Set"], {})[_norm(name)] = (name, hex_of(row))

for rng in CITADEL_RANGES:
    arc_r, web_r = arc_citadel.get(rng, {}), web.get(rng)
    # Lines with a current listing: the listing decides (drops discontinued
    # paints); a paint the listing missed through truncation is kept from
    # Arcturus when no listing exists for its line (Air, Spray) or when it
    # is not known as discontinued.
    keys = list(web_r) if web_r else list(arc_r)
    if web_r:
        keys += [k for k in arc_r if k not in web_r and not k.endswith("gloss")]
    for k in keys:
        sku, name = web_r.get(k, (None, None)) if web_r else (None, None)
        if k in arc_r:
            name = name or arc_r[k][0]
            hex_, est = arc_r[k][1], False
        else:
            hex_, est = CITADEL_NEW_HEX[name], True
        add(
            "Citadel",
            rng,
            name,
            name,
            hex_,
            "wheelswings+arcturus" if sku else "arcturus",
            est=est,
            added=est or name in CITADEL_RENAMED.values(),
        )
        if sku:
            paints[-1]["sku"] = sku

# 4. Checks -----------------------------------------------------------------
keys = Counter((p["brand"], p["range"], p["code"]) for p in paints)
dups = [k for k, n in keys.items() if n > 1]
assert not dups, dups
for p in paints:
    assert re.fullmatch(r"#[0-9A-F]{6}", p["hex"]), p
    assert p["code"] and p["name"], p

order = {"Tamiya": 0, "Vallejo": 1, "Mr. Hobby": 2, "Revell": 3, "Citadel": 4}


def code_key(code):
    return [int(t) if t.isdigit() else t for t in re.split(r"(\d+)", code)]


paints.sort(key=lambda p: (order[p["brand"]], p["range"], code_key(p["code"])))

counts = Counter((p["brand"], p["range"]) for p in paints)
doc = {
    "schema": "scaleshade.paints/1",
    "generated": "2026-12-10",
    "license": "Base data: Arcturus5404/miniature-paints (MIT, (c) 2022 Rick Fleuren). Personal use.",
    "notes": [
        "hex values are approximate, for swatches and 'closest colour' only.",
        "colorEstimated: true marks a hex estimated by hand (no RGB in the sources).",
        "addedVsArcturus: true marks entries absent from the Arcturus base.",
        "Tamiya X and XF share the 'Acrylic Mini' range, like the app's starter catalogue.",
        "Revell code is the plain number printed in manuals (e.g. '9', '302').",
        "Citadel code is the colour name (e.g. 'Nuln Oil'); the GW reference is in sku.",
        "refs: FS/RAL/RLM/BS/ANA references, for the paint_standard_refs table.",
    ],
    "counts": {f"{b} / {r}": n for (b, r), n in sorted(counts.items())},
    "total": len(paints),
    "paints": paints,
}
OUT_DIR.mkdir(parents=True, exist_ok=True)
(OUT_DIR / "paints_catalog.json").write_text(
    json.dumps(doc, ensure_ascii=False, indent=1), encoding="utf-8"
)
print(len(paints))
for k, v in doc["counts"].items():
    print(f"  {k}: {v}")
print("added:", sum(1 for p in paints if p.get("addedVsArcturus")))
print("with refs:", sum(1 for p in paints if p["refs"]))
