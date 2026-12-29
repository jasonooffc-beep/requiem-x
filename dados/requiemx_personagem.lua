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
local ARQ_OSSOS = PASTA .. "ossos.txt"    -- "0" = NÃO mexe nos ossos (para isolar crash); vazio/"1" = mexe
local ARQ_POSTURA = PASTA .. "postura.txt"  -- 0 a 100: quanto endireitar a coluna das skins portadas (vazio = 100)
local ARQ_CMD = PASTA .. "cmd.lua"        -- ponte de testes (só com requiemx/dev.txt presente)
local ARQ_OUT = PASTA .. "out.txt"
local ARQ_DLC = PASTA .. "dlc.txt"        -- ids das fichas DLC cujos arquivos o trainer achou no jogo
local ARQ_HOLO = PASTA .. "holograma.txt"  -- "0" = troca sem o efeito de holograma
local ARQ_IDIOMA = PASTA .. "idioma.txt"  -- "pt" ou "en" (o trainer grava); sem arquivo = inglês
local EN = "en"          -- idioma do menu: "pt", "en" ou "es"
local L
do
    local ES = { ["Original (default)"] = "Original (normal)", ["Character"] = "Personaje", ["Hide holstered weapons (back/holster)"] = "Ocultar armas guardadas (espalda/funda)", ["Extra FOV (degrees)"] = "FOV adicional (grados)", ["Laser sight"] = "Mira láser", ["Laser color"] = "Color del láser", ["Red"] = "Rojo", ["Green"] = "Verde", ["Blue"] = "Azul", ["Purple"] = "Morado", ["Body proportions (bones)"] = "Proporciones del cuerpo (huesos)", ["Hologram when swapping characters"] = "Holograma al cambiar de personaje", ["Grace's movement for women"] = "Movimiento de Grace en las mujeres", ["Upright posture"] = "Postura erguida", ["Swapped parts: "] = "Partes cambiadas: ", ["Blonde woman in coat"] = "Rubia con abrigo", ["Commander (HUNK)"] = "Comandante (HUNK)", ["Grace - blue jacket"] = "Grace - chaqueta azul", ["Leon - RPD uniform"] = "Leon - uniforme de la RPD", ["Leon - fur jacket (DLC)"] = "Leon - chaqueta de piel (DLC)", ["Leon - shirt and jacket (DLC)"] = "Leon - camisa y chaqueta (DLC)", ["Leon - tactical vest (DLC)"] = "Leon - chaleco táctico (DLC)", ["Mercenary"] = "Mercenario", ["Old man with lens helmet"] = "Anciano del casco con lentes", ["Pale woman"] = "Mujer pálida", }  -- gerado por ferramentas/idiomas.py
    L = function(pt, en) if EN == "pt" then return pt end return EN == "es" and ES[en] or en end
end

