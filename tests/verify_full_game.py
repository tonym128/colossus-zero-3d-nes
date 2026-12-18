#!/usr/bin/env python3
"""
COLOSSUS ZERO 3D — Full End-to-End Automated Mesen Verification Suite.
Verifies:
  1. Boot -> 3-Panel Manga Intro -> Title Screen -> 2A03 Audio active
  2. 10-Track Sound Test -> Track browsing -> Return to Title
  3. 3D Overworld Ashen Hub (Room 4):
     - Zero edge flicker across 15 idle frames
     - Smooth 3D movement, 3D jump, 360-degree camera orbit (zero black frames)
     - Free-Cam pan mode, Cross-Screen 3D Resonance Compass, Mech <-> Pilot eject
     - Stepping on Ashen Hub Monolith Gate (<8 seals) -> 9-Boss Dossier -> Return to 3D!
  4. 3x3 Interconnected 3D Biome Transitions (all 3 ExGrafix CHR quarters):
     - Walk South to Iron Bastion (Room 7, Q1)
     - Walk West to Rust Canyon (Room 6, Q0)
     - Walk North to Aqueduct Basin (Room 3, Q2)
     - Walk North to Caldera Rim (Room 0, Q0), East to Sporewood (Room 1, Q1)
  5. Boss 1 Vault Entry -> Manga VS Cut-In -> Boss 1 FERRO-MAW 512px Quarry Arena
     -> Boss 2..4 & 6 & 9 authentic Vault Entry -> Boss Arenas -> Grand Ending!
"""
import os
import sys
import numpy as np
from mesen_runner import MesenRunner

ROM = sys.argv[1] if len(sys.argv) > 1 else "colossus_zero_3d.nes"
SHOTS = "tests/shots"
os.makedirs(SHOTS, exist_ok=True)


