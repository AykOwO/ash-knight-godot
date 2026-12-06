-- Kale zemini üretici (Aseprite, komut satırı).
-- Kullanım:
--   Aseprite.exe -b --script-param cikti="<klasör>" --script kale_zemini.lua
-- Çıktı: <klasör>/KaleZemini.png (8 adet 16x16 karo, yan yana, 20 piksel aralıkla;
-- her karonun kenarı 2 piksel dışa taşırılmıştır ki karo aralarında çizgi görünmesin)
-- ve <klasör>/kaynak~/KaleZemini.aseprite.
-- Bütün çeşitlerin kenarları aynı taş düzenini paylaşır, yani hangisi yan yana gelirse gelsin oturur.

local cikti = app.params["cikti"]
local ADET, ADIM, PAY = 8, 20, 2

local function rgb(hex)
  return app.pixelColor.rgba((hex >> 16) & 255, (hex >> 8) & 255, hex & 255, 255)
end

-- sıcak, kahverengimsi gri: soğuk mavi-gri duvardan ayrışsın
local TON = {
  { rgb(0x4a4543), rgb(0x524c49), rgb(0x423d3b) }, -- taban, ışık, gölge
  { rgb(0x4f4946), rgb(0x57514d), rgb(0x46413e) },
  { rgb(0x454140), rgb(0x4c4745), rgb(0x3d3938) },
}
local DERZ, CATLAK = rgb(0x302b2c), rgb(0x322d2e)
local YOSUN, YOSUN2 = rgb(0x3d5536), rgb(0x526e42)
local CAKIL, CAKIL2 = rgb(0x5d5753), rgb(0x34302f)

local function hash(x, y, v)
  local h = (x * 73856093) ~ (y * 19349663) ~ (v * 83492791)
  h = h & 0xffffffff
  h = ((h ~ (h >> 13)) * 1274126177) & 0xffffffff
  h = h ~ (h >> 16)
  return h % 1000
end

-- Taş düzeni (y aşağı doğru): iki sıra, her sırada iki taş; 16 pikselde tekrar eder.
-- Dönüş: derz mi, taş kimliği, taşın içindeki kenar durumu
local function tas(x, y)
  x, y = x % 16, y % 16
  if y == 7 or y == 15 then return nil end
  local ust = y < 7
  local y0, y1 = ust and 0 or 8, ust and 6 or 14
  local id, x0, x1
  if ust then
    if x == 6 or x == 15 then return nil end
    if x < 6 then id, x0, x1 = 1, 0, 5 else id, x0, x1 = 2, 7, 14 end
  else
    if x == 2 or x == 11 then return nil end
    if x > 2 and x < 11 then id, x0, x1 = 3, 3, 10 else id = 4; x0, x1 = 12, 17; if x < 2 then x = x + 16 end end
  end
  return id, (x == x0 or y == y0), (x == x1 or y == y1)
end

local function renk(x, y, v)
  local id, isik, golge = tas(x, y)
  if not id then return DERZ end
  local mx, my = x % 16, y % 16
  -- taş tonu: çeşide göre değişir ama taş boyunca sabittir
  local t = TON[1]
  local ht = hash(id, 31, v)
  if v == 5 and id == 3 then t = TON[3]
  elseif ht < 220 then t = TON[2]
  elseif ht > 800 then t = TON[3] end

  if v == 3 or v == 7 then -- çatlak: sol üstten sağ alta kırık bir hat
    local cx = { [2] = 10, [3] = 10, [4] = 11, [5] = 12 }
    if v == 7 then cx = { [10] = 6, [11] = 6, [12] = 7 } end
    if cx[my] == mx then return CATLAK end
  end
  if v == 4 or v == 7 then -- yosun: derz kenarlarında öbekler
    local d = math.min(math.abs(my - 7), math.abs(my - 15), my + 1)
    if d <= 1 and hash(mx, my, 40 + v) < 420 then
      return (hash(mx, my, 41) < 350) and YOSUN2 or YOSUN
    end
  end
  if v == 6 then -- kırık taş: sağ alt taşın köşesi ufalanmış
    if id == 3 and mx >= 7 and my >= 11 then
      local h = hash(mx, my, 60)
      if h < 300 then return DERZ end
      if h < 520 then return CAKIL2 end
      if h < 700 then return CAKIL end
    end
  end

  if isik then return t[2] end
  if golge then return t[3] end
  local h = hash(mx, my, v)
  if h < 45 then return t[2] end
  if h < 90 then return t[3] end
  return t[1]
end

local spr = Sprite(ADET * ADIM, ADIM, ColorMode.RGB)
local img = spr.cels[1].image
for v = 0, ADET - 1 do
  for y = -PAY, 15 + PAY do
    for x = -PAY, 15 + PAY do
      img:drawPixel(v * ADIM + PAY + x, PAY + y, renk(x, y, v))
    end
  end
end
spr:saveCopyAs(cikti .. "/KaleZemini.png")
spr:saveAs(cikti .. "/kaynak~/KaleZemini.aseprite")
