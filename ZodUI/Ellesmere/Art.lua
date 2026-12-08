-- Written by tools/suite.py. w, h: the picture, in its texture's pixels of W, H. gem: its left, top, width and height there.
local _, ns = ...
ns.ART = {
    ashen = {
        wing = { file = "SuiteAshenWing", w = 151, h = 254, W = 256, H = 256, gem = { 109, 95, 32, 64 }, top = 0.0018, bottom = 0.8852 },
        corner = { file = "SuiteAshenCorner", w = 128, h = 128, W = 128, H = 128, gem = { 17, 11, 16, 32 }, inset = 0.1329 },
        small = { file = "SuiteAshenSmall", w = 64, h = 64, W = 64, H = 64, gem = { 8, 5, 8, 16 }, inset = 0.1329 },
        crest = { file = "SuiteAshenCrest", w = 254, h = 104, W = 256, H = 128, gem = { 114, 48, 32, 64 } },
        cap = { file = "SuiteAshenCap", w = 126, h = 80, W = 128, H = 128, gem = { 96, 30, 32, 32 } },
        divider = { file = "SuiteAshenDivider", w = 254, h = 44, W = 256, H = 64, gem = { 120, 13, 16, 32 } },
        pendant = { file = "SuiteAshenPendant", w = 125, h = 126, W = 128, H = 128, gem = { 49, 19, 32, 64 } },
    },
    moonwell = {
        wing = { file = "SuiteMoonwellWing", w = 146, h = 254, W = 256, H = 256, gem = { 107, 111, 32, 64 }, top = 0.0137, bottom = 0.8769 },
        corner = { file = "SuiteMoonwellCorner", w = 128, h = 128, W = 128, H = 128, gem = { 15, 10, 32, 32 }, inset = 0.1309 },
        small = { file = "SuiteMoonwellSmall", w = 64, h = 64, W = 64, H = 64, gem = { 7, 4, 16, 16 }, inset = 0.1309 },
        crest = { file = "SuiteMoonwellCrest", w = 254, h = 96, W = 256, H = 128, gem = { 116, 38, 32, 64 } },
        cap = { file = "SuiteMoonwellCap", w = 126, h = 76, W = 128, H = 128, gem = { 99, 27, 32, 32 } },
        divider = { file = "SuiteMoonwellDivider", w = 254, h = 41, W = 256, H = 64, gem = { 122, 11, 16, 32 } },
        pendant = { file = "SuiteMoonwellPendant", w = 126, h = 117, W = 128, H = 128, gem = { 51, 15, 32, 64 } },
    },
    gravebound = {
        wing = { file = "SuiteGraveboundWing", w = 151, h = 254, W = 256, H = 256, gem = { 110, 110, 32, 64 }, top = 0.0225, bottom = 0.8895 },
        corner = { file = "SuiteGraveboundCorner", w = 128, h = 128, W = 128, H = 128, gem = { 22, 17, 16, 32 }, inset = 0.1733 },
        small = { file = "SuiteGraveboundSmall", w = 64, h = 64, W = 64, H = 64, gem = { 10, 8, 16, 16 }, inset = 0.1733 },
        crest = { file = "SuiteGraveboundCrest", w = 254, h = 112, W = 256, H = 128, gem = { 114, 52, 32, 64 } },
        cap = { file = "SuiteGraveboundCap", w = 126, h = 89, W = 128, H = 128, gem = { 98, 29, 32, 32 } },
        divider = { file = "SuiteGraveboundDivider", w = 254, h = 48, W = 256, H = 64, gem = { 119, 14, 16, 32 } },
        pendant = { file = "SuiteGraveboundPendant", w = 126, h = 122, W = 128, H = 128, gem = { 51, 15, 32, 64 } },
    },
    sunforged = {
        wing = { file = "SuiteSunforgedWing", w = 145, h = 254, W = 256, H = 256, gem = { 103, 109, 32, 64 }, top = 0.0067, bottom = 0.8876 },
        corner = { file = "SuiteSunforgedCorner", w = 128, h = 128, W = 128, H = 128, gem = { 24, 17, 16, 32 }, inset = 0.1870 },
        small = { file = "SuiteSunforgedSmall", w = 64, h = 64, W = 64, H = 64, gem = { 11, 8, 16, 16 }, inset = 0.1870 },
        crest = { file = "SuiteSunforgedCrest", w = 254, h = 112, W = 256, H = 128, gem = { 115, 52, 32, 64 } },
        cap = { file = "SuiteSunforgedCap", w = 126, h = 87, W = 128, H = 128, gem = { 97, 26, 32, 32 } },
        divider = { file = "SuiteSunforgedDivider", w = 254, h = 53, W = 256, H = 64, gem = { 118, 19, 32, 32 } },
        pendant = { file = "SuiteSunforgedPendant", w = 126, h = 117, W = 128, H = 128, gem = { 51, 16, 32, 64 } },
    },
    scarlet = {
        wing = { file = "SuiteScarletWing", w = 134, h = 254, W = 256, H = 256, gem = { 81, 63, 32, 64 }, top = 0.0122, bottom = 0.8746 },
        corner = { file = "SuiteScarletCorner", w = 128, h = 128, W = 128, H = 128, gem = { 23, 18, 32, 32 }, inset = 0.1980 },
        small = { file = "SuiteScarletSmall", w = 64, h = 64, W = 64, H = 64, gem = { 11, 8, 16, 16 }, inset = 0.1980 },
        crest = { file = "SuiteScarletCrest", w = 254, h = 123, W = 256, H = 128, gem = { 113, 57, 32, 64 } },
        cap = { file = "SuiteScarletCap", w = 126, h = 99, W = 128, H = 128, gem = { 90, 31, 32, 64 } },
        divider = { file = "SuiteScarletDivider", w = 224, h = 62, W = 256, H = 64, gem = { 104, 15, 32, 32 } },
        pendant = { file = "SuiteScarletPendant", w = 121, h = 126, W = 128, H = 128, gem = { 49, 13, 32, 64 } },
    },
}
