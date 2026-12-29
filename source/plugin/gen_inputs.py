"""Writes drug_inputs.h: the names (hashes) of the game's controls that drug_inv.c holds while the
menu is open and a controller is in use.

usage: python gen_inputs.py <path of b930.json> [path of game_scarlett_master.exe]

The game's commands that take a control (PAD::DISABLE_CONTROL_ACTION, HUD::_UI_PROMPT_SET_CONTROL_ACTION,
...) look it up by the LOWER-CASE joaat of its name ("input_interact_lockon_y"), not by the
exact-case hash that the enum list gives (b930.json of github.com/ragetools/vi-natives, enum
0xCE566A0F rage__InputType, 858 values). With the exact-case hashes the game finds nothing and
does nothing, which is what drug-inv.asi 0.9.1 to 0.10.0 did. The exe has its own table of the
lower-case hashes, one for each control in the enum's order (build 1.0.2.1: rva 0x6191240), which
also covers the 305 controls whose names nobody knows; this script reads that table and checks it
against the names that are known.
Looking around and the pause menu are left out, so those keep working; so is value 0,
UNDEFINED_INPUT.
"""
import json, os, struct, sys

EXE = sys.argv[2] if len(sys.argv) > 2 else r"Z:/games/Grand Theft Auto VI/game/game_scarlett_master.exe"
TABLE_RVA = 0x6191240


def joaat(s):
    h = 0
    for c in s.encode():
        h = (h + c) & 0xffffffff
        h = (h + (h << 10)) & 0xffffffff
        h ^= h >> 6
    h = (h + (h << 3)) & 0xffffffff
    h ^= h >> 11
    return (h + (h << 15)) & 0xffffffff


values = json.load(open(sys.argv[1], encoding="utf-8"))["enums"]["0xCE566A0F"]["values"]
count = max(v["value"] for v in values) + 1

with open(EXE, "rb") as f:
    head = f.read(8192)
    pe = struct.unpack_from("<I", head, 0x3c)[0]
    nsec = struct.unpack_from("<H", head, pe + 6)[0]
    o = pe + 24 + struct.unpack_from("<H", head, pe + 20)[0]
    at = None
    for i in range(nsec):
        vs, va, rs, ro = struct.unpack_from("<IIII", head, o + 40 * i + 8)
        if va <= TABLE_RVA < va + max(vs, rs):
            at = ro + TABLE_RVA - va
    if at is None:
        sys.exit("the table's address is not in this exe")
    f.seek(at)
    table = struct.unpack("<%dI" % count, f.read(4 * count))

# (One name in the list, "vCachedDirection", is a wrong guess for a hash: only INPUT_ names count.)
named = [v for v in values if v["name"] and v["name"].startswith("INPUT_")]
right = sum(1 for v in named if table[v["value"]] == joaat(v["name"].lower()))
if right != len(named):
    sys.exit("only %d of %d known names match the exe's table: wrong exe build or wrong address" % (right, len(named)))

keep = [v for v in values if v["value"] != 0 and not (v["name"] and ("LOOK" in v["name"] or "PAUSE" in v["name"]))]
left = [v["name"] for v in values if v not in keep]
lines = ["/* Made by gen_inputs.py from the exe's table of controls and ragetools/vi-natives",
         " * enums/b930.json: do not edit. %d of the game's %d controls (rage__InputType), by the" % (len(keep), len(values)),
         " * lower-case hash of the name, which is what the game's commands look a control up by.",
         " * Left out, so they stay usable:"]
row = " *"
for name in left:
    if len(row) + len(name) + 2 > 98:
        lines.append(row)
        row = " *"
    row += " " + name + ","
lines.append(row.rstrip(",") + ". */")
lines.append("static const uint32_t INPUT_HASHES[] = {")
for i in range(0, len(keep), 8):
    lines.append("    " + " ".join("0x%08xu," % table[v["value"]] for v in keep[i:i + 8]))
lines.append("};")
# The controls that drive a vehicle: left on while the menu is open in one (key code 0xDB).
DRIVE = """VEH_ACCELERATE VEH_BRAKE VEH_MOVE_LR VEH_MOVE_LEFT_ONLY VEH_MOVE_RIGHT_ONLY VEH_MOVE_UD
VEH_MOVE_UP_ONLY VEH_MOVE_DOWN_ONLY VEH_CAR_ACCELERATE VEH_CAR_BRAKE VEH_CAR_TURN_LR
VEH_CAR_TURN_LEFT_ONLY VEH_CAR_TURN_RIGHT_ONLY VEH_BOAT_ACCELERATE VEH_BOAT_BRAKE VEH_BOAT_TURN_LR
VEH_BOAT_TURN_LEFT_ONLY VEH_BOAT_TURN_RIGHT_ONLY VEH_PUSHBIKE_PEDAL VEH_PUSHBIKE_FRONT_BRAKE
VEH_PUSHBIKE_REAR_BRAKE VEH_FLY_THROTTLE_UP VEH_FLY_THROTTLE_DOWN VEH_FLY_PITCH_UD
VEH_FLY_PITCH_UP_ONLY VEH_FLY_PITCH_DOWN_ONLY VEH_FLY_ROLL_LR VEH_FLY_ROLL_LEFT_ONLY
VEH_FLY_ROLL_RIGHT_ONLY VEH_FLY_YAW_LEFT VEH_FLY_YAW_RIGHT VEH_SUB_THROTTLE_UP VEH_SUB_THROTTLE_DOWN
VEH_SUB_TURN_LR VEH_SUB_TURN_LEFT_ONLY VEH_SUB_TURN_RIGHT_ONLY VEH_SUB_PITCH_UD
VEH_SUB_PITCH_UP_ONLY VEH_SUB_PITCH_DOWN_ONLY VEH_SUB_ASCEND VEH_SUB_DESCEND""".split()
by_name = {v["name"]: v["value"] for v in named}
missing = [n for n in DRIVE if "INPUT_" + n not in by_name]
if missing:
    sys.exit("not among the game's controls: " + ", ".join(missing))
lines.append("/* The controls that drive a vehicle (%d): these stay on while the menu is open in one." % len(DRIVE))
row = " *"
for name in DRIVE:
    if len(row) + len(name) + 8 > 98:
        lines.append(row)
        row = " *"
    row += " INPUT_" + name + ","
lines.append(row.rstrip(",") + ". */")
lines.append("static const uint32_t INPUT_DRIVE[] = {")
for i in range(0, len(DRIVE), 8):
    lines.append("    " + " ".join("0x%08xu," % table[by_name["INPUT_" + n]] for n in DRIVE[i:i + 8]))
lines.append("};")
lines.append("/* Getting out of a vehicle: held alone while the phone is out in one (key code 0xDC). */")
lines.append("#define INPUT_VEH_EXIT_HASH 0x%08xu" % table[by_name["INPUT_VEH_EXIT"]])
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "drug_inputs.h")
open(out, "w", encoding="ascii", newline="\n").write("\n".join(lines) + "\n")
print(out, len(keep), "controls,", len(left), "left out;", right, "known names checked against the exe")
print("INPUT_INTERACT_LOCKON_Y = %08x" % table[[v["value"] for v in values if v["name"] == "INPUT_INTERACT_LOCKON_Y"][0]])
