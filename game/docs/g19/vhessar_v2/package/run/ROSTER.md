# Roster (M3). Builders: opus (deviation from the Sonnet default: the visual bar is the gate and a 2nd rejection is costly). Max 2 building at once.
| id | units | MAX_TOKENS | MAX_TOOL_CALLS | order |
|---|---|---|---|---|
| b1-beasts-a | mushhushshu, ugallu, anzu | 700k | 180 | wave 1 |
| b2-machines | throne_sled, sentinel_obelisk, strider | 700k | 180 | wave 1 |
| b3-beasts-b | bashmu, ummu | 550k | 140 | wave 2 |
| b4-armour | hierarch, exalted, bulwark | 700k | 180 | wave 2 |
| b5-robes | planter, mender, thorn_warden, oracle_speaker | 800k | 210 | wave 3 |
| b6-harness | spinecaster, thrall, levy, saboteur | 800k | 210 | wave 3 |

# Roster (M8 sprite stage + Ziggurat r2). Max 2 building at once. Caps per agent.
| id | units / job | MAX_TOKENS | MAX_TOOL_CALLS | state |
|---|---|---|---|---|
| s10 | sprites: ai_ravager (done*), ai_stalker (done*), trooper handed off | 420k | 90 | recycled 10:15, real 310,302 tok / 50 calls |
| s10b | sprites: stalker + ravager residue (done*), trooper handed off | 420k | 90 | recycled ~11:25, real 277,989 tok / 70 calls (self-est 140k) |
| s10c | sprites: ai_trooper (verify PASS 13:08; pauldron ruling seq 427) | 420k | 90 | done 13:10 (resumed segment 275,473 tok / 6 calls) |
| r8d | review: ai_trooper ACCEPT w/ notes | 420k | 90 | done 13:28, real 207,038 tok / 30 calls |
| s11 | sprites: viper_tactician (done), marksman+heavy handed off | 420k | 90 | recycled 09:22, real 260,283 tok / 52 calls |
| s11b | sprites: viper_marksman (done*), heavy handed off | 420k | 90 | recycled 10:50, real 291,176 tok / 57 calls |
| s11c | sprites: viper_heavy (built, glaive open) | 420k | 90 | recycled ~11:35, real 261,405 tok / 34 calls |
| s11d | sprites: viper_heavy (done*), tactician probed | 420k | 90 | done 11:55, real 202,214 tok / 40 calls |
| s11f | fix: viper_heavy glaive level + viper_tactician geometry hits | 420k | 90 | done ~15:00 (both verify PASS); harness usage unavailable |
| r8c | review: viper_heavy REJECT (upright glaive, back views) | 420k | 90 | done 12:06, real 189,711 tok / 26 calls |
| s11e | sprites: viper_marksman upright rifle + seq-340 hits (grid scratch/s11c_m1.txt) | 420k | 90 | queued |
| r8a | review: ai_ravager REJECT (horn-read spurs); stalker handed off | 420k | 90 | done, real 225,693 tok / 41 calls |
| r8b | review: ai_stalker ACCEPT w/ notes (horn check pending head tag) | 420k | 90 | done 11:52 |
| s10d | fix: ai_ravager spurs (seq 383) + inert head tags ravager/stalker, rebuild ravager, re-sweep both | 420k | 90 | spur fix on disk, not rendered; done 13:24 (resumed segment 266,130 tok / 5 calls) |
| s10e | ai_ravager rebuilt (verify PASS 13:41); chain s10e_chain.sh left running | 420k | 90 | done 13:47, real 176,953 tok / 34 calls |
| z1 | Ushumgal War-Titan r2 concept (ZIGGURAT_R2_BRIEF.md) | 420k | 90 | done ~11:00, real 397,004 tok / 59 calls (self-est 300k) |

| r8a/r8b | independent review of the 8 approved units | 300k | 70 | after s10/s11/s12 |
| z2 | Ushumgal r3 concept (riders, belly bay kept, bigger, beefier legs) | 420k | 90 | sheet done; stopped 14:05, real 317,470 tok / 40 calls |
| z3 | Ushumgal r3b fix pass | 420k | 90 | done 14:33, real 228,195 tok / 37 calls; riders still hidden by hood (owner decision) |
| s10f | ai_ravager spur fix + rebuild + doc; ai_stalker horn sweep + doc | 420k | 90 | done 15:06 (both verify PASS); harness usage unavailable |

