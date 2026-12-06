-- Kale duvarı otomatik karo üretici (Aseprite, komut satırı).
-- Kullanım:
--   Aseprite.exe -b --script-param cikti="<klasör>" --script kale_duvari.lua > kurallar.txt
-- Çıktı: <klasör>/KaleDuvari.png, <klasör>/kaynak~/KaleDuvari.aseprite ve stdout'a kural listesi.
-- Harabe hali için --script-param harabe=1 eklenir; çıktı adı KaleDuvariHarabe olur.
-- Tamamen yıkılmış kalıntı hali için --script-param yikinti=1 eklenir; çıktı adı KaleDuvariYikinti olur.
-- Kalıntı düzdür (yüksekliği ve ön yüzü yok), hücresinin dışına taşmaz ve kendi kural listesi vardır.
-- Harabe atlası sağlam atlasla aynı düzendedir (aynı sıra, aynı kurallar); yalnızca pikseller farklıdır.
--
-- Her karo 18x23 pikseldir; 16x16 hücre, tuvalin sol-alttan (1,2) noktasında başlar.
-- Hücrenin üstüne 4 piksel (duvarın yükseltilmiş üst yüzü) + 1 piksel kontur,
-- yanlara 1 piksel kontur, alta 1 piksel kontur + 1 piksel gölge taşar.

local cikti = app.params["cikti"]
local HARABE = app.params["harabe"] == "1"
local YIKINTI = app.params["yikinti"] == "1"
local AD = YIKINTI and "KaleDuvariYikinti" or (HARABE and "KaleDuvariHarabe" or "KaleDuvari")
local VARYANT = 3
local TW, TH = 18, 23
local OX, UST = 1, 20 -- px = cx - OX, py = UST - satir
local YUKSEKLIK = 4   -- üst yüzün kuzeye taşması
local ON_YUZ = 9      -- güneyi açık hücrede ön yüzün piksel yüksekliği
if YIKINTI then YUKSEKLIK, ON_YUZ = 0, 0 end

local function rgba(hex, a)
  local r = (hex >> 16) & 255
  local g = (hex >> 8) & 255
  local b = hex & 255
  return app.pixelColor.rgba(r, g, b, a or 255)
end

local R = {
  kontur    = rgba(0x0d0b12),
  golge     = rgba(0x000000, 90),
  govde     = rgba(0x23222d),
  govdeAcik = rgba(0x2c2b38),
  govdeKoyu = rgba(0x1b1a24),
  govdeGolge= rgba(0x15141c),
  zemin     = rgba(0x454a5a),
  zeminAcik = rgba(0x51576a),
  zeminKoyu = rgba(0x3b3f4e),
  derz      = rgba(0x353846),
  zeminGolge= rgba(0x2f3240),
  siperAcik = rgba(0x8088a0),
  siperOrta = rgba(0x636a80),
  siperPar  = rgba(0xa3abc0),
  mazgal    = rgba(0x262733),
  dudak     = rgba(0x1b1924),
  tugla     = rgba(0x3a3647),
  tuglaAcik = rgba(0x4b475b),
  tuglaKoyu = rgba(0x2f2c3b),
  tuglaIsik = rgba(0x565267),
  harc      = rgba(0x1d1b26),
  temel     = rgba(0x262330),
  yosun     = rgba(0x3c5a3d),
  yosunAcik = rgba(0x56794a),
  catlak    = rgba(0x23242f),
}

-- Komşu bitleri: K, KD, D, GD, G, GB, B, KB
local YON = { {0,1}, {1,1}, {1,0}, {1,-1}, {0,-1}, {-1,-1}, {-1,0}, {-1,1} }

local function izgara(maske)
  local g = {}
  g[5] = true -- (0,0)
  for i = 1, 8 do
    if (maske >> (i - 1)) & 1 == 1 then
      g[(YON[i][2] + 1) * 3 + YON[i][1] + 2] = true
    end
  end
  return function(cx, cy)
    if cx < -1 or cx > 1 or cy < -1 or cy > 1 then return false end
    return g[(cy + 1) * 3 + cx + 2] == true
  end
