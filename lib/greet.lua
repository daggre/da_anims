-- Greetings: waves, hat tips, salutes. Tier 1 of the port (issue 10) — ZERO Lua functions.
--
-- Fifteen one-shot gestures, every one of them an upper-body layer you can throw while walking or
-- riding (`onMount = allow`, which `da_anims.gesture` supplies by default). Three folders under
-- `gesture`: wave, greet, salute.

local gesture = da_anims.gesture

local ARTHUR    = "ai_gestures@arthur@standing@speaker"
local ARTHUR_NH = "ai_gestures@arthur@standing@speaker@no_hat"
local SILENT    = "ai_gestures@gen_male@standing@silent"

local RIGHT_ARM = "headneckandrightarm_filter"
local LEFT_ARM  = "headneckandleftarm_filter"
local HEAD      = "headandneckonly_filter"

-- ===================== wave =====================

gesture("greet_subtle_left", "Subtle Wave Left", { wave = "z" }, {
    dict = ARTHUR, anim = "greet_bored_l_001", await = 600, taskFilter = LEFT_ARM })

gesture("greet_subtle_right", "Subtle Wave Right", { wave = "x" }, {
    dict = ARTHUR, anim = "greet_bored_r_001", await = 600, taskFilter = RIGHT_ARM })

gesture("greet_cocky_left", "Wave Low Left", { wave = "a" }, {
    dict = ARTHUR, anim = "greet_cocky_l_003", await = 800, taskFilter = LEFT_ARM })

gesture("greet_cocky_right", "Wave Low Right", { wave = "d" }, {
    dict = ARTHUR, anim = "greet_cocky_r_003", await = 800, taskFilter = RIGHT_ARM })

gesture("wave_left", "Wave Left", { wave = "q" }, {
    dict = ARTHUR, anim = "greet_happy_l_001", await = 800, taskFilter = LEFT_ARM })

gesture("wave_right", "Wave Right", { wave = "e" }, {
    dict = ARTHUR, anim = "greet_happy_r_001", await = 800, taskFilter = RIGHT_ARM })

-- The no_hat variant of the hat tip: hand comes up, but there's nothing to touch, so it reads as a
-- nod with a wave.
gesture("nod_wave_right", "Nod And Wave", { wave = "w" }, {
    dict = ARTHUR_NH, anim = "greet_hat_tip_r_001", await = 1000, taskFilter = RIGHT_ARM })

-- ===================== greet =====================

gesture("ack_chin_up", "Chin Up", { greet = "q" }, {
    dict = SILENT, anim = "aknwoledge_tough_chin_up_f_001", await = 400,
    blendIn = 0.8, taskFilter = HEAD })

gesture("hat_tip_slow", "Tip Hat", { greet = "t" }, {
    dict = ARTHUR, anim = "greet_hat_tip_r_001", await = 1700, taskFilter = RIGHT_ARM })

-- Same anim and the same 1700ms as hat_tip_slow. Upstream shipped both under separate keys and they
-- are, today, indistinguishable — kept at parity rather than quietly deleted.
gesture("hat_tip_quick", "Tip Hat Casual", { greet = "r" }, {
    dict = ARTHUR, anim = "greet_hat_tip_r_001", await = 1700, taskFilter = RIGHT_ARM })

-- The one gesture on plain UpperBody rather than MoveHigh: head and neck only, 200ms — a nod so
-- small it doesn't need the spine mask.
gesture("greet_subtle_nod", "Nod Once", { greet = "g" }, {
    dict = ARTHUR_NH, anim = "greet_hat_tip_l_004", await = 200,
    flag = Flag.UpperBody, taskFilter = HEAD })

-- ===================== salute =====================

gesture("salute_point", "Salute Point", { salute = "e" }, {
    dict = SILENT, anim = "silent_casual_salute_r_001", await = 1000, taskFilter = RIGHT_ARM })

gesture("salute_brim", "Salute Hat Brim", { salute = "b" }, {
    dict = SILENT, anim = "silent_casual_salute_r_002", await = 1000, taskFilter = RIGHT_ARM })

gesture("salute_look_down", "Salute Casual", { salute = "q" }, {
    dict = SILENT, anim = "silent_casual_salute_r_003", await = 1000, taskFilter = RIGHT_ARM })

gesture("salute_hat_touch", "Salute Touch", { salute = "t" }, {
    dict = SILENT, anim = "silent_neutral_hat_tip_r_004", await = 1300, taskFilter = RIGHT_ARM })