-- ---------- Fichas ----------
-- partes: "aa/bb" = parte do próprio modelo base; "XXXX:aa/bb" = parte de outro modelo.
-- manter: categorias do Leon que ficam como estão (o resto que não recebe parte é escondido).
local FICHAS = {
    -- p/ jogar com a Grace. Sem o casaco (45): a física dele (tecido/regras dos ossos) não existe na Grace
    -- e ele fica deformado; sem_pelo desliga a pelagem da Grace que ficaria por cima das peças do Leon.
    -- ossos_jogador: juntas que ficam com a medida do próprio jogador (clavícula e origem do braço da
    -- Grace: a pose de mira dela foi feita para esses ombros; do ombro ao pulso os dois quase não mudam)
    { id = "leon",      nome = "Leon", nome_en = "Leon", base = "0100", nao_em = "cp_A000", sem_pelo = true,
      ossos_jogador = { "R_Arm_Clavicle", "L_Arm_Clavicle", "R_Arm_Upper", "L_Arm_Upper" },
      -- ao mirar: câmera um pouco para a direita/cima/trás (o Leon é maior e tampava a mira) e a mão
      -- gira o mínimo para o cano apontar para o centro da mira (a pose de mira é a da Grace)
      camera_mira = { dir = 0.12, cima = 0.06, tras = 0.10 }, corrigir_arma = true,
      partes = { "01/00", "02/00", "10/00", "20/00", "21/00", "40/00", "50/00" } },
    { id = "hunk",      nome = "Comandante (HUNK)", nome_en = "Commander (HUNK)",          base = "0900",
      partes = { "01/00", "02/00", "10/01", "40/00", "50/00" } },
    { id = "leon_0153", nome = "Leon - uniforme RPD", nome_en = "Leon - RPD uniform",             base = "0153",
      partes = { "01/00", "02/00", "40/00", "50/00" }, manter = { "09", "10", "20" } },
    { id = "grace",     nome = "Grace", nome_en = "Grace",                      base = "0200",
      partes = { "01/00", "02/00", "10/00", "21/03", "40/01", "45/00", "50/00" } },   -- 40/01: camisa feita p/ ir sob a jaqueta; 21/03: cabelo sem física
    { id = "grace_fbi", nome = "Grace - jaqueta azul", nome_en = "Grace - blue jacket",        base = "0250",
      partes = { "01/00", "02/00", "0200:10/00", "0200:21/03", "40/00", "45/00", "50/00" } },
    { id = "sherry",    nome = "Sherry", nome_en = "Sherry",                     base = "0600",
      partes = { "01/00", "02/00", "10/00", "20/00", "21/00", "40/00", "50/00", "15/00" } },
    { id = "ch5100",    nome = "Velho do capacete de lente", nome_en = "Old man with lens helmet", base = "5100",
      partes = { "01/00", "02/00", "10/00", "15/00", "20/00", "40/00", "45/00", "50/00" } },
    { id = "ch1800",    nome = "Loira de casaco", nome_en = "Blonde woman in coat",            base = "1800",
      partes = { "01/00", "10/00", "20/00", "21/00", "40/00", "45/00", "50/00", "42/00" } },
    { id = "ch1300",    nome = "Mulher pálida", nome_en = "Pale woman",              base = "1300",
      partes = { "01/00", "02/00", "10/00", "20/00", "21/00", "50/00", "55/00" } },
    { id = "merc",      nome = "Mercenário", nome_en = "Mercenary",                 base = "4070",
      partes = { "10/10", "40/10", "45/10", "50/10" }, manter = { "01", "02" } },
    -- roupas DLC do Leon: só valem para quem tem a DLC (o trainer confere os .pak e lista em dlc.txt)
    { id = "leon_0150", nome = "Leon - camisa e jaqueta (DLC)", nome_en = "Leon - shirt and jacket (DLC)", base = "0150", dlc = true,
      partes = { "01/00", "02/00", "40/00", "45/00", "50/00" }, manter = { "09", "10", "20" } },
    { id = "leon_0151", nome = "Leon - colete tático (DLC)", nome_en = "Leon - tactical vest (DLC)", base = "0151", dlc = true,
      partes = { "40/00", "50/00" }, manter = { "01", "02", "09", "10", "20" } },
    { id = "leon_0152", nome = "Leon - jaqueta de pelo (DLC)", nome_en = "Leon - fur jacket (DLC)", base = "0152", dlc = true,
      partes = { "01/00", "02/00", "40/00", "45/00", "50/00" }, manter = { "09", "10", "20" } },
}
local DLC_OK = {}          -- id -> true (lido de dlc.txt)
local function liberada(f) return f and (not f.dlc or DLC_OK[f.id]) end
-- Comprimento de repouso de cada osso (posição local), lido dos .mesh de cada personagem
-- (ferramentas\ossos_mesh.py). Aplicado no esqueleto do Leon a cada quadro, para o corpo
-- ficar com as proporções do personagem e não esticado no tamanho do Leon.
local OSSOS = {
    hunk = {R_Leg_Upper={-0.0507,0.0976,0.0036}, R_Leg_Lower={-0.3733,-0.0,0.0}, R_Leg_Ankle={-0.4385,0.0,-0.0}, R_Leg_Foot={-0.0763,0.0,0.0}, R_Leg_Toes={-0.1181,0.0,0.0}, Spine_0={0.0,0.0,0.0}, Spine_1={0.1799,0.0,0.0}, Spine_2={0.1797,-0.0,0.0}, R_Arm_Clavicle={0.1273,0.022,0.0474}, R_Arm_Upper={-0.182,-0.0,0.0}, R_Arm_Lower={-0.2747,0.0,0.0}, R_Arm_Hand={-0.2589,0.0,-0.0}, R_Hand_Palm={-0.0283,0.0082,0.0163}, R_Hand_PinkyF_1={-0.0647,-0.0002,0.0214}, R_Hand_PinkyF_2={-0.0276,-0.0,0.0}, R_Hand_PinkyF_3={-0.0229,0.0,0.0}, R_Hand_RingF_1={-0.0717,-0.0024,0.0003}, R_Hand_RingF_2={-0.0368,0.0,0.0}, R_Hand_RingF_3={-0.0268,0.0,0.0}, R_Hand_ThumbF_1={-0.0256,0.0139,-0.0182}, R_Hand_ThumbF_2={-0.0551,0.0,0.0}, R_Hand_ThumbF_3={-0.0343,0.0,-0.0}, R_Hand_MiddleF_1={-0.1031,0.016,-0.0099}, R_Hand_MiddleF_2={-0.0422,0.0,0.0}, R_Hand_MiddleF_3={-0.0289,-0.0,0.0}, R_Hand_IndexF_1={-0.0995,0.0159,-0.0345}, R_Hand_IndexF_2={-0.0396,-0.0,0.0}, R_Hand_IndexF_3={-0.0268,0.0,-0.0}, L_Arm_Clavicle={0.1273,-0.022,0.0474}, L_Arm_Upper={0.182,0.0,0.0}, L_Arm_Lower={0.2747,0.0,0.0}, L_Arm_Hand={0.2589,0.0,0.0}, L_Hand_MiddleF_1={0.1031,-0.016,0.0099}, L_Hand_MiddleF_2={0.0422,0.0,-0.0}, L_Hand_MiddleF_3={0.0289,0.0,0.0}, L_Hand_Palm={0.0283,-0.0082,-0.0163}, L_Hand_RingF_1={0.0717,0.0024,-0.0003}, L_Hand_RingF_2={0.0368,-0.0,0.0}, L_Hand_RingF_3={0.0268,-0.0,0.0}, L_Hand_PinkyF_1={0.0647,0.0002,-0.0214}, L_Hand_PinkyF_2={0.0276,-0.0,0.0}, L_Hand_PinkyF_3={0.0229,0.0,0.0}, L_Hand_ThumbF_1={0.0256,-0.0139,0.0182}, L_Hand_ThumbF_2={0.0551,0.0,-0.0}, L_Hand_ThumbF_3={0.0343,0.0,-0.0}, L_Hand_IndexF_1={0.0995,-0.0159,0.0345}, L_Hand_IndexF_2={0.0396,0.0,-0.0}, L_Hand_IndexF_3={0.0268,0.0,0.0}, Neck_0={0.166,0.0,0.0}, Neck_1={0.083,0.0,0.0}, Head_0={0.0833,0.0,0.0}, L_Leg_Upper={-0.0507,-0.0976,0.0036}, L_Leg_Lower={0.3733,-0.0,0.0}, L_Leg_Ankle={0.4385,0.0,0.0}, L_Leg_Foot={0.0763,0.0,0.0}, L_Leg_Toes={0.1181,0.0,0.0}},
    leon_0153 = {R_Leg_Upper={-0.0507,0.0976,0.0036}, R_Leg_Lower={-0.3733,-0.0,0.0}, R_Leg_Ankle={-0.4385,-0.0,0.0}, R_Leg_Foot={-0.0763,-0.0,-0.0}, R_Leg_Toes={-0.1181,-0.0,0.0}, R_Leg_ToesEnd={-0.2382,0.0,-0.0013}, Spine_0={0.0,0.0,-0.0}, Spine_1={0.1799,0.0,-0.0}, Spine_2={0.1797,-0.0,0.0}, R_Arm_Clavicle={0.1273,0.022,0.0474}, R_Arm_Upper={-0.182,-0.0,-0.0}, R_Arm_Lower={-0.2747,0.0,0.0}, R_Arm_Hand={-0.2589,0.0,0.0}, R_Hand_Palm={-0.0283,0.0082,0.0163}, R_Hand_PinkyF_1={-0.0647,-0.0002,0.0214}, R_Hand_PinkyF_2={-0.0276,-0.0,0.0}, R_Hand_PinkyF_3={-0.0229,0.0,0.0}, R_Hand_RingF_1={-0.0717,-0.0024,0.0003}, R_Hand_RingF_2={-0.0368,0.0,0.0}, R_Hand_RingF_3={-0.0268,0.0,-0.0}, R_Hand_ThumbF_1={-0.0256,0.0139,-0.0182}, R_Hand_ThumbF_2={-0.0551,-0.0,-0.0}, R_Hand_ThumbF_3={-0.0343,0.0,0.0}, R_Hand_MiddleF_1={-0.1031,0.016,-0.0099}, R_Hand_MiddleF_2={-0.0422,-0.0,0.0}, R_Hand_MiddleF_3={-0.0289,0.0,-0.0}, R_Hand_IndexF_1={-0.0995,0.0159,-0.0345}, R_Hand_IndexF_2={-0.0396,-0.0,-0.0}, R_Hand_IndexF_3={-0.0268,0.0,0.0}, L_Arm_Clavicle={0.1273,-0.022,0.0474}, L_Arm_Upper={0.182,0.0,0.0}, L_Arm_Lower={0.2747,-0.0,0.0}, L_Arm_Hand={0.2589,0.0,0.0}, L_Hand_MiddleF_1={0.1031,-0.016,0.0099}, L_Hand_MiddleF_2={0.0422,0.0,0.0}, L_Hand_MiddleF_3={0.0289,-0.0,0.0}, L_Hand_Palm={0.0283,-0.0082,-0.0163}, L_Hand_RingF_1={0.0717,0.0024,-0.0003}, L_Hand_RingF_2={0.0368,0.0,-0.0}, L_Hand_RingF_3={0.0268,-0.0,0.0}, L_Hand_PinkyF_1={0.0647,0.0002,-0.0214}, L_Hand_PinkyF_2={0.0276,-0.0,-0.0}, L_Hand_PinkyF_3={0.0229,-0.0,0.0}, L_Hand_ThumbF_1={0.0256,-0.0139,0.0182}, L_Hand_ThumbF_2={0.0551,0.0,0.0}, L_Hand_ThumbF_3={0.0343,0.0,-0.0}, L_Hand_IndexF_1={0.0995,-0.0159,0.0345}, L_Hand_IndexF_2={0.0396,-0.0,0.0}, L_Hand_IndexF_3={0.0268,0.0,-0.0}, Neck_0={0.166,-0.0,0.0}, Neck_1={0.083,-0.0,0.0}, Head_0={0.0833,0.0,-0.0}, L_Leg_Upper={-0.0507,-0.0976,0.0036}, L_Leg_Lower={0.3733,-0.0,-0.0}, L_Leg_Ankle={0.4385,-0.0,-0.0}, L_Leg_Foot={0.0763,0.0,0.0}, L_Leg_Toes={0.1181,-0.0,-0.0}, L_Leg_ToesEnd={0.2382,-0.0,0.0013}},
    grace = {R_Leg_Upper={-0.0341,0.0919,-0.0061}, R_Leg_Lower={-0.4096,0.0,0.0}, R_Leg_Ankle={-0.4088,0.0,-0.0}, R_Leg_Foot={-0.063,-0.0,-0.0}, R_Leg_Toes={-0.1129,0.0,-0.0}, Spine_0={0.0,0.0,0.0}, Spine_1={0.1484,0.0,-0.0}, Spine_2={0.1729,0.0,-0.0}, R_Arm_Clavicle={0.104,0.0396,0.0358}, R_Arm_Upper={-0.1233,0.0,0.0}, R_Arm_Lower={-0.2834,-0.0,0.0}, R_Arm_Hand={-0.2352,-0.0,-0.0}, R_Hand_Palm={-0.0222,0.0085,0.0091}, R_Hand_PinkyF_1={-0.0542,0.0074,0.0152}, R_Hand_PinkyF_2={-0.0255,0.0,0.0}, R_Hand_PinkyF_3={-0.0188,-0.0,0.0}, R_Hand_RingF_1={-0.0626,-0.0023,0.0013}, R_Hand_RingF_2={-0.0324,0.0,0.0}, R_Hand_RingF_3={-0.0213,-0.0,0.0}, R_Hand_ThumbF_1={-0.0255,0.0169,-0.0192}, R_Hand_ThumbF_2={-0.0374,0.0,-0.0}, R_Hand_ThumbF_3={-0.0274,0.0,-0.0}, R_Hand_MiddleF_1={-0.0862,0.0061,-0.0129}, R_Hand_MiddleF_2={-0.0368,0.0,0.0}, R_Hand_MiddleF_3={-0.0245,0.0,0.0}, R_Hand_IndexF_1={-0.0813,0.0051,-0.033}, R_Hand_IndexF_2={-0.0372,0.0,0.0}, R_Hand_IndexF_3={-0.0215,0.0,0.0}, L_Arm_Clavicle={0.104,-0.0396,0.0358}, L_Arm_Upper={0.1233,0.0,-0.0}, L_Arm_Lower={0.2834,-0.0,-0.0}, L_Arm_Hand={0.2352,0.0,0.0}, L_Hand_MiddleF_1={0.0862,-0.0061,0.0129}, L_Hand_MiddleF_2={0.0368,0.0,0.0}, L_Hand_MiddleF_3={0.0245,0.0,0.0}, L_Hand_Palm={0.0222,-0.0085,-0.0091}, L_Hand_RingF_1={0.0626,0.0023,-0.0013}, L_Hand_RingF_2={0.0324,0.0,0.0}, L_Hand_RingF_3={0.0213,0.0,0.0}, L_Hand_PinkyF_1={0.0542,-0.0074,-0.0152}, L_Hand_PinkyF_2={0.0255,0.0,0.0}, L_Hand_PinkyF_3={0.0188,-0.0,0.0}, L_Hand_ThumbF_1={0.0255,-0.0169,0.0192}, L_Hand_ThumbF_2={0.0374,-0.0,0.0}, L_Hand_ThumbF_3={0.0274,0.0,0.0}, L_Hand_IndexF_1={0.0813,-0.0051,0.033}, L_Hand_IndexF_2={0.0372,0.0,0.0}, L_Hand_IndexF_3={0.0215,0.0,0.0}, Neck_0={0.1605,0.0,0.0}, Neck_1={0.0668,0.0,0.0}, Head_0={0.0635,-0.0,0.0}, L_Leg_Upper={-0.0341,-0.0919,-0.0061}, L_Leg_Lower={0.4096,0.0,-0.0}, L_Leg_Ankle={0.4088,-0.0,-0.0}, L_Leg_Foot={0.063,0.0,0.0}, L_Leg_Toes={0.1129,0.0,0.0}},
    grace_fbi = {R_Leg_Upper={-0.0341,0.0919,-0.0061}, R_Leg_Lower={-0.4096,0.0,0.0}, R_Leg_Ankle={-0.4088,0.0,-0.0}, R_Leg_Foot={-0.063,-0.0,0.0}, R_Leg_Toes={-0.1129,-0.0,0.0}, R_Leg_ToesEnd={-0.1029,0.0,0.0}, Spine_0={0.0,0.0,0.0}, Spine_1={0.1484,0.0,-0.0}, Spine_2={0.1729,0.0,-0.0}, R_Arm_Clavicle={0.104,0.0396,0.0358}, R_Arm_Upper={-0.1233,0.0,0.0}, R_Arm_Lower={-0.2834,-0.0,0.0}, R_Arm_Hand={-0.2352,-0.0,-0.0}, R_Hand_Palm={-0.0222,0.0085,0.0091}, R_Hand_PinkyF_1={-0.0542,0.0074,0.0152}, R_Hand_PinkyF_2={-0.0255,-0.0,-0.0}, R_Hand_PinkyF_3={-0.0188,0.0,0.0}, R_Hand_RingF_1={-0.0626,-0.0023,0.0013}, R_Hand_RingF_2={-0.0324,0.0,-0.0}, R_Hand_RingF_3={-0.0213,-0.0,0.0}, R_Hand_ThumbF_1={-0.0255,0.0169,-0.0192}, R_Hand_ThumbF_2={-0.0374,0.0,0.0}, R_Hand_ThumbF_3={-0.0274,0.0,0.0}, R_Hand_MiddleF_1={-0.0862,0.0061,-0.0129}, R_Hand_MiddleF_2={-0.0368,0.0,0.0}, R_Hand_MiddleF_3={-0.0245,-0.0,0.0}, R_Hand_IndexF_1={-0.0813,0.0051,-0.033}, R_Hand_IndexF_2={-0.0372,0.0,0.0}, R_Hand_IndexF_3={-0.0215,-0.0,-0.0}, L_Arm_Clavicle={0.104,-0.0396,0.0358}, L_Arm_Upper={0.1233,0.0,-0.0}, L_Arm_Lower={0.2834,-0.0,-0.0}, L_Arm_Hand={0.2352,0.0,0.0}, L_Hand_MiddleF_1={0.0862,-0.0061,0.0129}, L_Hand_MiddleF_2={0.0368,0.0,0.0}, L_Hand_MiddleF_3={0.0245,-0.0,0.0}, L_Hand_Palm={0.0222,-0.0085,-0.0091}, L_Hand_RingF_1={0.0626,0.0023,-0.0013}, L_Hand_RingF_2={0.0324,-0.0,-0.0}, L_Hand_RingF_3={0.0213,0.0,0.0}, L_Hand_PinkyF_1={0.0542,-0.0074,-0.0152}, L_Hand_PinkyF_2={0.0255,-0.0,0.0}, L_Hand_PinkyF_3={0.0188,0.0,0.0}, L_Hand_ThumbF_1={0.0255,-0.0169,0.0192}, L_Hand_ThumbF_2={0.0374,0.0,-0.0}, L_Hand_ThumbF_3={0.0274,0.0,0.0}, L_Hand_IndexF_1={0.0813,-0.0051,0.033}, L_Hand_IndexF_2={0.0372,0.0,0.0}, L_Hand_IndexF_3={0.0215,0.0,-0.0}, Neck_0={0.1605,0.0,0.0}, Neck_1={0.0668,0.0,0.0}, Head_0={0.0635,-0.0,0.0}, L_Leg_Upper={-0.0341,-0.0919,-0.0061}, L_Leg_Lower={0.4096,0.0,-0.0}, L_Leg_Ankle={0.4088,-0.0,-0.0}, L_Leg_Foot={0.063,0.0,0.0}, L_Leg_Toes={0.1129,0.0,0.0}, L_Leg_ToesEnd={0.1029,-0.0,0.0}},
    sherry = {R_Leg_Upper={-0.0438,0.0799,-0.0048}, R_Leg_Lower={-0.401,0.0,0.0}, R_Leg_Ankle={-0.4096,-0.0,0.0}, R_Leg_Foot={-0.0505,0.0,0.0}, R_Leg_Toes={-0.1265,0.0,0.0}, R_Leg_ToesEnd={-0.0643,0.0,0.0}, Spine_0={0.0,0.0,0.0}, Spine_1={0.1482,0.0,-0.0}, Spine_2={0.1534,-0.0,0.0}, R_Arm_Clavicle={0.1383,0.0412,0.0213}, R_Arm_Upper={-0.1186,-0.0,-0.0}, R_Arm_Lower={-0.2721,0.0,0.0}, R_Arm_Hand={-0.2359,0.0,0.0}, R_Hand_Palm={-0.0227,0.0056,0.0192}, R_Hand_PinkyF_1={-0.0464,-0.0009,0.009}, R_Hand_PinkyF_2={-0.022,-0.0,0.0}, R_Hand_PinkyF_3={-0.0168,0.0,0.0}, R_Hand_RingF_1={-0.0525,-0.0016,-0.0094}, R_Hand_RingF_2={-0.0305,0.0,0.0}, R_Hand_RingF_3={-0.0227,0.0,0.0}, R_Hand_ThumbF_1={-0.0221,0.0261,-0.0159}, R_Hand_ThumbF_2={-0.0301,-0.0,-0.0}, R_Hand_ThumbF_3={-0.025,-0.0,-0.0}, R_Hand_MiddleF_1={-0.0831,0.0196,0.0045}, R_Hand_MiddleF_2={-0.0338,0.0,0.0}, R_Hand_MiddleF_3={-0.0214,0.0,0.0}, R_Hand_IndexF_1={-0.0821,0.027,-0.0151}, R_Hand_IndexF_2={-0.0316,0.0,0.0}, R_Hand_IndexF_3={-0.0213,0.0,0.0}, L_Arm_Clavicle={0.1383,-0.0412,0.0213}, L_Arm_Upper={0.1186,0.0,0.0}, L_Arm_Lower={0.2721,0.0,-0.0}, L_Arm_Hand={0.2359,0.0,-0.0}, L_Hand_MiddleF_1={0.0831,-0.0196,-0.0045}, L_Hand_MiddleF_2={0.0338,0.0,0.0}, L_Hand_MiddleF_3={0.0214,-0.0,0.0}, L_Hand_Palm={0.0227,-0.0056,-0.0192}, L_Hand_RingF_1={0.0525,0.0016,0.0094}, L_Hand_RingF_2={0.0305,0.0,0.0}, L_Hand_RingF_3={0.0227,0.0,0.0}, L_Hand_PinkyF_1={0.0464,0.0009,-0.009}, L_Hand_PinkyF_2={0.022,0.0,0.0}, L_Hand_PinkyF_3={0.0168,-0.0,0.0}, L_Hand_ThumbF_1={0.0221,-0.0261,0.0159}, L_Hand_ThumbF_2={0.0301,0.0,0.0}, L_Hand_ThumbF_3={0.025,-0.0,0.0}, L_Hand_IndexF_1={0.0821,-0.027,0.0151}, L_Hand_IndexF_2={0.0316,0.0,0.0}, L_Hand_IndexF_3={0.0213,0.0,0.0}, Neck_0={0.1751,0.0,0.0}, Neck_1={0.0573,0.0,0.0}, Head_0={0.0625,0.0,0.0}, L_Leg_Upper={-0.0438,-0.0799,-0.0048}, L_Leg_Lower={0.401,0.0,0.0}, L_Leg_Ankle={0.4096,0.0,0.0}, L_Leg_Foot={0.0505,-0.0,0.0}, L_Leg_Toes={0.1265,0.0,0.0}, L_Leg_ToesEnd={0.0643,0.0,0.0}},
    ch5100 = {R_Leg_Upper={-0.1168,0.1453,0.0132}, R_Leg_Lower={-0.4703,-0.0,0.0}, R_Leg_Ankle={-0.5258,-0.0,0.0}, R_Leg_Foot={-0.0976,-0.0,-0.0}, R_Leg_Toes={-0.1909,0.0,0.0}, R_Leg_ToesEnd={-0.1779,0.0,0.0}, Spine_0={0.0,0.0,0.0}, Spine_1={0.209,0.0,-0.0}, Spine_2={0.1832,-0.0,-0.0}, R_Arm_Clavicle={0.196,0.0378,0.0414}, R_Arm_Upper={-0.2174,0.0,0.0}, R_Arm_Lower={-0.3674,-0.0,-0.0}, R_Arm_Hand={-0.3526,0.0,-0.0}, R_Hand_Palm={-0.0436,0.0059,0.0232}, R_Hand_PinkyF_1={-0.0531,0.0062,0.0268}, R_Hand_PinkyF_2={-0.0397,-0.0,-0.0}, R_Hand_PinkyF_3={-0.0256,-0.0,0.0}, R_Hand_RingF_1={-0.0656,0.0,0.0}, R_Hand_RingF_2={-0.0498,0.0,-0.0}, R_Hand_RingF_3={-0.0321,-0.0,0.0}, R_Hand_ThumbF_1={-0.0288,0.0407,-0.0309}, R_Hand_ThumbF_2={-0.0479,0.0,0.0}, R_Hand_ThumbF_3={-0.0387,0.0,0.0}, R_Hand_MiddleF_1={-0.1182,0.0033,-0.0118}, R_Hand_MiddleF_2={-0.0533,0.0,-0.0}, R_Hand_MiddleF_3={-0.0352,0.0,0.0}, R_Hand_IndexF_1={-0.1113,0.0085,-0.0472}, R_Hand_IndexF_2={-0.0507,0.0,0.0}, R_Hand_IndexF_3={-0.031,0.0,0.0}, L_Arm_Clavicle={0.196,-0.0378,0.0414}, L_Arm_Upper={0.2174,0.0,-0.0}, L_Arm_Lower={0.3674,0.0,0.0}, L_Arm_Hand={0.3526,-0.0,0.0}, L_Hand_MiddleF_1={0.1182,-0.0033,0.0118}, L_Hand_MiddleF_2={0.0533,0.0,0.0}, L_Hand_MiddleF_3={0.0352,-0.0,0.0}, L_Hand_Palm={0.0436,-0.0059,-0.0232}, L_Hand_RingF_1={0.0656,0.0,0.0}, L_Hand_RingF_2={0.0498,-0.0,0.0}, L_Hand_RingF_3={0.0321,0.0,-0.0}, L_Hand_PinkyF_1={0.0531,-0.0062,-0.0268}, L_Hand_PinkyF_2={0.0397,0.0,0.0}, L_Hand_PinkyF_3={0.0256,-0.0,-0.0}, L_Hand_ThumbF_1={0.0288,-0.0407,0.0309}, L_Hand_ThumbF_2={0.0479,0.0,0.0}, L_Hand_ThumbF_3={0.0387,-0.0,0.0}, L_Hand_IndexF_1={0.1113,-0.0085,0.0472}, L_Hand_IndexF_2={0.0507,0.0,-0.0}, L_Hand_IndexF_3={0.031,-0.0,-0.0}, Neck_0={0.2624,0.0,-0.0}, Neck_1={0.0749,0.0,0.0}, Head_0={0.0817,0.0,-0.0}, L_Leg_Upper={-0.1168,-0.1453,0.0132}, L_Leg_Lower={0.4703,0.0,0.0}, L_Leg_Ankle={0.5258,0.0,0.0}, L_Leg_Foot={0.0976,-0.0,0.0}, L_Leg_Toes={0.1909,0.0,0.0}, L_Leg_ToesEnd={0.1779,0.0,0.0}},
    ch1800 = {R_Leg_Upper={-0.0359,0.0967,-0.0064}, R_Leg_Lower={-0.4307,0.0,0.0}, R_Leg_Ankle={-0.4299,0.0,0.0}, R_Leg_Foot={-0.0662,0.0,0.0}, R_Leg_Toes={-0.1187,-0.0,0.0}, R_Leg_ToesEnd={-0.2269,-0.0,-0.0001}, Spine_0={0.0,0.0,0.0}, Spine_1={0.156,0.0,0.0}, Spine_2={0.1818,0.0,0.0}, R_Arm_Clavicle={0.1093,0.0417,0.0377}, R_Arm_Upper={-0.1296,0.0,0.0}, R_Arm_Lower={-0.298,0.0,0.0}, R_Arm_Hand={-0.2473,0.0,0.0}, R_Hand_Palm={-0.0233,0.0089,0.0095}, R_Hand_PinkyF_1={-0.057,0.0078,0.016}, R_Hand_PinkyF_2={-0.0268,-0.0,0.0}, R_Hand_PinkyF_3={-0.0198,-0.0,0.0}, R_Hand_RingF_1={-0.0658,-0.0024,0.0014}, R_Hand_RingF_2={-0.0341,0.0,0.0}, R_Hand_RingF_3={-0.0224,0.0,0.0}, R_Hand_ThumbF_1={-0.0268,0.0178,-0.0202}, R_Hand_ThumbF_2={-0.0393,-0.0,0.0}, R_Hand_ThumbF_3={-0.0288,0.0,0.0}, R_Hand_MiddleF_1={-0.0906,0.0064,-0.0136}, R_Hand_MiddleF_2={-0.0387,-0.0,0.0}, R_Hand_MiddleF_3={-0.0257,-0.0,0.0}, R_Hand_IndexF_1={-0.0855,0.0054,-0.0347}, R_Hand_IndexF_2={-0.0391,0.0,-0.0}, R_Hand_IndexF_3={-0.0226,-0.0,0.0}, L_Arm_Clavicle={0.1093,-0.0417,0.0377}, L_Arm_Upper={0.1296,0.0,0.0}, L_Arm_Lower={0.298,-0.0,0.0}, L_Arm_Hand={0.2473,0.0,0.0}, L_Hand_MiddleF_1={0.0906,-0.0064,0.0136}, L_Hand_MiddleF_2={0.0387,0.0,-0.0}, L_Hand_MiddleF_3={0.0257,-0.0,0.0}, L_Hand_Palm={0.0233,-0.0089,-0.0095}, L_Hand_RingF_1={0.0658,0.0024,-0.0014}, L_Hand_RingF_2={0.0341,0.0,0.0}, L_Hand_RingF_3={0.0224,0.0,-0.0}, L_Hand_PinkyF_1={0.057,-0.0078,-0.016}, L_Hand_PinkyF_2={0.0268,0.0,0.0}, L_Hand_PinkyF_3={0.0198,0.0,0.0}, L_Hand_ThumbF_1={0.0268,-0.0178,0.0202}, L_Hand_ThumbF_2={0.0393,-0.0,0.0}, L_Hand_ThumbF_3={0.0288,0.0,-0.0}, L_Hand_IndexF_1={0.0855,-0.0054,0.0347}, L_Hand_IndexF_2={0.0391,0.0,-0.0}, L_Hand_IndexF_3={0.0226,0.0,-0.0}, Neck_0={0.1688,0.0,0.0}, Neck_1={0.0703,0.0,0.0}, Head_0={0.0668,0.0,-0.0}, L_Leg_Upper={-0.0359,-0.0967,-0.0064}, L_Leg_Lower={0.4307,0.0,0.0}, L_Leg_Ankle={0.4299,0.0,0.0}, L_Leg_Foot={0.0662,-0.0,0.0}, L_Leg_Toes={0.1187,0.0,0.0}, L_Leg_ToesEnd={0.2269,-0.0,0.0001}},
    ch1300 = {R_Leg_Upper={-0.0367,0.0561,-0.0042}, R_Leg_Lower={-0.2799,0.0,0.0}, R_Leg_Ankle={-0.2777,-0.0,0.0}, R_Leg_Foot={-0.0391,0.0,0.0}, R_Leg_Toes={-0.0818,-0.0,0.0}, R_Leg_ToesEnd={-0.0599,0.0,0.0}, Spine_0={0.0,0.0,0.0}, Spine_1={0.1059,0.0,-0.0}, Spine_2={0.1117,-0.0,0.0}, R_Arm_Clavicle={0.0713,0.027,0.0218}, R_Arm_Upper={-0.0793,0.0,0.0}, R_Arm_Lower={-0.2127,0.0,0.0}, R_Arm_Hand={-0.1684,0.0,-0.0}, R_Hand_Palm={-0.0187,0.0027,0.0093}, R_Hand_PinkyF_1={-0.0443,0.0022,0.0088}, R_Hand_PinkyF_2={-0.0198,-0.0,0.0}, R_Hand_PinkyF_3={-0.0136,-0.0,0.0}, R_Hand_RingF_1={-0.0464,-0.0008,-0.007}, R_Hand_RingF_2={-0.0274,0.0,-0.0}, R_Hand_RingF_3={-0.0174,0.0,-0.0}, R_Hand_ThumbF_1={-0.0184,0.0064,-0.0188}, R_Hand_ThumbF_2={-0.0234,-0.0,0.0}, R_Hand_ThumbF_3={-0.0247,-0.0,-0.0}, R_Hand_MiddleF_1={-0.0664,-0.0015,-0.0056}, R_Hand_MiddleF_2={-0.0296,-0.0,0.0}, R_Hand_MiddleF_3={-0.0197,0.0,0.0}, R_Hand_IndexF_1={-0.0642,0.0015,-0.0227}, R_Hand_IndexF_2={-0.0248,0.0,0.0}, R_Hand_IndexF_3={-0.0187,0.0,-0.0}, L_Arm_Clavicle={0.0713,-0.027,0.0218}, L_Arm_Upper={0.0793,-0.0,-0.0}, L_Arm_Lower={0.2127,0.0,0.0}, L_Arm_Hand={0.1684,-0.0,-0.0}, L_Hand_MiddleF_1={0.0664,0.0015,0.0056}, L_Hand_MiddleF_2={0.0296,0.0,0.0}, L_Hand_MiddleF_3={0.0197,0.0,0.0}, L_Hand_Palm={0.0187,-0.0027,-0.0093}, L_Hand_RingF_1={0.0464,0.0008,0.007}, L_Hand_RingF_2={0.0274,0.0,-0.0}, L_Hand_RingF_3={0.0174,-0.0,0.0}, L_Hand_PinkyF_1={0.0443,-0.0022,-0.0088}, L_Hand_PinkyF_2={0.0198,-0.0,-0.0}, L_Hand_PinkyF_3={0.0136,0.0,0.0}, L_Hand_ThumbF_1={0.0184,-0.0064,0.0188}, L_Hand_ThumbF_2={0.0234,0.0,0.0}, L_Hand_ThumbF_3={0.0247,-0.0,0.0}, L_Hand_IndexF_1={0.0642,-0.0015,0.0227}, L_Hand_IndexF_2={0.0248,0.0,-0.0}, L_Hand_IndexF_3={0.0187,0.0,-0.0}, Neck_0={0.0942,0.0,0.0}, Neck_1={0.0557,0.0,-0.0}, Head_0={0.0682,-0.0,-0.0}, L_Leg_Upper={-0.0367,-0.0561,-0.0042}, L_Leg_Lower={0.2799,0.0,0.0}, L_Leg_Ankle={0.2777,-0.0,-0.0}, L_Leg_Foot={0.0391,0.0,0.0}, L_Leg_Toes={0.0818,0.0,0.0}, L_Leg_ToesEnd={0.0599,0.0,0.0}},
    merc = {R_Leg_Upper={-0.0339,0.1017,0.0104}, R_Leg_Lower={-0.4033,0.0,-0.0}, R_Leg_Ankle={-0.4715,-0.0,-0.0}, R_Leg_Foot={-0.0716,0.0,0.0}, R_Leg_Toes={-0.1326,-0.0,-0.0}, R_Leg_ToesEnd={-0.2383,-0.0,-0.001}, Spine_0={0.0,0.0,0.0}, Spine_1={0.2124,0.0,-0.0}, Spine_2={0.1537,0.0,-0.0}, R_Arm_Clavicle={0.1647,0.032,0.0449}, R_Arm_Upper={-0.1742,0.0,0.0}, R_Arm_Lower={-0.2871,-0.0,0.0}, R_Arm_Hand={-0.2923,-0.0,-0.0}, R_Hand_Palm={-0.0406,0.0052,0.0135}, R_Hand_PinkyF_1={-0.0447,0.0049,0.0116}, R_Hand_PinkyF_2={-0.0314,-0.0,0.0}, R_Hand_PinkyF_3={-0.024,0.0,-0.0}, R_Hand_RingF_1={-0.0548,0.0012,-0.0104}, R_Hand_RingF_2={-0.0363,0.0,-0.0}, R_Hand_RingF_3={-0.0272,0.0,0.0}, R_Hand_ThumbF_1={-0.0207,0.0172,-0.0235}, R_Hand_ThumbF_2={-0.0465,0.0,-0.0}, R_Hand_ThumbF_3={-0.0331,-0.0,0.0}, R_Hand_MiddleF_1={-0.098,-0.007,-0.0146}, R_Hand_MiddleF_2={-0.0445,-0.0,-0.0}, R_Hand_MiddleF_3={-0.0293,0.0,-0.0}, R_Hand_IndexF_1={-0.0928,-0.0054,-0.0367}, R_Hand_IndexF_2={-0.0394,-0.0,-0.0}, R_Hand_IndexF_3={-0.0249,0.0,0.0}, L_Arm_Clavicle={0.1647,-0.032,0.0449}, L_Arm_Upper={0.1742,0.0,-0.0}, L_Arm_Lower={0.2871,-0.0,0.0}, L_Arm_Hand={0.2923,0.0,0.0}, L_Hand_MiddleF_1={0.098,0.007,0.0146}, L_Hand_MiddleF_2={0.0445,0.0,-0.0}, L_Hand_MiddleF_3={0.0293,0.0,0.0}, L_Hand_Palm={0.0406,-0.0052,-0.0135}, L_Hand_RingF_1={0.0548,-0.0012,0.0104}, L_Hand_RingF_2={0.0363,0.0,0.0}, L_Hand_RingF_3={0.0272,-0.0,-0.0}, L_Hand_PinkyF_1={0.0447,-0.0049,-0.0116}, L_Hand_PinkyF_2={0.0314,0.0,-0.0}, L_Hand_PinkyF_3={0.024,-0.0,0.0}, L_Hand_ThumbF_1={0.0207,-0.0172,0.0235}, L_Hand_ThumbF_2={0.0465,-0.0,0.0}, L_Hand_ThumbF_3={0.0331,0.0,-0.0}, L_Hand_IndexF_1={0.0928,0.0054,0.0367}, L_Hand_IndexF_2={0.0394,0.0,-0.0}, L_Hand_IndexF_3={0.0249,-0.0,0.0}, Neck_0={0.2149,0.0,-0.0}, Neck_1={0.0754,0.0,-0.0}, Head_0={0.0697,0.0,0.0}, L_Leg_Upper={-0.0339,-0.1017,0.0104}, L_Leg_Lower={0.4033,-0.0,-0.0}, L_Leg_Ankle={0.4715,0.0,-0.0}, L_Leg_Foot={0.0716,0.0,-0.0}, L_Leg_Toes={0.1326,-0.0,-0.0}, L_Leg_ToesEnd={0.2383,-0.0,0.001}},
}