end

-- Dönüş: tür ('u' üst yüz, 'o' ön yüz, nil boş), benim mi
local function sinifla(duvar, px, py)
  local cx, cy = px // 16, py // 16
  local ly = py % 16
  if duvar(cx, cy) then
    local benim = (cx == 0 and cy == 0)
    if not duvar(cx, cy - 1) and ly < ON_YUZ then return 'o', benim end
    return 'u', benim
  end
  if ly < YUKSEKLIK and duvar(cx, cy - 1) then
    return 'u', (cx == 0 and cy - 1 == 0)
  end
  return nil, false
end

local function hash(x, y, v)
  local h = (x * 73856093) ~ (y * 19349663) ~ (v * 83492791)
  h = h & 0xffffffff
  h = ((h ~ (h >> 13)) * 1274126177) & 0xffffffff
  h = h ~ (h >> 16)
  return h % 1000
end

local function ust(duvar, px, py)
  local t = sinifla(duvar, px, py)
  return t == 'u'
end

local function siperMi(duvar, px, py)
  -- 2 piksel içinde üst yüz olmayan bir şey var mı; hangi yönde
  local en, dikey, yatay = 99, false, false
  for dy = -2, 2 do
    for dx = -2, 2 do
      if not ust(duvar, px + dx, py + dy) then
        local d = math.max(math.abs(dx), math.abs(dy))
        if d < en then en = d end
        if dx == 0 then dikey = true end
        if dy == 0 then yatay = true end
      end
    end
  end
  if en > 2 then return nil end
  return en, dikey, yatay
end

local function ustRenk(duvar, px, py, v, harabe, sipersiz)
  local d, dikey, yatay = siperMi(duvar, px, py)
  local mx, my = px % 16, py % 16
  if harabe then
    -- siperin bir kısmı dökülmüş, kalanı kirli; gövde açılmış, içi moloz ve yosun
    -- (2x2 bloklar halinde karar verilir ki parça parça dökülmüş görünsün, kumlanmasın)
    local bx, by = px // 2, py // 2
    if d and not sipersiz and hash(bx, by, v + 50) >= 380 then
      if d == 1 then
        if not ust(duvar, px, py + 1) or not ust(duvar, px - 1, py) then return R.siperAcik end
        return R.siperOrta
      end
      return R.tuglaIsik
    end
    local hb = hash(bx, by, v + 60)
    if hb < 90 then return (px % 2 == 0 and py % 2 == 1) and R.tuglaIsik or R.tuglaAcik end
    if hb < 150 then return R.tugla end
    if hb < 215 then return (hash(px, py, v + 61) < 400) and R.yosunAcik or R.yosun end
    local h = hash(px, py, v + 62)
    if h < 40 then return R.yosun end
    if h < 150 then return R.govdeKoyu end
    if h < 230 then return R.govdeAcik end
    return R.govde
  end
  if d then
    if d == 1 then
      -- mazgal boşlukları: yalnızca düz kenarlarda, köşeler dolu kalır
      if dikey and not yatay and (mx % 8 == 3 or mx % 8 == 4) then return R.mazgal end
      if yatay and not dikey and (my % 8 == 3 or my % 8 == 4) then return R.mazgal end
      -- ışık sol üstten: kuzey ve batı kenarı parlak
      if not ust(duvar, px, py + 1) or not ust(duvar, px - 1, py) then return R.siperPar end
      return R.siperAcik
    end
    return R.siperOrta
  end
  -- duvarın dolu gövdesi: zemin karosuna benzemesin diye koyu ve derzsiz
  if siperMi(duvar, px, py + 1) or siperMi(duvar, px - 1, py) then return R.govdeGolge end
  local h = hash(mx, my, v)
  if h < 70 then return R.govdeAcik end
  if h < 120 then return R.govdeKoyu end
  return R.govde