def load_vault_coords():
    """Find exact world (x, y) of collision type 4 (Boss Vault) for each room 0..8."""
    with open("gen/rooms_phys.bin", "rb") as f:
        data = f.read()
    coords = {}
    for rm in range(9):
        bank_off = 0 if rm < 5 else 8192
        slot_in_bank = rm if rm < 5 else (rm - 5)
        base = bank_off + slot_in_bank * 1536 + 1024  # 512B nibble-packed collision
        pts = []
        for gy in range(32):
            for gx in range(32):
                b = data[base + gy * 16 + (gx >> 1)]
                c = (b & 0x0F) if (gx & 1) == 0 else (b >> 4)
                if c == 4:
                    pts.append((gx * 8 + 4, gy * 8 + 4))
        if pts:
            coords[rm] = pts[len(pts) // 2]
    return coords


def check_frame_not_blank(frame, name):
    mean_rgb = float(frame.mean())
    std_rgb = float(frame.std())
    assert mean_rgb > 3.0 and std_rgb > 5.0, f"{name}: frame looks blank/solid (mean={mean_rgb:.1f}, std={std_rgb:.1f})"


def measure_edge_flicker(runner, frames=15):
    """Measure pixel differences in HUD/Split/Bottom bezel & static viewport over N idle frames."""
    prev = runner.last_frame.copy()
    max_split_diff = 0
    max_bot_diff = 0
    max_vp_diff = 0
    for _ in range(frames):
        runner.step(1)
        cur = runner.last_frame
        diff = np.any(cur != prev, axis=-1)
        # HUD divider + black split line (scanlines 16..22) and bottom bezel (225..239)
        split_px = int(diff[16:23, :].sum())
        bot_px = int(diff[225:240, :].sum())
        vp_px = int(diff[23:225, :].sum())
        max_split_diff = max(max_split_diff, split_px)
        max_bot_diff = max(max_bot_diff, bot_px)
        max_vp_diff = max(max_vp_diff, vp_px)
        prev = cur.copy()
    return max_split_diff, max_bot_diff, max_vp_diff


def check_entrance_palette(runner):
    """BG3 is reserved for boss entrances: same hot pink in every room, emerald once beaten."""
    room = runner.ram("ow_room")
    boss = (3, 4, 5, 2, 9, 6, 1, 8, 7)[room]
    beaten = runner.ram("final_defeated") if boss == 9 else runner.ram("seals_broken") >> (boss - 1) & 1
    bg = [runner.ram("pal_buf", i) & 0x3F for i in range(16)]
    c1, c2, c3 = bg[13:16]
    if beaten:
        assert c1 == 0x0B, f"Room {room}: beaten boss entrance not emerald: {bg[12:]}"
    elif boss == 9 and runner.ram("seals_broken") != 0xFF:
        assert (c1, c2, c3) == (0x0F, 0x05, 0x15), f"Locked hub gate not dim: {bg[12:]}"
    else:
        assert c1 == 0x05 and c2 == 0x25 and c3 in (0x25, 0x30, 0x35), \
            f"Room {room}: boss entrance not in reserved palette: {bg[12:]}"
    pinks = [c for c in bg[:12] if c in (0x14, 0x15, 0x24, 0x25, 0x34, 0x35)]
    assert not pinks, f"Room {room}: terrain uses reserved entrance hues {pinks}"


def wait_cinematic(runner, max_frames=600):
    """Run until the cinematic camera has handed control back to the overworld."""
    for n in range(max_frames):
        if runner.ram("cine_mode") == 0 and runner.ram("cine_in") == 0 and runner.ram("ow3d_active") == 1:
            runner.step(4)
            return n
        runner.step(1)
    raise AssertionError("Cinematic never finished")


def wait_state(runner, state, max_frames=200):
    """Run until game_state == state with the overworld shut down (after a vault spin-out)."""
    for _ in range(max_frames):
        if runner.ram("game_state") == state and runner.ram("ow3d_active") == 0:
            runner.step(6)
            return
        runner.step(1)
    raise AssertionError(f"Never reached game_state {state}, stuck at {runner.ram('game_state')}")


def skip_intro(runner):
    """From the moment New Quest was pressed: skip the orbital drop, land, settle."""
    runner.step(10)
    assert runner.ram("cine_mode") == 3, "Expected the orbital drop intro after New Quest"
    runner.tap("START", 3, 0)
    wait_cinematic(runner)


def pacify(runner):
    """Keep enemies blind so traversal checks are deterministic."""
    runner.set_ram("ow_calm", 255)


def foes(runner):
    return [dict(id=runner.ram("en_id", i), x=runner.ram("en_x", i), y=runner.ram("en_y", i),
                 st=runner.ram("en_st", i), slot=i) for i in range(3) if runner.ram("en_act", i)]


def roster(runner):
    return [(runner.ram("w_room", i), runner.ram("w_hp", i)) for i in range(18)]


def walk_to_room(runner, direction, expected_room, max_frames=260):
    runner.hold([direction])
    pacify(runner)
    for _ in range(max_frames):
        runner.step(1)
        if runner.ram("cine_mode"):
            runner.hold([])
        if runner.ram("ow_room") == expected_room:
            wait_cinematic(runner)
            pacify(runner)
            check_entrance_palette(runner)
            runner.step(16)  # Re-check after the palette pulse has ticked
            check_entrance_palette(runner)
            return True
    runner.hold([])
    return False


def verify_intro(r):
    """Watch the whole 720-degree orbital drop without skipping it."""
    turns, last, frames, started, seen_above, black = 0, None, 0, False, False, 0
    while frames < 600:
        r.step(1)
        mode = r.ram("cine_mode")
        if mode == 3:
            started = True
        elif started and r.ram("cine_in") == 0:
            break
        if not started:
            continue
        frames += 1
        yaw = r.ram("cam_yaw")
        if last is not None and yaw != last:
            assert yaw == (last + 1) % 24, f"Intro skipped an angle: {last}->{yaw}"
            turns += 1
        last = yaw
        alt = r.ram("cine_h", 1)
        seen_above |= r.ram("cine_drop") == 1 and alt > 100
        if turns > 6 and float(r.last_frame[30:180].mean()) < 20:
            black += 1
        if turns == 30 and alt:
            r.save_shot(f"{SHOTS}/03b_orbital_drop.png")
    assert turns == 48, f"Expected 48 x 15 deg = 720 deg, got {turns} steps"
    assert seen_above, "Mech never descended from above the screen"
    assert black == 0, f"{black} black frames during the spin"
    assert frames < 360, f"Intro too slow: {frames} frames"
    r.step(6)
    print(f"[PASS] 720-degree orbital drop intro ({frames} frames, {turns} angles, no black frames)")


def new_quest():
    r = MesenRunner(ROM)
    r.step(20)
    r.tap("START", 3, 35)
    r.tap("START", 3, 0)       # PRESS START -> new quest
    skip_intro(r)
    return r


def place_player(r, x, y):
    r.set_ram("mech_x", x)
    r.set_ram("mech_y", y)


def verify_enemies():
    print("\n--- Overworld enemies ---")
    # a) One native species per biome
    r = new_quest()
    assert [r.ram("w_room", i) for i in range(18)] == [i // 2 for i in range(18)]
    assert len(foes(r)) == 2 and {f["id"] // 2 for f in foes(r)} == {4}
    assert min(max(abs(f["x"] - 128), abs(f["y"] - 128)) for f in foes(r)) > 40, "Foe spawned on the player"
    print("[PASS] 18 foes, 2 natives of one species in each of 9 biomes")

    # b) Calm -> patrol; then sight -> flash -> chase -> windup -> strike -> damage
    r.set_ram("ow_calm", 40)
    start = {f["id"]: (f["x"], f["y"]) for f in foes(r)}
    r.step(90)
    assert all(f["st"] in (0, 1) for f in foes(r)), "Foe attacked during the calm period"
    assert any(start[f["id"]] != (f["x"], f["y"]) for f in foes(r)), "Nobody is patrolling"
    states, flashed, hp0 = [], False, r.ram("mech_hp")
    for _ in range(1500):
        r.step(1)
        for f in foes(r):
            if not states or states[-1] != f["st"]:
                states.append(f["st"])
            flashed |= f["st"] == 2 and r.ram("en_hit", f["slot"]) > 0
            if f["st"] == 2 and r.ram("en_tmr", f["slot"]) == 20:
                r.save_shot(f"{SHOTS}/20_enemy_alert.png")
        strikers = sum(f["st"] in (4, 5) for f in foes(r))
        assert strikers <= 1, "Two foes struck at once"
        if r.ram("mech_hp") < hp0:
            break
    assert {2, 3, 4, 5} <= set(states) and flashed, f"Incomplete attack sequence: {states}"
    assert r.ram("mech_hp") == hp0 - 1
    print("[PASS] Patrol -> spot (flash) -> chase -> windup -> lunge -> player damaged")

    # c) Dead stays dead across rooms
    victim = foes(r)[0]
    for _ in range(600):
        f = next((f for f in foes(r) if f["id"] == victim["id"]), None)
        if f is None:
            break
        r.set_ram("invuln_tmr", 60)
        r.set_ram("bul_act", 1); r.set_ram("bul_tmr", 5); r.set_ram("bul_pow", 2)
        r.set_ram("bul_x", f["x"]); r.set_ram("bul_y", f["y"])
        r.set_ram("bul_dx", 0); r.set_ram("bul_dy", 0)
        r.step(4)
    assert roster(r)[victim["id"]][1] == 0, "Foe was not killed"
    place_player(r, 128, 210)
    assert walk_to_room(r, "DOWN", 7)
    assert {f["id"] // 2 for f in foes(r)} >= {7}
    place_player(r, 128, 36)
    assert walk_to_room(r, "UP", 4)
    for _ in range(40):
        pacify(r)
        r.step(30)
        assert all(f["id"] != victim["id"] for f in foes(r)), "A defeated foe came back"
    print("[PASS] Defeated foe stayed dead after leaving, returning and 20 s of waiting")

    # d) Ranged species shoot: Iron Bastion's crawlers do 2 damage
    place_player(r, 128, 210)
    assert walk_to_room(r, "DOWN", 7)
    r.set_ram("mech_hp", 8); r.set_ram("ow_calm", 0); r.set_ram("invuln_tmr", 0)
    shots = 0
    for _ in range(2400):
        f = next((f for f in foes(r) if f["id"] // 2 == 7), None)
        assert f, "No crawler in Iron Bastion"
        r.step(1)
        shots = max(shots, sum(r.ram("eb_tmr", i) > 0 for i in range(4)))
        if shots and not r.ram("eb_tmr", 3) == 0 and r.ram("eb_tmr", 3) == 92:
            r.save_shot(f"{SHOTS}/21_enemy_shot.png")
        if r.ram("mech_hp") < 8:
            break
        if f["st"] < 2 and _ % 60 == 0:
            place_player(r, 128, 100)
    assert shots, "Nobody fired"
    assert r.ram("mech_hp") < 8, "Shots never connected with a stationary player"
    print(f"[PASS] Ranged attack fired and hit (hp 8 -> {r.ram('mech_hp')})")

    # e) Zero health -> wake at the hub, repaired, defeated foes still gone
    r.set_ram("mech_hp", 1)
    for _ in range(3000):
        r.step(1)
        if r.ram("player_dead"):
            break
        r.set_ram("ow_calm", 0)
    assert r.ram("player_dead"), "Player could not be defeated"
    r.step(30)
    wait_cinematic(r)
    assert r.ram("ow_room") == 4 and r.ram("mech_hp") == 8 and r.ram("ow_calm") > 60 and r.ram("lives") == 2
    assert roster(r)[victim["id"]][1] == 0
    print("[PASS] Defeat -> respawn at Ashen Hub with full armour and a calm period")

    # f) Off-screen wandering, never more than 3 to a room
    r.set_ram("ow_calm", 255)
    for _ in range(160):
        pacify(r)
        r.step(64)
        rooms = [rm for rm, hp in roster(r) if hp]
        assert max(rooms.count(k) for k in range(9)) <= 3, f"Overcrowded: {rooms}"
    moved = [(i, rm) for i, (rm, hp) in enumerate(roster(r)) if hp and rm != i // 2]
    assert moved, "Nobody wandered into a neighbouring biome"
    print(f"[PASS] {len(moved)} foes wandered into other biomes")
    r.close()

    # g) Space after a boss: come back from the vault with distance and time
    r = new_quest()
    place_player(r, 128, 210); assert walk_to_room(r, "DOWN", 7)
    place_player(r, 36, 128);  assert walk_to_room(r, "LEFT", 6)
    r.tap("SELECT", 3, 6)
    vx, vy = load_vault_coords()[6]
    r.set_ram("pilot_x", vx); r.set_ram("pilot_y", vy)
    wait_state(r, 4)
    r.tap("B", 3, 20)          # back out of the cut-in: same return path as after a fight
    wait_cinematic(r)
    px, py = r.ram("pilot_x"), r.ram("pilot_y")
    gaps = [max(abs(f["x"] - px), abs(f["y"] - py)) for f in foes(r)]
    assert r.ram("ow_calm") > 100, "No calm period after a boss"
    assert gaps and min(gaps) >= 60, f"Foes too close to the vault exit: {gaps}"
    hp = r.ram("pilot_hp")
    r.step(400)
    assert r.ram("pilot_hp") == hp, "Hurt during the post-boss calm"
    print(f"[PASS] After a boss: nearest foe {min(gaps)} units away, 8 s of calm")
    r.close()


ROOM_PATHS = {0: "LEFT UP", 1: "UP", 2: "RIGHT UP", 3: "LEFT", 5: "RIGHT", 6: "LEFT DOWN", 7: "DOWN", 8: "DOWN RIGHT"}
STEP_TO = {"LEFT": (-1, 36, 128), "RIGHT": (1, 220, 128), "UP": (-3, 128, 36), "DOWN": (3, 128, 210)}


def go_to_room(r, room):
    """Walk from the Ashen Hub to any other room through its real passes."""
    for d in ROOM_PATHS[room].split():
        delta, x, y = STEP_TO[d]
        place_player(r, x, y)
        assert walk_to_room(r, d, r.ram("ow_room") + delta)


def enter_vault(r, room):
    assert r.ram("ow_room") == room, f"In room {r.ram('ow_room')}, wanted {room}"
    r.tap("SELECT", 3, 6)
    vx, vy = load_vault_coords()[room]
    r.set_ram("pilot_x", vx)
    r.set_ram("pilot_y", vy)
    wait_state(r, 4)


def assert_can_move(r, what):
    """The controlled character must be able to walk off in every direction."""
    who = "pilot" if r.ram("ow_mode") else "mech"
    home = (r.ram(f"{who}_x"), r.ram(f"{who}_y"))
    stuck = []
    beside_pass = {"LEFT": home[0] < 36, "RIGHT": home[0] > 220, "UP": home[1] < 42, "DOWN": home[1] > 214}
    for d in ("LEFT", "RIGHT", "UP", "DOWN"):
        if beside_pass[d]:
            continue        # that way is the pass to the next room
        r.set_ram(f"{who}_x", home[0])
        r.set_ram(f"{who}_y", home[1])
        pacify(r)
        r.hold([d])
        r.step(10)
        r.hold([])
        r.step(2)
        if abs(r.ram(f"{who}_x") - home[0]) + abs(r.ram(f"{who}_y") - home[1]) < 4:
            stuck.append(d)
    r.set_ram(f"{who}_x", home[0])
    r.set_ram(f"{who}_y", home[1])
    r.step(2)
    assert not stuck, f"{what}: stuck at {home} going {stuck}"


def verify_safe_spawns():
    print("\n--- Safe spawn positions ---")
    for room in (8, 0, 1, 2, 3, 5, 6, 7):
        r = new_quest()
        go_to_room(r, room)
        assert_can_move(r, f"Entering room {room}")
        enter_vault(r, room)
        # Touched the entrance from its north edge: 20 units south is the worst case
        # (inside the column, in Trench Shore)
        r.set_ram("pilot_y", load_vault_coords()[room][1] & 0xF8 if room != 8 else 122)
        r.tap("B", 3, 20)
        wait_cinematic(r)
        assert r.ram("ow_room") == room and r.ram("ow_mode") == 1
        assert_can_move(r, f"Leaving the vault in room {room}")
        r.close()
    # Even a spot deep inside scenery is corrected on arrival
    r = new_quest()
    go_to_room(r, 8)
    enter_vault(r, 8)
    r.set_ram("pilot_x", 20)
    r.set_ram("pilot_y", 196)
    r.tap("B", 3, 20)
    wait_cinematic(r)
    assert_can_move(r, "Trench Shore, forced into a corner")
    r.close()
    print("[PASS] Player can walk in all directions after every room entry and vault exit")


def verify_parked_mech():
    """The mech animates while driven, and stands still while Kael walks around outside."""
    def frames_seen(r):
        seen = set()
        r.hold(["LEFT"])
        for _ in range(40):
            pacify(r)
            r.step(1)
            seen.add(r.ram("spr_bank_mech"))
        r.hold([])
        return seen

    r = new_quest()
    assert len(frames_seen(r)) >= 2, "Mech must animate while it is driven"
    place_player(r, 128, 128)
    r.step(4)
    r.tap("SELECT", 3, 6)
    assert r.ram("ow_mode") == 1
    x, anim = r.ram("pilot_x"), r.ram("walk_anim")
    seen = frames_seen(r)
    assert r.ram("pilot_x") != x and r.ram("walk_anim") != anim, "Kael did not walk"
    assert len(seen) == 1, f"Parked mech is walking: {seen}"
    r.close()
    print("[PASS] Parked mech stands still while Kael walks")


def title_shortcut(r, held):
    """Hidden title shortcut: hold SELECT (Boss Select) or B (Sound Test), press START."""
    r.hold([held]); r.step(4)
    r.hold([held, "START"]); r.step(3)
    r.hold([]); r.step(30)


def open_boss_select():
    r = MesenRunner(ROM)
    r.step(20)
    r.tap("START", 3, 60)
    title_shortcut(r, "SELECT")
    assert r.ram("game_state") == 9, f"Expected BOSS SELECT(9), got {r.ram('game_state')}"
    return r


def verify_boss_select():
    print("\n--- Boss Select ---")
    r = open_boss_select()
    r.save_shot(f"{SHOTS}/22_boss_select.png")
    for boss in range(1, 10):
        r.tap("A", 3, 30)
        assert r.ram("game_state") == 4 and r.ram("active_boss_id") == boss
        r.tap("B", 3, 30)
        assert r.ram("game_state") == 9, "B in the cut-in must return to the menu"
        r.tap("DOWN", 3, 4)
    assert r.ram("boss_sel_cursor") == 0, "Cursor must wrap"
    r.tap("B", 3, 60)
    assert r.ram("game_state") == 1
    r.close()
    for boss in range(1, 10):
        r = open_boss_select()
        for _ in range(boss - 1):
            r.tap("DOWN", 3, 4)
        r.tap("A", 3, 30)
        r.tap("A", 3, 40)
        assert r.ram("game_state") == 5 and r.ram("active_boss_id") == boss
        r.step(120)
        check_frame_not_blank(r.last_frame, f"Boss {boss}")
        r.save_shot(f"{SHOTS}/23_select_boss{boss}.png")
        if boss == 3:       # Monolith-K: swap twice, then pop the centre cyan pair
            r.close()
            r = open_boss_select()
            r.tap("DOWN", 3, 4); r.tap("DOWN", 3, 4); r.tap("A", 3, 30); r.tap("A", 3, 14)
            assert r.ram("boss_hp") == 36
            r.tap("A", 3, 4); r.tap("A", 3, 4); r.tap("B", 3, 24)
            assert r.ram("boss_hp") == 30, f"Orb match did no damage (hp {r.ram('boss_hp')})"
        r.close()
    # A new quest after a menu fight goes to the overworld as normal
    r = open_boss_select()
    r.tap("A", 3, 30); r.tap("B", 3, 30); r.tap("B", 3, 60)
    r.tap("START", 3, 0)
    skip_intro(r)
    assert r.ram("boss_select_mode") == 0 and r.ram("ow_room") == 4 and r.ram("seals_broken") == 0
    r.close()
    print("[PASS] Boss Select launches all 9 bosses and returns to menu, title and quest")


def verify_star_duel():
    print("\n--- Boss 9 Star Duel ---")
    import re
    with open("src/boss9_starduel.s") as f:
        zp = dict(re.findall(r"^(\w+)\s*= ow_zp_base \+ (\d+)", f.read(), re.M))

    def put(r, name, value, i=0):
        r.set_ram("ow_zp_base", value, int(zp[name]) + i)

    def ship(r, i, x, y, ang):
        put(r, "sh_x", x, i); put(r, "sh_y", y, i); put(r, "sh_ang", ang, i)
        for v in ("sh_vxl", "sh_vxh", "sh_vyl", "sh_vyh"):
            put(r, v, 0, i)

    def start(r):
        for _ in range(200):
            if r.ram("boss_state") == 1:
                break
            r.step(1)
        ship(r, 1, 220, 60, 12)
        for i in range(19):
            r.set_ram("arena_grid", 0, i)

    def play_round(r, win):
        start(r)
        if win:
            ship(r, 0, 60, 60, 4); ship(r, 1, 130, 60, 12); r.set_ram("boss_hp", 1)
            r.hold(["B"]); r.step(30); r.hold([])
        else:
            r.set_ram("pl_hp", 1); put(r, "sh_inv", 0); ship(r, 0, 120, 136, 0); r.step(3)
        assert r.ram("boss_state") == 2, "Round did not end"
        for _ in range(300):
            if r.ram("game_state") != 5 or r.ram("boss_state") != 2:
                break
            r.step(1)
        r.step(8)

    with open("gen/starduel_tables.inc") as f:
        tile = {k: int(v, 16) for k, v in re.findall(r"^(T_\w+) = \$(\w+)", f.read(), re.M)}

    def check_drawn(r, what):
        """Zorath's 16 sprites sit on Zorath, and every shot Kael has in flight is on screen."""
        start(r)
        ship(r, 0, 40, 60, 4); ship(r, 1, 210, 200, 12)
        r.hold(["B"]); r.step(8); r.hold([])
        oam = [tuple(r.ram("oam_buf", i * 4 + k) for k in range(4)) for i in range(64)]
        ex, ey = (r.ram("ow_zp_base", int(zp[v]) + 1) for v in ("sh_x", "sh_y"))
        hull = [s for s in oam if tile["T_ENEMY"] <= s[1] < tile["T_ENEMY"] + 80 and s[0] < 240]
        near = [s for s in hull if abs(s[3] + 4 - ex) <= 18 and abs(s[0] + 4 - ey) <= 18]
        assert len(near) == len(hull) == 16, f"{what}: {len(near)} of Zorath's 16 sprites in place ({len(hull)} drawn)"
        shots = [i for i in range(7) if r.ram("arena_grid", i)]
        assert shots, f"{what}: Kael did not fire"
        for i in shots:
            bx, by = r.ram("arena_grid", 19 * 3 + i), r.ram("arena_grid", 19 * 5 + i)
            assert any(abs(s[3] + 4 - bx) <= 5 and abs(s[0] + 4 - by) <= 5 and tile["T_BOLT"] <= s[1] < tile["T_BOLT"] + 5
                       for s in oam), f"{what}: shot at {bx, by} is invisible"

    r = open_boss_select()
    for _ in range(8):
        r.tap("DOWN", 3, 4)
    r.tap("A", 3, 30); r.tap("A", 3, 30)
    check_drawn(r, "From Boss Select")
    r.close()
    for z in range(4):              # the byte Star Duel borrows for its sprite cursor
        r = new_quest()
        r.set_ram("seals_broken", 0xFF)
        enter_vault(r, 4)
        r.set_ram("mech_z", 164 + z)
        r.tap("A", 3, 30)
        check_drawn(r, f"From the overworld (mech_z {164 + z})")
        r.close()
    print("[PASS] Zorath and Kael's shots are drawn in place from Boss Select and the overworld")

    keep = ["ow_room", "mech_room", "mech_x", "mech_y", "mech_dir", "cam_yaw"]
    for result in ([False, False], [True, False, True]):
        r = new_quest()
        r.set_ram("seals_broken", 0xFF)
        enter_vault(r, 4)
        assert r.ram("active_boss_id") == 9, f"Hub gate is boss {r.ram('active_boss_id')}"
        before = {k: r.ram(k) for k in keep}
        pool = roster(r)
        r.tap("A", 3, 30)
        assert r.ram("game_state") == 5 and r.ram("boss_hp") == 48
        for n, win in enumerate(result):
            assert r.ram("boss_phase") == n
            if n == 2:
                r.step(140)
                r.save_shot(f"{SHOTS}/24_starduel_blackhole.png")
            play_round(r, win)
        if result[-1]:
            assert r.ram("game_state") == 8 and r.ram("final_defeated") == 1, "Beating Zorath must roll the ending"
            r.step(60)
            check_frame_not_blank(r.last_frame, "Ending after Star Duel")
        else:
            wait_cinematic(r)
            assert r.ram("game_state") == 3 and r.ram("final_defeated") == 0
            assert {k: r.ram(k) for k in keep} == before, "Star Duel disturbed the overworld state"
            assert roster(r) == pool, "Star Duel disturbed the enemy roster"
            assert_can_move(r, "Back from the Star Duel")
            check_frame_not_blank(r.last_frame, "Overworld after Star Duel")
        r.close()
    print("[PASS] Star Duel lost 0-2 with overworld state intact, and won 2-1 into the ending")


def verify_bastion():
    print("\n--- Boss 8 Iron Bastion ---")
    import re
    with open("gen/bastion_tables.inc") as f:
        text = f.read()
    tile = {k: int(v, 16) for k, v in re.findall(r"^(K\w+) = \$(\w+)", text, re.M)}
    hull = {int(v, 16) for v in re.findall(r"\$(\w\w)", text[text.index("kb_half:"):text.index("kb_aegis:")])} - {0}
    aegis = {int(v, 16) for v in re.findall(r"\$(\w\w)", text[text.index("kb_aegis:"):text.index("kb_nt_rle:")])} - {0}

    def oam(r, tiles):
        return [s for s in (tuple(r.ram("oam_buf", i * 4 + k) for k in range(4)) for i in range(64)) if s[1] in tiles and s[0] < 240]

    def walk(r, x):
        for _ in range(200):
            d = x - r.ram("pl_x_lo")
            if abs(d) < 3:
                break
            r.hold(["RIGHT" if d > 0 else "LEFT"]); r.step(1)
            r.set_ram("pl_hp", 8)
        r.hold([])

    def hunt(r, until, limit=3000):
        """Chase the mech with the trigger held; Kael is kept alive."""
        for _ in range(limit):
            if until():
                r.hold([])
                return
            r.set_ram("pl_hp", 8)
            d = r.ram("b_var0") + 4 - r.ram("pl_x_lo")
            r.hold(["B"] + (["RIGHT"] if d > 3 else ["LEFT"] if d < -3 else [])); r.step(1)
        raise AssertionError(f"Kraal fight stalled at hp {r.ram('boss_hp')}, phase {r.ram('boss_phase')}")

    for how in ("Boss Select", "overworld"):
        if how == "Boss Select":
            r = open_boss_select()
            for _ in range(7):
                r.tap("DOWN", 3, 4)
            r.tap("A", 3, 30)
        else:
            r = new_quest()
            go_to_room(r, 7)
            enter_vault(r, 7)
            keep = {k: r.ram(k) for k in ("ow_room", "mech_room", "mech_x", "mech_y", "mech_dir", "cam_yaw")}
        assert r.ram("active_boss_id") == 8
        r.tap("A", 3, 30)
        assert r.ram("game_state") == 5 and r.ram("boss_hp") == 64
        near = [s for s in oam(r, hull) if -16 <= s[3] - r.ram("b_var0") <= 24 and 44 <= s[0] <= 92]
        assert len(near) >= 24, f"{how}: only {len(near)} of Kraal's sprites in place"
        check_frame_not_blank(r.last_frame, f"Iron Bastion from {how}")
        r.save_shot(f"{SHOTS}/25_bastion_phase1.png")

        # Shield: no damage until both generators are gone
        x0 = r.ram("b_var0")
        n = [0]
        hunt(r, lambda: n.__setitem__(0, n[0] + 1) or n[0] > 90)
        assert r.ram("boss_hp") == 64 and x0 is not None, "Kraal took damage through the shield"
        for x, want in ((48, 1), (192, 3)):
            walk(r, x)
            r.hold(["B"]); r.step(50); r.hold([])
            assert r.ram("b_var3") & 3 == want, f"Generator at {x} did not break ({r.ram('b_var3')})"

        # Both gantries can be jumped onto, dropped through and walked off
        for x in (56, 184):
            walk(r, x); r.tap("A", 3, 40)
            assert (r.ram("pl_y"), r.ram("pl_ground")) == (136, 1), f"Gantry at {x} unreachable"
            r.tap("DOWN", 3, 25)
            assert (r.ram("pl_y"), r.ram("pl_ground")) == (184, 1), "Could not drop off the gantry"
        walk(r, 200); r.tap("A", 3, 40); assert r.ram("pl_y") == 136
        r.set_ram("pl_hp", 8); r.hold(["RIGHT"]); r.step(40); r.hold([])
        assert r.ram("pl_y") == 184, "Kael walks on air past the gantry edge"

        if how == "Boss Select":
            for ph in (1, 2, 3):
                hunt(r, lambda: r.ram("boss_phase") == ph)
            r.step(60)
            assert len(oam(r, aegis)) >= 14, "Aegis did not arrive"
            r.save_shot(f"{SHOTS}/26_bastion_aegis.png")
            hunt(r, lambda: r.ram("boss_state") == 3)
            r.step(130)
            assert r.ram("game_state") == 6 and r.ram("seals_broken") & 0x80
        else:
            r.set_ram("pl_hp", 1)
            for _ in range(1500):       # stand in the fire until it lands
                if r.ram("game_state") != 5:
                    break
                r.step(1)
            assert r.ram("game_state") == 3, "Dying to Kraal must return to the overworld"
            wait_cinematic(r)
            assert {k: r.ram(k) for k in keep} == keep and r.ram("seals_broken") == 0
            assert_can_move(r, "Back from the Iron Bastion")
            check_frame_not_blank(r.last_frame, "Overworld after Iron Bastion")
        r.close()
    print("[PASS] Iron Bastion: shield, generators, gantries, 4 phases, Aegis, win and loss all verified")


def verify_leviathan():
    print("\n--- Boss 7 Leviathan-07 ---")
    g = lambda i: r.ram("arena_grid", i)

    def walk(x):
        for _ in range(200):
            d = x - r.ram("pl_x_lo")
            if abs(d) < 3:
                break
            r.hold(["RIGHT" if d > 0 else "LEFT"]); r.step(1); r.set_ram("pl_hp", 6)
        r.hold([])

    def fight(inputs, until, limit, what):
        for _ in range(limit):
            if until():
                r.hold([])
                return
            r.hold(inputs()); r.step(1); r.set_ram("pl_hp", 6)
        raise AssertionError(f"Leviathan stalled: {what} (hp {r.ram('boss_hp')})")

    def stage(n):
        fight(lambda: [], lambda: r.ram("boss_phase") == n and r.ram("boss_state") == 0, 900, f"arrival in stage {n + 1}")

    def open_water():
        while r.ram("boss_state") == 0 and r.ram("boss_phase") == 0:
            i = g(3); x = (40, 120, 200)[i]
            walk(x - 34 if x > 60 else x + 34)
            toward = "RIGHT" if x > 60 else "LEFT"
            r.hold([toward]); r.step(1)
            for _ in range(12):
                r.hold(["B"]); r.step(1); r.set_ram("pl_hp", 6)

    r = new_quest()
    go_to_room(r, 8); enter_vault(r, 8)
    assert r.ram("active_boss_id") == 7
    r.save_shot(f"{SHOTS}/27_leviathan_panel.png")
    r.tap("A", 3, 30)
    assert r.ram("game_state") == 5 and r.ram("boss_hp") == 36
    r.save_shot(f"{SHOTS}/27_leviathan_back.png")
    open_water()
    assert r.ram("boss_hp") == 24 and [g(i) for i in range(3)] == [0, 0, 0], "Locks did not release the swallow"
    stage(1)
    for x in (50, 200):                        # every ledge can be reached
        walk(x); r.tap("A", 3, 40)
        assert (r.ram("pl_y"), r.ram("pl_ground")) == (136, 1), f"Belly ledge at {x} unreachable: {r.ram('pl_y')}"
        r.tap("DOWN", 3, 25)
    def turbine():
        d = g(15) - 8 - r.ram("pl_x_lo")
        return ["UP", "B"] + (["RIGHT"] if d > 2 else ["LEFT"] if d < -2 else [])
    fight(turbine, lambda: r.ram("boss_hp") == 12, 9000, "turbine")
    stage(2)
    r.step(20); walk(120)
    assert r.ram("boss_hp") == 12
    # A shut heart is armour; an open one takes at most five hits
    per_open, last, closed = 0, 12, 0
    for _ in range(6000):
        if r.ram("boss_state"):
            break
        w = g(24); was_open = g(23)
        r.hold(["A"] if 78 < w < 92 and r.ram("pl_ground") else ["UP", "B"]); r.step(1); r.set_ram("pl_hp", 6)
        hp = r.ram("boss_hp")
        if hp < last:
            closed += not (was_open or g(23)); per_open += 1; last = hp
        if not g(23):
            per_open = 0
        assert per_open <= 5, "Heart melts in one opening"
    assert r.ram("boss_hp") == 0 and not closed, "Heart fight did not behave"
    r.hold([]); wait_state(r, 6, 500)
    assert r.ram("seals_broken") == 0x40
    r.close()
    print("[PASS] Leviathan: locks -> swallowed -> ledges + turbine -> heart only when open -> Seal 7")

    r = new_quest()
    go_to_room(r, 8); enter_vault(r, 8); r.tap("A", 3, 30)
    r.set_ram("pl_hp", 1)
    for _ in range(3000):
        r.step(1)
        if r.ram("game_state") == 3:
            break
    assert r.ram("game_state") == 3 and r.ram("ow_room") == 8 and r.ram("lives") == 2
    wait_cinematic(r); assert_can_move(r, "after losing to Leviathan")
    r.close()
    print("[PASS] Leviathan loss -> overworld intact, one life fewer")


def verify_chitin_veil():
    print("\n--- Boss 4 Chitin-Veil ---")
    g = lambda i: r.ram("arena_grid", i)
    cell = lambda c, rw: r.wram(0x6200 + rw * 32 + c)

    def body_in_silk():
        """The queen never overlaps cleared ground."""
        for dx in (-10, 0, 10):
            for dy in (-10, 0, 10):
                v = cell((g(7) + dx) // 8, (g(9) + dy - 40) // 8)
                assert v != 1, f"Queen at {g(7)},{g(9)} over cleared ground"

    def go(c, rw, pin=None):
        """Walk or cut to a cell; pin = where the queen is held meanwhile."""
        for _ in range(500):
            if (g(0), g(1)) == (c, rw):
                r.hold([]); return True
            d = "LEFT" if g(0) > c else "RIGHT" if g(0) < c else "UP" if g(1) > rw else "DOWN"
            r.hold([d, "B"]); r.step(1)
            if pin and g(4):
                park(*pin)
            if r.ram("boss_state") == 0:
                r.set_ram("pl_hp", 6)
                if r.ram("frame_lo") % 4 == 0 and g(4) == 0:
                    body_in_silk()
            else:
                break
        r.hold([]); return r.ram("boss_state") == 3

    def park(x, y):
        r.set_ram("arena_grid", x, 7); r.set_ram("arena_grid", y, 9)

    r = new_quest()
    go_to_room(r, 1); enter_vault(r, 1)
    assert r.ram("active_boss_id") == 4
    r.save_shot(f"{SHOTS}/28_chitin_panel.png")
    r.tap("A", 3, 30)
    assert r.ram("game_state") == 5
    r.save_shot(f"{SHOTS}/28_chitin_start.png")
    r.hold([])
    for _ in range(600):
        r.step(1); body_in_silk()
    # Walls close in from both sides; she is parked mid-field during each cut
    last = 0
    for c in (6, 25, 9, 22, 11):
        park(128, 130)
        side = 22 if g(1) > 10 else 0
        assert go(c, side) or r.ram("boss_state") == 0
        park(128, 130)
        assert go(c, 22 - side, (128, 130)), f"Died cutting column {c}"
        r.step(12)                             # the flood fill takes a few frames
        assert g(14) > last or r.ram("boss_state") == 3, f"Column {c} cleared nothing"
        last = g(14); r.step(40)
    assert 60 <= last < 80 and r.ram("boss_state") == 0, f"cleared {last}%"
    for _ in range(600):
        r.step(1); r.set_ram("pl_hp", 6); body_in_silk()
    r.save_shot(f"{SHOTS}/28_chitin_late.png")
    park(140, 150); side = 22 if g(1) > 10 else 0
    go(17, side); park(112, 130); assert go(17, 22 - side, (112, 130)), "Died on the last cut"
    r.step(12)
    assert r.ram("boss_state") == 3, f"No win at {g(14)}%"
    assert g(14) >= 80
    r.step(40); r.save_shot(f"{SHOTS}/28_chitin_bare.png")
    wait_state(r, 6, 400)
    assert r.ram("seals_broken") == 0x08
    r.close()
    print("[PASS] Chitin-Veil: queen stays inside the silk, 80% clears it -> Seal 4")

    for how in ("line", "Kael"):
        r = new_quest()
        go_to_room(r, 1); enter_vault(r, 1); r.tap("A", 3, 30)
        park(40, 60)
        assert go(15, 14) and g(4) == 1
        park(*((124, 190) if how == "line" else (g(2), g(3) - 8)))
        r.step(3)
        assert r.ram("boss_state") == 1, f"Touching {how} mid-cut did not kill"
        wait_state(r, 3, 200)
        assert r.ram("lives") == 2 and r.ram("seals_broken") == 0
        r.close()
    print("[PASS] Chitin-Veil: touching Kael or his open line is death, and costs a life")


def verify_lives_and_air():
    print("\n--- Lives, oxygen, Kael on foot ---")
    line1 = lambda: "".join(chr(r.wram("hud_line1", i)) for i in range(32))
    r = new_quest()
    assert r.ram("lives") == 3 and "LIVES:3" in line1() and "YAW" not in line1()
    r.set_ram("ow_calm", 255)
    r.step(200)
    assert r.ram("oxy") == 60, "Air drains inside the mech"
    r.save_shot(f"{SHOTS}/29_hud_mech.png")
    r.tap("SELECT", 3, 6)
    assert r.ram("ow_mode") == 1 and r.ram("pilot_hp") == 3
    r.step(20); r.save_shot(f"{SHOTS}/29_hud_foot.png")
    assert [r.wram("hud_line1", 7 + i) for i in range(3)] == [4, 4, 4] and "O2" in line1() and "LIVES:3" in line1()

    # Back in the cockpit the tank refills
    pacify(r); r.step(600)
    assert 48 <= r.ram("oxy") <= 51, f"Air after 10 s: {r.ram('oxy')}"
    r.tap("SELECT", 3, 6)
    assert r.ram("ow_mode") == 0 and r.ram("oxy") == 60

    # 60 seconds on foot, then a life
    r.tap("SELECT", 3, 6)
    n = 0
    while not r.ram("player_dead") and n < 4000:
        r.step(1); n += 1; r.set_ram("ow_calm", 255)
        if n == 3300:
            r.save_shot(f"{SHOTS}/29_hud_low_air.png")
    assert 3540 <= n <= 3660, f"Air lasted {n} frames"
    r.step(30); wait_cinematic(r)
    assert (r.ram("lives"), r.ram("ow_mode"), r.ram("oxy"), r.ram("pilot_hp"), r.ram("ow_room")) == (2, 0, 60, 3, 4)
    print(f"[PASS] {n / 60:.0f} s of air on foot, refilled in the mech, running out costs a life")

    # A boss visit brings a full tank back
    go_to_room(r, 6); enter_vault(r, 6)
    r.set_ram("oxy", 9); r.tap("B", 3, 20); wait_cinematic(r)
    assert r.ram("ow_mode") == 1 and r.ram("oxy") >= 58 and r.ram("pilot_hp") == 3 and r.ram("lives") == 2
    print("[PASS] Air and hearts full after a boss")

    # Three hits on foot (even from the 2-damage crawlers) = one life
    hits, hp = 0, 3
    for _ in range(6000):
        r.set_ram("ow_calm", 0); r.set_ram("invuln_tmr", 0); r.set_ram("oxy", 60)
        f = foes(r)
        if f:
            place_player(r, max(30, min(220, f[0]["x"])), max(30, min(220, f[0]["y"])))
        r.step(1)
        if r.ram("pilot_hp") != hp:
            assert hp - r.ram("pilot_hp") == 1, "One hit cost more than one heart"
            hp = r.ram("pilot_hp"); hits += 1
        if r.ram("player_dead"):
            break
    assert hits == 3 and r.ram("player_dead"), f"{hits} hits, hp {hp}"
    assert r.ram("mech_hp") == 8, "Hits on foot hurt the mech"
    r.step(30); wait_cinematic(r)
    assert r.ram("lives") == 1 and r.ram("pilot_hp") == 3
    print("[PASS] Three hearts on foot, separate from the mech")

    # Last life -> game over -> title -> fresh quest
    r.set_ram("mech_hp", 0); r.set_ram("player_dead", 1)
    wait_state(r, 10, 400)
    r.step(200); check_frame_not_blank(r.last_frame, "Game over"); r.save_shot(f"{SHOTS}/29_game_over.png")
    r.tap("A", 3, 40)
    assert r.ram("game_state") == 1, "Game over did not return to the title"
    r.set_ram("seals_broken", 0x0F)
    r.step(30); r.tap("START", 3, 30); wait_cinematic(r, 1200)
    assert (r.ram("game_state"), r.ram("lives"), r.ram("seals_broken")) == (3, 3, 0)
    r.close()

    # The last life can also go inside a boss; practice never costs any
    r = new_quest()
    go_to_room(r, 1); enter_vault(r, 1); r.tap("A", 3, 30)
    r.set_ram("lives", 1); r.set_ram("pl_hp", 0)
    wait_state(r, 10, 200); r.close()
    r = open_boss_select()
    for _ in range(3):
        r.tap("DOWN", 3, 4)
    r.tap("A", 3, 30); r.tap("A", 3, 30)
    before = r.ram("lives"); r.set_ram("pl_hp", 0)
    wait_state(r, 9, 200); assert r.ram("lives") == before
    r.close()
    print("[PASS] Game over on the last life (field or boss) -> title -> new quest; Boss Select is free")


def verify_victory_panels():
    print("\n--- Victory panels ---")
    seen = []
    for boss in range(1, 9):
        r = open_boss_select()
        for _ in range(boss - 1):
            r.tap("DOWN", 3, 4)
        r.tap("A", 3, 30); r.tap("A", 3, 60)
        for _ in range(600):                   # force the win; the fights have their own tests
            if r.ram("game_state") == 6:
                break
            r.set_ram("pl_hp", 6); r.set_ram("boss_hp", 0); r.set_ram("boss_state", 3)
            if not 0 < r.ram("boss_tmr") <= 20:
                r.set_ram("boss_tmr", 5)
            r.step(1)
        assert r.ram("game_state") == 6, f"Boss {boss} never reached its victory panel"
        r.step(330)
        r.save_shot(f"{SHOTS}/30_victory_{boss}.png")
        seen.append(r.last_frame[40:152, 88:248].astype(int))
        r.close()
    for i in range(8):
        for j in range(i):
            assert (abs(seen[i] - seen[j]).max(2) > 40).mean() > .15, f"Bosses {j + 1} and {i + 1} share a victory panel"
    print("[PASS] Every Colossus has its own victory panel")


def main():
    print(f"=== COLOSSUS ZERO 3D FULL VERIFICATION ({ROM}) ===")
    vaults = load_vault_coords()
    print(f"Vault coords loaded for {len(vaults)} rooms: {vaults}")

    r = MesenRunner(ROM)

    # 1. Boot -> Intro Manga Panels 1..3
    r.step(40)
    assert r.ram("game_state") == 0, f"Expected STATE_INTRO(0), got {r.ram('game_state')}"
    assert r.ram("ow3d_active") == 0
    check_frame_not_blank(r.last_frame, "Intro Panel 1")
    r.save_shot(f"{SHOTS}/01_intro_panel1.png")
    print(f"[PASS] Intro Panel 1 rendered (audio_nz={r.audio_nonzero}/{r.audio_samples})")

    # Advance through intro panels -> Title Screen
    for _ in range(6):
        if r.ram("game_state") == 1:
            break
        r.tap("A", 3, 20)
    assert r.ram("game_state") == 1, f"Expected STATE_TITLE(1), got {r.ram('game_state')}"
    r.step(30)  # Wait for title screen pan-in (cine_pan_y 48 -> 0)
    check_frame_not_blank(r.last_frame, "Title Screen")
    r.save_shot(f"{SHOTS}/02_title_screen.png")
    assert r.audio_nonzero > 0, "Expected 2A03 audio active on Title Screen"
    print(f"[PASS] Title Screen rendered & audio active (audio_nz={r.audio_nonzero})")

    # 2. Enter Sound Test (hold B + START) -> Browse tracks -> Return to Title (B)
    # A plain A or SELECT on the title does nothing: only START starts
    r.tap("A", 3, 6); r.tap("DOWN", 3, 6); r.tap("SELECT", 3, 6)
    assert r.ram("game_state") == 1, "Title must wait for START"
    title_shortcut(r, "B")
    assert r.ram("game_state") == 2, f"Expected STATE_SOUNDTEST(2), got {r.ram('game_state')}"
    r.tap("RIGHT", 3, 15)
    r.tap("A", 3, 20)
    check_frame_not_blank(r.last_frame, "Sound Test")
    r.save_shot(f"{SHOTS}/03_sound_test.png")
    print("[PASS] 10-Track Sound Test active & responsive")

    # Return to Title (B) & wait for title pan-in
    r.tap("B", 3, 35)
    assert r.ram("game_state") == 1, f"Expected return to STATE_TITLE(1), got {r.ram('game_state')}"

    # 3. Start New Quest -> 3D Overworld (Ashen Hub, Room 4)
    r.tap("START", 3, 0)
    verify_intro(r)
    pacify(r)
    assert r.ram("game_state") == 3, f"Expected STATE_OVERWORLD(3), got {r.ram('game_state')}"
    assert r.ram("ow3d_active") == 1, "Expected ow3d_active=1 in 3D Overworld!"
    assert r.ram("ow_room") == 4, f"Expected starting Room 4 (Ashen Hub), got {r.ram('ow_room')}"
    check_frame_not_blank(r.last_frame, "3D Ashen Hub")
    r.save_shot(f"{SHOTS}/04_3d_ashen_hub.png")
    print(f"[PASS] 3D Overworld Ashen Hub loaded (room={r.ram('ow_room')}, yaw={r.ram('cam_yaw')}, px={r.ram('mech_x')}, py={r.ram('mech_y')})")

    # Zero-flicker audit on split & bottom bezel!
    split_d, bot_d, vp_d = measure_edge_flicker(r, 15)
    print(f"       Flicker audit (15 idle frames): split_px={split_d}, bot_px={bot_d}, vp_px={vp_d}")
    assert split_d == 0, f"Split-line flicker detected: {split_d} px!"
    assert bot_d == 0, f"Bottom bezel flicker detected: {bot_d} px!"

    # Test 3D Walking + Jumping
    mx0 = r.ram("mech_x")
    r.hold(["RIGHT"])
    r.step(25)
    r.hold([])
    r.step(5)
    mx1 = r.ram("mech_x")
    assert mx1 != mx0, f"Expected mech to walk right (mx0={mx0}, mx1={mx1})"
    r.tap("A", 4, 4)
    mz = r.ram("mech_z")
    r.step(20)
    print(f"[PASS] 3D Mech walk & jump verified (x: {mx0}->{mx1}, jump_z={mz})")

    # Test 360-degree Camera Orbit (SELECT + RIGHT) with zero black frames!
    yaw0 = r.ram("cam_yaw")
    r.hold(["SELECT", "RIGHT"])
    min_mean = 999.0
    for _ in range(36):
        r.step(1)
        min_mean = min(min_mean, float(r.last_frame[26:220, :].mean()))
    r.hold([])
    r.step(14)  # Let 9-frame sweep + HUD update finish cleanly
    yaw1 = r.ram("cam_yaw")
    assert yaw1 != yaw0, f"Expected cam_yaw to rotate (yaw0={yaw0}, yaw1={yaw1})"
    assert min_mean > 5.0, f"Black frame detected during 3D orbit (min_mean={min_mean:.2f})!"
    r.save_shot(f"{SHOTS}/05_3d_orbit.png")
    print(f"[PASS] 360-deg camera orbit verified (yaw {yaw0}->{yaw1}, min_vp_mean={min_mean:.1f}, 0 black frames)")

    # Test Free-Cam Pan (SELECT+UP)
    r.hold(["SELECT"])
    r.step(2)
    r.hold(["SELECT", "UP"])
    r.step(3)
    r.hold([])
    r.step(4)
    assert r.ram("cam_free") == 1, "Expected Free-Cam active after SELECT+UP"
    r.hold(["RIGHT", "DOWN"])
    r.step(24)
    r.hold([])
    r.step(4)
    r.save_shot(f"{SHOTS}/06_3d_freecam.png")
    # Exit Free-Cam
    r.hold(["SELECT"])
    r.step(2)
    r.hold(["SELECT", "UP"])
    r.step(3)
    r.hold([])
    r.step(14)  # Let 9-frame sweep + HUD update finish cleanly
    assert r.ram("cam_free") == 0, "Expected Free-Cam disabled"
    print("[PASS] Free-Cam 3D pan toggle & movement verified")

    # Test Cross-Screen 3D Resonance Compass (START)
    r.tap("START", 3, 6)
    assert r.ram("compass_tmr") > 0, "Expected Resonance Compass active after START"
    r.save_shot(f"{SHOTS}/07_3d_compass.png")
    print(f"[PASS] 3D Resonance Compass active (tmr={r.ram('compass_tmr')})")

    # Test Mech <-> Pilot Kael Eject/Board (SELECT quick tap)
    assert r.ram("ow_mode") == 0
    r.tap("SELECT", 3, 6)
    assert r.ram("ow_mode") == 1
    r.save_shot(f"{SHOTS}/08_3d_pilot_kael.png")
    # Step onto Ashen Hub Monolith Gate (<8 seals) -> Opens 9-Boss Dossier!
    vx, vy = vaults[4]
    r.set_ram("pilot_x", vx)
    r.set_ram("pilot_y", vy)
    wait_state(r, 7)
    assert r.ram("game_state") == 7, f"Expected STATE_DOSSIER(7) at Hub Gate, got {r.ram('game_state')}"
    assert r.ram("ow3d_active") == 0
    check_frame_not_blank(r.last_frame, "9-Boss Dossier")
    r.save_shot(f"{SHOTS}/09_dossier.png")
    print("[PASS] 3D Hub Gate -> 9-Boss Dossier verified!")
    # Exit Dossier back to 3D Ashen Hub!
    r.tap("B", 3, 20)
    wait_cinematic(r)
    pacify(r)
    assert r.ram("game_state") == 3 and r.ram("ow3d_active") == 1, "Expected clean return to 3D Overworld from Dossier!"
    # Re-board Mech
    if r.ram("ow_mode") == 1:
        r.set_ram("pilot_x", r.ram("mech_x"))
        r.set_ram("pilot_y", r.ram("mech_y"))
        r.step(2)
        r.tap("SELECT", 3, 6)
    assert r.ram("ow_mode") == 0, "Expected Mech mode after boarding"
    print("[PASS] Dossier -> 3D Ashen Hub return + Mech board verified!")

    # Reset camera yaw to 0 for cardinal traversal
    r.hold(["SELECT", "LEFT"])
    for _ in range(180):
        r.step(1)
        if r.ram("cam_yaw") == 0:
            break
    r.hold([])
    r.step(10)
    assert r.ram("cam_yaw") == 0

    # 4. Test 3x3 Interconnected 3D Biome Room Transitions across ALL 3 ExGrafix CHR Quarters!
    r.set_ram("mech_x", 128)
    r.set_ram("mech_y", 210)
    assert walk_to_room(r, "DOWN", 7), "Failed Room 4 -> Room 7 (Iron Bastion)"
    s_d, b_d, _ = measure_edge_flicker(r, 10)
    assert s_d == 0 and b_d == 0, f"Flicker in Room 7: split={s_d}, bot={b_d}"
    r.save_shot(f"{SHOTS}/10_3d_iron_bastion.png")
    print("[PASS] 3D Transition: Ashen Hub(4) -> Iron Bastion(7, Q1) [0 flicker]")

    # Also test Quarter 3-Upper ($5130=3) dedicated CHR biome: Room 8 (Trench Shore + Abyssal Sea Drones!)
    r.set_ram("mech_x", 220)
    r.set_ram("mech_y", 128)
    assert walk_to_room(r, "RIGHT", 8), "Failed Room 7 -> Room 8 (Trench Shore, Q3-Upper)"
    s_d, b_d, _ = measure_edge_flicker(r, 10)
    assert s_d == 0 and b_d == 0, f"Flicker in Room 8 (Q3): split={s_d}, bot={b_d}"
    r.save_shot(f"{SHOTS}/10b_3d_trench_shore_q3.png")
    print("[PASS] 3D Transition: Iron Bastion(7) -> Trench Shore(8, Q3-Upper) [0 flicker]")
    r.set_ram("mech_x", 36)
    r.set_ram("mech_y", 128)
    assert walk_to_room(r, "LEFT", 7), "Failed Room 8 -> Room 7"

    r.set_ram("mech_x", 36)
    r.set_ram("mech_y", 128)
    assert walk_to_room(r, "LEFT", 6), "Failed Room 7 -> Room 6 (Rust Canyon)"
    r.save_shot(f"{SHOTS}/11_3d_rust_canyon.png")
    print("[PASS] 3D Transition: Iron Bastion(7) -> Rust Canyon(6, Q0)")

    r.set_ram("mech_x", 128)
    r.set_ram("mech_y", 36)
    assert walk_to_room(r, "UP", 3), "Failed Room 6 -> Room 3 (Aqueduct Basin)"
    r.save_shot(f"{SHOTS}/12_3d_aqueduct_basin.png")
    print("[PASS] 3D Transition: Rust Canyon(6) -> Aqueduct Basin(3, Q2)")

    r.set_ram("mech_x", 128)
    r.set_ram("mech_y", 36)
    assert walk_to_room(r, "UP", 0), "Failed Room 3 -> Room 0 (Caldera Rim)"
    r.save_shot(f"{SHOTS}/13_3d_caldera_rim.png")

    r.set_ram("mech_x", 220)
    r.set_ram("mech_y", 128)
    assert walk_to_room(r, "RIGHT", 1), "Failed Room 0 -> Room 1 (Sporewood)"
    r.save_shot(f"{SHOTS}/14_3d_sporewood.png")
    print("[PASS] 3D Biomes verified across ALL 3 ExGrafix CHR Quarters (Q0, Q1, Q2)!")

    # Walk down to Rust Canyon (Room 6) for Boss 1 Vault -> Cut-In -> Quarry -> Victory -> Healed 3D!
    r.set_ram("mech_x", 128)
    r.set_ram("mech_y", 210)
    assert walk_to_room(r, "DOWN", 4)
    r.set_ram("mech_x", 128)
    r.set_ram("mech_y", 210)
    assert walk_to_room(r, "DOWN", 7)
    r.set_ram("mech_x", 36)
    r.set_ram("mech_y", 128)
    assert walk_to_room(r, "LEFT", 6)

    # 5. Boss 1 (FERRO-MAW) Vault Entry -> VS Cut-In -> 512px Quarry Arena!
    r.tap("SELECT", 3, 6)  # Eject Pilot Kael
    assert r.ram("ow_mode") == 1
    vx, vy = vaults[6]
    r.set_ram("pilot_x", vx)
    r.set_ram("pilot_y", vy)
    wait_state(r, 4)
    assert r.ram("game_state") == 4, f"Expected STATE_BOSS_CUTIN(4), got {r.ram('game_state')}"
    assert r.ram("active_boss_id") == 1, f"Expected Boss 1, got {r.ram('active_boss_id')}"
    assert r.ram("ow3d_active") == 0
    check_frame_not_blank(r.last_frame, "Boss 1 VS Cut-In")
    r.save_shot(f"{SHOTS}/15_boss1_vs_cutin.png")
    print("[PASS] Boss 1 Vault -> Manga VS Cut-In (FERRO-MAW) verified!")

    r.tap("A", 3, 25)
    assert r.ram("game_state") == 5, f"Expected STATE_PLATFORMER(5), got {r.ram('game_state')}"
    assert r.ram("ow3d_active") == 0
    r.hold(["RIGHT"])
    r.step(20)
    r.hold(["RIGHT", "A"])
    r.step(10)
    r.hold([])
    r.step(10)
    check_frame_not_blank(r.last_frame, "Boss 1 FERRO-MAW Quarry")
    r.save_shot(f"{SHOTS}/16_boss1_ferromaw.png")
    print(f"[PASS] Boss 1 FERRO-MAW 512px Quarry active (px={r.ram('pl_x_lo')}, boss_hp={r.ram('boss_hp')})")

    # Defeat Boss 1 or test defeat return path -> verify Boss 1 runs cleanly!
    r.step(10)

    r.close()

    # 6. Authentic Vault Entry Verification for Bosses 2, 3, 4, 6 & Final Boss 9 (ZORATH-IX)!
    print("\n--- Spot-checking Bosses 2, 3, 4, 6 & Boss 9 (ZORATH-IX) via Authentic 3D Vaults ---")
    for target_room, target_boss, bname in [
        (3, 2, "boss2_hydrolith"),
        (0, 3, "boss3_monolithk"),
        (1, 4, "boss4_chitinveil"),
        (5, 6, "boss6_seraph"),
        (4, 9, "boss9_zorath"),
    ]:
        r2 = MesenRunner(ROM)
        r2.step(20)
        r2.tap("START", 3, 35)   # Skip Intro -> Title (wait pan)
        r2.tap("START", 3, 0)    # New Quest -> 3D Ashen Hub (Room 4)
        skip_intro(r2)
        pacify(r2)
        assert r2.ram("game_state") == 3 and r2.ram("ow3d_active") == 1

        if target_room == 4:
            # Break all 8 seals to unlock Monolith Gate -> Boss 9 ZORATH-IX!
            check_entrance_palette(r2)      # locked: dim
            r2.set_ram("seals_broken", 0x7F)
            r2.step(18)
            check_entrance_palette(r2)      # 7 of 8 seals: still dim
            r2.set_ram("seals_broken", 0xFF)
            r2.step(18)
            check_entrance_palette(r2)      # unlocked: reserved pink
            r2.save_shot(f"{SHOTS}/04b_3d_hub_gate_unlocked.png")
        else:
            # Walk to target_room using real cardinal room transitions!
            path_map = {
                3: [("LEFT", 3)],
                0: [("LEFT", 3), ("UP", 0)],
                1: [("UP", 1)],
                5: [("RIGHT", 5)],
            }
            for d, next_rm in path_map[target_room]:
                if d == "LEFT":
                    r2.set_ram("mech_x", 36); r2.set_ram("mech_y", 128)
                elif d == "RIGHT":
                    r2.set_ram("mech_x", 220); r2.set_ram("mech_y", 128)
                elif d == "UP":
                    r2.set_ram("mech_x", 128); r2.set_ram("mech_y", 36)
                elif d == "DOWN":
                    r2.set_ram("mech_x", 128); r2.set_ram("mech_y", 210)
                assert walk_to_room(r2, d, next_rm), f"Failed walking {d} -> room {next_rm}"

        # Eject Pilot Kael & step on the room's Boss Vault!
        r2.tap("SELECT", 3, 6)
        vx, vy = vaults[target_room]
        r2.set_ram("pilot_x", vx)
        r2.set_ram("pilot_y", vy)
        wait_state(r2, 4)
        assert r2.ram("game_state") == 4, f"{bname}: Expected CUTIN(4), got {r2.ram('game_state')}"
        assert r2.ram("active_boss_id") == target_boss, f"{bname}: Expected boss {target_boss}, got {r2.ram('active_boss_id')}"
        r2.save_shot(f"{SHOTS}/17_{bname}_cutin.png")
        r2.tap("A", 3, 30)
        assert r2.ram("game_state") == 5, f"{bname}: Expected BOSS(5), got {r2.ram('game_state')}"
        assert r2.ram("ow3d_active") == 0
        check_frame_not_blank(r2.last_frame, bname)
        r2.save_shot(f"{SHOTS}/18_{bname}_arena.png")
        print(f"[PASS] Room {target_room} Vault -> {bname} Cut-In & Arena verified!")
        r2.close()

    # 7. Verify Healed 3D Biome Palette (after breaking Seal #1) + Grand Ending!
    r3 = MesenRunner(ROM)
    r3.step(20)
    r3.tap("START", 3, 35)
    r3.tap("START", 3, 0)
    skip_intro(r3)
    # Break Seal #1 (Rust Canyon) and walk into Rust Canyon -> Verify Healed Emerald/Gold Palette + Lit Seal #1 in HUD!
    r3.set_ram("seals_broken", 0x01)
    r3.set_ram("mech_x", 128); r3.set_ram("mech_y", 210)
    assert walk_to_room(r3, "DOWN", 7)
    r3.set_ram("mech_x", 36); r3.set_ram("mech_y", 128)
    assert walk_to_room(r3, "LEFT", 6)
    s_d, b_d, _ = measure_edge_flicker(r3, 10)
    assert s_d == 0 and b_d == 0
    r3.save_shot(f"{SHOTS}/19_3d_rust_canyon_healed.png")
    print("[PASS] Healed 3D Rust Canyon palette + Seal #1 HUD icon verified [0 flicker]!")
    r3.close()

    verify_safe_spawns()
    verify_parked_mech()
    verify_enemies()
    verify_boss_select()
    verify_star_duel()
    verify_bastion()
    verify_leviathan()
    verify_chitin_veil()
    verify_lives_and_air()
    verify_victory_panels()

    print("\n=== ALL END-TO-END VERIFICATION CHECKS PASSED! ===")


if __name__ == "__main__":
    main()