OSSOS.leon = OSSOS.leon_0153         -- mesmo esqueleto do Leon

local POR_ID = {}
for i, f in ipairs(FICHAS) do POR_ID[f.id] = f; f.i = i end

-- categorias do Leon que recebem parte da mesma categoria
local DIRETAS = { ["01"] = true, ["02"] = true, ["10"] = true, ["20"] = true, ["40"] = true, ["50"] = true }
-- peças do Leon que sobram e recebem as partes extras (casaco, óculos, cabelo 2...)
-- (são diferentes para cada jogador: o Leon é cp_A000 e a Grace é cp_A100)
local JOGADOR = "cp_A000"                -- o jogador em cena agora (atualizado por achar_raiz)
local SOBRAS_POR = { cp_A000 = { "43", "09", "44", "41" }, cp_A100 = { "09", "14" } }
local ORIGINAL_POR = { cp_A000 = "0100", cp_A100 = "0200" }   -- modelo próprio de cada jogador
local INVISIVEIS = { ["41"] = true, ["44"] = true }   -- objetos que o jogo deixa desligados

local function montar_plano(f)
    local slots, extras, manter = {}, {}, {}
    if f.nao_em == JOGADOR then      -- ex.: ficha "Leon" com o próprio Leon jogando: não mexe em nada
        return { slots = {}, manter = setmetatable({}, { __index = function() return true end }),
                 ficha = f, jogador = JOGADOR }
    end
    for _, c in ipairs(f.manter or {}) do manter[c] = true end
    for _, p in ipairs(f.partes) do
        local cat = p:match("(%d%d)/%d%d$")
        if DIRETAS[cat] and not slots[cat] then slots[cat] = p else extras[#extras + 1] = p end
    end
    for _, p in ipairs(extras) do
        for _, s in ipairs(SOBRAS_POR[JOGADOR] or SOBRAS_POR.cp_A000) do
            if not slots[s] and not manter[s] then slots[s] = p break end
        end
    end
    return { slots = slots, manter = manter, ficha = f, jogador = JOGADOR }
end

-- ---------- Estado ----------
local atual = nil        -- plano em uso (nil = Leon normal)
local definir_armas      -- definida mais abaixo
local fov_extra = 0      -- graus a mais na FOV
local laser = false      -- mira laser ligada
local ossos, ossos_raiz = {}, nil   -- { {junta, Vector3f}, ... } do personagem atual
local postura = 100       -- 0 a 100: endireitar a coluna nas skins portadas
local usar_ossos = true  -- desligável por ossos.txt = "0" (só os ossos; o resto continua)
local estavel = false    -- varrer() viu o jogador com a mesma contagem de peças por 3 s
local estado = {}        -- endereço do componente -> {comp, mh, mat, modo}
local HOLO = { ligado = true, conta = -1, desde = 0, t = 0 }   -- troca rápida + holograma (funções mais abaixo)
local recursos = {}      -- caminho base -> {mesh = holder, mat = holder}
local falhas = {}        -- caminho base -> hora da última falha ao carregar
local DEV = false        -- ponte de desenvolvimento (cmd.lua): DESLIGADA na versão publicada
local T_MESH = sdk.typeof("via.render.Mesh")
local T_GUI = sdk.typeof("via.gui.GUI")
local T_PELO = sdk.typeof("via.render.ShellFurMesh")
local log = {}
local ultimo_cmd = nil
local proxima_varredura = 0
local MIRA_DIST = { 25.0 }      -- distância do último ponto mirado
-- cores do laser em 0xBBGGRR: { nome PT, nome EN, feixe, brilho, bolinha, miolo }
MIRA_DIST.arq = PASTA .. "laser_cor.txt"
MIRA_DIST.nomes = { "vermelho", "verde", "azul", "roxo" }
MIRA_DIST.cores = {
    vermelho = { "Vermelho", "Red",    0x0000FF, 0x2020FF, 0x3030FF, 0xB0B0FF },
    verde    = { "Verde",    "Green",  0x40FF20, 0x60FF40, 0x60FF50, 0xD8FFC8 },
    azul     = { "Azul",     "Blue",   0xFF7820, 0xFF8C40, 0xFF9040, 0xFFE8C8 },
    roxo     = { "Roxo",     "Purple", 0xFF30B4, 0xFF40C0, 0xFF50C8, 0xFFC8F0 },
}
MIRA_DIST.cor = "vermelho"
local proxima_flag = 0
local ultima_flag = nil

local function registrar(...)
    local t = {}
    for i = 1, select("#", ...) do t[#t + 1] = tostring(select(i, ...)) end
    log[#log + 1] = string.format("%.2f ", os.clock()) .. table.concat(t, " ")
    if #log > 200 then table.remove(log, 1) end
    if DEV then pcall(fs.write, PASTA .. "diario.txt", table.concat(log, "\n")) end   -- sobrevive ao crash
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
    local orig = ORIGINAL_POR[JOGADOR] or "0100"
    local cod = caminho and caminho:match("ch" .. orig .. "_(%d%d_%d%d)%.mesh") or (cat .. "_00")
    local e = { comp = comp:add_ref(), cod = cod }
    if caminho and caminho:find("ch" .. orig .. "_", 1, true) then
        local mh = comp:call("getMesh")
        local mat = comp:call("get_Material")
        e.mh = mh and mh:add_ref()
        e.mat = mat and mat:add_ref()
    else
        -- peça que ficou trocada de antes (ex.: depois de "Reset scripts"): volta para a original do jogador
        e.leon = recurso(orig .. ":" .. cod:gsub("_", "/"), orig)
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
        if ok and atual.ficha.sem_pelo then
            local go = comp:call("get_GameObject")
            local pelo = go and go:call("getComponent(System.Type)", T_PELO)
            if pelo and pelo:call("get_Enabled") then
                pelo:call("set_Enabled", false)
                e.pelo = pelo:add_ref()
            end
        end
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
local function concluir(e, passo)
    if e.modo ~= "troca" or e.mat_ok then return end
    local c = e.comp
    if not c:call("get_MeshReady") then
        if os.clock() - (e.tentativa or 0) > (passo or 1.5) and (e.n or 0) < 12 then
            if e.mh then c:call("setMesh", e.mh) end
            c:call("setMesh", e.r.mesh)
            registrar("reaplicou malha", e.cod, (e.n or 0) + 1)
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
    registrar("pronto", e.cod, "materiais:", c:call("get_MaterialNum"))
end

local visto = {}
local contagem, contagem_t = -1, 0

-- Só o personagem controlado: as peças dele ficam direto embaixo do objeto "cp_A000".
-- (Há ~130 outras cópias do Leon na cena; mexer nelas derrubava o jogo.)
local JOGADORES = { "cp_A000", "cp_A100" }     -- Leon, Grace (só um existe por vez)
local function achar_raiz(s)
    if not s then return nil end
    for _, n in ipairs(JOGADORES) do
        local go = s:call("findGameObject(System.String)", n)
        if go then JOGADOR = n return go end
    end
    return nil
end
local function ativo(comp)
    local ok, go = pcall(comp.call, comp, "get_GameObject")
    if not ok or not go then return false end
    local ok2, pai = pcall(function() return go:call("get_Transform"):call("get_Parent") end)
    if not ok2 or not pai then return false end
    local ok3, nome = pcall(function() return pai:call("get_GameObject"):call("get_Name") end)
    return ok3 and nome == JOGADOR
end

local function varrer(rapido)          -- rapido: jogador já estável há 3 s (HOLO.vigiar), sem nova espera
    local s = cena()
    if not s then return end
    local agora = os.clock()
    -- peças do corpo = filhos diretos do jogador com nome de 2 dígitos ("01", "10", "40"...)
    local root = achar_raiz(s)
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
    if rapido then
        contagem, contagem_t = #achados, agora - 10
        for _, a in ipairs(achados) do visto[a[1]:get_address()] = agora - 10 end
    end
    if #achados ~= contagem then
        contagem, contagem_t = #achados, agora
        -- o jogo está mexendo nas peças: para de escrever nos ossos até estabilizar de novo
        estavel = false
        ossos, ossos_raiz = {}, nil
        return
    end
    if agora - contagem_t < 3 then return end
    estavel = true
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
                if e.pelo then e.pelo:call("set_Enabled", true) end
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
    if f and not liberada(f) then
        registrar("ficha DLC sem os arquivos no jogo:", f.id)
        f = nil
    end
    if HOLO.alvo ~= nil then          -- já está trocando: o pedido novo entra no lugar ou espera a vez
        if HOLO.alvo ~= (f or false) then HOLO.prox = f or false else HOLO.prox = nil end
        return
    end
    if (atual and atual.ficha) == f then return end
    if HOLO.iniciar(f) then return end   -- jogador estável: carrega antes e troca de uma vez
    if atual then desfazer() end
    atual = f and montar_plano(f) or nil
    visto, contagem, contagem_t = {}, -1, 0
    ossos, ossos_raiz, estavel = {}, nil, false
    proxima_varredura = 0
    registrar("personagem:", f and f.id or "leon")
end

local function ler_flag()
    local d = fs.read(ARQ_DLC) or ""
    local novo = {}
    for id in d:gmatch("[%w_]+") do novo[id] = true end
    DLC_OK = novo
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
    local lc = fs.read(MIRA_DIST.arq)
    lc = lc and lc:gsub("%s", "") or ""
    MIRA_DIST.cor = MIRA_DIST.cores[lc] and lc or "vermelho"
    local ho = fs.read(ARQ_HOLO)
    HOLO.ligado = not (ho ~= nil and ho:sub(1, 1) == "0")
    local idi = fs.read(ARQ_IDIOMA)
    idi = idi and idi:sub(1, 2) or ""
    EN = (idi == "pt" or idi == "es") and idi or "en"     -- japonês/chinês: a fonte do menu não tem as letras, fica em inglês
    local ps = fs.read(ARQ_POSTURA)
    postura = math.max(0, math.min(100, ps and tonumber((ps:gsub("%s", ""))) or 100))
    local os_ = fs.read(ARQ_OSSOS)
    usar_ossos = not (os_ ~= nil and os_:sub(1, 1) == "0")
    if not usar_ossos and #ossos > 0 then ossos, ossos_raiz = {}, nil end
end

-- ---------- Ossos do personagem ----------

-- peças do corpo do jogador NESTE quadro: endereço -> componente de malha (achado agora, não guardado)
local function pecas_atuais(root)
    local out = {}
    local c = root:call("get_Transform"):call("get_Child")
    while c do
        local go = c:call("get_GameObject")
        local n = go and go:call("get_Name")
        if n and n:match("^%d%d$") then
            local m = go:call("getComponent(System.Type)", T_MESH)
            if m then out[m:get_address()] = m end
        end
        c = c:call("get_Next")
    end
    return out
end

-- todas as peças trocadas terminaram (material aplicado) e a malha de cada uma está pronta
local function malhas_prontas(root)
    local atuais = pecas_atuais(root)
    local n = 0
    for key, e in pairs(estado) do
        if e.modo == "troca" then
            local m = atuais[key]
            if not m or not e.mat_ok then return false end
            local ok, pronta = pcall(m.call, m, "get_MeshReady")
            if not ok or not pronta then return false end
            n = n + 1
        end
    end
    return n > 0
end

local function montar_ossos()
    ossos, ossos_raiz = {}, nil
    if not atual or not usar_ossos then return end
    local tab = OSSOS[atual.ficha.id]
    if not tab then return end
    local s = cena()
    local root = s and achar_raiz(s)
    if not root then return end
    -- guarda só o NOME de cada osso: o jogo recria as juntas (troca de área, cutscene, malha nova)
    -- e escrever numa junta antiga corrompe a memória e derruba o jogo
    local pular = {}
    for _, n in ipairs(atual.ficha.ossos_jogador or {}) do pular[n] = true end
    for nome, v in pairs(tab) do
        if not pular[nome] then ossos[#ossos + 1] = { nome, Vector3f.new(v[1], v[2], v[3]) } end
    end
    ossos_raiz = root:get_address()
    registrar("ossos:", #ossos)
end

-- só monta os ossos com o jogador estável (mesma espera de 3 s das malhas) e as malhas prontas
local function conferir_ossos()
    if not atual or not usar_ossos or not OSSOS[atual.ficha.id] then return end
    if not estavel then return end
    local s = cena()
    local root = s and achar_raiz(s)
    if not root or root:get_address() == ossos_raiz then return end
    if malhas_prontas(root) then montar_ossos() end
end

-- pernas mais longas que as do Leon: sobe o quadril na mesma proporção (uma vez por quadro da animação)
local quadril_y
local function subir_quadril(tr, k)
    local j = tr:call("getJointByName", "Hip")
    if not j then return end
    local p = j:call("get_LocalPosition")
    if quadril_y and math.abs(p.y - quadril_y) < 1e-6 then return end      -- a animação não andou: já está corrigido
    j:call("set_LocalPosition", Vector3f.new(p.x, p.y * k, p.z))
    quadril_y = j:call("get_LocalPosition").y
end

-- depois da animação e antes de desenhar: põe o comprimento de cada osso do personagem
re.on_pre_application_entry("LateUpdateBehavior", function()
    if not atual or not usar_ossos or not estavel or #ossos == 0 then return end
    -- só escreve se o jogador ainda é o mesmo de quando os ossos foram guardados
    local ok, root = pcall(function()
        local s = cena()
        return s and achar_raiz(s)
    end)
    if not ok or not root or root:get_address() ~= ossos_raiz then ossos, ossos_raiz = {}, nil return end
    local ok2, tr = pcall(root.call, root, "get_Transform")
    if not ok2 or not tr then return end
    -- busca cada junta de novo neste quadro (nunca usa ponteiro guardado)
    for i = 1, #ossos do
        local e = ossos[i]
        local okj, j = pcall(tr.call, tr, "getJointByName", e[1])
        if okj and j then pcall(j.call, j, "set_LocalPosition", e[2]) end
    end
    if atual.ficha.quadril then pcall(subir_quadril, tr, atual.ficha.quadril) end
end)

-- ---------- Ocultar armas guardadas (coldre, costas, cintura) ----------
-- A arma na mão fica presa na junta R_Wep/L_Wep; as guardadas ficam em outras juntas.
local ocultar_armas = false
local armas_escondidas = {}
local MAOS = { R_Wep = true, L_Wep = true }

-- esconde/mostra uma malha; só devolve a que NÓS escondemos (o jogo também usa DrawDefault)
local function marcar_malha(go, esconder, vistas)
    local mesh = go:call("getComponent(System.Type)", T_MESH)
    if not mesh then return end
    local key = mesh:get_address()
    vistas[key] = true
    if esconder then
        if mesh:call("get_DrawDefault") then
            mesh:call("set_DrawDefault", false)
            if not armas_escondidas[key] then armas_escondidas[key] = mesh:add_ref() end
        end
    elseif armas_escondidas[key] then
        mesh:call("set_DrawDefault", true)
        armas_escondidas[key] = nil
    end
end

-- peças presas na arma (mira, carregador, cano, alça, enfeite): são objetos separados, com malha própria
local function marcar_pecas(tr, esconder, vistas, nivel)
    local c, n = tr:call("get_Child"), 0
    while c and n < 40 do
        n = n + 1
        local go = c:call("get_GameObject")
        if go and go:call("get_Name") ~= "Shadow" then
            marcar_malha(go, esconder, vistas)
            if nivel < 3 then marcar_pecas(c, esconder, vistas, nivel + 1) end
        end
        c = c:call("get_Next")
    end
end

local function armas(root)
    if not root then return end
    local vistas = {}
    local c = root:call("get_Transform"):call("get_Child")
    while c do
        local go = c:call("get_GameObject")
        local n = go and go:call("get_Name")
        if n and n:sub(1, 3) == "arm" then
            local guardada = ocultar_armas and not MAOS[c:call("get_ParentJoint")]
            marcar_malha(go, guardada, vistas)
            marcar_pecas(c, guardada, vistas, 1)
        elseif n and n:match("^%d%d$") then
            -- cabo da arma desenhado dentro do coldre (ex.: 43 / arm0400Grip)
            local f = c:call("get_Child")
            while f do
                local fgo = f:call("get_GameObject")
                if fgo and fgo:call("get_Name"):sub(1, 3) == "arm" then marcar_malha(fgo, ocultar_armas, vistas) end
                f = f:call("get_Next")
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

-- Pontos do laser calculados em LateUpdateBehavior (raios de física fora do on_frame);
-- o on_frame só projeta e desenha. { ini, dirc, alvo, juntas = {Vector3f...}, t = os.clock() }
local laser_pts = nil

-- roda em LateUpdateBehavior: acha a arma, lança os raios e guarda só posições (cópias)
local function calcular_laser(root)
    laser_pts = nil
    local mir = mirando()
    if mir == false then return end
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
                local n = tr:call("get_GameObject"):call("get_Name")
                if n == JOGADOR or n:find("Zone", 1, true) or n:find("^AreaHit") then return true end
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
    -- a bala do jogo sai da CÂMERA (medido), então o ponto é sempre este; um segundo raio a partir do cano
    -- batia em coisa perto da arma e tirava o ponto do centro
    local alvo = fim
    local juntas = {}
    local js = arma:call("get_Joints")
    if js then
        for i = 0, js:get_size() - 1 do
            juntas[#juntas + 1] = js:get_element(i):call("get_Position")
        end
    end
    if cam then MIRA_DIST[1] = (fim - cam:call("get_GameObject"):call("get_Transform"):call("get_Position")):length() end
    laser_pts = { ini = ini, dirc = dirc, alvo = alvo, juntas = juntas, t = os.clock(), centro = cam ~= nil,
                  ini3d = ini, alvo3d = alvo }
end

-- ---------- Feixe 3D ----------
-- Um objeto de verdade na cena (tem profundidade: some atrás das coisas e sai da arma). Usa a malha e
-- o material da linha de mira de arremesso do jogo; com gravidade zero o material desenha uma reta
-- de comprimento StartSpeed x HitTime, ao longo do eixo Y local do objeto.
local FEIXE_MESH = "Vfx/Mesh/Mesh_Weapon/Sub/20_weapon_sub_throwsight_000_00"
local FEIXE_3D = false     -- desligado: o material desenha uma trajetória que não segue a reta do cano
local feixe = nil          -- { go, m, holders..., pronto }
local feixe_tentativa = 0
local feixe3d_ok = false   -- true quando o feixe 3D desenhou neste quadro (aí o 2D só põe o ponto)

local function feixe_vivo()
    if not feixe then return false end
    local ok, v = pcall(feixe.go.call, feixe.go, "get_Valid")
    return ok and v
end

local function criar_feixe(root)
    local td = sdk.find_type_definition("via.GameObject")
    local mr = sdk.create_resource("via.render.MeshResource", FEIXE_MESH .. ".mesh")
    local mm = sdk.create_resource("via.render.MeshMaterialResource", FEIXE_MESH .. ".mdf2")
    if not mr or not mm then return end
    mr = mr:add_ref(); mm = mm:add_ref()
    local pasta = root:call("get_Folder")
    local go = pasta and sdk.call_native_func(nil, td, "create(System.String, via.Folder)", "RequiemX_Laser", pasta)
    if not go then return end
    go = go:add_ref()
    local m = go:call("createComponent(System.Type)", T_MESH)
    if not m then pcall(go.call, go, "destroy(via.GameObject)", go) return end
    m = m:add_ref()
    local mh = mr:create_holder("via.render.MeshResourceHolder"):add_ref()
    local ah = mm:create_holder("via.render.MeshMaterialResourceHolder"):add_ref()
    m:call("setMesh", mh)
    go:call("set_DrawSelf", false)
    feixe = { go = go, m = m, mr = mr, mm = mm, mh = mh, ah = ah, pronto = false, t = os.clock() }
    registrar("feixe 3D criado")
end

-- material: só depois que a malha carregou (antes disso set_Material não pega)
local function preparar_feixe()
    local m = feixe.m
    if m:call("get_MaterialNum") == 0 then m:call("set_Material", feixe.ah) end
    if m:call("get_MaterialNum") == 0 then return false end
    m:call("setMaterialFloat4", 0, 0, Vector4f.new(25, 0.5, 0.3, 1))  -- OptionColor (vermelho aceso)
    m:call("setMaterialFloat", 0, 1, 0.0)     -- MaskSmoothStep_x
    m:call("setMaterialFloat", 0, 3, 1.0)     -- HitTime
    m:call("setMaterialFloat", 0, 5, 0.0)     -- Gravity: reta
    m:call("setMaterialFloat", 0, 6, 2.3)     -- Slim (espessura)
    m:call("setMaterialFloat", 0, 9, 0.0)     -- MaskIndensity
    m:call("setMaterialFloat", 0, 10, 1.0)    -- Opecity
    m:call("setMaterialFloat", 0, 11, 250.0)  -- OptionColor_Intensity
    m:call("setMaterialFloat", 0, 14, 0.0)    -- Gradation_RootCutOff
    feixe.pronto = true
    return true
end

local function girar_para(a, b)   -- quaternion que leva o vetor a até b
    local d = math.max(-1, math.min(1, a:dot(b)))
    local eixo = a:cross(b)
    if eixo:length() < 1e-6 then eixo = Vector3f.new(1, 0, 0) else eixo = eixo:normalized() end
    local ang = math.acos(d)
    local sn = math.sin(ang / 2)
    return Quaternion.new(math.cos(ang / 2), eixo.x * sn, eixo.y * sn, eixo.z * sn)
end

local function esconder_feixe()
    if feixe_vivo() then pcall(feixe.go.call, feixe.go, "set_DrawSelf", false) end
end

-- roda em LockScene, logo depois do cálculo do laser (pontos ainda no mundo, sem compensação)
local function atualizar_feixe(root)
    feixe3d_ok = false
    if not FEIXE_3D then if feixe then esconder_feixe() end return end
    local p = laser_pts
    if not p or not p.ini3d then esconder_feixe() return end
    if not feixe_vivo() then
        feixe = nil
        if os.clock() - (feixe_tentativa or 0) < 2 then return end
        feixe_tentativa = os.clock()
        criar_feixe(root)
        if not feixe then return end
    end
    if not feixe.pronto and not preparar_feixe() then return end
    local ini, alvo = p.ini3d, p.alvo3d
    local v = alvo - ini
    local dist = v:length()
    if dist < 0.05 then esconder_feixe() return end
    local tr = feixe.go:call("get_Transform")
    tr:call("set_Position", ini)
    tr:call("set_Rotation", girar_para(Vector3f.new(0, 1, 0), v * (1.0 / dist)))
    feixe.m:call("setMaterialFloat", 0, 4, dist)   -- StartSpeed x HitTime(1) = comprimento
    feixe.go:call("set_DrawSelf", true)
    feixe3d_ok = true
end

local function destruir_feixe()
    if feixe_vivo() then pcall(feixe.go.call, feixe.go, "destroy(via.GameObject)", feixe.go) end
    feixe = nil
end

-- Posição na tela. Com FOV extra, o world_to_screen ainda usa a FOV original do jogo: os pontos saíam
-- "esticados" para longe do centro (a linha nascia no ombro). Confere qual FOV ele usou e corrige a escala.
local escala_fov = 1.0
local function medir_escala(ref)
    escala_fov = 1.0
    if not fov_ult or not fov_base or math.abs(fov_ult - fov_base) < 0.01 then return end
    pcall(function()
        local sp = draw.world_to_screen(ref)
        local tam = imgui.get_display_size()
        local ct = sdk.get_primary_camera():call("get_GameObject"):call("get_Transform")
        local d = ref - ct:call("get_Position")
        local z = -d:dot(ct:call("get_AxisZ"))
        local x, y = d:dot(ct:call("get_AxisX")), d:dot(ct:call("get_AxisY"))
        if not sp or z < 0.05 then return end
        local real = math.sqrt((sp.x - tam.x / 2) ^ 2 + (sp.y - tam.y / 2) ^ 2)
        local plano = math.sqrt(x * x + y * y) / z * tam.y / 2
        local tb, tu = math.tan(math.rad(fov_base) / 2), math.tan(math.rad(fov_ult) / 2)
        if real < 1 or plano < 1 then return end
        MIRA_DIST.fov = string.format("base %.1f usada %.1f tela %.0f previsto base %.0f extra %.0f", fov_base, fov_ult, real, plano / tb, plano / tu)
        if math.abs(math.log(real * tb / plano)) < math.abs(math.log(real * tu / plano)) then escala_fov = tb / tu end
    end)
end
local function na_tela(v)
    local sp = draw.world_to_screen(v)
    if not sp or escala_fov == 1.0 then return sp end
    local tam = imgui.get_display_size()
    return { x = tam.x / 2 + (sp.x - tam.x / 2) * escala_fov, y = tam.y / 2 + (sp.y - tam.y / 2) * escala_fov }
end

-- roda no on_frame: SÓ projeta e desenha (nenhum raio, nenhum objeto do jogo).
-- devolve true só quando desenhou o ponto (aí, e só aí, a mira branca é escondida)

local function desenhar_laser()
    local p = laser_pts
    if not p or os.clock() - p.t > 0.1 then return false end   -- cálculo velho: não desenha
    local ini, dirc, alvo = p.ini, p.dirc, p.alvo
    local cor = MIRA_DIST.cores[MIRA_DIST.cor] or MIRA_DIST.cores.vermelho
    medir_escala(ini)
    local b = na_tela(alvo)
    if b and p.centro and not p.comp then
        local okt, tam = pcall(imgui.get_display_size)
        if okt and tam and tam.x > 0 then b = { x = tam.x / 2, y = tam.y / 2 } end
    end
    -- feixe: segue a linha do cano, mas só começa onde sai da silhueta da arma na tela
    -- (o desenho fica por cima da imagem; sem isso a linha passaria por cima da arma)
    local a = nil
    local caixa = nil
    do
        for i = 1, #p.juntas do
            local sp = na_tela(p.juntas[i])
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
        local sp = na_tela(ini + dirc * (k * 0.1))
        if fora(sp) then
            a = sp
            for j = math.max(0, k * 10 - 9), k * 10 - 1 do
                local sp2 = na_tela(ini + dirc * (j * 0.01))
                if fora(sp2) then a = sp2 break end
            end
            break
        end
    end
    if not feixe3d_ok and a and b and ((b.x - a.x) ^ 2 + (b.y - a.y) ^ 2) > 4 then
        -- fraco na saída do cano e cada vez mais forte até o ponto
        local dx, dy = b.x - a.x, b.y - a.y
        local passos = math.max(12, math.min(40, math.floor(math.sqrt(dx * dx + dy * dy) / 10)))
        for i = 0, passos - 1 do
            local t0, t1 = i / passos, (i + 1) / passos
            local t = (i + 0.5) / passos
            local alfa = math.floor(0x02 + 0xE6 * t ^ 2.6)
            draw.line(a.x + dx * t0, a.y + dy * t0, a.x + dx * t1, a.y + dy * t1, (alfa << 24) | cor[3])
        end
    end
    if b then
        -- bolinha pela distância: grande de perto, pequena de longe (muda suave)
        local quer = math.max(1.5, math.min(5.5, 1.2 + 8.5 / math.max(0.5, (alvo - ini):length())))
        MIRA_DIST.raio = (MIRA_DIST.raio or quer) + (quer - (MIRA_DIST.raio or quer)) * 0.25
        local r = MIRA_DIST.raio
        draw.filled_circle(b.x, b.y, r * 2.4, 0x18000000 | cor[4], 24)
        draw.filled_circle(b.x, b.y, r * 1.6, 0x40000000 | cor[4], 24)
        draw.filled_circle(b.x, b.y, r, 0xFF000000 | cor[5], 20)
        draw.filled_circle(b.x, b.y, r * 0.4, 0xFF000000 | cor[6], 12)
        return true
    end
    return false
end

-- O jogo religa as peças escondidas sozinho (ex.: ao mirar com a luneta). Reforça a cada quadro.
-- Só mexe em peças confirmadas NESTE quadro como filhas do cp_A000 atual: usa o componente achado
-- agora (pecas_atuais) e nunca o guardado em "estado" (que pode ser de um objeto já destruído).
local function reforcar(root)
    local tem = false
    for _, e in pairs(estado) do
        if e.modo == "escondido" or e.go or e.pelo then tem = true break end
    end
    if not tem then return end
    local ok, atuais = pcall(pecas_atuais, root)
    if not ok or not atuais then return end
    for key, e in pairs(estado) do
        local m = atuais[key]
        if m then
            if e.modo == "escondido" then
                local ok1, dd = pcall(m.call, m, "get_DrawDefault")
                if ok1 and dd then pcall(m.call, m, "set_DrawDefault", false) end
            elseif e.pelo then
                local okp, on = pcall(e.pelo.call, e.pelo, "get_Enabled")
                if okp and on then pcall(e.pelo.call, e.pelo, "set_Enabled", false) end
            end
            if e.modo ~= "escondido" and e.go then
                local okg, go = pcall(m.call, m, "get_GameObject")
                if okg and go then
                    local ok2, d = pcall(go.call, go, "get_DrawSelf")
                    if ok2 and not d then pcall(go.call, go, "set_DrawSelf", true) end
                end
            end
        end
    end
end

-- ajustes da mira com outro corpo (a ponte de testes pode mudar ao vivo)
local MIRA = { comp = -1.0, girar = true }   -- comp: quanto do deslocamento da câmera aplicar ao laser

local function ponte()
    if not fs.read(PASTA .. "dev.txt") then return end
    local c = fs.read(ARQ_CMD)
    if not c or #c == 0 or c == ultimo_cmd then return end
    ultimo_cmd = c
    local saida = {}
    local env = setmetatable({
        print = function(...)
            local t = {}
            for i = 1, select("#", ...) do t[#t + 1] = tostring(select(i, ...)) end
            saida[#saida + 1] = table.concat(t, "\t")
        end,
        X = { ativo = ativo, concluir = concluir, estado = estado, recursos = recursos, log = log, cena = cena,
              varrer = varrer, desfazer = desfazer, definir = definir, caminho_mesh = caminho_mesh,
              FICHAS = FICHAS, atual = function() return atual end,
              ossos = function() return ossos end, OSSOS = OSSOS, HOLO = HOLO, MIRA = MIRA, POST = MIRA.post },
    }, { __index = _G })
    local fn, err = load(c, "cmd", "t", env)
    if not fn then
        saida[#saida + 1] = "ERRO de sintaxe: " .. tostring(err)
    else
        local ok, e2 = pcall(fn)
        if not ok then saida[#saida + 1] = "ERRO: " .. tostring(e2) end
    end
    fs.write(ARQ_OUT, table.concat(saida, "\n") .. "\n--fim--\n")
end

-- Troca de área, cutscene, morte ou menu: o objeto do jogador some ou é recriado.
-- Aí tudo que estava guardado do jogador antigo é ESQUECIDO (sem tocar nele) e recomeça do zero.
local raiz_addr = false
local function jogador()
    local s = cena()
    local root = s and achar_raiz(s)
    local addr = root and root:get_address() or nil
    if addr ~= raiz_addr then
        if raiz_addr ~= false then registrar("jogador mudou:", JOGADOR, tostring(addr)) end
        raiz_addr = addr
        HOLO.cancelar()
        if atual and atual.jogador ~= JOGADOR then atual = montar_plano(atual.ficha) end
        estado = {}
        visto, contagem, contagem_t = {}, -1, 0
        ossos, ossos_raiz, estavel = {}, nil, false
        armas_escondidas = {}
        mira_go, mira_view, mira_t, mira_escondida = nil, nil, 0, false
        laser_pts = nil
    end
    return root
end

-- mira laser: os raios de física rodam aqui (atualização do jogo), não no on_frame.
-- Usa o jogador achado NESTE ponto e só se ainda é o mesmo que o on_frame conhece.
-- ---------- Mira com outro corpo (ficha com camera_mira / corrigir_arma) ----------
-- Tudo em LockScene (depois da animação e do IK do jogo, antes de desenhar), nesta ordem:
-- 1) gira a mão para o cano apontar para o centro da câmera ORIGINAL (onde o tiro vai);
-- 2) calcula o laser (já com o cano no lugar certo e ainda com a câmera original);
-- 3) desloca a câmera (com guarda: se o jogo não mexeu nela neste quadro, não soma de novo).
local T_CAMSET = sdk.typeof("app.PlayerCameraPositionSetting")
local cam_mira_t, cam_mira_ult = 0, nil

-- disparo: o jogo chama app.PlayerEquipment.execFire a cada tiro. Logo depois, o laser some por um
-- instante e a mão não é corrigida (o coice da arma aparece normal).
local ultimo_tiro = -10
local TIRO_PAUSA = 0.35
pcall(function()
    local td = sdk.find_type_definition("app.PlayerEquipment")
    local m = td and td:get_method("execFire")
    if m then
        sdk.hook(m, function() ultimo_tiro = os.clock() end, nil)
        registrar("gancho de tiro ok")
    end
end)
local function atirou_agora() return os.clock() - ultimo_tiro < TIRO_PAUSA end

local function mirando_arma(root)
    local c = root:call("getComponent(System.Type)", T_CAMSET)
    return c and c:get_field("_IsHoldGun") or false
end

-- ---------- Postura ereta (skins de outros jogos) ----------
-- A animação do Leon é curvada (costas ~26 graus e pescoço ~30 além do repouso). Depois da animação e do
-- comprimento dos ossos, gira a coluna para trás só no que PASSAR da inclinação normal; os braços
-- guardam a direção que tinham. A cabeça acompanha parte da correção (senão o pescoço parece esticado);
-- mirando, a correção diminui (mirar) e a cabeça mantém o olhar na mira.
-- alvo = inclinação normal (graus) de cada trecho; max = correção máxima daquele trecho
local POST = { forca = 1.0, homem = 0.75, mirar = 0.7, cabeca = 0.55, t = 0, ult = {},
    { "Spine_1", "Spine_2", alvo = -4, max = 16 },
    { "Spine_2", "Neck_0", alvo = 3, max = 26 },
    { "Neck_0", "Neck_1", alvo = 26, max = 32 },
    { "Neck_1", "Head_0", alvo = 20, max = 34 } }
MIRA.post = POST      -- para a ponte de testes
-- skins do próprio RE9 que também endireitam (só no corpo do Leon: no corpo da Grace a animação já é a dela)
local POST_RE9 = { grace = 1.0, grace_fbi = 1.0, sherry = 1.0, ch1800 = 1.0, ch1300 = 1.0,
    hunk = 0.75, merc = 0.75 }
local POST_GUARDA = { "Head_0", "L_Arm_Upper", "R_Arm_Upper" }

local function endireitar(root)
    local ficha = atual.ficha
    local forca = POST.forca * postura / 100 * (POST_RE9[ficha.id] or (OSSOS[ficha.id] and not ficha.homem and 1.0) or POST.homem)
    local okm, mira = pcall(mirando_arma, root)
    local quer = (okm and mira) and POST.mirar or 1.0
    POST.t = POST.t + math.max(-0.10, math.min(0.05, quer - POST.t))
    forca = forca * POST.t
    if forca < 0.01 then return end
    local tr = root:call("get_Transform")
    local frente, cima = tr:call("get_AxisZ"), Vector3f.new(0, 1, 0)
    frente = Vector3f.new(frente.x, 0, frente.z)
    if frente:length() < 1e-3 then return end
    frente = frente:normalized()
    local eixo = cima:cross(frente):normalized()          -- girar positivo = inclinar para a frente
    local J, pos = {}, {}
    local function junta(n)
        if J[n] == nil then J[n] = tr:call("getJointByName", n) or false end
        return J[n]
    end
    for _, e in ipairs(POST) do
        for i = 1, 2 do
            local j = junta(e[i])
            if not j then return end
            pos[e[i]] = j:call("get_Position")
        end
    end
    local guarda = {}
    for _, n in ipairs(POST_GUARDA) do
        local j = junta(n)
        if j then guarda[#guarda + 1] = { j, j:call("get_Rotation") } end
    end
    -- todos os ângulos saem da pose original; cada junta gira só o que falta além da anterior
    local feito = 0
    for i, e in ipairs(POST) do
        local d = pos[e[2]] - pos[e[1]]
        local f, a = d:dot(frente), d.y
        local total = 0
        if a > 0.2 * d:length() then                      -- deitado/caído: não mexe
            total = math.max(0, math.min(e.max, math.deg(math.atan(f, a)) - e.alvo)) * forca
        end
        POST.ult[i] = total
        local falta = total - feito
        feito = total
        if math.abs(falta) > 0.05 then
            local r = -math.rad(falta) / 2
            local sn = math.sin(r)
            local q = Quaternion.new(math.cos(r), eixo.x * sn, eixo.y * sn, eixo.z * sn)
            local j = J[e[1]]
            j:call("set_Rotation", q * j:call("get_Rotation"))
        end
    end
    for i, g in ipairs(guarda) do
        local rot = g[2]
        if i == 1 and J.Head_0 and g[1] == J.Head_0 then
            local solto = math.max(0, (POST.t - POST.mirar) / math.max(0.01, 1 - POST.mirar))
            local r = -math.rad(feito * POST.cabeca * solto) / 2
            local sn = math.sin(r)
            rot = Quaternion.new(math.cos(r), eixo.x * sn, eixo.y * sn, eixo.z * sn) * rot
        end
        g[1]:call("set_Rotation", rot)
    end
end

re.on_pre_application_entry("LateUpdateBehavior", function()
    if not atual or not estavel or postura <= 0 then return end
    local nativa = POST_RE9[atual.ficha.id]
    if not atual.ficha.porte and not nativa then return end
    local ok, root = pcall(function()
        local s = cena()
        return s and achar_raiz(s)
    end)
    if not ok or not root or root:get_address() ~= raiz_addr then return end
    if nativa and root:call("get_Name") ~= "cp_A000" then return end
    local ok2, erro = pcall(endireitar, root)
    if not ok2 and not POST.erro then POST.erro = tostring(erro); registrar("erro postura:", POST.erro) end
end)

local function corrigir_mao(root, cp, frente)
    local arma = arma_na_mao(root)
    if not arma then return end
    local mz = arma:call("getJointByName", "vfx_muzzle1")
    local mao = root:call("get_Transform"):call("getJointByName", "R_Arm_Hand")
    if not mz or not mao then return end
    local ini = mz:call("get_Position")
    local fr = mz:call("get_AxisZ"):normalized()
    local quer = ((cp + frente * math.max(5.0, math.min(25.0, MIRA_DIST[1]))) - ini):normalized()
    local ang = math.acos(math.max(-1, math.min(1, fr:dot(quer))))
    if ang < 0.002 then return end
    ang = math.min(ang, math.rad(15))            -- nunca torce a mão mais que 15 graus
    local eixo = fr:cross(quer)
    if eixo:length() < 1e-6 then return end
    eixo = eixo:normalized()
    local sn = math.sin(ang / 2)
    local q = Quaternion.new(math.cos(ang / 2), eixo.x * sn, eixo.y * sn, eixo.z * sn)
    mao:call("set_Rotation", q * mao:call("get_Rotation"))
    -- a arma presa na mão só é reposicionada pelo jogo no próximo quadro: devolve o giro para o
    -- laser levar o cano (e as juntas da arma) para onde eles ficam depois dele
    return q, mao:call("get_Position")
end

-- leva os pontos do laser (cano e juntas da arma) para depois do giro q em torno de piv
local function girar_laser(q, piv)
    local p = laser_pts
    if not p then return end
    local function g(v) return piv + q * (v - piv) end
    p.ini = g(p.ini)
    for i = 1, #p.juntas do p.juntas[i] = g(p.juntas[i]) end
    p.dirc = (p.alvo - p.ini):normalized()
end

re.on_pre_application_entry("LockScene", function()
    local ok, root = pcall(function()
        local s = cena()
        return s and achar_raiz(s)
    end)
    if not ok or not root or root:get_address() ~= raiz_addr then
        laser_pts, cam_mira_t = nil, 0
        return
    end
    local f = atual and estavel and atual.ficha.nao_em ~= JOGADOR and atual.ficha or nil
    local cm = f and f.camera_mira
    local cor = f and (f.corrigir_arma or f.porte or (MIRA.mov and MIRA.mov.mulher[f.id]))
    local hold = false
    local cam, ct, cp, frente
    if f and (cm or cor) then
        local okh, h = pcall(mirando_arma, root)
        hold = okh and h
        pcall(function()
            cam = sdk.get_primary_camera()
            ct = cam and cam:call("get_GameObject"):call("get_Transform")
            if ct then cp = ct:call("get_Position"); frente = ct:call("get_AxisZ") * -1.0 end
        end)
    end
    local q_mao, piv_mao
    if hold and cor and cp and not atirou_agora() then
        local okc, q, piv = pcall(corrigir_mao, root, cp, frente)
        if okc then
            q_mao, piv_mao = q, piv
            if q and MIRA.mao then pcall(MIRA.mao.seguir, root, q, piv) end
        end
    end
    if laser and atirou_agora() then
        laser_pts = nil                      -- some no disparo (a mira branca também fica escondida)
        feixe3d_ok = false; pcall(esconder_feixe)
    elseif laser then
        if not pcall(calcular_laser, root) then laser_pts = nil end
        if not pcall(atualizar_feixe, root) then feixe3d_ok = false; pcall(esconder_feixe) end
        if MIRA.girar and q_mao and piv_mao and laser_pts then
            if not pcall(girar_laser, q_mao, piv_mao) then laser_pts = nil end
        end
    else
        laser_pts = nil
        if feixe then feixe3d_ok = false; pcall(esconder_feixe) end
    end
    if cm and ct and cp then
        cam_mira_t = math.max(0, math.min(1, cam_mira_t + (hold and 0.12 or -0.12)))
        if cam_mira_t > 0 and not (cam_mira_ult and (cp - cam_mira_ult):length() < 1e-5) then
            pcall(function()
                local np = cp + (ct:call("get_AxisX") * cm.dir + ct:call("get_AxisY") * cm.cima
                                 + ct:call("get_AxisZ") * cm.tras) * cam_mira_t
                ct:call("set_Position", np)
                cam_mira_ult = np
                -- o desenho do laser projeta com a câmera de antes do deslocamento: leva os pontos
                -- junto (mesma rotação, só translação) para caírem onde a arma aparece na tela
                local p = laser_pts
                if MIRA.comp ~= 0 and p and not p.comp then
                    local d = (cp - np) * MIRA.comp
                    p.ini = p.ini + d; p.alvo = p.alvo + d
                    for i = 1, #p.juntas do p.juntas[i] = p.juntas[i] + d end
                    p.comp = true
                end
            end)
        end
    else
        cam_mira_t = 0
    end
end)

-- "Reset scripts" / descarregar: devolve a mira branca e as armas guardadas
-- avisa o trainer que o script rodou dentro do jogo
pcall(fs.write, PASTA .. "carregado.txt", "1.1.0")

-- ---------- Movimentação feminina (parada, andar, correr da Grace) ----------
-- Troca o banco de animações do Leon por uma cópia com as listas GeneralM/GeneralD da Grace no fim
-- (portes\\anim\\criar_motbank.py, dentro de pak_mods\\requiemx_porte_anim.pak). Combate e armas continuam do Leon.
local MOV = { ligado = false, t = 0, seguros = {}, desde = nil,
    leon = "Animation/ch/ch01/ch0100/motbank/ch0100.motbank",
    novo = "Character/ch/ch91/requiemx/mov_mira.motbank",
    mulher = { grace = true, grace_fbi = true, sherry = true, ch1800 = true, ch1300 = true }, rec = {} }
MIRA.mov = MOV

function MOV.banco(caminho)
    if MOV.rec[caminho] == nil then
        local r = sdk.create_resource("via.motion.MotionBankResource", caminho)
        r = r and r:add_ref()
        local h = r and r:create_holder("via.motion.MotionBankResourceHolder")
        MOV.rec[caminho] = h and { r, h:add_ref() } or false
        if not h then registrar("movimento: banco ausente", caminho) end
    end
    return MOV.rec[caminho] and MOV.rec[caminho][2]
end

-- Armas longas: a Grace não tem animação de corpo com elas (a arma ficava pendurada). O corpo é dela e os
-- braços usam a pose do Leon parado com aquela arma. Pose que ainda não existe: deixa o banco do Leon até
-- ele ficar parado com a arma, guarda a pose (bracos.txt) e aí volta para o da Grace.
MOV.longa = { [2] = true, [3] = true, [4] = true, [8] = true }
MOV.juntas = { "R_Arm_Clavicle", "R_Arm_Upper", "R_Arm_Lower", "R_Arm_Hand", "L_Arm_Clavicle", "L_Arm_Upper", "L_Arm_Lower", "L_Arm_Hand" }
MOV.poses, MOV.peso, MOV.parado = {}, 0, 0
function MOV.ler_poses(txt)
    for linha in (txt or ""):gmatch("[^\r\n]+") do
        local tipo, resto = linha:match("^(%x+)=(.+)$")
        local v = {}
        for n in (resto or ""):gmatch("[-%d%.]+") do v[#v + 1] = tonumber(n) end
        if tipo and #v == 32 then
            local p = {}
            for i = 0, 7 do p[i + 1] = Quaternion.new(v[i * 4 + 4], v[i * 4 + 1], v[i * 4 + 2], v[i * 4 + 3]) end
            MOV.poses[tonumber(tipo, 16)] = p
        end
    end
end
MOV.txt = fs.read(PASTA .. "bracos.txt") or ""
-- escopeta (medida no jogo)
MOV.ler_poses("2402=0.6777,-0.7179,0.0680,0.1439,0.5055,-0.1362,-0.2338,0.8194,0,-0.7344,0,0.6787,-0.2521,-0.1400,0.0271,0.9571,"
    .. "0.0662,0.0810,-0.7261,0.6796,0.1697,-0.3232,-0.6746,0.6417,-0.0005,0.1998,0,-0.9798,-0.8442,-0.1069,0.0572,0.5223")
MOV.ler_poses(MOV.txt)
function MOV.nome(m, i)
    local l = m:call("getLayer(System.UInt32)", i)
    local h = l and l:call("get_HighestWeightMotionNode")
    return h and h:call("get_MotionName") or nil
end
function MOV.tipo(m)
    local t = (tonumber(m:call("get_TargetBankType")) or 0) & 0xffff
    return t, MOV.longa[t & 0xff] or false
end
function MOV.aprender(root, m)        -- true = pode usar o banco da Grace com a arma atual
    local tipo, longa = MOV.tipo(m)
    if not longa or MOV.poses[tipo] then MOV.parado = 0 return true end
    local a = MOV.nome(m, 0)
    local calmo = a and a:find("^ch0100_.*M_0001_Idle_Loop") and not a:find("General") and not MOV.nome(m, 3) and not MOV.nome(m, 7)
    MOV.parado = (calmo and MOV.parado_tipo == tipo) and MOV.parado + 1 or 0
    MOV.parado_tipo = tipo
    if MOV.parado < 2 then return false end
    local tr, v = root:call("get_Transform"), {}
    for _, n in ipairs(MOV.juntas) do
        local j = tr:call("getJointByName", n)
        if not j then return false end
        local q = j:call("get_LocalRotation")
        v[#v + 1] = string.format("%.4f,%.4f,%.4f,%.4f", q.x, q.y, q.z, q.w)
    end
    local linha = string.format("%x=%s", tipo, table.concat(v, ","))
    MOV.ler_poses(linha)
    MOV.txt = MOV.txt .. linha .. "\n"
    fs.write(PASTA .. "bracos.txt", MOV.txt)
    registrar("pose de braços:", string.format("%x", tipo), a)
    return MOV.poses[tipo] ~= nil
end
function MOV.bracos()                 -- depois da postura, por cima do corpo da Grace
    local s = cena()
    local root = s and achar_raiz(s)
    if not root or root:get_address() ~= raiz_addr or root:call("get_Name") ~= "cp_A000" then MOV.peso = 0 return end
    local m = root:call("getComponent(System.Type)", sdk.typeof("via.motion.Motion"))
    if not m then return end
    local tipo, longa = MOV.tipo(m)
    local p = longa and MOV.poses[tipo] or nil
    local quer = false
    if p then
        local a = MOV.nome(m, 0)
        quer = a and a:find("^ch0200_General") and not MOV.nome(m, 3) and not MOV.nome(m, 7)
        MOV.ult = p
    end
    MOV.peso = math.max(0, math.min(1, MOV.peso + (quer and 0.1 or -0.2)))
    p = p or MOV.ult
    if MOV.peso <= 0 or not p then return end
    local tr = root:call("get_Transform")
    for i, n in ipairs(MOV.juntas) do
        local j = tr:call("getJointByName", n)
        if j then
            local q = p[i]
            if MOV.peso < 1 then q = j:call("get_LocalRotation"):slerp(q, MOV.peso) end
            j:call("set_LocalRotation", q)
        end
    end
end
re.on_pre_application_entry("LateUpdateBehavior", function()
    if not MOV.ligado or not atual or not estavel then MOV.peso = 0 return end
    local ok, e = pcall(MOV.bracos)
    if not ok and not MOV.erro_b then MOV.erro_b = tostring(e); registrar("erro braços:", MOV.erro_b) end
end)

-- ---------- Mão esquerda na arma ----------
-- A animação foi feita para os braços do Leon; com outras proporções a mão esquerda não chega na arma.
-- Refaz a conta com os ossos ORIGINAIS dele (mesmos ângulos), acha onde a mão esquerda ficaria em relação
-- à direita e dobra o braço esquerdo até lá. Mãos longe uma da outra (parado, correndo) = não mexe.
local MAO = { ligada = true, peso = 0, ult = {} }
MIRA.mao = MAO
MIRA.dist = MIRA_DIST
MAO.cadeia = { "Arm_Clavicle", "Arm_Upper", "Arm_Lower", "Arm_Hand" }
function MAO.girar(a, b)                  -- menor giro que leva a direção a até b
    a, b = a:normalized(), b:normalized()
    local c = a:cross(b)
    local s, co = c:length(), a:dot(b)
    if s < 1e-6 then return Quaternion.new(1, 0, 0, 0) end
    local m = math.atan(s, co) / 2
    c = c * (math.sin(m) / s)
    return Quaternion.new(math.cos(m), c.x, c.y, c.z)
end
function MAO.dobrar(L, alvo, rh)           -- leva a mão até alvo dobrando cotovelo e ombro
    local S, E, H = L[2]:call("get_Position"), L[3]:call("get_Position"), L[4]:call("get_Position")
    local a, b = (E - S):length(), (H - E):length()
    local v = alvo - S
    local dir = v:normalized()
    local c = math.max(math.abs(a - b) + 0.01, math.min(a + b - 0.002, v:length()))
    local x = (a * a - b * b + c * c) / (2 * c)
    local y = math.sqrt(math.max(0, a * a - x * x))
    local polo = (E - S) - dir * (E - S):dot(dir)
    if polo:length() < 1e-4 then return end
    local E2, H2 = S + dir * x + polo:normalized() * y, S + dir * c
    local q1 = MAO.girar(E - S, E2 - S)
    local q2 = MAO.girar(q1 * (H - E), H2 - E2)
    local ru, rl = L[2]:call("get_Rotation"), L[3]:call("get_Rotation")
    L[2]:call("set_Rotation", q1 * ru)
    L[3]:call("set_Rotation", q2 * (q1 * rl))
    L[4]:call("set_Rotation", rh)
    MAO.ult.sobra = (H2 - alvo):length()
end
function MAO.ajustar(root, longa, arma)
    local tr = root:call("get_Transform")
    local J, ref = {}, {}
    local col = tr:call("getJointByName", "Spine_2")
    if not col then return end
    for _, l in ipairs({ "R", "L" }) do
        local rot, p = col:call("get_Rotation"), Vector3f.new(0, 0, 0)
        J[l] = {}
        for i, n in ipairs(MAO.cadeia) do
            local j = tr:call("getJointByName", l .. "_" .. n)
            if not j then return end
            J[l][i] = j
            p = p + rot * j:call("get_BaseLocalPosition")
            rot = j:call("get_Rotation")
        end
        ref[l] = p
    end
    local d = ref.L - ref.R
    local dist = d:length()
    local perto, longe = 0.30, 0.38
    if longa then perto, longe = 0.60, 0.75 end
    local quer = arma and math.max(0, math.min(1, (longe - dist) / (longe - perto))) or 0
    MAO.peso = MAO.peso + math.max(-0.15, math.min(0.15, quer - MAO.peso))
    local H = J.L[4]:call("get_Position")
    local rh = J.L[4]:call("get_Rotation")
    local alvo = J.R[4]:call("get_Position") + d
    local dedo = tr:call("getJointByName", "L_Hand_MiddleF_1")       -- mão menor: encosta a palma, não o pulso
    if dedo then alvo = alvo + rh * (dedo:call("get_BaseLocalPosition") - dedo:call("get_LocalPosition")) end
    MAO.ult = { dist = dist, erro = (alvo - H):length(), peso = MAO.peso }
    if MAO.peso <= 0.001 or not MAO.ligada then return end
    MAO.dobrar(J.L, H + (alvo - H) * MAO.peso, rh)
end
function MAO.seguir(root, q, piv)          -- a mão direita girou para acertar o cano: a esquerda vai junto
    if MAO.peso <= 0.001 or not MAO.ligada then return end
    local tr, L = root:call("get_Transform"), {}
    for i, n in ipairs(MAO.cadeia) do
        L[i] = tr:call("getJointByName", "L_" .. n)
        if not L[i] then return end
    end
    local H, rh = L[4]:call("get_Position"), L[4]:call("get_Rotation")
    local alvo = piv + q * (H - piv)
    MAO.dobrar(L, H + (alvo - H) * MAO.peso, MAO.peso > 0.99 and q * rh or rh)
end
re.on_pre_application_entry("LateUpdateBehavior", function()      -- depois dos ossos, da postura e dos braços
    if not atual or not estavel or #ossos == 0 then MAO.peso = 0 return end
    local ok, e = pcall(function()
        local s = cena()
        local root = s and achar_raiz(s)
        if not root or root:get_address() ~= raiz_addr then MAO.peso = 0 return end      -- Leon ou Grace em cena
        local m = root:call("getComponent(System.Type)", sdk.typeof("via.motion.Motion"))
        if not m then return end
        local _, longa = MOV.tipo(m)
        MAO.ajustar(root, longa, arma_na_mao(root) ~= nil)
    end)
    if not ok and not MAO.erro then MAO.erro = tostring(e); registrar("erro mão esquerda:", MAO.erro) end
end)

-- O cotovelo não pode entrar no tronco: com a mão e o ombro parados, gira o braço em volta da linha
-- ombro-mão até o ângulo mais próximo em que braço e antebraço ficam fora do corpo.
MAO.giro = { L = 0 }
function MAO.desviar(tr, l, arma)
    local function P(n) local j = tr:call("getJointByName", n); return j, j and j:call("get_Position") end
    local ju, S = P(l .. "_Arm_Upper"); local jl, E = P(l .. "_Arm_Lower"); local jh, H = P(l .. "_Arm_Hand")
    local _, SR = P((l == "L" and "R" or "L") .. "_Arm_Upper")
    local _, Q = P("Hip"); local _, N = P("Neck_0")
    if not (S and E and H and SR and Q and N) then return end
    local eixo = (H - S):normalized()
    local lado = S - SR; lado = Vector3f.new(lado.x, 0, lado.z)
    local larg = lado:length()
    if larg < 0.05 then return end
    lado = lado * (1 / larg)
    local frente = lado:cross(Vector3f.new(0, 1, 0))
    local a, b = math.max(0.13, larg * 0.5 + 0.03), 0.155
    local function dentro(p)               -- 0 = fora do tronco; até 1 = no meio dele
        local k = (p.y - Q.y) / math.max(0.1, N.y - Q.y)
        if k < -0.25 or k > 0.92 then return 0 end
        local d = p - (Q + (N - Q) * k)
        local x, z = d:dot(lado) / a, d:dot(frente) / b
        return math.max(0, 1 - math.sqrt(x * x + z * z))
    end
    local function giro(v, g)              -- gira v em volta do eixo ombro-mão
        local c, s = math.cos(g), math.sin(g)
        return v * c + eixo:cross(v) * s + eixo * (eixo:dot(v) * (1 - c))
    end
    local function custo(g)
        local E2 = S + giro(E - S, g)
        local soma = 0
        for _, t in ipairs({ 0.45, 0.75, 1.0 }) do soma = soma + dentro(S + (E2 - S) * t) end
        for _, t in ipairs({ 0.3, 0.6 }) do soma = soma + dentro(E2 + (H - E2) * t) end
        return soma
    end
    local quer, melhor = 0, custo(0)
    MAO.ult.antes = melhor
    if not arma then quer = 0
    elseif melhor > 0.02 then
        for i = 1, 24 do
            for _, s in ipairs({ 1, -1 }) do
                local g = s * i * math.pi / 24
                -- prefere pouco giro e continuar no lado em que já estava (senão o braço pula)
                local c = custo(g) + 0.10 * math.abs(g) + 0.06 * math.abs(g - MAO.giro[l])
                if c < melhor - 1e-4 then quer, melhor = g, c end
            end
        end
    end
    local passo = quer - MAO.giro[l]
    MAO.giro[l] = MAO.giro[l] + math.max(-0.20, math.min(0.20, passo * 0.35))
    local g = MAO.giro[l]
    MAO.ult.depois, MAO.ult.giro = custo(g), math.deg(g)
    if math.abs(g) < 0.01 then return end
    local q = Quaternion.new(math.cos(g / 2), eixo.x * math.sin(g / 2), eixo.y * math.sin(g / 2), eixo.z * math.sin(g / 2))
    local ru, rl, rh = ju:call("get_Rotation"), jl:call("get_Rotation"), jh:call("get_Rotation")
    ju:call("set_Rotation", q * ru)
    jl:call("set_Rotation", q * rl)
    jh:call("set_Rotation", rh)
    MAO.ult.mao = (jh:call("get_Position") - H):length()
end
re.on_pre_application_entry("LockScene", function()      -- por último: depois do IK do jogo e da correção da mira
    if not atual or not estavel or (#ossos == 0 and not atual.ficha.porte) then MAO.giro.L = 0 return end
    local ok, e = pcall(function()
        local s = cena()
        local root = s and achar_raiz(s)
        if not root or root:get_address() ~= raiz_addr then return end
        MAO.desviar(root:call("get_Transform"), "L", arma_na_mao(root) ~= nil)
    end)
    if not ok and not MAO.erro_d then MAO.erro_d = tostring(e); registrar("erro cotovelo:", MAO.erro_d) end
end)

function MOV.conferir(forcar_leon)
    local mv = fs.read(PASTA .. "movimento.txt")      -- só liga com "1" (em teste)
    MOV.ligado = false        -- off in the public release (needs an animation pack that is not distributed)
    local s = cena()
    local root = s and achar_raiz(s)
    if not root or root:call("get_Name") ~= "cp_A000" then return end
    local m = root:call("getComponent(System.Type)", sdk.typeof("via.motion.Motion"))
    local a = m and m:call("get_MotionBankAsset")
    if not a then return end
    local agora = a:call("get_ResourcePath")
    local quer = MOV.leon
    if not forcar_leon and MOV.ligado and atual then
        local f = atual.ficha
        if MOV.mulher[f.id] or (f.porte and not f.homem and OSSOS[f.id]) then
            -- só com o corpo todo trocado e os ossos montados há 5 s (trocar durante a carga derrubou o jogo)
            if not estavel or ossos_raiz ~= root:get_address() then MOV.desde = nil return end
            MOV.desde = MOV.desde or os.clock()
            if os.clock() - MOV.desde < (HOLO.conferida and 1 or 5) then return end   -- 1 s se a carga foi conferida peça por peça
            quer = MOV.novo
            if not MOV.aprender(root, m) then quer = MOV.leon end
        end
    end
    -- só mexe entre os dois bancos conhecidos; qualquer outro é do jogo
    if agora == quer or (agora ~= MOV.leon and not agora:find("ch91/requiemx/", 1, true)) then return end
    local h = MOV.banco(quer)
    if h then
        -- segura o banco que está saindo: as camadas ainda tocam animações dele por alguns quadros
        if not MOV.seguros[a:get_address()] then MOV.seguros[a:get_address()] = a:add_ref() end
        registrar("movimento:", quer)
        m:call("set_MotionBankAsset", h)
    end
end

-- ---------- Troca rápida com holograma ----------
-- 1) "carregar": o personagem antigo continua na tela; as peças do novo carregam num objeto escondido
--    (medido: menos de 0,5 s) enquanto a luz sobe dos pés à cabeça;
-- 2) "trocar": com o corpo coberto, todas as peças mudam no mesmo quadro;
-- 3) "assentar": espera malha, material, ossos e movimentação; 4) "revelar": a luz sai e ele aparece pronto.
-- Tudo que mexe no jogo roda no UpdateBehavior; o desenho (on_frame) só usa posições já calculadas.
HOLO.SUBIR, HOLO.SAIR = 0.45, 0.90
function HOLO.vigiar(root, t)          -- há quanto tempo o número de peças do jogador não muda
    if t < HOLO.t then return end
    HOLO.t = t + 0.5
    local n = 0
    for _ in pairs(pecas_atuais(root)) do n = n + 1 end
    if n ~= HOLO.conta or HOLO.raiz ~= root:get_address() then HOLO.conta, HOLO.raiz, HOLO.desde = n, root:get_address(), t end
end
function HOLO.soltar()                 -- apaga o objeto de carga
    local c = HOLO.carga
    HOLO.carga = nil
    if c then pcall(c.go.call, c.go, "destroy(via.GameObject)", c.go) end
end
function HOLO.cancelar()               -- o jogador sumiu ou foi recriado no meio: volta ao caminho comum
    local alvo, prox = HOLO.alvo, HOLO.prox
    HOLO.soltar()
    HOLO.conta, HOLO.fase, HOLO.alvo, HOLO.prox, HOLO.pts, HOLO.conferida = -1, nil, nil, nil, nil, nil
    if prox ~= nil then alvo = prox end
    if alvo ~= nil then atual = alvo and montar_plano(alvo) or nil end
end
function HOLO.fila(f)
    local plano, fila = montar_plano(f), {}
    for _, p in pairs(plano.slots) do
        local r = recurso(p, f.base)
        if r.mesh and r.mat then fila[#fila + 1] = r end
    end
    return fila
end
function HOLO.iniciar(f)
    local s = cena()
    local root = s and achar_raiz(s)
    if not root or root:get_address() ~= raiz_addr or HOLO.raiz ~= raiz_addr or HOLO.conta < 1
        or os.clock() - HOLO.desde < 3 then return false end
    HOLO.alvo, HOLO.fase, HOLO.t0, HOLO.tc = f or false, "carregar", os.clock(), os.clock()
    HOLO.itens, HOLO.i = f and HOLO.fila(f) or {}, 1
    registrar("troca: carregando", f and f.id or "leon", #HOLO.itens)
    return true
end
function HOLO.carregar(root, t)        -- true = tudo na memória (ou desistiu de esperar)
    local it = HOLO.itens[HOLO.i]
    if not it or t - HOLO.tc > 5 then return true end
    local c = HOLO.carga
    if not c then
        local pasta = root:call("get_Folder")
        local go = pasta and sdk.call_native_func(nil, sdk.find_type_definition("via.GameObject"),
            "create(System.String, via.Folder)", "RequiemX_Carga", pasta)
        if not go then return t - HOLO.tc > 1.5 end
        go = go:add_ref()
        local m = go:call("createComponent(System.Type)", T_MESH)
        if not m then pcall(go.call, go, "destroy(via.GameObject)", go) return t - HOLO.tc > 1.5 end
        c = { go = go, m = m:add_ref() }
        c.m:call("set_DrawDefault", false)
        HOLO.carga = c
    end
    if c.i ~= HOLO.i then
        if c.item ~= it then c.item, c.t0 = it, t end
        c.i, c.t, c.mat = HOLO.i, t, false
        c.m:call("setMesh", it.mesh)
    elseif c.m:call("get_MeshReady") then
        if not c.mat then c.m:call("set_Material", it.mat); c.mat = t
        elseif c.m:call("get_MaterialNum") > 0 or t - c.t0 > 1 then HOLO.i = HOLO.i + 1
        elseif t - c.mat > 0.08 then c.m:call("setMesh", nil); c.i = nil end   -- o material só pega reaplicando a malha
    elseif t - c.t > 0.1 then
        c.i = nil                       -- o arquivo ainda não tinha chegado: aplica de novo
    end
    return false
end
function HOLO.passo(root, t)
    local f = HOLO.fase
    if not f then return end
    if f == "carregar" then
        if HOLO.prox ~= nil then        -- mudou de ideia antes da troca
            HOLO.alvo, HOLO.prox = HOLO.prox, nil
            HOLO.itens, HOLO.i, HOLO.tc = HOLO.alvo and HOLO.fila(HOLO.alvo) or {}, 1, t
            if HOLO.carga then HOLO.carga.i = nil end
        end
        local ok, pronto = pcall(HOLO.carregar, root, t)
        if ok and not pronto then return end
        if HOLO.ligado and t - HOLO.t0 < HOLO.SUBIR + 0.05 then return end
        if HOLO.conta < 1 or t - HOLO.desde < 3 then return HOLO.cancelar() end   -- o jogo mexeu nas peças
        HOLO.soltar()
        if atual then desfazer() end
        atual = HOLO.alvo and montar_plano(HOLO.alvo) or nil
        visto, contagem, contagem_t = {}, -1, 0
        ossos, ossos_raiz, estavel = {}, nil, false
        MOV.desde, HOLO.conferida, HOLO.movido = nil, true, nil
        if atual then pcall(varrer, true) end
        proxima_varredura = t + 0.5
        HOLO.fase, HOLO.t1, HOLO.t2 = "assentar", t, nil
        registrar("troca: peças em", string.format("%.2f s", t - HOLO.t0))
    elseif f == "assentar" then
        local n, falta = 0, false
        for _, e in pairs(estado) do pcall(concluir, e, 0.12) end
        for _, m in pairs(pecas_atuais(root)) do n = n + 1; if not m:call("get_MeshReady") then falta = true end end
        if atual then
            if malhas_prontas(root) then pcall(conferir_ossos) else falta = next(estado) ~= nil end
        end
        local d = t - HOLO.t1
        if falta and d < 4 then HOLO.t2 = nil return end
        HOLO.t2 = HOLO.t2 or t
        -- peças prontas: acerta a movimentação ainda debaixo da luz
        if not HOLO.movido and t - HOLO.t2 > 0.3 then
            pcall(MOV.conferir)
            if not atual or not MOV.ligado or not (MOV.mulher[atual.ficha.id] or (atual.ficha.porte and not atual.ficha.homem and OSSOS[atual.ficha.id])) or t - HOLO.t2 > 1.3 then HOLO.movido = t end
        end
        if not HOLO.movido or t - HOLO.movido < 0.15 then return end
        HOLO.fase, HOLO.t3 = "revelar", t
        registrar("troca: pronta em", string.format("%.2f s", t - HOLO.t0))
    elseif t - HOLO.t3 >= HOLO.SAIR or not HOLO.ligado then
        local prox = HOLO.prox
        HOLO.fase, HOLO.alvo, HOLO.prox, HOLO.pts = nil, nil, nil, nil
        if prox ~= nil and (atual and atual.ficha or false) ~= prox then HOLO.iniciar(prox or nil) end
    end
end
-- posições no mundo, com a câmera e a pose finais do quadro: bolas ao longo dos ossos formam a silhueta
-- { osso A, osso B, raio em A, raio em B } (metros; folga para cabelo e casaco)
HOLO.CORPO = { { "Head_0", "Head_0", 0.19, 0.19, 0.09 }, { "Neck_0", "Head_0", 0.13, 0.17 }, { "Spine_2", "Neck_0", 0.25, 0.15 },
    { "Spine_0", "Spine_2", 0.23, 0.26 }, { "Hip", "Spine_0", 0.25, 0.23 } }
for _, l in ipairs { "L", "R" } do
    for _, o in ipairs { { "Spine_2", l .. "_Arm_Upper", 0.22, 0.15 }, { l .. "_Arm_Upper", l .. "_Arm_Lower", 0.14, 0.11 },
        { l .. "_Arm_Lower", l .. "_Arm_Hand", 0.11, 0.10 }, { l .. "_Arm_Hand", l .. "_Hand_MiddleF_1", 0.11, 0.11 },
        { "Hip", l .. "_Leg_Upper", 0.24, 0.20 }, { l .. "_Leg_Upper", l .. "_Leg_Lower", 0.19, 0.14 },
        { l .. "_Leg_Lower", l .. "_Leg_Ankle", 0.14, 0.12 }, { l .. "_Leg_Ankle", l .. "_Leg_Toes", 0.12, 0.10 } } do
        HOLO.CORPO[#HOLO.CORPO + 1] = o
    end
end
re.on_pre_application_entry("LockScene", function()
    if not HOLO.fase or not HOLO.ligado or not raiz_addr then return end
    pcall(function()
        local s = cena()
        local root = s and achar_raiz(s)
        if not root or root:get_address() ~= raiz_addr then HOLO.pts = nil return end
        local tr = root:call("get_Transform")
        local pos, bolas = {}, {}
        local function P(n)
            if pos[n] == nil then local j = tr:call("getJointByName", n); pos[n] = j and j:call("get_Position") or false end
            return pos[n]
        end
        for _, o in ipairs(HOLO.CORPO) do
            local a, b = P(o[1]), P(o[2])
            if a and b then
                if o[5] then a = Vector3f.new(a.x, a.y + o[5], a.z); b = a end
                local d = b - a
                local n = math.max(1, math.ceil(d:length() / 0.07))
                for i = 0, n do local k = i / n; bolas[#bolas + 1] = { a + d * k, o[3] + (o[4] - o[3]) * k } end
            end
        end
        local q, pe = P("Hip") or tr:call("get_Position"), tr:call("get_Position")
        local ct = sdk.get_primary_camera():call("get_GameObject"):call("get_Transform")
        HOLO.pts = { base = Vector3f.new(q.x, pe.y, q.z), bolas = bolas, dir = ct:call("get_AxisX"), t = os.clock() }
    end)
end)
function HOLO.desenhar()
    local p, t = HOLO.pts, os.clock()
    if not p or not HOLO.fase or not HOLO.ligado or t - p.t > 0.2 then return end
    -- trecho do corpo coberto (0 = pés, 1 = cabeça); no fim passa de 1 para o brilho do contorno terminar
    local de, ate, frente = -1, 2, nil
    if HOLO.fase == "carregar" then ate = (t - HOLO.t0) / HOLO.SUBIR * 1.12; frente = ate
    elseif HOLO.fase == "revelar" then de = (t - HOLO.t3) / HOLO.SAIR * 1.55 - 0.06; frente = de end
    local floor, sin, max, min, abs, sqrt = math.floor, math.sin, math.max, math.min, math.abs, math.sqrt
    -- cor: alfa, r, g, b de 0 a 1 (o desenho usa azul-verde-vermelho)
    local function c8(v) return floor(max(0, min(255, v * 255))) end
    local function cor(a, r, g, b) return (c8(a) << 24) | (c8(b) << 16) | (c8(g) << 8) | c8(r) end
    local function acaso(a, b) local v = sin(a * 12.9898 + b * 78.233) * 43758.5453; return v - floor(v) end
    medir_escala(p.base)
    local tam = imgui.get_display_size()
    local dir = p.dir
    local comp = sqrt(dir.x * dir.x + dir.z * dir.z)
    local ux, uz = dir.x / comp, dir.z / comp
    local function volta(g, raio, alt)
        local c, s = math.cos(g) * raio, sin(g) * raio
        return na_tela(Vector3f.new(p.base.x + ux * c - uz * s, p.base.y + alt, p.base.z + uz * c + ux * s))
    end
    local function risco(a, b, grosso, al, r, g, bl)
        if a and b and abs(a.x - b.x) < tam.x and abs(a.y - b.y) < tam.y then
            for e = -grosso, grosso do draw.line(a.x, a.y + e, b.x, b.y + e, cor(al * (1 - abs(e) / (grosso + 1)), r, g, bl)) end
        end
    end
    local vivo = 1                              -- força geral dos enfeites
    if HOLO.fase == "carregar" then vivo = min(1, (t - HOLO.t0) / 0.2)
    elseif HOLO.fase == "revelar" then vivo = max(0, 1 - (t - HOLO.t3) / HOLO.SAIR) end

    -- projetor no chão: anel fixo, dois segmentados girando ao contrário e marcas
    local pul = 0.5 + 0.5 * sin(t * 8)
    for i = 0, 47 do
        local g0, g1 = i / 48 * 6.28319, (i + 1) / 48 * 6.28319
        risco(volta(g0, 0.50, 0.02), volta(g1, 0.50, 0.02), 2, (0.65 + 0.3 * pul) * vivo, 0.35, 1, 0.75)
        if i % 8 < 5 then risco(volta(g0 + t * 1.7, 0.62, 0.02), volta(g1 + t * 1.7, 0.62, 0.02), 1, 0.75 * vivo, 0.05, 1, 0.55) end
        if i % 12 < 4 then risco(volta(g0 - t * 1.1, 0.76, 0.02), volta(g1 - t * 1.1, 0.76, 0.02), 1, 0.5 * vivo, 0.05, 1, 0.55) end
        if i % 4 == 0 then risco(volta(g0 - t * 0.5, 0.80, 0.02), volta(g0 - t * 0.5, 0.86, 0.02), 1, 0.45 * vivo, 0.3, 1, 0.75) end
    end
    -- fachos subindo do projetor
    for i = 0, 15 do
        local g = i / 16 * 6.28319 + t * 0.6
        local h = 0.25 + 0.55 * acaso(i, floor(t * 5))
        local a = volta(g, 0.5, 0.02)
        for k = 0, 4 do
            local b = volta(g, 0.5, 0.02 + h * (k + 1) / 5)
            risco(a, b, 0, 0.35 * (1 - k / 5) * vivo, 0.1, 1, 0.6)
            a = b
        end
    end
    -- onda de choque quando a luz termina
    if HOLO.fase == "revelar" then
        local x = (t - HOLO.t3) / HOLO.SAIR
        for i = 0, 47 do
            risco(volta(i / 48 * 6.28319, 0.5 + 1.1 * x, 0.02), volta((i + 1) / 48 * 6.28319, 0.5 + 1.1 * x, 0.02), 2, 0.8 * (1 - x) ^ 1.5, 0.5, 1, 0.8)
        end
    end

    -- bolas na tela
    local B, ymin, ymax = {}, 1e9, -1e9
    for _, b in ipairs(p.bolas) do
        local c, l = na_tela(b[1]), na_tela(b[1] + p.dir * b[2])
        if c and l then
            local r = sqrt((l.x - c.x) ^ 2 + (l.y - c.y) ^ 2)
            if r > 0.5 and r < tam.y then
                B[#B + 1] = { c.x, c.y, r }
                ymin, ymax = min(ymin, c.y - r), max(ymax, c.y + r)
            end
        end
    end
    if #B < 8 then return end
    local total = ymax - ymin
    local passo = max(3, min(tam.y, total) / 170)
    local cel = passo * 2.2
    local BANDA = 0.13                          -- faixa em que a luz se desfaz em pixels
    local y, fim, k = max(ymin, -passo), min(ymax, tam.y), 0
    while y < fim do
        local ym = y + passo / 2
        local h = (ymax - ym) / total
        k = k + 1
        local F = {}
        for _, b in ipairs(B) do
            local dy = ym - b[2]
            if dy < b[3] and dy > -b[3] then local w = sqrt(b[3] * b[3] - dy * dy); F[#F + 1] = { b[1] - w, b[1] + w } end
        end
        table.sort(F, function(m, n) return m[1] < n[1] end)
        local J = {}
        for _, f in ipairs(F) do
            local u = J[#J]
            if u and f[1] <= u[2] + 2 then u[2] = max(u[2], f[2]) else J[#J + 1] = { f[1], f[2] } end
        end
        local ruido = acaso(k, floor(t * 14))
        local salto = ruido > 0.965 and (ruido - 0.982) * total * 2.2 or 0
        local perto = frente and max(0, 1 - abs(h - frente) / BANDA) or 0
        local onda = max(0, sin(h * 9 - t * 7)) ^ 6                    -- faixa clara que percorre o corpo
        -- quanto da linha está coberta: 1 = toda, 0 = nada; no meio, só alguns pixels
        local cheio = 1
        if h > ate then cheio = 0 elseif ate < 1.2 and h > ate - BANDA then cheio = (ate - h) / BANDA end
        if h < de - BANDA then cheio = 0 elseif h < de then cheio = min(cheio, 1 - (de - h) / BANDA) end
        for _, f in ipairs(J) do
            local x, w = f[1], f[2] - f[1]
            local borda = min(w * 0.42, total * 0.045)
            if cheio >= 1 then
                local base = 0.10 + 0.05 * h + 0.16 * onda + 0.30 * perto
                if k % 4 == 0 then base = base * 0.55 end                -- linha de varredura
                draw.filled_rect(x - 9, y, w + 18, passo + 1, cor(0.07, 0, 1, 0.55))
                draw.filled_rect(x - 4, y, w + 8, passo + 1, cor(0.12, 0, 1, 0.55))
                draw.filled_rect(x, y, w, passo + 1, cor(1, 0.02 * onda, base, base * 0.68))
                for i = 0, 6 do                                          -- volume: escuro no meio, aceso na beira
                    local e = borda * (1 - i / 7) ^ 1.6
                    local cl = cor(0.115 + 0.03 * i, 0.15 + 0.07 * i, 1, 0.66 + 0.03 * i)
                    draw.filled_rect(x + salto, y, e, passo + 1, cl)
                    draw.filled_rect(x + w - e + salto, y, e, passo + 1, cl)
                end
                if salto ~= 0 then draw.filled_rect(x + salto, y, w, passo, cor(0.4, 0.55, 1, 0.85)) end
            elseif cheio > 0 then
                local n = max(1, math.ceil(w / cel))
                local lin = floor(ym / cel)
                for i = 0, n - 1 do
                    local a = acaso(i + 3, lin + 7)
                    if a < cheio then
                        local br = 0.35 + 0.65 * acaso(i + 11, lin + floor(t * 20))
                        draw.filled_rect(x + i * cel, y, min(cel, w - i * cel) + 1, passo + 1, cor(1, 0.35 * br * (1 - cheio), 0.25 + 0.75 * br * (1 - cheio * 0.6), 0.2 + 0.55 * br))
                    end
                end
            end
            -- rastro: o contorno do personagem novo continua aceso e apaga aos poucos
            if HOLO.fase == "revelar" and h < de then
                local r = max(0, 1 - (de - h) / 0.55) * 0.85
                if r > 0.02 then
                    for i = 0, 3 do
                        local e = borda * 0.55 * (1 - i / 4)
                        draw.filled_rect(x, y, e, passo + 1, cor(0.20 * r, 0.3, 1, 0.72))
                        draw.filled_rect(x + w - e, y, e, passo + 1, cor(0.20 * r, 0.3, 1, 0.72))
                    end
                    draw.filled_rect(x, y, w, passo + 1, cor(0.10 * r * r, 0.2, 1, 0.65))
                end
            end
        end
        y = y + passo
    end
    -- curvas de nível em volta de cada parte do corpo: dão o volume
    for i = 1, #B, 2 do
        local b = B[i]
        local h = (ymax - b[2]) / total
        if h > de + 0.02 and h < ate - BANDA then
            local al = 0.16 + 0.30 * max(0, sin(h * 9 - t * 7)) ^ 4
            local ax, ay
            for j = 0, 8 do
                local g = -1.25 + 2.5 * j / 8
                local xx, yy = b[1] + sin(g) * b[3] * 0.93, b[2] + math.cos(g) * b[3] * 0.24
                if ax then draw.line(ax, ay, xx, yy, cor(al * (1 - abs(g) * 0.35), 0.2, 1, 0.7)) end
                ax, ay = xx, yy
            end
        end
    end
    -- pixels que se soltam da frente da luz e sobem
    if frente and frente < 1.15 then
        for i = 1, 46 do
            local b = B[1 + floor(acaso(i, floor(HOLO.t0 * 10)) * #B) % #B]
            local vida = (t * (1.1 + acaso(i, 2)) + acaso(i, 5)) % 1
            local yy = ymax - (frente + vida * 0.20) * total
            local xx = b[1] + (acaso(i, 9) * 2 - 1) * b[3] * 1.35 + sin(t * 5 + i) * total * 0.008
            local q = cel * (0.35 + 0.8 * acaso(i, 4)) * (1 - vida * 0.6)
            draw.filled_rect(xx, yy, q, q, cor((1 - vida) * 0.95, 0.45 + 0.5 * acaso(i, 6), 1, 0.82))
        end
    end
    -- faíscas em espiral
    for i = 1, 30 do
        local sobe = (t * (0.30 + acaso(i, 1) * 0.5) + acaso(i, 3)) % 1
        local v = volta(i * 2.399 + t * 1.3, 0.42 + 0.28 * acaso(i, 8), sobe * 2.05)
        if v then local q = 2 + 4 * acaso(i, 7); draw.filled_rect(v.x, v.y, q, q, cor(sin(sobe * math.pi) * vivo, 0.6, 1, 0.82)) end
    end
end

if not fs.read(ARQ_HOLO) then pcall(fs.write, ARQ_HOLO, "1") end     -- vem ligado; o trainer lê este arquivo

re.on_script_reset(function()
    pcall(HOLO.soltar)
    pcall(MOV.conferir, true)
    pcall(destruir_feixe)
    pcall(mostrar_mira, true)
    pcall(mostrar_armas)
end)

-- TUDO que muda peças do jogador (malha, material, visibilidade, banco de animação) roda aqui, no começo da
-- atualização do jogo. No on_frame (hora de desenhar) os outros núcleos do motor estão lendo essas peças:
-- era o crash intermitente re9.exe+0x1b7174 logo depois da troca de corpo.
local raiz_quadro = nil
re.on_pre_application_entry("UpdateBehavior", function()
    local okj, root = pcall(jogador)
    if not okj then root = nil end
    raiz_quadro = root
    if atual and root then pcall(reforcar, root) end
    if ocultar_armas and root then pcall(armas, root) end
    local t = os.clock()
    if root then
        pcall(HOLO.vigiar, root, t)
        local okh, eh = pcall(HOLO.passo, root, t)
        if not okh then registrar("erro na troca:", eh); HOLO.cancelar() end
    end
    if t >= proxima_flag then
        proxima_flag = t + 0.5
        pcall(ler_flag)
        if DEV then
            local ok, e = pcall(ponte)
            if not ok then fs.write(ARQ_OUT, "ERRO ponte: " .. tostring(e) .. "\n--fim--\n") end
        end
    end
    if atual and root and HOLO.fase ~= "carregar" and t >= proxima_varredura then
        proxima_varredura = t + 0.5
        local ok, e = pcall(varrer)
        if not ok then
            registrar("erro varrer:", e)
            estavel = false
        else
            for _, st in pairs(estado) do pcall(concluir, st) end
            -- ossos só depois da varredura ok (jogador estável) e com as malhas prontas
            pcall(conferir_ossos)
        end
    end
    if t - MOV.t >= 1 then
        MOV.t = t
        local ok, e = pcall(MOV.conferir)
        if not ok and MOV.erro ~= tostring(e) then MOV.erro = tostring(e); registrar("erro movimento:", MOV.erro) end
    end
end)

-- só desenho (laser na tela)
re.on_frame(function()
    local root = raiz_quadro
    local desenhou = false
    if HOLO.fase and root then pcall(HOLO.desenhar) end
    if laser and root then
        local ok, d = pcall(desenhar_laser)     -- só desenha; o cálculo vem do LateUpdateBehavior
        desenhou = ok and d
    end
    -- mira branca: escondida só enquanto o ponto do laser está na tela (o jogo a religa todo quadro)
    -- no instante do tiro o laser some, mas a mira branca continua escondida
    if laser and root and not desenhou and atirou_agora() then desenhou = true end
    if desenhou then pcall(mostrar_mira, false)
    elseif mira_escondida then pcall(mostrar_mira, true) end
end)

local function menu_fichas()          -- só as fichas liberadas (DLC sem arquivos fica de fora)
    local n, lista = { L("Original (normal)", "Original (default)") }, {}
    for _, f in ipairs(FICHAS) do
        if liberada(f) then
            lista[#lista + 1] = f
            n[#n + 1] = L(f.nome, f.nome_en or f.nome)
        end
    end
    return n, lista
end

re.on_draw_ui(function()
    if imgui.tree_node("REQUIEM//X") then
        local nomes, lista = menu_fichas()
        local sel = 1
        for i, f in ipairs(lista) do if atual and atual.ficha == f then sel = i + 1 end end
        local mudou, novo = imgui.combo(L("Personagem", "Character"), sel, nomes)
        if mudou then
            local id = novo > 1 and lista[novo - 1].id or "0"
            fs.write(ARQ_PERS, id)
        end
        local m2, v2 = imgui.checkbox(L("Ocultar armas guardadas (costas/coldre)", "Hide holstered weapons (back/holster)"), ocultar_armas)
        if m2 then
            fs.write(ARQ_ARMAS, v2 and "1" or "0")
            proxima_flag = 0          -- aplicado no próximo ciclo do jogo (não na hora de desenhar)
        end
        local m3, v3 = imgui.slider_int(L("FOV extra (graus)", "Extra FOV (degrees)"), fov_extra, 0, 60)
        if m3 then fov_extra = v3; fs.write(ARQ_FOV, tostring(v3)) end
        local m4, v4 = imgui.checkbox(L("Mira laser", "Laser sight"), laser)
        if m4 then laser = v4; fs.write(ARQ_LASER, v4 and "1" or "0") end
        if laser then
            local lista, k = {}, 1
            for i, n in ipairs(MIRA_DIST.nomes) do
                lista[i] = L(MIRA_DIST.cores[n][1], MIRA_DIST.cores[n][2])
                if n == MIRA_DIST.cor then k = i end
            end
            local m9, v9 = imgui.combo(L("Cor do laser", "Laser color"), k, lista)
            if m9 and MIRA_DIST.nomes[v9] then
                MIRA_DIST.cor = MIRA_DIST.nomes[v9]
                fs.write(MIRA_DIST.arq, MIRA_DIST.cor == "vermelho" and "0" or MIRA_DIST.cor)
            end
        end
        local m5, v5 = imgui.checkbox(L("Proporções do corpo (ossos)", "Body proportions (bones)"), usar_ossos)
        local m8, v8 = imgui.checkbox(L("Holograma ao trocar de personagem", "Hologram when swapping characters"), HOLO.ligado)
        if m8 then HOLO.ligado = v8; fs.write(ARQ_HOLO, v8 and "1" or "0") end
        if m5 then
            usar_ossos = v5; fs.write(ARQ_OSSOS, v5 and "1" or "0")
            if not v5 then ossos, ossos_raiz = {}, nil end
        end
        local m6, v6 = imgui.slider_int(L("Postura ereta", "Upright posture"), postura, 0, 100)
        if m6 then postura = v6; fs.write(ARQ_POSTURA, tostring(v6)) end
        local n = 0
        for _ in pairs(estado) do n = n + 1 end
        imgui.text(L("Partes trocadas: ", "Swapped parts: ") .. n)
        imgui.tree_pop()
    end
end)