end

local function onRenk(px, py, v, harabe)
  local mx = px % 16
  if py == 8 then
    if harabe and hash(mx, 8, v + 71) < 300 then return R.tugla end
    return R.dudak
  end
  if py == 0 then
    local h = hash(mx, 0, v + 7)
    if h < 140 then return R.yosun end
    if h < 190 then return R.yosunAcik end
    return R.temel
  end
  if py == 4 then return R.harc end
  local sira, kimlik, ustSatir
  if py >= 5 then
    if mx % 8 == 7 then return R.harc end
    sira, kimlik, ustSatir = 0, mx // 8, (py == 7)
  else
    if mx % 8 == 3 then return R.harc end
    sira, kimlik, ustSatir = 1, ((mx + 4) % 16) // 8, (py == 3)
  end
  if harabe then
    -- düşmüş tuğlalar, daha çok çatlak ve yosun
    if hash(kimlik + 5, sira + 17, v + 70) < 220 then return R.govdeGolge end
    if py <= 2 and hash(mx, py, v + 72) < 260 then return (hash(mx, py, 73) < 300) and R.yosunAcik or R.yosun end
    if hash(mx, py, v + 74) < 110 then return R.catlak end
  end
  local h = hash(kimlik + 3, sira + 11, v + 5)
  local taban, isik = R.tugla, R.tuglaAcik
  if h < 280 then taban, isik = R.tuglaKoyu, R.tugla
  elseif h > 760 then taban, isik = R.tuglaAcik, R.tuglaIsik end
  if py == 1 and hash(mx, 1, v + 9) < 110 then return R.yosun end
  if hash(mx, py, v + 13) < 35 then return R.catlak end
  if ustSatir then return isik end
  return taban
end

local DORT = { {1,0}, {-1,0}, {0,1}, {0,-1} }

-- Harabe duvarın serbest ucu hangi yöne doğru çöker?
-- Yalnızca tek komşusu olan (çıkmaz uç) karolar çöker: 'D','B','K','G' yönüne.
-- Hiç komşusu olmayan karo iki yandan çöker ('T'). Diğerleri çökmez (nil).
local function cokmeYonu(duvar)
  local K, KD, D, GD = duvar(0, 1), duvar(1, 1), duvar(1, 0), duvar(1, -1)
  local G, GB, B, KB = duvar(0, -1), duvar(-1, -1), duvar(-1, 0), duvar(-1, 1)
  if B and not (K or D or G or KD or GD) then return 'D' end
  if D and not (K or B or G or KB or GB) then return 'B' end
  if K and not (D or B or G or GD or GB) then return 'G' end
  if G and not (D or B or K or KD or KB) then return 'K' end
  if not (K or D or G or B or KD or GD or GB or KB) then return 'T' end
  return nil
end
local TEPE = { [0] = 6, [1] = 13, [2] = 16, [3] = 19 } -- basamağın en üst satırı
local ONK = { [0] = 0, [1] = 3, [2] = 6, [3] = 9 }     -- basamağın ön yüz yüksekliği

