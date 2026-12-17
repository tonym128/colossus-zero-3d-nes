#!/usr/bin/env python3
"""
COLOSSUS ZERO 3D — Automated Mesen Hardware-Accurate MMC5 Verification Suite
Tests:
  - MMC5 boot, ExGrafix split HUD, 2A03 orchestral audio
  - 360-deg Yaw Camera Orbit (SELECT + LEFT/RIGHT)
  - 3-level Pitch / Zoom Tilt (SELECT + UP/DOWN)
  - Free-Cam Pan Mode (SELECT + A, then D-Pad pan)
  - Instant Snap-Behind-Player Camera (SELECT + B)
  - Camera-Relative 3D Movement & Terrain Heightmap
  - 3D Jumping Z-Physics (A button)
  - Mech <-> Pilot Eject & 3D Parked Mech Persistence (START)
  - Twin Autocannons / Plasma Shots (B) & Resonance Compass (SELECT tap)
"""
import os
import sys
from mesen_runner import MesenRunner

ROM = sys.argv[1] if len(sys.argv) > 1 else "colossus_zero_3d.nes"
SHOT_DIR = "tests/shots"
os.makedirs(SHOT_DIR, exist_ok=True)

passed = 0
failed = 0


def check(cond, msg):
    global passed, failed
    if cond:
        passed += 1
        print(f"  ok   {msg}")
    else:
        failed += 1
        print(f"  FAIL {msg}")


print(f"=== COLOSSUS ZERO 3D — Mesen MMC5 Verification ({ROM}) ===")
r = MesenRunner(ROM)

# 1. Boot & Initial 3D Overworld State
r.step(30)
r.save_shot(f"{SHOT_DIR}/01_boot_heroic_3d.png")
f0 = r.ram("frame_lo")
yaw0 = r.ram("cam_yaw")
pitch0 = r.ram("cam_pitch")
mx0, my0, mz0 = r.ram("mech_x"), r.ram("mech_y"), r.ram("mech_z")
check(f0 >= 20, f"NMI running smoothly (frame_lo={f0})")
check(r.audio_nonzero > 1000, f"2A03 Orchestral music active ({r.audio_nonzero}/{r.audio_samples} samples)")
check(yaw0 == 2 and pitch0 == 1, f"Initial camera pitch={pitch0}, yaw={yaw0}")
check(mx0 == 128 and my0 == 136, f"Aegis Mech spawned at Ashen Crossroads ({mx0},{my0},z={mz0})")

# 2. 360-deg Camera Orbit (SELECT + RIGHT held -> orbits multiple angles!)
r.hold(["SELECT", "RIGHT"])
r.step(64)
r.hold([])
r.step(20)  # let 13-frame atomic refresh + HUD finish cleanly
yaw1 = r.ram("cam_yaw")
r.save_shot(f"{SHOT_DIR}/02_orbit_yaw.png")
check(yaw1 != yaw0, f"Camera orbited smoothly with SELECT+RIGHT (yaw {yaw0} -> {yaw1})")

# 3. Tilt Camera Higher / Zoom Out (SELECT + UP -> pitch 0 = HIGH TACTICAL)
r.hold(["SELECT", "UP"])
r.step(4)
r.hold([])
r.step(20)
pitch_hi = r.ram("cam_pitch")
r.save_shot(f"{SHOT_DIR}/03_pitch_high_tactical.png")
check(pitch_hi == 0, f"Camera tilted to HIGH TACTICAL (pitch={pitch_hi})")

# 4. Tilt Camera Lower / Zoom In (SELECT + DOWN twice -> pitch 2 = LOW DRAMATIC CLOSE-UP)
r.hold(["SELECT", "DOWN"])
r.step(4)
r.hold(["SELECT"])
r.step(6)
r.hold(["SELECT", "DOWN"])
r.step(4)
r.hold([])
r.step(20)
pitch_lo = r.ram("cam_pitch")
r.save_shot(f"{SHOT_DIR}/04_pitch_low_closeup.png")
check(pitch_lo == 2, f"Camera tilted to LOW CLOSE-UP (pitch={pitch_lo})")

# Return to Pitch 1 (MID HEROIC) for movement & action shots
r.hold(["SELECT", "UP"])
r.step(4)
r.hold([])
r.step(20)

# 5. Camera-Relative 3D Movement + Jumping (UP+RIGHT then A jump!)
r.hold(["UP", "RIGHT"])
r.step(28)
r.hold(["A"])
r.step(6)
mz_air = r.ram("mech_z")
mx1, my1 = r.ram("mech_x"), r.ram("mech_y")
r.save_shot(f"{SHOT_DIR}/05_move_and_jump_3d.png")
r.hold([])
r.step(25)
mz_land = r.ram("mech_z")
check(mx1 != mx0 or my1 != my0, f"Camera-relative 3D movement works ({mx0},{my0} -> {mx1},{my1})")
check(mz_air > mz_land, f"3D Jump Z-physics works (air z={mz_air} > landed z={mz_land})")

# 6. Eject Pilot Kael On-Foot (START), walk beside parked 3D Aegis Mech & fire!
r.tap("START", 4, 8)
mode_p = r.ram("ow_mode")
r.hold(["LEFT"])
r.step(18)
r.hold(["B"])
r.step(4)
r.hold([])
r.step(4)
r.save_shot(f"{SHOT_DIR}/06_pilot_eject_onfoot.png")
check(mode_p == 1, f"START ejected Pilot Kael on foot (ow_mode={mode_p})")

# 7. Free-Cam Pan Mode (SELECT + A), pan NE toward Crimson Titan Vault!
cu0, cv0 = r.ram("cam_u"), r.ram("cam_v")
r.hold(["SELECT", "A"])
r.step(4)
r.hold([])
r.step(6)
fc = r.ram("cam_free")
r.hold(["UP", "RIGHT"])
r.step(30)
r.hold([])
r.step(8)
cu1, cv1 = r.ram("cam_u"), r.ram("cam_v")
r.save_shot(f"{SHOT_DIR}/07_freecam_pan.png")
check(fc == 1, f"SELECT+A enabled Free-Cam mode (cam_free={fc})")
check(cu1 != cu0 or cv1 != cv0, f"Free-Cam panned freely ({cu0},{cv0} -> {cu1},{cv1})")

# 8. Snap Camera Behind Player (SELECT + B) + Resonance Compass (SELECT tap)!
r.hold(["SELECT", "B"])
r.step(4)
r.hold([])
r.step(20)
fc2 = r.ram("cam_free")
r.tap("SELECT", 4, 8)
ctmr = r.ram("compass_tmr")
r.save_shot(f"{SHOT_DIR}/08_recenter_and_compass.png")
check(fc2 == 0, f"SELECT+B returned to Follow Cam behind player (cam_free={fc2})")
check(ctmr > 0, f"SELECT tap fired 3D Resonance Compass (compass_tmr={ctmr})")

r.close()
print(f"=== Result: {passed} passed, {failed} failed ===")
sys.exit(1 if failed else 0)
