Config = {}
Config.UseNUI = true
Config.PreviewSeconds = 120

-- Pack IDs must be usable inventory items. Rewards are items, including
-- "money" and weapon entries. Replace custom IDs to match your inventory.
Config.ComboPacks = {
    ['newbie_pack'] = {
        packLabel = '協會禮包',
        description = '飲水、糧食與採集工具，備齊你在荒野的第一份補給。',
        type = 'all',
        items = {
            { item = 'ptsd_ballon', label = 'P.T.S.D造型氣球', count = 1 },
            { item = 'applejuice', label = '蘋果汁', count = 3 },
            { item = 'water', label = '水', count = 5 },
            { item = 'roastpork', label = '烤山豬肉', count = 3 },
            { item = 'hotdog', label = '熱狗', count = 5 },
            { item = 'bread', label = '麵包', count = 5 },
            { item = 'WEAPON_FURY_PICKAXE_STONE', label = '石鎬', count = 1 },
            { item = 'WEAPON_BATTLEAXE', label = '戰鬥斧頭', count = 1 },
            { item = 'revive_shot', label = '強心針', count = 3 },
            { item = 'skill_reset_book', label = '技能重置書', count = 1 },
            { item = 'case_ride_key', label = '鑰匙｜坐騎召喚球', count = 1 },
        },
        notification = '新手補給已放入背包。',
        action = 'WORLD_HUMAN_CHEERING',
    },

    ['house_pack'] = {
        packLabel = '協會建築禮包',
        description = '從金屬地基到客廳家具，打造你的第一座基地。',
        type = 'all',
        items = {
            { item = 'model_stairs_metal', label = '金屬樓梯', count = 1 },
            { item = 'model_door_metal', label = '金屬門', count = 3 },
            { item = 'model_base_metal', label = '金屬地基', count = 7 },
            { item = 'model_doorway_metal', label = '金屬門框', count = 3 },
            { item = 'model_windowway_metal', label = '金屬窗框', count = 2 },
            { item = 'prop_box_wood01a', label = '木儲物箱', count = 1 },
            { item = 'model_wall_metal_roof', label = '金屬屋頂', count = 2 },
            { item = 'model_wall_metal_triangle', label = '金屬三角牆', count = 4 },
            { item = 'model_wall_metal_small', label = '小金屬牆', count = 5 },
            { item = 'model_wall_metal', label = '金屬牆', count = 12 },
            { item = 'model_ceiling_metal', label = '金屬天花板', count = 8 },
            { item = 'model_ceilingstairs_metal', label = '金屬樓梯天花板', count = 1 },
            { item = 'model_window_metal', label = '金屬窗', count = 2 },
            { item = 'gtarus_2024_cinemachair_two', label = '手工沙發（黑）', count = 1 },
            { item = 'codelock', label = '密碼器', count = 4 },
            { item = 'respawn_item', label = '復活碑', count = 1 },
            { item = 'gtarus_gamersofa', label = '電玩按鈕沙發', count = 1 },
            { item = 'gtarus_junebed2_new', label = '現代床（黑）', count = 1 },
            { item = 'pata_livingroom41', label = '交織之境地毯', count = 1 },
            { item = 'gtarus_newdrawer_june77', label = '木櫃（白）', count = 1 },
            { item = 'gtarus_2024_switch_two', label = '遊戲機架（白）', count = 1 },
            { item = 'gtarus_horrortv_june4', label = '老式電視機Ⅳ', count = 1 },
            { item = 'gtarus_2024_skateboard_two', label = 'SupxLV滑板（黑）', count = 1 },
        },
        notification = '建材與家具已放入背包。',
        action = 'WORLD_HUMAN_CHEERING',
    },

    ['love_pack_a'] = {
        packLabel = '情人節活動禮包（Ａ）',
        description = '生存點數與感染者甜心糖，獻給一起冒險的你。',
        type = 'all',
        items = {
            { item = 'money', label = '生存點數', count = 3000 },
            { item = 'attract_pill', label = '感染者甜心糖', count = 3 },
        },
        notification = '情人節禮物已放入背包。',
        action = 'WORLD_HUMAN_CHEERING',
    },

    ['love_pack_b'] = {
        packLabel = '情人節活動禮包（B）',
        description = '生存點數與幽靈薄荷糖，獻給一起冒險的你。',
        type = 'all',
        items = {
            { item = 'money', label = '生存點數', count = 3000 },
            { item = 'protect_pill', label = '幽靈薄荷糖', count = 3 },
        },
        notification = '情人節禮物已放入背包。',
        action = 'WORLD_HUMAN_CHEERING',
    },

    ['old_pack'] = {
        packLabel = '回歸大禮包',
        description = '歡迎回來！帶上稀有鑰匙、裝備與熱食，繼續冒險。',
        type = 'all',
        items = {
            { item = 'case_rare_key', label = '鑰匙｜品質：稀有', count = 1 },
            { item = 'WEAPON_NSBEAR', label = '黑豹', count = 1 },
            { item = 'pizza_ham', label = '豬肉披薩', count = 1 },
            { item = 'stewedp', label = '燉山豬肉', count = 1 },
            { item = 'stewedb', label = '燉牛肉', count = 1 },
            { item = 'sandwicc', label = '烤禽類三明治', count = 1 },
        },
        notification = '回歸補給已放入背包。',
        action = 'WORLD_HUMAN_CHEERING',
    },
}