local function ciz(maske, v, harabe)
  local duvar = izgara(maske)
  local function anahtar(x, y) return (y + 40) * 100 + (x + 40) end
  -- Harabe: açıkta kalan kenarlardan içeri doğru ısırıklar. Yalnızca bu karonun kendi
  -- pikselleri ve başka karoya değmeyenler ısırılır; böylece komşular etkilenmez.
  local isirik = {}
  local cokme = harabe and cokmeYonu(duvar) or nil
  local e1 = 3 + hash(1, 1, v + 300) % 2
  local e2 = e1 + 3 + hash(2, 1, v + 300) % 2
  local e3 = e2 + 3 + hash(3, 1, v + 300) % 2
  -- yatay çökmede sütunun basamağı: 3 tam duvar, 2 ve 1 alçalan basamaklar, 0 yerde moloz
  local function seviye(px)
    if cokme == 'T' then
      local t = math.min(px, 15 - px)
      if t < 2 then return 0 elseif t < 4 then return 1 elseif t < 6 then return 2 end
      return 3
    end
    local t = (cokme == 'D') and (15 - px) or px
    if t < e1 then return 0 elseif t < e2 then return 1 elseif t < e3 then return 2 end
    return 3
  end
  local function kayma(px) return hash(px // 3, 5, v + 320) % 2 end
  local function molozTasi(px, py) return hash(px // 2, py // 2, v + 310) < 450 end
  if cokme then
    for py = 0, UST do
      for px = 0, 15 do
        local t, m = sinifla(duvar, px, py)
        if t and m then
          local sil = false
          if cokme == 'D' or cokme == 'B' or cokme == 'T' then
            local sv = seviye(px)
            if sv < 3 and py > TEPE[sv] then sil = true end
            if sv == 0 and not molozTasi(px, py) then sil = true end
          elseif cokme == 'K' then
            if py >= 16 then sil = true
            elseif py >= 13 - kayma(px) and not molozTasi(px, py) then sil = true end
          end
          if sil then isirik[anahtar(px, py)] = true end
        end
      end
    end
  end
  -- Çökmüş bölgedeki pikselin rengi; çökme yoksa ya da bölge sağlamsa nil döner
  local function cokmeRenk(px, py)
    if not cokme then return nil end
    local function moloz() return (hash(px, py, v + 311) < 300) and R.tuglaIsik or R.tuglaAcik end
    if cokme == 'D' or cokme == 'B' or cokme == 'T' then
      local sv = seviye(px)
      if sv == 3 then return nil end
      if sv == 0 then return moloz() end
      local k = ONK[sv]
      if py == k - 1 then return R.dudak end
      if py < k then return onRenk(px, py, v, true) end
      return ustRenk(duvar, px, py, v, true, true)
    elseif cokme == 'G' then
      -- kameraya bakan uç: aşağı doğru inen basamaklar (üst, ön yüz, üst, ön yüz...)
      if py <= 1 then return onRenk(px, py, v, true) end
      local y = py - kayma(px)
      if y >= 12 then return nil end
      if y == 11 or y == 5 then return R.dudak end
      if y >= 9 then return onRenk(px, y - 4, v, true) end
      if y >= 6 then return ustRenk(duvar, px, py, v, true, true) end
      if y >= 4 then return onRenk(px, y - 2, v, true) end
      return ustRenk(duvar, px, py, v, true, true)
    elseif cokme == 'K' then
      -- arkaya doğru alçalan uç: basamaklar koyu bir çizgiyle ayrılır, en arkada moloz
      local j = kayma(px)
      if py >= 13 - j then return moloz() end
      if py >= 6 - j then
        if py == 10 - j or py == 6 - j then return R.govdeGolge end
        return ustRenk(duvar, px, py, v, true, true)
      end
    end
    return nil
  end
  if harabe then
    local esik = { 300, 220, 150 }
    if cokme then esik = { 120, 50, 0 } end -- basamaklar okunaklı kalsın
    for tur = 1, 3 do
      local yeni = {}
      for py = -2, UST do
        for px = -1, 16 do
          local t, m = sinifla(duvar, px, py)
          if t and m and not isirik[anahtar(px, py)] and not (t == 'o' and py < 2) then
            local acik, yabanci = false, false
            for _, d in ipairs(DORT) do
              local t2, m2 = sinifla(duvar, px + d[1], py + d[2])
              if t2 == nil or isirik[anahtar(px + d[1], py + d[2])] then acik = true
              elseif not m2 then yabanci = true end
            end
            if acik and not yabanci and hash(px, py, v * 7 + tur + 100) < esik[tur] then
              yeni[#yeni + 1] = anahtar(px, py)
            end
          end
        end
      end
      for _, k in ipairs(yeni) do isirik[k] = true end
    end
  end
  local function b(x, y)
    local t, m = sinifla(duvar, x, y)
    return t ~= nil and m and not isirik[anahtar(x, y)]
  end
  local p = {}
  for r = 0, TH - 1 do
    for c = 0, TW - 1 do
      local px, py = c - OX, UST - r
      local tur, benim = sinifla(duvar, px, py)
      local renk = 0
      if tur and benim and not isirik[anahtar(px, py)] then
        renk = cokmeRenk(px, py)
        if not renk then
          if tur == 'u' then renk = ustRenk(duvar, px, py, v, harabe) else renk = onRenk(px, py, v, harabe) end
        end
      elseif not tur or benim then
        if b(px + 1, py) or b(px - 1, py) or b(px, py + 1) or b(px, py - 1) then
          renk = R.kontur
        elseif not tur and py == -2 and px >= 0 and px < 16 and not duvar(0, -1)
          and not sinifla(duvar, px + 1, py) and not sinifla(duvar, px - 1, py)
          and (not harabe or b(px, 0)) then
          renk = R.golge
          -- harabe: duvarın dibine dökülmüş taş kırıkları
          if harabe and px >= 1 and px <= 14 then
            local h = hash(px, 99, v + 80)
            if h < 130 then renk = R.tuglaAcik elseif h < 220 then renk = R.siperOrta end
          end
        end
      end
      p[r * TW + c + 1] = renk
    end
  end
  return p
end

-- Yıkıntı: yalnızca temel izi. Kenar boyunca kırık temel taşları, içte koyu leke,
-- dağınık moloz ve yosun. Her şey karonun kendi 16x16 hücresinin içinde kalır.
local function cizYikinti(maske, v)
  local duvar = izgara(maske)
  local function tasMi(px, py)
    if px < 0 or px > 15 or py < 0 or py > 15 then return false end
    local d = siperMi(duvar, px, py)
    local bx, by = px // 2, py // 2
    if d then
      if d == 1 and hash(px, py, v + 201) < 230 then return false end
      return hash(bx, by, v + 200) < 720
    end
    return hash(bx, by, v + 210) < 160
  end
  local p = {}
  for r = 0, TH - 1 do
    for c = 0, TW - 1 do
      local px, py = c - OX, UST - r
      local renk = 0
      if px >= 0 and px <= 15 and py >= 0 and py <= 15 then
        local d = siperMi(duvar, px, py)
        if tasMi(px, py) then
          local h = hash(px // 2, py // 2, v + 220)
          local taban, isik, koyu = R.tuglaAcik, R.tuglaIsik, R.tugla
          if d and h < 550 then taban, isik, koyu = R.siperOrta, R.siperAcik, R.tuglaIsik end
          if hash(px, py, v + 230) < 70 then renk = R.yosun
          elseif not tasMi(px, py + 1) then renk = isik
          elseif not tasMi(px, py - 1) then renk = koyu
          else renk = taban end
        elseif tasMi(px, py + 1) then
          renk = rgba(0x000000, 120) -- taşın altına düşen gölge
        elseif d ~= 1 then
          local h = hash(px, py, v + 240)
          if h < 35 then renk = R.yosun
          elseif h < 70 then renk = R.tugla
          else renk = rgba(0x15141c, d and 60 or 95) end -- duvarın eskiden durduğu yerin lekesi
        end
      end
      p[r * TW + c + 1] = renk
    end
  end
  return p
end

-- Yıkıntıda eşleştirme anahtarı: hücrenin kenar haritası (rastgele ısırıklardan bağımsız)
local function anahtarYikinti(maske)
  local duvar = izgara(maske)
  local t = {}
  for py = 0, 15 do
    for px = 0, 15 do
      t[#t + 1] = siperMi(duvar, px, py) or 0
    end
  end
  return table.concat(t)
end

-- 256 komşuluğu çiz, aynı görüntüleri birleştir
local tekil, anahtarlar, maskeTekil = {}, {}, {}
for maske = 0, 255 do
  local a = YIKINTI and anahtarYikinti(maske) or table.concat(ciz(maske, 0, false), ",") -- eşleştirme hep sağlam hale göre
  if not anahtarlar[a] then
    tekil[#tekil + 1] = maske
    anahtarlar[a] = #tekil - 1
  end
  maskeTekil[maske] = anahtarlar[a]
end
if HARABE then
  local sinifYon = {}
  for maske = 0, 255 do
    local y = cokmeYonu(izgara(maske)) or '-'
    local t = maskeTekil[maske]
    if sinifYon[t] and sinifYon[t] ~= y then print("UYARI cokme yonu sinif icinde farkli", maske) end
    sinifYon[t] = y
  end
end

local SUTUN = 18
local ADIM_X, ADIM_Y = TW + 2, TH + 2
local toplam = #tekil * VARYANT
local satir = math.ceil(toplam / SUTUN)
local spr = Sprite(SUTUN * ADIM_X, satir * ADIM_Y, ColorMode.RGB)
local img = spr.cels[1].image
print(string.format("BOYUT %d %d %d %d %d %d", spr.width, spr.height, TW, TH, #tekil, VARYANT))
for u = 1, #tekil do
  for v = 0, VARYANT - 1 do
    local i = (u - 1) * VARYANT + v
    local x0, y0 = (i % SUTUN) * ADIM_X + 1, (i // SUTUN) * ADIM_Y + 1
    local p = YIKINTI and cizYikinti(tekil[u], v) or ciz(tekil[u], v, HARABE)
    for r = 0, TH - 1 do
      for c = 0, TW - 1 do
        local renk = p[r * TW + c + 1]
        if renk ~= 0 then img:drawPixel(x0 + c, y0 + r, renk) end
      end
    end
    print(string.format("S %d %d %d %d", u - 1, v, x0, y0))
  end
end

-- Kurallar: dört ana yön her zaman; çaprazlar yalnızca görüntüyü değiştiriyorsa
local CAPRAZ = { 2, 4, 6, 8 } -- KD, GD, GB, KB bit sıraları
for ana = 0, 15 do
  local taban = ((ana & 1) ~= 0 and 1 or 0) | ((ana & 2) ~= 0 and 4 or 0)
              | ((ana & 4) ~= 0 and 16 or 0) | ((ana & 8) ~= 0 and 64 or 0)
  local ilgili = {}
  for _, bit in ipairs(CAPRAZ) do
    local b = 1 << (bit - 1)
    for cm = 0, 15 do
      local m = taban
      for k, bb in ipairs(CAPRAZ) do
        if (cm >> (k - 1)) & 1 == 1 then m = m | (1 << (bb - 1)) end
      end
      if maskeTekil[m | b] ~= maskeTekil[m & ~b] then ilgili[#ilgili + 1] = bit; break end
    end
  end
  for kombi = 0, (1 << #ilgili) - 1 do
    local m = taban
    local durum = { [2] = -1, [4] = -1, [6] = -1, [8] = -1 }
    for k, bit in ipairs(ilgili) do
      if (kombi >> (k - 1)) & 1 == 1 then m = m | (1 << (bit - 1)); durum[bit] = 1 else durum[bit] = 0 end
    end
    print(string.format("K %d %d %d %d %d %d %d %d %d",
      (taban & 1) ~= 0 and 1 or 0, durum[2], (taban & 4) ~= 0 and 1 or 0, durum[4],
      (taban & 16) ~= 0 and 1 or 0, durum[6], (taban & 64) ~= 0 and 1 or 0, durum[8],
      maskeTekil[m]))
  end
end

spr:saveCopyAs(cikti .. "/" .. AD .. ".png")
spr:saveAs(cikti .. "/kaynak~/" .. AD .. ".aseprite")
