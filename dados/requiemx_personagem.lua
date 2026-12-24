-- REQUIEM//X — troca AO VIVO do Leon por outro personagem do jogo.
-- O trainer escolhe escrevendo o id da ficha (ex.: "hunk") em reframework/data/requiemx/personagem.txt
-- ("0" ou vazio = Leon normal). Também dá para escolher no menu do REFramework
-- (Insert > Script Generated UI > REQUIEM//X).

local PASTA = "requiemx\\"
local ARQ_PERS = PASTA .. "personagem.txt"
local ARQ_HUNK = PASTA .. "hunk.txt"      -- formato antigo ("1" = hunk)
local ARQ_ARMAS = PASTA .. "armas.txt"
local ARQ_FOV = PASTA .. "fov.txt"        -- graus a mais no campo de visão ("0" = normal)
local ARQ_LASER = PASTA .. "laser.txt"    -- "1" = mira laser

-- ---------- Fichas ----------
-- partes: "aa/bb" = parte do próprio modelo base; "XXXX:aa/bb" = parte de outro modelo.
-- manter: categorias do Leon que ficam como estão (o resto que não recebe parte é escondido).
local FICHAS = {
    { id = "hunk",      nome = "Comandante (HUNK)",          base = "0900",
      partes = { "01/00", "02/00", "10/01", "40/00", "50/00" } },
    { id = "leon_0153", nome = "Leon - uniforme RPD",             base = "0153",
      partes = { "01/00", "02/00", "40/00", "50/00" }, manter = { "09", "10", "20" } },
    { id = "grace",     nome = "Grace",                      base = "0200",
      partes = { "01/00", "02/00", "10/00", "21/03", "40/01", "45/00", "50/00" } },   -- 40/01: camisa feita p/ ir sob a jaqueta; 21/03: cabelo sem física
    { id = "grace_fbi", nome = "Grace - jaqueta azul",        base = "0250",
      partes = { "01/00", "02/00", "0200:10/00", "0200:21/03", "40/00", "45/00", "50/00" } },
    { id = "sherry",    nome = "Sherry",                     base = "0600",
      partes = { "01/00", "02/00", "10/00", "20/00", "21/00", "40/00", "50/00", "15/00" } },
    { id = "ch8000",    nome = "Homem da cicatriz (terno)",  base = "8000",
      partes = { "01/00", "02/00", "10/00", "20/00", "21/00", "40/00", "45/00", "46/00", "50/00" } },
    { id = "ch5100",    nome = "Velho do capacete de lente", base = "5100",
      partes = { "01/00", "02/00", "10/00", "15/00", "20/00", "40/00", "45/00", "50/00" } },
    { id = "ch1500",    nome = "Careca de terno e óculos",   base = "1500",
      partes = { "01/00", "10/00", "15/00", "20/00", "21/00", "40/00", "45/00", "50/00" } },
    { id = "ch1510",    nome = "Homem de headset e colete",  base = "1510",
      partes = { "01/00", "10/00", "15/00", "17/00", "20/00", "21/00", "40/00", "50/00" } },
    { id = "ch1800",    nome = "Loira de casaco",            base = "1800",
      partes = { "01/00", "10/00", "20/00", "21/00", "40/00", "45/00", "50/00", "42/00" } },
    { id = "ch1300",    nome = "Mulher pálida",              base = "1300",
      partes = { "01/00", "02/00", "10/00", "20/00", "21/00", "50/00", "55/00" } },
    { id = "merc",      nome = "Mercenário",                 base = "4070",
      partes = { "10/10", "40/10", "45/10", "50/10" }, manter = { "01", "02" } },
}
-- Comprimento de repouso de cada osso (posição local), lido dos .mesh de cada personagem
-- (ferramentas\ossos_mesh.py). Aplicado no esqueleto do Leon a cada quadro, para o corpo
-- ficar com as proporções do personagem e não esticado no tamanho do Leon.
local OSSOS = {
    hunk = {R_Leg_Upper={-0.0507,0.0976,0.0036}, R_Leg_Lower={-0.3733,-0.0,0.0}, R_Leg_Ankle={-0.4385,0.0,-0.0}, R_Leg_Foot={-0.0763,0.0,0.0}, R_Leg_Toes={-0.1181,0.0,0.0}, Spine_0={0.0,0.0,0.0}, Spine_1={0.1799,0.0,0.0}, Spine_2={0.1797,-0.0,0.0}, R_Arm_Clavicle={0.1273,0.022,0.0474}, R_Arm_Upper={-0.182,-0.0,0.0}, R_Arm_Lower={-0.2747,0.0,0.0}, R_Arm_Hand={-0.2589,0.0,-0.0}, R_Hand_Palm={-0.0283,0.0082,0.0163}, R_Hand_PinkyF_1={-0.0647,-0.0002,0.0214}, R_Hand_PinkyF_2={-0.0276,-0.0,0.0}, R_Hand_PinkyF_3={-0.0229,0.0,0.0}, R_Hand_RingF_1={-0.0717,-0.0024,0.0003}, R_Hand_RingF_2={-0.0368,0.0,0.0}, R_Hand_RingF_3={-0.0268,0.0,0.0}, R_Hand_ThumbF_1={-0.0256,0.0139,-0.0182}, R_Hand_ThumbF_2={-0.0551,0.0,0.0}, R_Hand_ThumbF_3={-0.0343,0.0,-0.0}, R_Hand_MiddleF_1={-0.1031,0.016,-0.0099}, R_Hand_MiddleF_2={-0.0422,0.0,0.0}, R_Hand_MiddleF_3={-0.0289,-0.0,0.0}, R_Hand_IndexF_1={-0.0995,0.0159,-0.0345}, R_Hand_IndexF_2={-0.0396,-0.0,0.0}, R_Hand_IndexF_3={-0.0268,0.0,-0.0}, L_Arm_Clavicle={0.1273,-0.022,0.0474}, L_Arm_Upper={0.182,0.0,0.0}, L_Arm_Lower={0.2747,0.0,0.0}, L_Arm_Hand={0.2589,0.0,0.0}, L_Hand_MiddleF_1={0.1031,-0.016,0.0099}, L_Hand_MiddleF_2={0.0422,0.0,-0.0}, L_Hand_MiddleF_3={0.0289,0.0,0.0}, L_Hand_Palm={0.0283,-0.0082,-0.0163}, L_Hand_RingF_1={0.0717,0.0024,-0.0003}, L_Hand_RingF_2={0.0368,-0.0,0.0}, L_Hand_RingF_3={0.0268,-0.0,0.0}, L_Hand_PinkyF_1={0.0647,0.0002,-0.0214}, L_Hand_PinkyF_2={0.0276,-0.0,0.0}, L_Hand_PinkyF_3={0.0229,0.0,0.0}, L_Hand_ThumbF_1={0.0256,-0.0139,0.0182}, L_Hand_ThumbF_2={0.0551,0.0,-0.0}, L_Hand_ThumbF_3={0.0343,0.0,-0.0}, L_Hand_IndexF_1={0.0995,-0.0159,0.0345}, L_Hand_IndexF_2={0.0396,0.0,-0.0}, L_Hand_IndexF_3={0.0268,0.0,0.0}, Neck_0={0.166,0.0,0.0}, Neck_1={0.083,0.0,0.0}, Head_0={0.0833,0.0,0.0}, L_Leg_Upper={-0.0507,-0.0976,0.0036}, L_Leg_Lower={0.3733,-0.0,0.0}, L_Leg_Ankle={0.4385,0.0,0.0}, L_Leg_Foot={0.0763,0.0,0.0}, L_Leg_Toes={0.1181,0.0,0.0}},
    leon_0153 = {R_Leg_Upper={-0.0507,0.0976,0.0036}, R_Leg_Lower={-0.3733,-0.0,0.0}, R_Leg_Ankle={-0.4385,-0.0,0.0}, R_Leg_Foot={-0.0763,-0.0,-0.0}, R_Leg_Toes={-0.1181,-0.0,0.0}, R_Leg_ToesEnd={-0.2382,0.0,-0.0013}, Spine_0={0.0,0.0,-0.0}, Spine_1={0.1799,0.0,-0.0}, Spine_2={0.1797,-0.0,0.0}, R_Arm_Clavicle={0.1273,0.022,0.0474}, R_Arm_Upper={-0.182,-0.0,-0.0}, R_Arm_Lower={-0.2747,0.0,0.0}, R_Arm_Hand={-0.2589,0.0,0.0}, R_Hand_Palm={-0.0283,0.0082,0.0163}, R_Hand_PinkyF_1={-0.0647,-0.0002,0.0214}, R_Hand_PinkyF_2={-0.0276,-0.0,0.0}, R_Hand_PinkyF_3={-0.0229,0.0,0.0}, R_Hand_RingF_1={-0.0717,-0.0024,0.0003}, R_Hand_RingF_2={-0.0368,0.0,0.0}, R_Hand_RingF_3={-0.0268,0.0,-0.0}, R_Hand_ThumbF_1={-0.0256,0.0139,-0.0182}, R_Hand_ThumbF_2={-0.0551,-0.0,-0.0}, R_Hand_ThumbF_3={-0.0343,0.0,0.0}, R_Hand_MiddleF_1={-0.1031,0.016,-0.0099}, R_Hand_MiddleF_2={-0.0422,-0.0,0.0}, R_Hand_MiddleF_3={-0.0289,0.0,-0.0}, R_Hand_IndexF_1={-0.0995,0.0159,-0.0345}, R_Hand_IndexF_2={-0.0396,-0.0,-0.0}, R_Hand_IndexF_3={-0.0268,0.0,0.0}, L_Arm_Clavicle={0.1273,-0.022,0.0474}, L_Arm_Upper={0.182,0.0,0.0}, L_Arm_Lower={0.2747,-0.0,0.0}, L_Arm_Hand={0.2589,0.0,0.0}, L_Hand_MiddleF_1={0.1031,-0.016,0.0099}, L_Hand_MiddleF_2={0.0422,0.0,0.0}, L_Hand_MiddleF_3={0.0289,-0.0,0.0}, L_Hand_Palm={0.0283,-0.0082,-0.0163}, L_Hand_RingF_1={0.0717,0.0024,-0.0003}, L_Hand_RingF_2={0.0368,0.0,-0.0}, L_Hand_RingF_3={0.0268,-0.0,0.0}, L_Hand_PinkyF_1={0.0647,0.0002,-0.0214}, L_Hand_PinkyF_2={0.0276,-0.0,-0.0}, L_Hand_PinkyF_3={0.0229,-0.0,0.0}, L_Hand_ThumbF_1={0.0256,-0.0139,0.0182}, L_Hand_ThumbF_2={0.0551,0.0,0.0}, L_Hand_ThumbF_3={0.0343,0.0,-0.0}, L_Hand_IndexF_1={0.0995,-0.0159,0.0345}, L_Hand_IndexF_2={0.0396,-0.0,0.0}, L_Hand_IndexF_3={0.0268,0.0,-0.0}, Neck_0={0.166,-0.0,0.0}, Neck_1={0.083,-0.0,0.0}, Head_0={0.0833,0.0,-0.0}, L_Leg_Upper={-0.0507,-0.0976,0.0036}, L_Leg_Lower={0.3733,-0.0,-0.0}, L_Leg_Ankle={0.4385,-0.0,-0.0}, L_Leg_Foot={0.0763,0.0,0.0}, L_Leg_Toes={0.1181,-0.0,-0.0}, L_Leg_ToesEnd={0.2382,-0.0,0.0013}},
    grace = {R_Leg_Upper={-0.0341,0.0919,-0.0061}, R_Leg_Lower={-0.4096,0.0,0.0}, R_Leg_Ankle={-0.4088,0.0,-0.0}, R_Leg_Foot={-0.063,-0.0,-0.0}, R_Leg_Toes={-0.1129,0.0,-0.0}, Spine_0={0.0,0.0,0.0}, Spine_1={0.1484,0.0,-0.0}, Spine_2={0.1729,0.0,-0.0}, R_Arm_Clavicle={0.104,0.0396,0.0358}, R_Arm_Upper={-0.1233,0.0,0.0}, R_Arm_Lower={-0.2834,-0.0,0.0}, R_Arm_Hand={-0.2352,-0.0,-0.0}, R_Hand_Palm={-0.0222,0.0085,0.0091}, R_Hand_PinkyF_1={-0.0542,0.0074,0.0152}, R_Hand_PinkyF_2={-0.0255,0.0,0.0}, R_Hand_PinkyF_3={-0.0188,-0.0,0.0}, R_Hand_RingF_1={-0.0626,-0.0023,0.0013}, R_Hand_RingF_2={-0.0324,0.0,0.0}, R_Hand_RingF_3={-0.0213,-0.0,0.0}, R_Hand_ThumbF_1={-0.0255,0.0169,-0.0192}, R_Hand_ThumbF_2={-0.0374,0.0,-0.0}, R_Hand_ThumbF_3={-0.0274,0.0,-0.0}, R_Hand_MiddleF_1={-0.0862,0.0061,-0.0129}, R_Hand_MiddleF_2={-0.0368,0.0,0.0}, R_Hand_MiddleF_3={-0.0245,0.0,0.0}, R_Hand_IndexF_1={-0.0813,0.0051,-0.033}, R_Hand_IndexF_2={-0.0372,0.0,0.0}, R_Hand_IndexF_3={-0.0215,0.0,0.0}, L_Arm_Clavicle={0.104,-0.0396,0.0358}, L_Arm_Upper={0.1233,0.0,-0.0}, L_Arm_Lower={0.2834,-0.0,-0.0}, L_Arm_Hand={0.2352,0.0,0.0}, L_Hand_MiddleF_1={0.0862,-0.0061,0.0129}, L_Hand_MiddleF_2={0.0368,0.0,0.0}, L_Hand_MiddleF_3={0.0245,0.0,0.0}, L_Hand_Palm={0.0222,-0.0085,-0.0091}, L_Hand_RingF_1={0.0626,0.0023,-0.0013}, L_Hand_RingF_2={0.0324,0.0,0.0}, L_Hand_RingF_3={0.0213,0.0,0.0}, L_Hand_PinkyF_1={0.0542,-0.0074,-0.0152}, L_Hand_PinkyF_2={0.0255,0.0,0.0}, L_Hand_PinkyF_3={0.0188,-0.0,0.0}, L_Hand_ThumbF_1={0.0255,-0.0169,0.0192}, L_Hand_ThumbF_2={0.0374,-0.0,0.0}, L_Hand_ThumbF_3={0.0274,0.0,0.0}, L_Hand_IndexF_1={0.0813,-0.0051,0.033}, L_Hand_IndexF_2={0.0372,0.0,0.0}, L_Hand_IndexF_3={0.0215,0.0,0.0}, Neck_0={0.1605,0.0,0.0}, Neck_1={0.0668,0.0,0.0}, Head_0={0.0635,-0.0,0.0}, L_Leg_Upper={-0.0341,-0.0919,-0.0061}, L_Leg_Lower={0.4096,0.0,-0.0}, L_Leg_Ankle={0.4088,-0.0,-0.0}, L_Leg_Foot={0.063,0.0,0.0}, L_Leg_Toes={0.1129,0.0,0.0}},
    grace_fbi = {R_Leg_Upper={-0.0341,0.0919,-0.0061}, R_Leg_Lower={-0.4096,0.0,0.0}, R_Leg_Ankle={-0.4088,0.0,-0.0}, R_Leg_Foot={-0.063,-0.0,0.0}, R_Leg_Toes={-0.1129,-0.0,0.0}, R_Leg_ToesEnd={-0.1029,0.0,0.0}, Spine_0={0.0,0.0,0.0}, Spine_1={0.1484,0.0,-0.0}, Spine_2={0.1729,0.0,-0.0}, R_Arm_Clavicle={0.104,0.0396,0.0358}, R_Arm_Upper={-0.1233,0.0,0.0}, R_Arm_Lower={-0.2834,-0.0,0.0}, R_Arm_Hand={-0.2352,-0.0,-0.0}, R_Hand_Palm={-0.0222,0.0085,0.0091}, R_Hand_PinkyF_1={-0.0542,0.0074,0.0152}, R_Hand_PinkyF_2={-0.0255,-0.0,-0.0}, R_Hand_PinkyF_3={-0.0188,0.0,0.0}, R_Hand_RingF_1={-0.0626,-0.0023,0.0013}, R_Hand_RingF_2={-0.0324,0.0,-0.0}, R_Hand_RingF_3={-0.0213,-0.0,0.0}, R_Hand_ThumbF_1={-0.0255,0.0169,-0.0192}, R_Hand_ThumbF_2={-0.0374,0.0,0.0}, R_Hand_ThumbF_3={-0.0274,0.0,0.0}, R_Hand_MiddleF_1={-0.0862,0.0061,-0.0129}, R_Hand_MiddleF_2={-0.0368,0.0,0.0}, R_Hand_MiddleF_3={-0.0245,-0.0,0.0}, R_Hand_IndexF_1={-0.0813,0.0051,-0.033}, R_Hand_IndexF_2={-0.0372,0.0,0.0}, R_Hand_IndexF_3={-0.0215,-0.0,-0.0}, L_Arm_Clavicle={0.104,-0.0396,0.0358}, L_Arm_Upper={0.1233,0.0,-0.0}, L_Arm_Lower={0.2834,-0.0,-0.0}, L_Arm_Hand={0.2352,0.0,0.0}, L_Hand_MiddleF_1={0.0862,-0.0061,0.0129}, L_Hand_MiddleF_2={0.0368,0.0,0.0}, L_Hand_MiddleF_3={0.0245,-0.0,0.0}, L_Hand_Palm={0.0222,-0.0085,-0.0091}, L_Hand_RingF_1={0.0626,0.0023,-0.0013}, L_Hand_RingF_2={0.0324,-0.0,-0.0}, L_Hand_RingF_3={0.0213,0.0,0.0}, L_Hand_PinkyF_1={0.0542,-0.0074,-0.0152}, L_Hand_PinkyF_2={0.0255,-0.0,0.0}, L_Hand_PinkyF_3={0.0188,0.0,0.0}, L_Hand_ThumbF_1={0.0255,-0.0169,0.0192}, L_Hand_ThumbF_2={0.0374,0.0,-0.0}, L_Hand_ThumbF_3={0.0274,0.0,0.0}, L_Hand_IndexF_1={0.0813,-0.0051,0.033}, L_Hand_IndexF_2={0.0372,0.0,0.0}, L_Hand_IndexF_3={0.0215,0.0,-0.0}, Neck_0={0.1605,0.0,0.0}, Neck_1={0.0668,0.0,0.0}, Head_0={0.0635,-0.0,0.0}, L_Leg_Upper={-0.0341,-0.0919,-0.0061}, L_Leg_Lower={0.4096,0.0,-0.0}, L_Leg_Ankle={0.4088,-0.0,-0.0}, L_Leg_Foot={0.063,0.0,0.0}, L_Leg_Toes={0.1129,0.0,0.0}, L_Leg_ToesEnd={0.1029,-0.0,0.0}},
    sherry = {R_Leg_Upper={-0.0438,0.0799,-0.0048}, R_Leg_Lower={-0.401,0.0,0.0}, R_Leg_Ankle={-0.4096,-0.0,0.0}, R_Leg_Foot={-0.0505,0.0,0.0}, R_Leg_Toes={-0.1265,0.0,0.0}, R_Leg_ToesEnd={-0.0643,0.0,0.0}, Spine_0={0.0,0.0,0.0}, Spine_1={0.1482,0.0,-0.0}, Spine_2={0.1534,-0.0,0.0}, R_Arm_Clavicle={0.1383,0.0412,0.0213}, R_Arm_Upper={-0.1186,-0.0,-0.0}, R_Arm_Lower={-0.2721,0.0,0.0}, R_Arm_Hand={-0.2359,0.0,0.0}, R_Hand_Palm={-0.0227,0.0056,0.0192}, R_Hand_PinkyF_1={-0.0464,-0.0009,0.009}, R_Hand_PinkyF_2={-0.022,-0.0,0.0}, R_Hand_PinkyF_3={-0.0168,0.0,0.0}, R_Hand_RingF_1={-0.0525,-0.0016,-0.0094}, R_Hand_RingF_2={-0.0305,0.0,0.0}, R_Hand_RingF_3={-0.0227,0.0,0.0}, R_Hand_ThumbF_1={-0.0221,0.0261,-0.0159}, R_Hand_ThumbF_2={-0.0301,-0.0,-0.0}, R_Hand_ThumbF_3={-0.025,-0.0,-0.0}, R_Hand_MiddleF_1={-0.0831,0.0196,0.0045}, R_Hand_MiddleF_2={-0.0338,0.0,0.0}, R_Hand_MiddleF_3={-0.0214,0.0,0.0}, R_Hand_IndexF_1={-0.0821,0.027,-0.0151}, R_Hand_IndexF_2={-0.0316,0.0,0.0}, R_Hand_IndexF_3={-0.0213,0.0,0.0}, L_Arm_Clavicle={0.1383,-0.0412,0.0213}, L_Arm_Upper={0.1186,0.0,0.0}, L_Arm_Lower={0.2721,0.0,-0.0}, L_Arm_Hand={0.2359,0.0,-0.0}, L_Hand_MiddleF_1={0.0831,-0.0196,-0.0045}, L_Hand_MiddleF_2={0.0338,0.0,0.0}, L_Hand_MiddleF_3={0.0214,-0.0,0.0}, L_Hand_Palm={0.0227,-0.0056,-0.0192}, L_Hand_RingF_1={0.0525,0.0016,0.0094}, L_Hand_RingF_2={0.0305,0.0,0.0}, L_Hand_RingF_3={0.0227,0.0,0.0}, L_Hand_PinkyF_1={0.0464,0.0009,-0.009}, L_Hand_PinkyF_2={0.022,0.0,0.0}, L_Hand_PinkyF_3={0.0168,-0.0,0.0}, L_Hand_ThumbF_1={0.0221,-0.0261,0.0159}, L_Hand_ThumbF_2={0.0301,0.0,0.0}, L_Hand_ThumbF_3={0.025,-0.0,0.0}, L_Hand_IndexF_1={0.0821,-0.027,0.0151}, L_Hand_IndexF_2={0.0316,0.0,0.0}, L_Hand_IndexF_3={0.0213,0.0,0.0}, Neck_0={0.1751,0.0,0.0}, Neck_1={0.0573,0.0,0.0}, Head_0={0.0625,0.0,0.0}, L_Leg_Upper={-0.0438,-0.0799,-0.0048}, L_Leg_Lower={0.401,0.0,0.0}, L_Leg_Ankle={0.4096,0.0,0.0}, L_Leg_Foot={0.0505,-0.0,0.0}, L_Leg_Toes={0.1265,0.0,0.0}, L_Leg_ToesEnd={0.0643,0.0,0.0}},
    ch8000 = {R_Leg_Upper={-0.0833,0.0895,0.0056}, R_Leg_Lower={-0.4243,0.0,-0.0}, R_Leg_Ankle={-0.4555,0.0,-0.0}, R_Leg_Foot={-0.0667,0.0,0.0}, R_Leg_Toes={-0.1285,0.0,0.0}, Spine_0={0.0,0.0,0.0}, Spine_1={0.1571,0.0,0.0}, Spine_2={0.1562,-0.0,0.0}, R_Arm_Clavicle={0.1368,0.0251,0.0595}, R_Arm_Upper={-0.1655,-0.0,-0.0}, R_Arm_Lower={-0.3028,-0.0,0.0}, R_Arm_Hand={-0.2544,-0.0,-0.0}, R_Hand_Palm={-0.0388,0.0037,0.0175}, R_Hand_PinkyF_1={-0.0458,0.0079,0.0181}, R_Hand_PinkyF_2={-0.0272,0.0,0.0}, R_Hand_PinkyF_3={-0.0206,0.0,0.0}, R_Hand_RingF_1={-0.0534,0.0044,-0.0018}, R_Hand_RingF_2={-0.0339,-0.0,-0.0}, R_Hand_RingF_3={-0.026,0.0,-0.0}, R_Hand_ThumbF_1={-0.025,0.0114,-0.0184}, R_Hand_ThumbF_2={-0.0485,-0.0,0.0}, R_Hand_ThumbF_3={-0.0333,0.0,0.0}, R_Hand_MiddleF_1={-0.0973,0.0079,0.0014}, R_Hand_MiddleF_2={-0.0411,0.0,0.0}, R_Hand_MiddleF_3={-0.0281,0.0,0.0}, R_Hand_IndexF_1={-0.0965,0.0105,-0.0217}, R_Hand_IndexF_2={-0.0386,0.0,0.0}, R_Hand_IndexF_3={-0.0253,0.0,0.0}, L_Arm_Clavicle={0.1368,-0.0251,0.0595}, L_Arm_Upper={0.1655,0.0,0.0}, L_Arm_Lower={0.3028,0.0,0.0}, L_Arm_Hand={0.2544,-0.0,0.0}, L_Hand_MiddleF_1={0.0973,-0.0079,-0.0014}, L_Hand_MiddleF_2={0.0411,0.0,0.0}, L_Hand_MiddleF_3={0.0281,0.0,0.0}, L_Hand_Palm={0.0388,-0.0037,-0.0175}, L_Hand_RingF_1={0.0534,-0.0044,0.0018}, L_Hand_RingF_2={0.0339,-0.0,0.0}, L_Hand_RingF_3={0.026,0.0,0.0}, L_Hand_PinkyF_1={0.0458,-0.0079,-0.0181}, L_Hand_PinkyF_2={0.0272,0.0,0.0}, L_Hand_PinkyF_3={0.0206,0.0,-0.0}, L_Hand_ThumbF_1={0.025,-0.0114,0.0184}, L_Hand_ThumbF_2={0.0485,0.0,0.0}, L_Hand_ThumbF_3={0.0333,0.0,0.0}, L_Hand_IndexF_1={0.0965,-0.0105,0.0217}, L_Hand_IndexF_2={0.0386,0.0,-0.0}, L_Hand_IndexF_3={0.0253,0.0,-0.0}, Neck_0={0.1684,0.0,-0.0}, Neck_1={0.0828,0.0,0.0}, Head_0={0.0869,-0.0,0.0}, L_Leg_Upper={-0.0833,-0.0895,0.0056}, L_Leg_Lower={0.4243,-0.0,0.0}, L_Leg_Ankle={0.4555,-0.0,-0.0}, L_Leg_Foot={0.0667,0.0,0.0}, L_Leg_Toes={0.1285,0.0,-0.0}},
    ch5100 = {R_Leg_Upper={-0.1168,0.1453,0.0132}, R_Leg_Lower={-0.4703,-0.0,0.0}, R_Leg_Ankle={-0.5258,-0.0,0.0}, R_Leg_Foot={-0.0976,-0.0,-0.0}, R_Leg_Toes={-0.1909,0.0,0.0}, R_Leg_ToesEnd={-0.1779,0.0,0.0}, Spine_0={0.0,0.0,0.0}, Spine_1={0.209,0.0,-0.0}, Spine_2={0.1832,-0.0,-0.0}, R_Arm_Clavicle={0.196,0.0378,0.0414}, R_Arm_Upper={-0.2174,0.0,0.0}, R_Arm_Lower={-0.3674,-0.0,-0.0}, R_Arm_Hand={-0.3526,0.0,-0.0}, R_Hand_Palm={-0.0436,0.0059,0.0232}, R_Hand_PinkyF_1={-0.0531,0.0062,0.0268}, R_Hand_PinkyF_2={-0.0397,-0.0,-0.0}, R_Hand_PinkyF_3={-0.0256,-0.0,0.0}, R_Hand_RingF_1={-0.0656,0.0,0.0}, R_Hand_RingF_2={-0.0498,0.0,-0.0}, R_Hand_RingF_3={-0.0321,-0.0,0.0}, R_Hand_ThumbF_1={-0.0288,0.0407,-0.0309}, R_Hand_ThumbF_2={-0.0479,0.0,0.0}, R_Hand_ThumbF_3={-0.0387,0.0,0.0}, R_Hand_MiddleF_1={-0.1182,0.0033,-0.0118}, R_Hand_MiddleF_2={-0.0533,0.0,-0.0}, R_Hand_MiddleF_3={-0.0352,0.0,0.0}, R_Hand_IndexF_1={-0.1113,0.0085,-0.0472}, R_Hand_IndexF_2={-0.0507,0.0,0.0}, R_Hand_IndexF_3={-0.031,0.0,0.0}, L_Arm_Clavicle={0.196,-0.0378,0.0414}, L_Arm_Upper={0.2174,0.0,-0.0}, L_Arm_Lower={0.3674,0.0,0.0}, L_Arm_Hand={0.3526,-0.0,0.0}, L_Hand_MiddleF_1={0.1182,-0.0033,0.0118}, L_Hand_MiddleF_2={0.0533,0.0,0.0}, L_Hand_MiddleF_3={0.0352,-0.0,0.0}, L_Hand_Palm={0.0436,-0.0059,-0.0232}, L_Hand_RingF_1={0.0656,0.0,0.0}, L_Hand_RingF_2={0.0498,-0.0,0.0}, L_Hand_RingF_3={0.0321,0.0,-0.0}, L_Hand_PinkyF_1={0.0531,-0.0062,-0.0268}, L_Hand_PinkyF_2={0.0397,0.0,0.0}, L_Hand_PinkyF_3={0.0256,-0.0,-0.0}, L_Hand_ThumbF_1={0.0288,-0.0407,0.0309}, L_Hand_ThumbF_2={0.0479,0.0,0.0}, L_Hand_ThumbF_3={0.0387,-0.0,0.0}, L_Hand_IndexF_1={0.1113,-0.0085,0.0472}, L_Hand_IndexF_2={0.0507,0.0,-0.0}, L_Hand_IndexF_3={0.031,-0.0,-0.0}, Neck_0={0.2624,0.0,-0.0}, Neck_1={0.0749,0.0,0.0}, Head_0={0.0817,0.0,-0.0}, L_Leg_Upper={-0.1168,-0.1453,0.0132}, L_Leg_Lower={0.4703,0.0,0.0}, L_Leg_Ankle={0.5258,0.0,0.0}, L_Leg_Foot={0.0976,-0.0,0.0}, L_Leg_Toes={0.1909,0.0,0.0}, L_Leg_ToesEnd={0.1779,0.0,0.0}},
    ch1500 = {R_Leg_Upper={-0.0879,0.0957,0.0052}, R_Leg_Lower={-0.3894,0.0,0.0}, R_Leg_Ankle={-0.443,0.0,-0.0}, R_Leg_Foot={-0.0817,0.0,0.0}, R_Leg_Toes={-0.1507,-0.0,0.0}, R_Leg_ToesEnd={-0.102,0.0,-0.0}, Spine_0={0.0,0.0,0.0}, Spine_1={0.1511,0.0,0.0}, Spine_2={0.1517,0.0,-0.0}, R_Arm_Clavicle={0.1615,0.0309,0.0328}, R_Arm_Upper={-0.1858,-0.0,0.0}, R_Arm_Lower={-0.2839,0.0,0.0}, R_Arm_Hand={-0.2885,0.0,0.0}, R_Hand_Palm={-0.0331,0.0028,0.0171}, R_Hand_PinkyF_1={-0.0456,0.001,0.0238}, R_Hand_PinkyF_2={-0.0327,-0.0,0.0}, R_Hand_PinkyF_3={-0.021,-0.0,0.0}, R_Hand_RingF_1={-0.0569,-0.0,-0.0}, R_Hand_RingF_2={-0.0399,0.0,0.0}, R_Hand_RingF_3={-0.0289,-0.0,0.0}, R_Hand_ThumbF_1={-0.0217,0.0243,-0.0286}, R_Hand_ThumbF_2={-0.0428,-0.0,0.0}, R_Hand_ThumbF_3={-0.0324,0.0,0.0}, R_Hand_MiddleF_1={-0.0976,-0.0016,-0.016}, R_Hand_MiddleF_2={-0.0435,-0.0,-0.0}, R_Hand_MiddleF_3={-0.0303,0.0,0.0}, R_Hand_IndexF_1={-0.0919,0.0035,-0.0414}, R_Hand_IndexF_2={-0.0412,0.0,0.0}, R_Hand_IndexF_3={-0.026,0.0,0.0}, L_Arm_Clavicle={0.1615,-0.0309,0.0328}, L_Arm_Upper={0.1858,0.0,0.0}, L_Arm_Lower={0.2839,-0.0,0.0}, L_Arm_Hand={0.2885,0.0,0.0}, L_Hand_MiddleF_1={0.0976,0.0016,0.016}, L_Hand_MiddleF_2={0.0435,0.0,0.0}, L_Hand_MiddleF_3={0.0303,0.0,0.0}, L_Hand_Palm={0.0331,-0.0028,-0.0171}, L_Hand_RingF_1={0.0569,0.0,0.0}, L_Hand_RingF_2={0.0399,0.0,0.0}, L_Hand_RingF_3={0.0289,0.0,0.0}, L_Hand_PinkyF_1={0.0456,-0.001,-0.0238}, L_Hand_PinkyF_2={0.0327,0.0,0.0}, L_Hand_PinkyF_3={0.021,0.0,0.0}, L_Hand_ThumbF_1={0.0217,-0.0243,0.0286}, L_Hand_ThumbF_2={0.0428,0.0,0.0}, L_Hand_ThumbF_3={0.0324,0.0,-0.0}, L_Hand_IndexF_1={0.0919,-0.0035,0.0414}, L_Hand_IndexF_2={0.0412,0.0,0.0}, L_Hand_IndexF_3={0.026,0.0,-0.0}, Neck_0={0.2317,-0.0,0.0}, Neck_1={0.0571,-0.0,0.0}, Head_0={0.0634,-0.0,-0.0}, L_Leg_Upper={-0.0879,-0.0957,0.0052}, L_Leg_Lower={0.3894,-0.0,0.0}, L_Leg_Ankle={0.443,0.0,0.0}, L_Leg_Foot={0.0817,0.0,0.0}, L_Leg_Toes={0.1507,0.0,0.0}, L_Leg_ToesEnd={0.102,0.0,0.0}},
    ch1510 = {R_Leg_Upper={-0.0879,0.0957,0.0052}, R_Leg_Lower={-0.3894,-0.0,0.0}, R_Leg_Ankle={-0.443,0.0,-0.0}, R_Leg_Foot={-0.0817,0.0,-0.0}, R_Leg_Toes={-0.1507,0.0,-0.0}, R_Leg_ToesEnd={-0.102,0.0,-0.0}, Spine_0={0.0,0.0,0.0}, Spine_1={0.1511,-0.0,0.0}, Spine_2={0.1517,-0.0,-0.0}, R_Arm_Clavicle={0.1615,0.0309,0.0328}, R_Arm_Upper={-0.1858,0.0,-0.0}, R_Arm_Lower={-0.2839,-0.0,-0.0}, R_Arm_Hand={-0.2885,0.0,-0.0}, R_Hand_Palm={-0.0331,0.0028,0.0171}, R_Hand_PinkyF_1={-0.0456,0.001,0.0238}, R_Hand_PinkyF_2={-0.0327,-0.0,-0.0}, R_Hand_PinkyF_3={-0.021,-0.0,0.0}, R_Hand_RingF_1={-0.0569,-0.0,-0.0}, R_Hand_RingF_2={-0.0399,0.0,0.0}, R_Hand_RingF_3={-0.0289,-0.0,-0.0}, R_Hand_ThumbF_1={-0.0217,0.0243,-0.0286}, R_Hand_ThumbF_2={-0.0428,-0.0,-0.0}, R_Hand_ThumbF_3={-0.0324,0.0,0.0}, R_Hand_MiddleF_1={-0.0976,-0.0016,-0.016}, R_Hand_MiddleF_2={-0.0435,0.0,-0.0}, R_Hand_MiddleF_3={-0.0303,0.0,-0.0}, R_Hand_IndexF_1={-0.0919,0.0035,-0.0414}, R_Hand_IndexF_2={-0.0412,0.0,0.0}, R_Hand_IndexF_3={-0.026,0.0,-0.0}, L_Arm_Clavicle={0.1615,-0.0309,0.0328}, L_Arm_Upper={0.1858,-0.0,0.0}, L_Arm_Lower={0.2839,0.0,-0.0}, L_Arm_Hand={0.2885,-0.0,-0.0}, L_Hand_MiddleF_1={0.0976,0.0016,0.016}, L_Hand_MiddleF_2={0.0435,-0.0,0.0}, L_Hand_MiddleF_3={0.0303,0.0,0.0}, L_Hand_Palm={0.0331,-0.0028,-0.0171}, L_Hand_RingF_1={0.0569,0.0,0.0}, L_Hand_RingF_2={0.0399,-0.0,0.0}, L_Hand_RingF_3={0.0289,0.0,0.0}, L_Hand_PinkyF_1={0.0456,-0.001,-0.0238}, L_Hand_PinkyF_2={0.0327,-0.0,0.0}, L_Hand_PinkyF_3={0.021,-0.0,0.0}, L_Hand_ThumbF_1={0.0217,-0.0243,0.0286}, L_Hand_ThumbF_2={0.0428,0.0,0.0}, L_Hand_ThumbF_3={0.0324,-0.0,0.0}, L_Hand_IndexF_1={0.0919,-0.0035,0.0414}, L_Hand_IndexF_2={0.0412,-0.0,0.0}, L_Hand_IndexF_3={0.026,0.0,-0.0}, Neck_0={0.2317,-0.0,-0.0}, Neck_1={0.0571,0.0,0.0}, Head_0={0.0634,0.0,-0.0}, L_Leg_Upper={-0.0879,-0.0957,0.0052}, L_Leg_Lower={0.3894,-0.0,0.0}, L_Leg_Ankle={0.443,0.0,-0.0}, L_Leg_Foot={0.0817,-0.0,0.0}, L_Leg_Toes={0.1507,0.0,0.0}, L_Leg_ToesEnd={0.102,-0.0,-0.0}},
    ch1800 = {R_Leg_Upper={-0.0359,0.0967,-0.0064}, R_Leg_Lower={-0.4307,0.0,0.0}, R_Leg_Ankle={-0.4299,0.0,0.0}, R_Leg_Foot={-0.0662,0.0,0.0}, R_Leg_Toes={-0.1187,-0.0,0.0}, R_Leg_ToesEnd={-0.2269,-0.0,-0.0001}, Spine_0={0.0,0.0,0.0}, Spine_1={0.156,0.0,0.0}, Spine_2={0.1818,0.0,0.0}, R_Arm_Clavicle={0.1093,0.0417,0.0377}, R_Arm_Upper={-0.1296,0.0,0.0}, R_Arm_Lower={-0.298,0.0,0.0}, R_Arm_Hand={-0.2473,0.0,0.0}, R_Hand_Palm={-0.0233,0.0089,0.0095}, R_Hand_PinkyF_1={-0.057,0.0078,0.016}, R_Hand_PinkyF_2={-0.0268,-0.0,0.0}, R_Hand_PinkyF_3={-0.0198,-0.0,0.0}, R_Hand_RingF_1={-0.0658,-0.0024,0.0014}, R_Hand_RingF_2={-0.0341,0.0,0.0}, R_Hand_RingF_3={-0.0224,0.0,0.0}, R_Hand_ThumbF_1={-0.0268,0.0178,-0.0202}, R_Hand_ThumbF_2={-0.0393,-0.0,0.0}, R_Hand_ThumbF_3={-0.0288,0.0,0.0}, R_Hand_MiddleF_1={-0.0906,0.0064,-0.0136}, R_Hand_MiddleF_2={-0.0387,-0.0,0.0}, R_Hand_MiddleF_3={-0.0257,-0.0,0.0}, R_Hand_IndexF_1={-0.0855,0.0054,-0.0347}, R_Hand_IndexF_2={-0.0391,0.0,-0.0}, R_Hand_IndexF_3={-0.0226,-0.0,0.0}, L_Arm_Clavicle={0.1093,-0.0417,0.0377}, L_Arm_Upper={0.1296,0.0,0.0}, L_Arm_Lower={0.298,-0.0,0.0}, L_Arm_Hand={0.2473,0.0,0.0}, L_Hand_MiddleF_1={0.0906,-0.0064,0.0136}, L_Hand_MiddleF_2={0.0387,0.0,-0.0}, L_Hand_MiddleF_3={0.0257,-0.0,0.0}, L_Hand_Palm={0.0233,-0.0089,-0.0095}, L_Hand_RingF_1={0.0658,0.0024,-0.0014}, L_Hand_RingF_2={0.0341,0.0,0.0}, L_Hand_RingF_3={0.0224,0.0,-0.0}, L_Hand_PinkyF_1={0.057,-0.0078,-0.016}, L_Hand_PinkyF_2={0.0268,0.0,0.0}, L_Hand_PinkyF_3={0.0198,0.0,0.0}, L_Hand_ThumbF_1={0.0268,-0.0178,0.0202}, L_Hand_ThumbF_2={0.0393,-0.0,0.0}, L_Hand_ThumbF_3={0.0288,0.0,-0.0}, L_Hand_IndexF_1={0.0855,-0.0054,0.0347}, L_Hand_IndexF_2={0.0391,0.0,-0.0}, L_Hand_IndexF_3={0.0226,0.0,-0.0}, Neck_0={0.1688,0.0,0.0}, Neck_1={0.0703,0.0,0.0}, Head_0={0.0668,0.0,-0.0}, L_Leg_Upper={-0.0359,-0.0967,-0.0064}, L_Leg_Lower={0.4307,0.0,0.0}, L_Leg_Ankle={0.4299,0.0,0.0}, L_Leg_Foot={0.0662,-0.0,0.0}, L_Leg_Toes={0.1187,0.0,0.0}, L_Leg_ToesEnd={0.2269,-0.0,0.0001}},
    ch1300 = {R_Leg_Upper={-0.0367,0.0561,-0.0042}, R_Leg_Lower={-0.2799,0.0,0.0}, R_Leg_Ankle={-0.2777,-0.0,0.0}, R_Leg_Foot={-0.0391,0.0,0.0}, R_Leg_Toes={-0.0818,-0.0,0.0}, R_Leg_ToesEnd={-0.0599,0.0,0.0}, Spine_0={0.0,0.0,0.0}, Spine_1={0.1059,0.0,-0.0}, Spine_2={0.1117,-0.0,0.0}, R_Arm_Clavicle={0.0713,0.027,0.0218}, R_Arm_Upper={-0.0793,0.0,0.0}, R_Arm_Lower={-0.2127,0.0,0.0}, R_Arm_Hand={-0.1684,0.0,-0.0}, R_Hand_Palm={-0.0187,0.0027,0.0093}, R_Hand_PinkyF_1={-0.0443,0.0022,0.0088}, R_Hand_PinkyF_2={-0.0198,-0.0,0.0}, R_Hand_PinkyF_3={-0.0136,-0.0,0.0}, R_Hand_RingF_1={-0.0464,-0.0008,-0.007}, R_Hand_RingF_2={-0.0274,0.0,-0.0}, R_Hand_RingF_3={-0.0174,0.0,-0.0}, R_Hand_ThumbF_1={-0.0184,0.0064,-0.0188}, R_Hand_ThumbF_2={-0.0234,-0.0,0.0}, R_Hand_ThumbF_3={-0.0247,-0.0,-0.0}, R_Hand_MiddleF_1={-0.0664,-0.0015,-0.0056}, R_Hand_MiddleF_2={-0.0296,-0.0,0.0}, R_Hand_MiddleF_3={-0.0197,0.0,0.0}, R_Hand_IndexF_1={-0.0642,0.0015,-0.0227}, R_Hand_IndexF_2={-0.0248,0.0,0.0}, R_Hand_IndexF_3={-0.0187,0.0,-0.0}, L_Arm_Clavicle={0.0713,-0.027,0.0218}, L_Arm_Upper={0.0793,-0.0,-0.0}, L_Arm_Lower={0.2127,0.0,0.0}, L_Arm_Hand={0.1684,-0.0,-0.0}, L_Hand_MiddleF_1={0.0664,0.0015,0.0056}, L_Hand_MiddleF_2={0.0296,0.0,0.0}, L_Hand_MiddleF_3={0.0197,0.0,0.0}, L_Hand_Palm={0.0187,-0.0027,-0.0093}, L_Hand_RingF_1={0.0464,0.0008,0.007}, L_Hand_RingF_2={0.0274,0.0,-0.0}, L_Hand_RingF_3={0.0174,-0.0,0.0}, L_Hand_PinkyF_1={0.0443,-0.0022,-0.0088}, L_Hand_PinkyF_2={0.0198,-0.0,-0.0}, L_Hand_PinkyF_3={0.0136,0.0,0.0}, L_Hand_ThumbF_1={0.0184,-0.0064,0.0188}, L_Hand_ThumbF_2={0.0234,0.0,0.0}, L_Hand_ThumbF_3={0.0247,-0.0,0.0}, L_Hand_IndexF_1={0.0642,-0.0015,0.0227}, L_Hand_IndexF_2={0.0248,0.0,-0.0}, L_Hand_IndexF_3={0.0187,0.0,-0.0}, Neck_0={0.0942,0.0,0.0}, Neck_1={0.0557,0.0,-0.0}, Head_0={0.0682,-0.0,-0.0}, L_Leg_Upper={-0.0367,-0.0561,-0.0042}, L_Leg_Lower={0.2799,0.0,0.0}, L_Leg_Ankle={0.2777,-0.0,-0.0}, L_Leg_Foot={0.0391,0.0,0.0}, L_Leg_Toes={0.0818,0.0,0.0}, L_Leg_ToesEnd={0.0599,0.0,0.0}},
    merc = {R_Leg_Upper={-0.0339,0.1017,0.0104}, R_Leg_Lower={-0.4033,0.0,-0.0}, R_Leg_Ankle={-0.4715,-0.0,-0.0}, R_Leg_Foot={-0.0716,0.0,0.0}, R_Leg_Toes={-0.1326,-0.0,-0.0}, R_Leg_ToesEnd={-0.2383,-0.0,-0.001}, Spine_0={0.0,0.0,0.0}, Spine_1={0.2124,0.0,-0.0}, Spine_2={0.1537,0.0,-0.0}, R_Arm_Clavicle={0.1647,0.032,0.0449}, R_Arm_Upper={-0.1742,0.0,0.0}, R_Arm_Lower={-0.2871,-0.0,0.0}, R_Arm_Hand={-0.2923,-0.0,-0.0}, R_Hand_Palm={-0.0406,0.0052,0.0135}, R_Hand_PinkyF_1={-0.0447,0.0049,0.0116}, R_Hand_PinkyF_2={-0.0314,-0.0,0.0}, R_Hand_PinkyF_3={-0.024,0.0,-0.0}, R_Hand_RingF_1={-0.0548,0.0012,-0.0104}, R_Hand_RingF_2={-0.0363,0.0,-0.0}, R_Hand_RingF_3={-0.0272,0.0,0.0}, R_Hand_ThumbF_1={-0.0207,0.0172,-0.0235}, R_Hand_ThumbF_2={-0.0465,0.0,-0.0}, R_Hand_ThumbF_3={-0.0331,-0.0,0.0}, R_Hand_MiddleF_1={-0.098,-0.007,-0.0146}, R_Hand_MiddleF_2={-0.0445,-0.0,-0.0}, R_Hand_MiddleF_3={-0.0293,0.0,-0.0}, R_Hand_IndexF_1={-0.0928,-0.0054,-0.0367}, R_Hand_IndexF_2={-0.0394,-0.0,-0.0}, R_Hand_IndexF_3={-0.0249,0.0,0.0}, L_Arm_Clavicle={0.1647,-0.032,0.0449}, L_Arm_Upper={0.1742,0.0,-0.0}, L_Arm_Lower={0.2871,-0.0,0.0}, L_Arm_Hand={0.2923,0.0,0.0}, L_Hand_MiddleF_1={0.098,0.007,0.0146}, L_Hand_MiddleF_2={0.0445,0.0,-0.0}, L_Hand_MiddleF_3={0.0293,0.0,0.0}, L_Hand_Palm={0.0406,-0.0052,-0.0135}, L_Hand_RingF_1={0.0548,-0.0012,0.0104}, L_Hand_RingF_2={0.0363,0.0,0.0}, L_Hand_RingF_3={0.0272,-0.0,-0.0}, L_Hand_PinkyF_1={0.0447,-0.0049,-0.0116}, L_Hand_PinkyF_2={0.0314,0.0,-0.0}, L_Hand_PinkyF_3={0.024,-0.0,0.0}, L_Hand_ThumbF_1={0.0207,-0.0172,0.0235}, L_Hand_ThumbF_2={0.0465,-0.0,0.0}, L_Hand_ThumbF_3={0.0331,0.0,-0.0}, L_Hand_IndexF_1={0.0928,0.0054,0.0367}, L_Hand_IndexF_2={0.0394,0.0,-0.0}, L_Hand_IndexF_3={0.0249,-0.0,0.0}, Neck_0={0.2149,0.0,-0.0}, Neck_1={0.0754,0.0,-0.0}, Head_0={0.0697,0.0,0.0}, L_Leg_Upper={-0.0339,-0.1017,0.0104}, L_Leg_Lower={0.4033,-0.0,-0.0}, L_Leg_Ankle={0.4715,0.0,-0.0}, L_Leg_Foot={0.0716,0.0,-0.0}, L_Leg_Toes={0.1326,-0.0,-0.0}, L_Leg_ToesEnd={0.2383,-0.0,0.001}},
}

local POR_ID = {}
for i, f in ipairs(FICHAS) do POR_ID[f.id] = f; f.i = i end

-- categorias do Leon que recebem parte da mesma categoria
local DIRETAS = { ["01"] = true, ["02"] = true, ["10"] = true, ["20"] = true, ["40"] = true, ["50"] = true }
-- peças do Leon que sobram e recebem as partes extras (casaco, óculos, cabelo 2...)
local SOBRAS = { "43", "09", "44", "41" }
local INVISIVEIS = { ["41"] = true, ["44"] = true }   -- objetos que o jogo deixa desligados

local function montar_plano(f)
    local slots, extras, manter = {}, {}, {}
    for _, c in ipairs(f.manter or {}) do manter[c] = true end
    for _, p in ipairs(f.partes) do
        local cat = p:match("(%d%d)/%d%d$")
        if DIRETAS[cat] and not slots[cat] then slots[cat] = p else extras[#extras + 1] = p end
    end
    for _, p in ipairs(extras) do
        for _, s in ipairs(SOBRAS) do
            if not slots[s] and not manter[s] then slots[s] = p break end
        end
    end
    return { slots = slots, manter = manter, ficha = f }
end

-- ---------- Estado ----------
local atual = nil        -- plano em uso (nil = Leon normal)
local definir_armas      -- definida mais abaixo
local fov_extra = 0      -- graus a mais na FOV
local laser = false      -- mira laser ligada
local ossos, ossos_raiz = {}, nil   -- { {junta, Vector3f}, ... } do personagem atual
local estado = {}        -- endereço do componente -> {comp, mh, mat, modo}
local recursos = {}      -- caminho base -> {mesh = holder, mat = holder}
local falhas = {}        -- caminho base -> hora da última falha ao carregar
local T_MESH = sdk.typeof("via.render.Mesh")
local T_GUI = sdk.typeof("via.gui.GUI")
local log = {}
local ultimo_cmd = nil
local proxima_varredura = 0
local proxima_flag = 0
local ultima_flag = nil

local function registrar(...)
    local t = {}
    for i = 1, select("#", ...) do t[#t + 1] = tostring(select(i, ...)) end
    log[#log + 1] = table.concat(t, " ")
    if #log > 200 then table.remove(log, 1) end
end

local function cena()
    local sm = sdk.get_native_singleton("via.SceneManager")
    if not sm then return nil end
    return sdk.call_native_func(sm, sdk.find_type_definition("via.SceneManager"), "get_CurrentScene")
end

local function caminho_mesh(comp)
    local ok, h = pcall(comp.call, comp, "getMesh")
    if not ok or not h then return nil end
    local ok2, p = pcall(h.call, h, "get_ResourcePath")
    if ok2 then return p end
    return nil
end

local function recurso(spec, base)
    local id, a, b = spec:match("^(%d%d%d%d):(%d%d)/(%d%d)$")
    if not id then id = base; a, b = spec:match("(%d%d)/(%d%d)") end
    local caminho = string.format("Character/ch/ch%s/%s/%s/%s/ch%s_%s_%s", id:sub(1, 2), id, a, b, id, a, b)
    if recursos[caminho] then return recursos[caminho] end
    -- falhou há pouco: espera 5 s antes de tentar de novo (não guarda recurso quebrado)
    if falhas[caminho] and os.clock() - falhas[caminho] < 5 then return {} end
    local r = {}
    local mr = sdk.create_resource("via.render.MeshResource", caminho .. ".mesh")
    if mr then
        mr = mr:add_ref()
        r.mesh = mr:create_holder("via.render.MeshResourceHolder")
        if r.mesh then r.mesh = r.mesh:add_ref() end
    end
    local mm = sdk.create_resource("via.render.MeshMaterialResource", caminho .. "_00.mdf2")
    if mm then
        mm = mm:add_ref()
        r.mat = mm:create_holder("via.render.MeshMaterialResourceHolder")
        if r.mat then r.mat = r.mat:add_ref() end
    end
    registrar("recurso", caminho, r.mesh ~= nil, r.mat ~= nil)
    -- só entra no cache completo (malha + material); se faltou algo, tenta de novo daqui a 5 s
    if r.mesh and r.mat then recursos[caminho] = r; falhas[caminho] = nil else falhas[caminho] = os.clock() end
    return r
end

local function esconder(comp, sim)
    if pcall(comp.call, comp, "set_DrawDefault", not sim) then return true end
    if pcall(comp.call, comp, "set_Enabled", not sim) then return true end
    return false
end

local function aplicar_em(comp, cat, caminho)
    local key = comp:get_address()
    if estado[key] then return end
    local cod = caminho and caminho:match("ch0100_(%d%d_%d%d)%.mesh") or (cat .. "_00")
    local e = { comp = comp:add_ref(), cod = cod }
    if caminho and caminho:find("ch0100_", 1, true) then
        local mh = comp:call("getMesh")
        local mat = comp:call("get_Material")
        e.mh = mh and mh:add_ref()
        e.mat = mat and mat:add_ref()
    else
        -- peça que ficou trocada de antes (ex.: depois de "Reset scripts"): volta para a do Leon
        e.leon = recurso("0100:" .. cod:gsub("_", "/"), "0100")
        if not (e.leon.mesh and e.leon.mat) then return end   -- não carregou: tenta de novo na próxima varredura
    end
    if atual.manter[cat] then
        esconder(comp, false)
        if e.leon then
            e.modo, e.r, e.mat_ok, e.tentativa = "troca", e.leon, false, os.clock()
            estado[key] = e
        end
        return
    end
    local alvo = atual.slots[cat]
    if alvo then
        esconder(comp, false)
        local r = recurso(alvo, atual.ficha.base)
        if not (r.mesh and r.mat) then return end   -- incompleto: tenta de novo (5 s) na próxima varredura
        local ok = pcall(comp.call, comp, "setMesh", r.mesh)
        e.modo = ok and "troca" or "falhou"
        e.r = r
        e.mat_ok = false
        e.tentativa = os.clock()
        if INVISIVEIS[cat] then
            local go = comp:call("get_GameObject")
            e.go = go and go:add_ref()
            e.go_antes = go and go:call("get_DrawSelf")
        end
    else
        e.modo = esconder(comp, true) and "escondido" or "falhou"
    end
    estado[key] = e
    registrar(cod, "->", alvo or "esconder", e.modo)
end

-- O RE9 só carrega a malha/material novos de verdade quando são aplicados DE NOVO depois que o
-- arquivo já está na memória; o material só pode entrar depois que a malha ficou pronta.
local function concluir(e)
    if e.modo ~= "troca" or e.mat_ok then return end
    local c = e.comp
    if not c:call("get_MeshReady") then
        if os.clock() - (e.tentativa or 0) > 1.5 and (e.n or 0) < 12 then
            if e.mh then c:call("setMesh", e.mh) end
            c:call("setMesh", e.r.mesh)
            e.tentativa = os.clock()
            e.n = (e.n or 0) + 1
        end
        return
    end
    if e.r.mat then
        if e.mat then c:call("set_Material", e.mat) end
        c:call("set_Material", e.r.mat)
    end
    if c:call("get_MaterialNum") > 0 then e.mat_ok = true end
end

local visto = {}
local contagem, contagem_t = -1, 0

-- Só o personagem controlado: as peças dele ficam direto embaixo do objeto "cp_A000".
-- (Há ~130 outras cópias do Leon na cena; mexer nelas derrubava o jogo.)
local JOGADOR = "cp_A000"
local function ativo(comp)
    local ok, go = pcall(comp.call, comp, "get_GameObject")
    if not ok or not go then return false end
    local ok2, pai = pcall(function() return go:call("get_Transform"):call("get_Parent") end)
    if not ok2 or not pai then return false end
    local ok3, nome = pcall(function() return pai:call("get_GameObject"):call("get_Name") end)
    return ok3 and nome == JOGADOR
end

local function varrer()
    local s = cena()
    if not s then return end
    local agora = os.clock()
    -- peças do corpo = filhos diretos do jogador com nome de 2 dígitos ("01", "10", "40"...)
    local root = s:call("findGameObject(System.String)", JOGADOR)
    if not root then return end
    local achados = {}
    local c = root:call("get_Transform"):call("get_Child")
    while c do
        local go = c:call("get_GameObject")
        local n = go and go:call("get_Name")
        if n and n:match("^%d%d$") then
            local m = go:call("getComponent(System.Type)", T_MESH)
            if m then achados[#achados + 1] = { m, n } end
        end
        c = c:call("get_Next")
    end
    -- peça que saiu do jogador (o jogo trocou/destruiu): esquece sem chamar nada nela
    local atuais = {}
    for _, a in ipairs(achados) do atuais[a[1]:get_address()] = true end
    for key in pairs(estado) do
        if not atuais[key] then estado[key] = nil end
    end
    if #achados ~= contagem then contagem, contagem_t = #achados, agora return end
    if agora - contagem_t < 3 then return end
    local novos = {}
    for _, a in ipairs(achados) do
        local key = a[1]:get_address()
        novos[key] = visto[key] or agora
        if agora - novos[key] >= 3 then aplicar_em(a[1], a[2], caminho_mesh(a[1])) end
    end
    visto = novos
end

local function desfazer()
    for key, e in pairs(estado) do
        pcall(function()
            if e.modo == "troca" then
                if e.mh then e.comp:call("setMesh", e.mh) end
                if e.mat then e.comp:call("set_Material", e.mat) end
                if e.leon and e.r ~= e.leon then
                    e.comp:call("setMesh", e.leon.mesh)
                    if e.leon.mat then e.comp:call("set_Material", e.leon.mat) end
                end
                if e.go then e.go:call("set_DrawSelf", e.go_antes and true or false) end
            elseif e.modo == "escondido" then
                esconder(e.comp, false)
                if e.leon then
                    e.comp:call("setMesh", e.leon.mesh)
                    if e.leon.mat then e.comp:call("set_Material", e.leon.mat) end
                end
            end
        end)
        estado[key] = nil
    end
    registrar("desfeito")
end

local function definir(id)
    local f = id and POR_ID[id] or nil
    if (atual and atual.ficha) == f then return end
    if atual then desfazer() end
    atual = f and montar_plano(f) or nil
    visto, contagem, contagem_t = {}, -1, 0
    ossos, ossos_raiz = {}, nil
    proxima_varredura = 0
    registrar("personagem:", f and f.id or "leon")
end

local function ler_flag()
    local p = fs.read(ARQ_PERS)
    if p then
        p = p:gsub("%s", "")
        if p ~= ultima_flag then
            ultima_flag = p
            definir((p ~= "" and p ~= "0") and p or nil)
        end
    else
        local f = fs.read(ARQ_HUNK)
        if f and #f > 0 and f ~= ultima_flag then
            ultima_flag = f
            definir(f:sub(1, 1) == "1" and "hunk" or nil)
        end
    end
    local a = fs.read(ARQ_ARMAS)
    if a and #a > 0 then definir_armas(a:sub(1, 1) == "1") end
    local fv = fs.read(ARQ_FOV)
    fov_extra = (fv and tonumber((fv:gsub("%s", "")))) or 0
    local l = fs.read(ARQ_LASER)
    laser = l ~= nil and l:sub(1, 1) == "1"
end

-- ---------- Ossos do personagem ----------

local function montar_ossos()
    ossos, ossos_raiz = {}, nil
    if not atual then return end
    local tab = OSSOS[atual.ficha.id]
    if not tab then return end
    local s = cena()
    local root = s and s:call("findGameObject(System.String)", JOGADOR)
    if not root then return end
    local tr = root:call("get_Transform")
    for nome, v in pairs(tab) do
        local j = tr:call("getJointByName", nome)
        if j then ossos[#ossos + 1] = { j:add_ref(), Vector3f.new(v[1], v[2], v[3]) } end
    end
    ossos_raiz = root:get_address()
    registrar("ossos:", #ossos)
end

local function conferir_ossos()
    if not atual or not OSSOS[atual.ficha.id] then return end
    local s = cena()
    local root = s and s:call("findGameObject(System.String)", JOGADOR)
    if root and root:get_address() ~= ossos_raiz then montar_ossos() end
end

-- depois da animação e antes de desenhar: põe o comprimento de cada osso do personagem
re.on_pre_application_entry("LateUpdateBehavior", function()
    if not atual or #ossos == 0 then return end
    -- só escreve se o jogador ainda é o mesmo de quando os ossos foram guardados
    local ok, addr = pcall(function()
        local s = cena()
        local root = s and s:call("findGameObject(System.String)", JOGADOR)
        return root and root:get_address()
    end)
    if not ok or addr ~= ossos_raiz then ossos, ossos_raiz = {}, nil return end
    for i = 1, #ossos do
        local e = ossos[i]
        pcall(e[1].call, e[1], "set_LocalPosition", e[2])
    end
end)

-- ---------- Ocultar armas guardadas (coldre, costas, cintura) ----------
-- A arma na mão fica presa na junta R_Wep/L_Wep; as guardadas ficam em outras juntas.
local ocultar_armas = false
local armas_escondidas = {}
local MAOS = { R_Wep = true, L_Wep = true }

local function armas(root)
    if not root then return end
    local vistas = {}
    local c = root:call("get_Transform"):call("get_Child")
    while c do
        local go = c:call("get_GameObject")
        local n = go and go:call("get_Name")
        if n and n:sub(1, 3) == "arm" then
            local mesh = go:call("getComponent(System.Type)", T_MESH)
            if mesh then
                local key = mesh:get_address()
                vistas[key] = true
                local guardada = ocultar_armas and not MAOS[c:call("get_ParentJoint")]
                if guardada then
                    if mesh:call("get_DrawDefault") then mesh:call("set_DrawDefault", false) end
                    if not armas_escondidas[key] then armas_escondidas[key] = mesh:add_ref() end
                elseif armas_escondidas[key] then
                    mesh:call("set_DrawDefault", true)
                    armas_escondidas[key] = nil
                end
            end
        end
        c = c:call("get_Next")
    end
    -- arma que saiu do jogador: esquece sem chamar nada nela
    for key in pairs(armas_escondidas) do
        if not vistas[key] then armas_escondidas[key] = nil end
    end
end

local function mostrar_armas()
    for key, mesh in pairs(armas_escondidas) do
        pcall(mesh.call, mesh, "set_DrawDefault", true)
        armas_escondidas[key] = nil
    end
end

definir_armas = function(v)
    if v == ocultar_armas then return end
    ocultar_armas = v
    if not v then mostrar_armas() end
end

-- ---------- Campo de visão (FOV) ----------
-- O jogo reescreve a FOV todo quadro; somamos os graus extras logo antes de desenhar.
-- (Se o jogo não reescreveu, reaproveita a base guardada, para não ir somando sem parar.)
local fov_base, fov_ult, fov_cam = nil, nil, nil
re.on_pre_application_entry("BeginRendering", function()
    if fov_extra == 0 and not fov_ult then return end
    pcall(function()
        local cam = sdk.get_primary_camera()
        if not cam then fov_ult = nil return end
        local addr = cam:get_address()
        if addr ~= fov_cam then fov_cam, fov_ult = addr, nil end   -- câmera nova: base nova
        local f = cam:call("get_FOV")
        local nosso = fov_ult and math.abs(f - fov_ult) < 1e-4
        if fov_extra == 0 then
            -- desligou: se o valor ainda é o nosso, devolve a base do jogo
            if nosso then cam:call("set_FOV", fov_base) end
            fov_ult = nil
            return
        end
        local base = nosso and fov_base or f
        local n = math.min(base + fov_extra, 150)
        cam:call("set_FOV", n)
        fov_base, fov_ult = base, n
    end)
end)

-- ---------- Mira laser ----------
local raio = nil
local fisica, fisica_td = nil, nil

local function arma_na_mao(root)
    if not root then return nil end
    local c = root:call("get_Transform"):call("get_Child")
    while c do
        local go = c:call("get_GameObject")
        if go and go:call("get_Name"):sub(1, 3) == "arm" and c:call("get_ParentJoint") == "R_Wep"
                and go:call("get_DrawSelf") then
            return c
        end
        c = c:call("get_Next")
    end
end

-- A mira branca do jogo é a tela "Gui_ui2020": o jogo a liga (DrawSelf) só quando você puxa a mira.
-- Com o laser ligado ela serve de sinal de "mirando" e fica escondida (View invisível);
-- com o laser desligado volta a aparecer.
local mira_go, mira_view, mira_t = nil, nil, 0
local mira_escondida = false

local function achar_mira()
    if mira_go and os.clock() - mira_t < 2 then return end
    mira_t = os.clock()
    mira_go, mira_view = nil, nil
    local s = cena()
    local go = s and s:call("findGameObject(System.String)", "Gui_ui2020")
    local g = go and go:call("getComponent(System.Type)", T_GUI)
    if g then
        mira_go = go:add_ref()
        local v = g:call("get_View")
        -- esconder a View inteira não some com o desenho; esconde a peça "main" dentro dela
        local main = v and v:call("get_Child")
        mira_view = (main or v) and (main or v):add_ref()
    end
end

local function mirando()
    achar_mira()
    if not mira_go then return nil end
    local ok, d = pcall(mira_go.call, mira_go, "get_DrawSelf")
    return ok and d
end

local function mostrar_mira(sim)
    if mira_view then pcall(mira_view.call, mira_view, "set_Visible", sim) end
    mira_escondida = not sim
end

-- devolve true só quando desenhou o ponto (aí, e só aí, a mira branca é escondida)
local function desenhar_laser(root)
    local mir = mirando()
    if mir == false then return false end
    local arma = arma_na_mao(root)
    if not arma then return end
    local m = arma:call("getJointByName", "vfx_muzzle1")
    if not m then return end
    if not raio then
        raio = sdk.create_instance("via.physics.CastRayQuery"):add_ref()
        fisica = sdk.get_native_singleton("via.physics.System")
        fisica_td = sdk.find_type_definition("via.physics.System")
    end
    -- primeiro ponto atingido que NÃO seja do próprio jogador (ele tem colisão invisível na frente)
    local function do_jogador(r, i)
        local ok, eh = pcall(function()
            local tr = r:call("getContactCollidable(System.UInt32)", i):call("get_GameObject"):call("get_Transform")
            for _ = 1, 12 do
                if tr:call("get_GameObject"):call("get_Name") == JOGADOR then return true end
                tr = tr:call("get_Parent")
                if not tr then return false end
            end
            return false
        end)
        return ok and eh
    end
    local function lancar(de, ate)
        raio:call("setRay(via.vec3, via.vec3)", de, ate)
        raio:call("clearOptions"); raio:call("enableNearSort"); raio:call("enableAllHits")
        local r = sdk.call_native_func(fisica, fisica_td, "castRay(via.physics.CastRayQuery)", raio)
        local n = r and r:call("get_NumContactPoints") or 0
        for i = 0, math.min(n, 16) - 1 do
            if not do_jogador(r, i) then
                return r:call("getContactPoint(System.UInt32)", i):get_field("Position")
            end
        end
    end
    local ini = m:call("get_Position")
    -- O tiro do jogo vai para onde a MIRA (centro da câmera) aponta, não reto pelo cano:
    -- acha o ponto que a câmera está mirando e liga o cano até ele.
    local cam = sdk.get_primary_camera()
    local fim
    if cam then
        local ct = cam:call("get_GameObject"):call("get_Transform")
        local cp = ct:call("get_Position")
        local frente = ct:call("get_AxisZ") * -1.0
        local ate_cano = (ini - cp):dot(frente)            -- começa na altura do personagem (não bate nele)
        local de = cp + frente * math.max(ate_cano + 0.3, 0.5)
        fim = lancar(de, cp + frente * 100) or (cp + frente * 100)
    else
        local dir = m:call("get_AxisZ")
        fim = ini + dir * 60
    end
    local dirc = (fim - ini):normalized()
    -- só com a mira puxada: aí o cano aponta para o ponto da mira (arma abaixada aponta para outro lado)
    if mir == nil and cam and m:call("get_AxisZ"):dot(dirc) < 0.9 then return end
    -- se tiver algo entre o cano e o ponto mirado, o laser para ali
    -- (começa meio metro à frente: perto do cano o raio batia na própria arma/mão e dava um 2º ponto)
    local alvo = fim
    if (fim - ini):length() > 0.7 then alvo = lancar(ini + dirc * 0.5, fim) or fim end
    local b = draw.world_to_screen(alvo)
    -- feixe: segue a linha do cano, mas só começa onde sai da silhueta da arma na tela
    -- (o desenho fica por cima da imagem; sem isso a linha passaria por cima da arma)
    local a = nil
    local caixa = nil
    local js = arma:call("get_Joints")
    if js then
        for i = 0, js:get_size() - 1 do
            local sp = draw.world_to_screen(js:get_element(i):call("get_Position"))
            if sp then
                if not caixa then caixa = { sp.x, sp.y, sp.x, sp.y }
                else
                    caixa[1] = math.min(caixa[1], sp.x); caixa[2] = math.min(caixa[2], sp.y)
                    caixa[3] = math.max(caixa[3], sp.x); caixa[4] = math.max(caixa[4], sp.y)
                end
            end
        end
    end

    local function fora(sp)
        return sp and (not caixa or sp.x < caixa[1] - 2 or sp.x > caixa[3] + 2 or sp.y < caixa[2] - 2 or sp.y > caixa[4] + 2)
    end
    -- passos de 10 cm até sair da arma, depois refina de 1 em 1 cm (no máx. ~22 projeções)
    for k = 0, 12 do
        local sp = draw.world_to_screen(ini + dirc * (k * 0.1))
        if fora(sp) then
            a = sp
            for j = math.max(0, k * 10 - 9), k * 10 - 1 do
                local sp2 = draw.world_to_screen(ini + dirc * (j * 0.01))
                if fora(sp2) then a = sp2 break end
            end
            break
        end
    end
    if a and b and ((b.x - a.x) ^ 2 + (b.y - a.y) ^ 2) > 4 then
        -- começa transparente e vai ficando forte (esconde o começo que fica sobre a arma)
        local dx, dy = b.x - a.x, b.y - a.y
        local tam = math.sqrt(dx * dx + dy * dy)
        local rampa = math.min(70, tam * 0.5)
        local passos = 10
        for i = 0, passos - 1 do
            local t0, t1 = i / passos, (i + 1) / passos
            local alfa = math.floor(0xA0 * ((i + 0.5) / passos))
            draw.line(a.x + dx * t0 * rampa / tam, a.y + dy * t0 * rampa / tam,
                      a.x + dx * t1 * rampa / tam, a.y + dy * t1 * rampa / tam, (alfa << 24) | 0x0000FF)
        end
        draw.line(a.x + dx * rampa / tam, a.y + dy * rampa / tam, b.x, b.y, 0xA00000FF)
    end
    if b then
        draw.filled_circle(b.x, b.y, 8, 0x302020FF, 16)
        draw.filled_circle(b.x, b.y, 4, 0xFF3030FF, 16)
        draw.filled_circle(b.x, b.y, 1.5, 0xFFB0B0FF, 8)
        return true
    end
    return false
end

-- O jogo religa as peças escondidas sozinho (ex.: ao mirar com a luneta). Reforça a cada quadro.
local function reforcar()
    for _, e in pairs(estado) do
        if e.modo == "escondido" then
            local ok, dd = pcall(e.comp.call, e.comp, "get_DrawDefault")
            if ok and dd then pcall(e.comp.call, e.comp, "set_DrawDefault", false) end
        elseif e.go then
            local ok, d = pcall(e.go.call, e.go, "get_DrawSelf")
            if ok and not d then pcall(e.go.call, e.go, "set_DrawSelf", true) end
        end
    end
end


-- Troca de área, cutscene, morte ou menu: o objeto do jogador some ou é recriado.
-- Aí tudo que estava guardado do jogador antigo é ESQUECIDO (sem tocar nele) e recomeça do zero.
local raiz_addr = false
local function jogador()
    local s = cena()
    local root = s and s:call("findGameObject(System.String)", JOGADOR)
    local addr = root and root:get_address() or nil
    if addr ~= raiz_addr then
        if raiz_addr ~= false then registrar("jogador mudou:", tostring(addr)) end
        raiz_addr = addr
        estado = {}
        visto, contagem, contagem_t = {}, -1, 0
        ossos, ossos_raiz = {}, nil
        armas_escondidas = {}
        mira_go, mira_view, mira_t, mira_escondida = nil, nil, 0, false
    end
    return root
end

-- "Reset scripts" / descarregar: devolve a mira branca e as armas guardadas
-- avisa o trainer que o script rodou dentro do jogo
pcall(fs.write, PASTA .. "carregado.txt", "1.0.0")

re.on_script_reset(function()
    pcall(mostrar_mira, true)
    pcall(mostrar_armas)
end)

re.on_frame(function()
    local okj, root = pcall(jogador)
    if not okj then root = nil end
    if atual and root then reforcar() end
    if ocultar_armas and root then pcall(armas, root) end
    local desenhou = false
    if laser and root then
        local ok, d = pcall(desenhar_laser, root)
        desenhou = ok and d
    end
    -- mira branca: escondida só enquanto o ponto do laser está na tela (o jogo a religa todo quadro)
    if desenhou then pcall(mostrar_mira, false)
    elseif mira_escondida then pcall(mostrar_mira, true) end
    local t = os.clock()
    if t >= proxima_flag then
        proxima_flag = t + 0.5
        pcall(ler_flag)
    end
    if atual and root and t >= proxima_varredura then
        proxima_varredura = t + 0.5
        pcall(conferir_ossos)
        local ok, e = pcall(varrer)
        if not ok then registrar("erro varrer:", e)
        else for _, st in pairs(estado) do pcall(concluir, st) end end
    end
end)

local NOMES = { "Leon (normal)" }
for _, f in ipairs(FICHAS) do NOMES[#NOMES + 1] = f.nome end

re.on_draw_ui(function()
    if imgui.tree_node("REQUIEM//X") then
        local sel = atual and (atual.ficha.i + 1) or 1
        local mudou, novo = imgui.combo("Personagem", sel, NOMES)
        if mudou then
            local id = novo > 1 and FICHAS[novo - 1].id or "0"
            fs.write(ARQ_PERS, id)
        end
        local m2, v2 = imgui.checkbox("Ocultar armas guardadas (costas/coldre)", ocultar_armas)
        if m2 then
            fs.write(ARQ_ARMAS, v2 and "1" or "0")
            definir_armas(v2)
        end
        local m3, v3 = imgui.slider_int("FOV extra (graus)", fov_extra, 0, 60)
        if m3 then fov_extra = v3; fs.write(ARQ_FOV, tostring(v3)) end
        local m4, v4 = imgui.checkbox("Mira laser", laser)
        if m4 then laser = v4; fs.write(ARQ_LASER, v4 and "1" or "0") end
        local n = 0
        for _ in pairs(estado) do n = n + 1 end
        imgui.text("Partes trocadas: " .. n)
        imgui.tree_pop()
    end
end)
