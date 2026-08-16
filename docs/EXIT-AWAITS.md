# Exit awaits converted to `await = "auto"`

Every one of these was a **ported da_xanims `duration`**. In the old engine that number was the
anim's play duration *and* the queue wait, with a monitor loop re-tasking the anim when it stopped.
In da_anims `await` is a hard cutoff: when it elapses the run finishes and `stopLayers` blends the
row out mid-motion. So these exits played a fraction of their animation and snapped.

They now measure themselves (`GetAnimDuration`) and hand control back **250ms before** the natural
end — the blend eases you into player control instead of pinning you through the tail of a stand-up.

**Was** = the old `await`. **Anim** = the measured length. **Played** = how much you actually saw.
**Now** = anim − 250ms.

Worst first — spot-check from the top.

> ⚠️ **Rows marked ⚠️ measure over 8 seconds.** For an *exit* that almost certainly means the row the
> audit measured is a **loop** (an idle base), not a stand-up — a loop has no natural end, so the
> length is one cycle and meaningless. The engine skips looping rows when resolving `auto` and falls
> back to the first non-looping row, so these will not advance at `anim − 250`. **They are the ones
> most worth eyeballing**, because the underlying state may simply be misconfigured.

| Scenario | Was | Anim | Played | Now | Exit anim | |
|---|---:|---:|---:|---:|---|---|
| `eagle_perch` | 100 | 13167 | **0%** | 12917 | `base` | ⚠️ |
| `injured_right_arm` | 100 | 14867 | **0%** | 14617 | `idle` | ⚠️ |
| `injured_right_leg` | 100 | 13200 | **0%** | 12950 | `idle` | ⚠️ |
| `injured_right_leg_walk` | 100 | 13200 | **0%** | 12950 | `idle` | ⚠️ |
| `lean_on_leg_up` | 50 | 20000 | **0%** | 19750 | `base` | ⚠️ |
| `chicken_flap` | 50 | 2567 | **1%** | 2317 | `stop_r` |  |
| `injured_left_arm` | 100 | 9267 | **1%** | 9017 | `idle` | ⚠️ |
| `injured_left_leg` | 100 | 6467 | **1%** | 6217 | `idle` |  |
| `injured_left_leg_walk` | 100 | 6467 | **1%** | 6217 | `idle` |  |
| `wolf_mark_territory` | 300 | 17400 | **1%** | 17150 | `exit_left` | ⚠️ |
| `bartender_lean_newspaper` | 100 | 4000 | **2%** | 3750 | `base` |  |
| `hand_on_revolver` | 500 | 20000 | **2%** | 19750 | `base` | ⚠️ |
| `lean_wall_male_b` | 200 | 5200 | **3%** | 4950 | `exit_frontleft` |  |
| `point` | 100 | 2300 | **4%** | 2050 | `point_fwd` |  |
| `chicken_rest` | 200 | 2967 | **6%** | 2717 | `exit` |  |
| `chicken_sleep` | 200 | 2967 | **6%** | 2717 | `exit` |  |
| `lean_wall_male_d` | 300 | 3667 | **8%** | 3417 | `exit_front` |  |
| `pistol_aim` | 1000 | 1067 | **9%** | 817 | `base_exit` |  |
| `pistol_aim_sweep` | 1000 | 1067 | **9%** | 817 | `base_exit` |  |
| `pistol_base` | 1000 | 1067 | **9%** | 817 | `base_exit` |  |
| `pistol_base_sweep` | 1000 | 1067 | **9%** | 817 | `base_exit` |  |
| `revolver_aim` | 1000 | 1067 | **9%** | 817 | `base_exit` |  |
| `revolver_aim_sweep` | 1000 | 1067 | **9%** | 817 | `base_exit` |  |
| `revolver_base` | 1000 | 1067 | **9%** | 817 | `base_exit` |  |
| `revolver_base_sweep` | 1000 | 1067 | **9%** | 817 | `base_exit` |  |
| `world_human_wash_kneel_river_femaleb` | 500 | 5100 | **9%** | 4850 | `exit_back` |  |
| `longarm_female_aim` | 1000 | 1000 | **10%** | 750 | `base_exit` |  |
| `longarm_female_aim_sweep` | 1000 | 1000 | **10%** | 750 | `base_exit` |  |
| `longarm_female_base` | 1000 | 1000 | **10%** | 750 | `base_exit` |  |
| `longarm_female_base_sweep` | 1000 | 1000 | **10%** | 750 | `base_exit` |  |
| `longarm_female_flipped` | 1000 | 1000 | **10%** | 750 | `base_exit` |  |
| `longarm_female_flipped_sweep` | 1000 | 1000 | **10%** | 750 | `base_exit` |  |
| `longarm_male_aim` | 1000 | 1000 | **10%** | 750 | `base_exit` |  |
| `longarm_male_aim_sweep` | 1000 | 1000 | **10%** | 750 | `base_exit` |  |
| `longarm_male_base` | 1000 | 1000 | **10%** | 750 | `base_exit` |  |
| `longarm_male_base_sweep` | 1000 | 1000 | **10%** | 750 | `base_exit` |  |
| `longarm_male_flipped` | 1000 | 1000 | **10%** | 750 | `base_exit` |  |
| `longarm_male_flipped_sweep` | 1000 | 1000 | **10%** | 750 | `base_exit` |  |
| `coyote_howl` | 200 | 1633 | **12%** | 1383 | `exit` |  |
| `world_human_wash_kneel_river_maleb` | 600 | 3733 | **16%** | 3483 | `exit_back` |  |
| `chicken_drink` | 200 | 1133 | **17%** | 883 | `exit` |  |
| `chicken_eat` | 200 | 1133 | **17%** | 883 | `exit` |  |
| `generic_standing` | 400 | 2200 | **18%** | 1950 | `exit_front` |  |
| `barcustomer_sober_male_b_female` | 1100 | 5533 | **19%** | 5283 | `exit_front` |  |
| `hands_on_gunbelt` | 500 | 2533 | **19%** | 2283 | `exit_front` |  |
| `stand_crossarms_relaxed` | 600 | 3067 | **19%** | 2817 | `exit_front` |  |
| `inspect_tracks` | 700 | 3300 | **21%** | 3050 | `ig2_inspect_idletostand_charles` |  |
| `lean_wall_male_c` | 800 | 3767 | **21%** | 3517 | `exit_front` |  |
| `dog_eat_ground` | 1000 | 4367 | **22%** | 4117 | `exit` |  |
| `wait_impatient_wrist_front` | 900 | 3767 | **23%** | 3517 | `exit_front` |  |
| `banjo` | 600 | 2433 | **24%** | 2183 | `exit_front` |  |
| `banjo_stand` | 600 | 2433 | **24%** | 2183 | `exit_front` |  |
| `lean_post_male_a` | 800 | 3200 | **25%** | 2950 | `exit_front` |  |
| `dance_awkward` | 600 | 2300 | **26%** | 2050 | `outro` |  |
| `lean_post_right_male_a` | 800 | 3033 | **26%** | 2783 | `exit_front` |  |
| `warm_by_fire` | 700 | 2600 | **26%** | 2350 | `exit_front` |  |
| `guitar` | 600 | 2167 | **27%** | 1917 | `exit_front` |  |
| `guitar_stand` | 600 | 2167 | **27%** | 1917 | `exit_front` |  |
| `bar_service` | 1100 | 3800 | **28%** | 3550 | `exit_front` |  |
| `bar_waiting` | 1100 | 3800 | **28%** | 3550 | `exit_front` |  |
| `stand_crossarms_sass` | 1200 | 4200 | **28%** | 3950 | `exit_front` |  |
| `wait_impatient_sass` | 800 | 2833 | **28%** | 2583 | `exit_front` |  |
| `handsup` | 800 | 2667 | **29%** | 2417 | `outro` |  |
| `handsup_high` | 800 | 2667 | **29%** | 2417 | `outro` |  |
| `handsup_relax` | 800 | 2667 | **29%** | 2417 | `outro` |  |
| `stand_crossarms` | 900 | 3067 | **29%** | 2817 | `exit_front` |  |
| `lean_post_right_female_a` | 1000 | 3333 | **30%** | 3083 | `exit_front` |  |
| `lean_post_male_b` | 1000 | 3100 | **32%** | 2850 | `exit_front` |  |
| `stand_hand_hip` | 1000 | 3100 | **32%** | 2850 | `exit_front` |  |
| `wait_impatient_swing_arms` | 1000 | 3000 | **33%** | 2750 | `exit_front` |  |
| `coyote_eating_ground` | 1500 | 4367 | **34%** | 4117 | `exit_front` |  |
| `drink_canteen` | 950 | 2733 | **34%** | 2483 | `holster` |  |
| `sit_read_legs_right` | 2500 | 7233 | **34%** | 6983 | `exit_front` |  |
| `lean_counter_browse` | 1500 | 4200 | **35%** | 3950 | `exit_front` |  |
| `stand_badass` | 900 | 2533 | **35%** | 2283 | `exit_front` |  |
| `dance_confident` | 1000 | 2667 | **37%** | 2417 | `outro` |  |
| `lean_post_right_male_b` | 1000 | 2633 | **37%** | 2383 | `exit_front` |  |
| `barcustomer_sober_arthur` | 1800 | 4567 | **39%** | 4317 | `exit_front` |  |
| `coyote_howl_sitting` | 500 | 1267 | **39%** | 1017 | `exit` |  |
| `dance_wild_2` | 1000 | 2533 | **39%** | 2283 | `outro` |  |
| `wolf_howling_sitting` | 500 | 1267 | **39%** | 1017 | `exit` |  |
| `fill_canteen` | 1250 | 1100 | **40%** | 850 | `holster` |  |
| `horse_duckleft` | 800 | 2000 | **40%** | 1750 | `outro` |  |
| `horse_duckright` | 800 | 2000 | **40%** | 1750 | `outro` |  |
| `lean_post_female_a` | 1000 | 2500 | **40%** | 2250 | `exit_front` |  |
| `wolf_sniffing_ground` | 800 | 1967 | **40%** | 1717 | `exit` |  |
| `lean_wall_female_a` | 2200 | 5300 | **41%** | 5050 | `exit_front` |  |
| `dance_wild` | 1000 | 2300 | **43%** | 2050 | `outro` |  |
| `bartender_cleaning_table_female` | 2100 | 4567 | **45%** | 4317 | `exit_front` |  |
| `fill_canteen` | 1250 | 2700 | **46%** | 2450 | `exit_front` |  |
| `lean_railing_male_d` | 1700 | 3667 | **46%** | 3417 | `exit_front` |  |
| `shy_hold_wrist` | 1000 | 2167 | **46%** | 1917 | `exit_front` |  |
| `sit_read_legs_crossed` | 2500 | 5367 | **46%** | 5117 | `exit_front` |  |
| `dog_sitting` | 600 | 1267 | **47%** | 1017 | `exit` |  |
| `eat_generic` | 1500 | 3167 | **47%** | 2917 | `quick_right_hand` |  |
| `eat_rotten` | 1500 | 3167 | **47%** | 2917 | `quick_right_hand` |  |
| `lean_railing_female_a` | 1500 | 3167 | **47%** | 2917 | `exit_front` |  |
| `oilfield_hammer_nail` | 3100 | 6500 | **47%** | 6250 | `exit_front` |  |
| `dance_drunk` | 1000 | 2067 | **48%** | 1817 | `outro` |  |
| `longarm_crouch_track` | 1200 | 2500 | **48%** | 2250 | `exit_front` |  |
| `squat_drink` | 1600 | 3333 | **48%** | 3083 | `exit_front` |  |
| `lean_railing_male_a` | 2300 | 4633 | **49%** | 4383 | `exit_front` |  |
| `smoke_cigar_fem` | 3800 | 3633 | **49%** | 3383 | `outro` |  |
| `smoke_cigar_masc` | 3800 | 3633 | **49%** | 3383 | `outro` |  |
| `smoke_fem_a` | 4300 | 8667 | **49%** | 8417 | `exit_back` | ⚠️ |
| `smoke_fem_b` | 4300 | 8667 | **49%** | 8417 | `exit_back` | ⚠️ |
| `smoke_fem_c` | 4300 | 8667 | **49%** | 8417 | `exit_back` | ⚠️ |
| `smoke_masc_a` | 4300 | 8667 | **49%** | 8417 | `exit_back` | ⚠️ |
| `smoke_masc_b` | 4300 | 8667 | **49%** | 8417 | `exit_back` | ⚠️ |
| `smoke_masc_c` | 4300 | 8667 | **49%** | 8417 | `exit_back` | ⚠️ |
| `smoke_masc_d` | 4300 | 8667 | **49%** | 8417 | `exit_back` | ⚠️ |
| `dance_carefree` | 1000 | 2000 | **50%** | 1750 | `outro` |  |
| `bartender_cleaning_table_male` | 2100 | 4067 | **51%** | 3817 | `exit_front` |  |
| `dog_drinking` | 2200 | 4267 | **51%** | 4017 | `exit` |  |
| `wait_hands_on_hips` | 1500 | 2933 | **51%** | 2683 | `exit_front` |  |
| `lean_smoke_a` | 8000 | 15067 | **53%** | 14817 | `smoking_a_trans_a` | ⚠️ |
| `lean_railing_female_b` | 2700 | 4967 | **54%** | 4717 | `exit_left` |  |
| `stand_hands_at_back` | 1900 | 3433 | **55%** | 3183 | `exit_front` |  |
| `WorldHumanClipboard` | 2600 | 4633 | **56%** | 4383 | `exit_front` |  |
| `lean_barrel_newspaper` | 2500 | 4433 | **56%** | 4183 | `exit_front` |  |
| `lean_wall_female_b` | 2400 | 4233 | **56%** | 3983 | `exit_front` |  |
| `world_human_sit_ground_legoutkneeup` | 4000 | 6933 | **57%** | 6683 | `exit_front` |  |
| `sit_right_leg_under` | 3500 | 6000 | **58%** | 5750 | `exit_front` |  |
| `smoke_pipe` | 6000 | 10067 | **59%** | 9817 | `pipe_trans_nopipe` | ⚠️ |
| `smoke_pipe_e` | 6000 | 10067 | **59%** | 9817 | `pipe_trans_nopipe` | ⚠️ |
| `smoke_pipe_h` | 6000 | 10067 | **59%** | 9817 | `pipe_trans_nopipe` | ⚠️ |
| `throw_rock` | 1400 | 2333 | **60%** | 2083 | `exit` |  |
| `smoke_cigar_fem` | 3800 | 6167 | **61%** | 5917 | `action_alt2` |  |
| `smoke_cigar_masc` | 3800 | 6167 | **61%** | 5917 | `action_alt2` |  |
| `world_camp_fire_tend_sit_add_logs` | 3500 | 5733 | **61%** | 5483 | `exit_back` |  |
| `sit_read_news` | 4500 | 7067 | **63%** | 6817 | `exit_front` |  |
| `warm_by_fire_f` | 4000 | 6267 | **63%** | 6017 | `exit_front` |  |
| `dance_formal` | 1900 | 2967 | **64%** | 2717 | `outro` |  |
| `medical_bandage` | 3800 | 5800 | **65%** | 5550 | `exit_front` |  |
| `sit_crate_clean_boots` | 5500 | 8400 | **65%** | 8150 | `exit_front` | ⚠️ |
| `sit_exhausted` | 5300 | 8033 | **65%** | 7783 | `exit_front` | ⚠️ |
| `sit_left_leg_under` | 3500 | 5333 | **65%** | 5083 | `exit_front` |  |
| `banjo_sit` | 4600 | 4433 | **67%** | 4183 | `exit_front` |  |
| `lean_railing_male_c` | 1800 | 2667 | **67%** | 2417 | `exit_front` |  |
| `sit_legs_bent_front` | 3800 | 5667 | **67%** | 5417 | `exit_front` |  |
| `eat_generic_can` | 2700 | 3967 | **68%** | 3717 | `right_hand` |  |
| `lean_wall_check_pistol` | 4200 | 6133 | **68%** | 5883 | `exit_front` |  |
| `lean_wall_whittle` | 4300 | 6167 | **69%** | 5917 | `exit_front` |  |
| `world_camp_fire_tend_sit_poke_fire` | 5000 | 7200 | **69%** | 6950 | `exit_back` |  |
| `kneel_attend_injured` | 3800 | 5367 | **70%** | 5117 | `exit_native_female` |  |
| `lean_railing_male_b` | 4200 | 6000 | **70%** | 5750 | `exit_front` |  |
| `goldpan_kneeling` | 4300 | 4433 | **74%** | 4183 | `exit_front` |  |
| `guitar_sit` | 3800 | 5033 | **75%** | 4783 | `exit_front` |  |
| `lean_table_sharpen_knife` | 5200 | 6900 | **75%** | 6650 | `exit_front` |  |
| `injured_leg_sit` | 3800 | 5000 | **76%** | 4750 | `exit_front` |  |
| `write_notebook` | 4200 | 5500 | **76%** | 5250 | `exit_front` |  |
| `bartender_cleaning_glass_female` | 4700 | 6100 | **77%** | 5850 | `exit_front` |  |
| `dance_old` | 3000 | 3867 | **77%** | 3617 | `outro` |  |
| `lean_wall_male_a` | 3000 | 3867 | **77%** | 3617 | `exit_front` |  |
| `hands_on_head` | 1700 | 2133 | **79%** | 1883 | `hands_up_2_idle` |  |
| `hands_on_head_kneel` | 1700 | 2133 | **79%** | 1883 | `hands_up_2_idle` |  |
| `bartender_cleaning_glass_male` | 4700 | 5833 | **80%** | 5583 | `exit_front` |  |
| `world_human_sit_ground_crisscross` | 4000 | 5000 | **80%** | 4750 | `exit_front` |  |
| `world_human_sit_ground_figurefour` | 4000 | 5000 | **80%** | 4750 | `exit_front` |  |
| `injured_writhe` | 8000 | 9867 | **81%** | 9617 | `exit_right` | ⚠️ |
| `eat_generic_stew` | 6000 | 6867 | **87%** | 6617 | `eat_finish_discard` |  |
| `sit_legs_straight` | 3800 | 4333 | **87%** | 4083 | `exit_front` |  |
| `hands_tied_kneel` | 11000 | 12433 | **88%** | 12183 | `gped_host_knl_pst` | ⚠️ |
| `banjo_sit` | 4600 | 5033 | **91%** | 4783 | `exit_front` |  |
| `sit_hopeless` | 8000 | 8700 | **91%** | 8450 | `exit` | ⚠️ |
| `hands_tied_sit` | 12000 | 12567 | **95%** | 12317 | `gped_host_sit_pst` | ⚠️ |
| `sit_angry` | 6000 | 6200 | **96%** | 5950 | `exit` |  |

## Not converted

- **`_test_*` fixtures** keep their deliberately short awaits — scaffolding, not content.
- **Idle states** park: an idle's `await` never ends the state, so it truncates nothing.
- **Looping rows** have no natural end to be cut short of.
- **Enter/fidget handoffs**: the next state's rows replace the body, so an early cut is a handoff, not
  a truncation. `banjo_sit`'s enter is cut at 80% on purpose (issue 12). `/anims audit --all` lists
  these; judge them one at a time.

## Re-check in game

```
/anims audit              # exits that still truncate — should now be empty
/anims len <scenarioId>   # every row of one scenario against its await
```