| z4 | Ushumgal r3c: hood folds at rest (ZQ7) + r3b residue (ZIGGURAT_R3C_BRIEF.md) | 420k | 90 | running (23:18) |
| s11e | viper_marksman: upright rifle fixed, verify PASS; residue to s11g | 420k | 90 | done ~23:58, real 215,626 tok / 42 calls |
| r8e | re-review ai_ravager ACCEPT (F1 closed) + ai_stalker ACCEPT confirmed | 420k | 90 | done 23:23, real 180,287 tok / 29 calls |
| r8f | viper_heavy ACCEPT; viper_tactician REJECT (tail upright f0), coverage partial | 420k | 90 | done 23:32, real 197,316 tok / 21 calls |


| s12b | sprites: viper_breacher | 420k | 90 | queued |
| z4 | Ushumgal r3c (hood fold) | 420k | 90 | done 00:05, real 225,360 tok / 33 calls |
| s13 | ai_ziggurat residue fixed (strut, Heavy rider, legs 0) + doc draft; full build chain left running | 420k | 90 | done 00:40, real 187,567 tok / 40 calls |
| s11g | viper_tactician tail by pitch (VL.tail_carry add-only) + new upright check; pipeline queued in s11g_chain.sh | 420k | 90 | done 02:24, real 215,281 tok / 49 calls; marksman residue NOT started |
| orch chain | orch_zig_resume.sh: 14 sets built; verify FAIL 4 (clipped cells) | - | - | done 04:17 |

| s12 | viper_shade verify PASS 201; FX grapple line facing 5 for review | 420k | 90 | done, real 206,557 tok / 36 calls |




| s11h | viper_marksman fixes; pipeline left running in s11h_chain3.sh | 420k | 90 | done 04:50, real 198,764 tok / 48 calls |
| r8g | review viper_shade REJECT (grapple launcher + line upright, facings 5-6) | 420k | 90 | done 04:50, real 181,137 tok / 42 calls |


| s13b | ai_ziggurat clip fix: verify PASS 333, eye 0 | 420k | 90 | done 05:45, real 157,694 tok / 38 calls |

| r8h | review: ai_ziggurat ACCEPT w/ notes | 420k | 90 | done 06:10, real 163,797 tok / 26 calls |
| s12b | viper_breacher verify PASS 179; geometry 0 horn/upright/strut | 420k | 90 | done ~05:55, real 219,598 tok / 44 calls |

| r8i | review: viper_breacher ACCEPT w/ notes (sweep re-run pending) | 420k | 90 | done 06:10, real 159,162 tok / 30 calls; sweep re-run identical |
| s12c | viper_shade grapple fix: verify PASS 201, line/launcher >=35 deg all facings | 420k | 90 | done ~06:25, real 238,109 tok / 46 calls |
| s11j | viper_marksman finish (blade_strike 2-3, pipeline, crops, doc) | 420k | 90 | running (06:26) |
| r8j | re-review viper_shade ACCEPT (F1 closed) | 420k | 90 | done 06:50, real 158,120 tok / 45 calls |
| s11i | viper_heavy + viper_tactician new-check fixes (both verify PASS) | 420k | 90 | done 07:05, real 169,332 tok / 47 calls |
| r8k | viper_heavy rr2 ACCEPT w/ notes | 420k | 90 | done 07:16, real 146,871 tok / 29 calls |
| r8l | viper_tactician ACCEPT w/ notes (F1 closed) | 420k | 90 | done 07:13, real 153,749 tok / 28 calls |
| s11j | viper_marksman finished (reverse-grip blade), verify PASS | 420k | 90 | done 07:08, real 166,324 tok / 31 calls |

| r8m | review viper_marksman REJECT (cloak_crouch stock strut) | 420k | 90 | done ~07:30, real 167,534 tok / 26 calls |

| s11k | viper_marksman cloak_crouch fix (rifle along body), verify PASS | 420k | 90 | done ~07:45, real 230,301 tok / 46 calls |
| r8n | viper_marksman rr2 ACCEPT (F1 closed) | 420k | 90 | done ~07:55 |
