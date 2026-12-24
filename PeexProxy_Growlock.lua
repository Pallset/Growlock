--[[
  PeexProxy | Growlock v0.13.1 (untuk build Growlock.lua)
  v0.13.1 (2026-12-24): command drop lock baru /sl [jumlah] Small Lock,
  /bl [jumlah] Big Lock, /hl [jumlah] Huge Lock (pola sama /wd /dd /bg:
  kosong = 1, 'all' = semua), plus tombolnya di tab Fitur.
  v0.13 (2026-12-24): basis v0.12.1 (daftar Asset nama-saja ala PeexHubs,
  fix refresh tile, guard versi). Pencarian Asset item asal + target
  diperkeras: fallback bentuk ItemDB, status diagnostik lengkap, coba
  ulang otomatis. Fitur baru tab Visual: Item Visual port dari PeexHubs
  GrowLock (tab Visual, /visual).

  HOST BJ
   Cek Gems     Setiap ada gems di tanah, total gems di tile itu tampil langsung di atas tile
         dan otomatis hilang / turun saat di-collect (tidak perlu set tile).
   Pajak        /settax 10%    (persen dari pot; payout dibulatkan ke bawah, default kelipatan 50 gems)
   Pos pemain   /pos1 /pos2    simpan tile pemain 1 dan pemain 2 (vs)
   Auto Collect Bet  /bet [on|off]  ambil bet (gems / lock) di sekitar Pos1 & Pos2, hitung pot,
         pajak, dan payout otomatis
   Payout       /w1 /w2        teleport ke pemain pemenang, drop payout setelah pajak memakai
         campuran WL / HL / BL / SL dari inventory, lalu kembali. /bjreset = round baru
         /dw            manual: drop payout (sudah dipotong pajak) di posisi berdiri
         sekarang, tanpa teleport
   Auto Collect Bet tidak lagi mengambil taruhan sepihak: ditunggu dulu sampai Pos1 DAN Pos2
         SAMA-SAMA kedapatan taruhan di tanah, baru keduanya di-collect
   Nilai bet harus SAMA   Auto Collect Bet dan /cbet hanya mengambil kalau nilai (gems) taruhan
         Pos1 dan Pos2 PERSIS SAMA (misal 2 WL vs 2 WL). Kalau beda, dibiarkan di tanah
         dan tidak diambil sampai sama.
   Collect manual   /cbet   cek & collect bet sekarang juga (sekali jalan, tidak perlu /bet on),
         dengan aturan nilai-harus-sama yang sama
   Nilai lock   /lockval <lock> <gems>   default: SL 50, BL 200, HL 500, WL 2000

  Fitur lain
   /ctp [on|off]  Click TP (world.goTo bawaan game)
   Wheel REAL/FAKE   Pesan spin game diberi tag di depannya (hanya terlihat di layar kita):
         [REAL] hijau = ada event spin dari server yang cocok (angka + nama),
         [FAKE] merah = tidak ada event server (pesan palsu yang diketik pemain).
         Contoh: [REAL] peex spun the wheel and got 17. Toggle: /wheel [on|off]
   Auto Reme    Hasil hitung ditulis setelah angka: ... got 17 [8 REME]. Toggle: /reme [on|off]
   Auto Leme    Fitur terpisah: ... got 18 [1 LEME]. Toggle: /leme [on|off]
         Total = jumlah digit, digit terakhir (36=9, 19=0, 29=1). LEME: total 9 dihitung 1.
         Menang / kalah tidak ditampilkan. /wheeltest = tes tampilan pesan,
         /wheelinfo = daftar item wheel, /wheelrules = aturan, /wheelreal|/wheelfake <id>.
   /gems [on|off] /bjinfo /gstatus /log /gt
   Drop lock cepat   /wd /dd /bg /sl /bl /hl [jumlah|all]   /daw = semua WL + DL + BGL
   Wrench Mode  Klik/tap pemain lain pakai tool Wrench -> otomatis Pull / Kick / Ban
         sesuai yang di-set, tanpa buka panel player dulu. Server tetap yang
         memutuskan (perlu role Owner/Access/Staff di world itu).
         /wrenchmode [on|off]  /wrenchaction <pull|kick|ban>

   Change Item Assets (tab Asset)   Ganti GAMBAR sebuah item jadi gambar item lain, visual saja
         di layar kita (nama, fungsi, dan sifat item tidak berubah). Cari item asal lewat
         nama / ID (daftar nama saja, tanpa gambar), lalu tekan item target: langsung keganti.
         /asset  /assetswap <asal> > <target>  /assetreset [nama|id|all]  /assetlist
   Item Visual (tab Visual)   Port dari PeexHubs GrowLock: tekan item untuk memasukkannya
         ke inventory lokal (visual saja, server tidak punya item ini), tekan lagi untuk
         menghapus. Pakaian bisa di-equip dari inventory game. /visual

  Skrip ini butuh executor dengan getgc, debug.getupvalue, dan getconnections.
]]

local genv = (getgenv and getgenv()) or _G
local PP_VERSION = "v0.13.1"
if genv.PeexProxyLoaded then
  if genv.PeexProxyVersion == PP_VERSION then
    print("[PeexProxy Growlock] " .. PP_VERSION .. " sudah dimuat di sesi ini. Membuka GUI yang sudah ada (kalau tidak kelihatan, REJOIN lalu jalankan lagi).")
    if type(genv.PeexProxyReopen) == "function" then
      pcall(genv.PeexProxyReopen)
    end
  else
    -- Versi lama (atau tanpa versi) yang aktif: jangan buka GUI-nya
    -- seolah ini versi baru. Flag sukses versi ini tidak dipasang.
    local msg = string.format("Yang aktif versi lama (%s), BUKAN %s. REJOIN dulu, lalu jalankan %s.",
      tostring(genv.PeexProxyVersion or "tanpa versi"), PP_VERSION, PP_VERSION)
    print("[PeexProxy Growlock] " .. msg)
    pcall(function()
      game:GetService("StarterGui"):SetCore("SendNotification", {
        Title = "PeexProxy | Growlock " .. PP_VERSION, Text = msg, Duration = 8,
      })
    end)
  end
  return
end
if type(genv.PeexProxyLoadingAt) == "number" and os.time() - genv.PeexProxyLoadingAt < 30 then
  print("[PeexProxy Growlock] Sedang dimuat, tunggu sebentar lalu coba lagi. Kalau tidak muncul juga, REJOIN lalu jalankan lagi.")
  return
end
-- Flag sukses (PeexProxyLoaded + versi) dipasang di akhir, setelah
-- BuildLauncher() berhasil; kalau init gagal di tengah, jalankan ulang
-- tidak lagi dikunci flag basi.
genv.PeexProxyLoadingAt = os.time()
print("[PeexProxy Growlock] Mulai memuat " .. PP_VERSION .. "...")

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local StarterGui = game:GetService("StarterGui")
local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")

----------------------------------------------------------------------
-- LOCK YANG DIDUKUNG
----------------------------------------------------------------------
local LOCKS = {
  { key = "wl", name = "World Lock", alias = { "wl", "world", "worldlock" } },
  { key = "dl", name = "Diamond Lock", alias = { "dl", "diamond", "diamondlock" } },
  { key = "bgl", name = "Blue Gem Lock", alias = { "bgl", "bluegem", "bluegemlock", "blue" } },
  { key = "small", name = "Small Lock", alias = { "small", "sl", "smalllock" } },
  { key = "big", name = "Big Lock", alias = { "big", "biglock", "bl" } },
  { key = "huge", name = "Huge Lock", alias = { "huge", "hl", "hugelock" } },
}

----------------------------------------------------------------------
-- UPDATE LOG
----------------------------------------------------------------------
local UPDATE_LOG = {
  {
    version = "v0.13.1",
    date = "2026-12-24",
    notes = {
      "Command drop lock baru: /sl [jumlah] Small Lock, /bl [jumlah] Big Lock, "
        .. "/hl [jumlah] Huge Lock. Pola sama persis /wd /dd /bg: jumlah kosong = 1, "
        .. "'all' = semua yang dimiliki, ID dicari dari ItemDB by name, hasil/gagal "
        .. "ditampilkan notifikasi. Tombolnya juga ada di tab Fitur. /daw tetap "
        .. "hanya WL + DL + BGL.",
    },
  },
  {
    version = "v0.13",
    date = "2026-12-24",
    notes = {
      "Basis v0.12.1, bukan file v0.11.1 grid ikon yang di-upload ulang: daftar Asset "
        .. "nama-saja ala PeexHubs, fix refresh tile sesudah swap, dan guard versi tetap ada. "
        .. "Kalau versi lama masih aktif di sesi yang sama, script bilang REJOIN, bukan "
        .. "membuka GUI lama seolah baru.",
      "Pencarian Asset (item asal dan target, satu daftar yang sama) diperkeras: kalau "
        .. "bentuk ItemDB tidak cocok kriteria hub, fallback id string / field Name / wadah "
        .. "items dicoba, baris status menyebut sumber + jumlah + contoh key, dan daftar "
        .. "dicoba ulang otomatis tiap 2 detik selama masih kosong.",
      "Fitur baru tab Visual (/visual): Item Visual port dari PeexHubs GrowLock. Tekan item "
        .. "untuk memasukkan ke inventory lokal, tekan lagi untuk menghapus, kategori + "
        .. "jumlah per tekan 1-200, pilihan tersimpan dan dipulihkan otomatis sesudah "
        .. "sinkronisasi inventory server. Visual saja: tidak bisa di-drop/trade/place.",
    },
  },
  {
    version = "v0.12.1",
    date = "2026-12-23",
    notes = {
      "Fix saja: FrameGrids tidak lagi error di world (variabel lokal men-shadow tabel cache), "
        .. "indeks Asset dibangun ulang kalau jumlah item ItemDB berubah, flag loaded + versi "
        .. "hanya dipasang setelah launcher siap (versi lama aktif disuruh rejoin), dan "
        .. "achieveBlock/steamTube diperlakukan sebagai gambar dinamis.",
    },
  },
  {
    version = "v0.12",
    date = "2026-12-22",
    notes = {
      "Pencarian Asset diganti total pakai sistem visual item PeexHubs GrowLock: daftar "
        .. "item dibaca cara yang sama (id number + item.name + kategori), ditampilkan "
        .. "sebagai daftar NAMA saja tanpa gambar/ikon, maks 40 baris, nyaring tiap huruf "
        .. "diketik. Tekan item target = gambar langsung keganti, tanpa tombol Terapkan.",
    },
  },
  {
    version = "v0.11.1",
    date = "2026-12-22",
    notes = {
      "Fix pencarian Asset kosong: indeks kosong tidak lagi di-cache, hasil tampil tiap huruf diketik, "
        .. "dan baris status nunjukin jumlah item ItemDB + hasil pencarian.",
    },
  },
  {
    version = "v0.11.0",
    date = "2026-12-20",
    notes = {
      "Fitur baru: Change Item cache.assets (tab Asset). Pilih item asal lewat pencarian nama / ID, pilih item "
        .. "target, lalu Terapkan: gambar item asal berubah jadi gambar target. Hasil pencarian menampilkan "
        .. "gambar tiap item supaya bisa dipilih mana yang bagus.",
      "Visual saja dan hanya di layar kita: yang disalin hanya field gambar ItemDB (atlas, tx, ty); nama, flag, "
        .. "solid, drop, dan semua fungsi item asal tetap sama. Item dengan gambar dinamis (lock, area, "
        .. "donasi, dice) tidak boleh jadi item asal.",
      "Tile di world yang sedang tampil langsung ikut berubah (grid frame diperbarui), pilihan tersimpan dan "
        .. "dipasang lagi otomatis saat skrip dijalankan. Daftar gambar aktif + tombol Reset / Reset semua.",
      "Command baru: /asset, /assetswap <asal> > <target>, /assetreset [nama|id|all], /assetlist.",
    },
  },
  {
    version = "v0.10.1",
    date = "2026-12-10",
    notes = {
      "Fix Wrench Mode: sebelumnya aksi tidak terkirim dan panel Pull / Kick / Ban tetap muncul, karena "
        .. "klik di dunia game sudah diproses GUI game (processed = true) sehingga handler lama selalu "
        .. "berhenti. Sekarang fungsi openPlayer milik game di-hook: saat mode aktif, wrench pemain "
        .. "langsung menjalankan Pull / Kick / Ban sesuai yang dipilih dan panel bawaan TIDAK muncul.",
      "Opsi baru 'Blok GUI wrench blok': panel wrench blok (sign, pintu, vend, tesseract) ikut diblok "
        .. "selama Wrench Mode aktif. Matikan opsi ini kalau mau tetap bisa mengedit blok.",
      "Wrench diri sendiri tetap membuka panel profil biasa. Kalau hook gagal dipasang, skrip memakai mode "
        .. "cadangan (tanpa blok panel) dan memberi tahu lewat notifikasi.",
    },
  },
  {
    version = "v0.10",
    date = "2026-12-10",
    notes = {
      "Auto Collect Bet & /cbet (baru): sekarang hanya meng-collect kalau nilai gems taruhan Pos1 dan "
        .. "Pos2 PERSIS SAMA (misal 2 WL vs 2 WL). Kalau nilainya beda, dibiarkan di tanah dulu, status "
        .. "menampilkan selisihnya, dan sekali diberi tahu lewat notifikasi (tidak berulang-ulang).",
      "/cbet: cek & collect bet sekarang juga, sekali jalan, tidak perlu menyalakan /bet dulu. Memakai "
        .. "aturan nilai-harus-sama yang sama, dan memberi tahu alasan kalau tidak jadi di-collect "
        .. "(satu sisi belum ada taruhan, atau nilainya beda).",
    },
  },
  {
    version = "v0.9",
    date = "2026-12-10",
    notes = {
      "Fitur baru: Wrench Mode (tab Fitur). Saat aktif, klik/tap pemain lain memakai tool Wrench di "
        .. "game langsung mengirim command Pull / Kick / Ban (dipilih sendiri) ke server, tanpa perlu "
        .. "membuka panel info player dan menekan tombolnya manual. Panel info bawaan game kemungkinan "
        .. "tetap ikut terbuka (tidak bisa dicegah), tapi command tetap terkirim sendiri.",
      "Dipelajari dari Growlock.lua: deteksi klik-pemain pakai others.wrenchAt (modul game yang sama "
        .. "dipakai Auto Farm untuk sendHit), nama pemain diambil lewat Roles.nameOf (modul resmi game), "
        .. "dan command dikirim lewat Net.call(\"WorldCommand\", aksi, nama) -- jalur yang sama persis "
        .. "dipakai perintah chat /pull, /kick, /wban. Server tetap yang memvalidasi; tanpa role yang "
        .. "sesuai di world itu, server menolak dan pesannya ditampilkan apa adanya.",
    },
  },
  {
    version = "v0.8",
    date = "2026-12-10",
    notes = {
      "Fix tag [REAL] / [FAKE]: sekarang dinilai dari ada-tidaknya event spin dari server untuk pesan itu. "
        .. "Pesan spin tanpa event server (misalnya diketik pemain) diberi [FAKE] merah.",
      "Format hasil diubah: ... got 17 [8 REME] dan ... got 18 [1 LEME]. LEME menghitung total 9 sebagai 1.",
      "Tab Wheel: status hook, event & pesan terakhir, tombol Tes pesan (/wheeltest) untuk memeriksa "
        .. "apakah pesan memang bisa diubah di chat game.",
    },
  },
  {
    version = "v0.7",
    date = "2026-12-05",
    notes = {
      "Fix sistem wheel: tag [REAL] / [FAKE] dan total reme / leme sekarang ditulis langsung di pesan "
        .. "spin game (notifikasi layar + chat), contoh: [REAL] peex spun the wheel and got 17 [8].",
      "Cara baru: listener event WheelSpun dari server + pembungkus pesan game, tidak lagi memakai "
        .. "hook Net.spin.send yang mudah gagal.",
      "Auto Reme dan Auto Leme sekarang dua fitur terpisah (/reme, /leme). Yang tampil hanya angka "
        .. "total, tanpa keterangan menang / kalah. Total = jumlah digit, digit terakhir.",
      "Command baru: /leme, /wheelinfo, /wheelrules, /wheelreal <id>, /wheelfake <id>, /wheelclear <id>.",
    },
  },
  {
    version = "v0.6",
    date = "2026-12-10",
    notes = {
      "Auto Collect Bet: tidak lagi mengambil taruhan sepihak. Sekarang ditunggu dulu sampai "
        .. "Pos1 DAN Pos2 SAMA-SAMA kedapatan taruhan di tanah (sekali per round), baru "
        .. "keduanya di-collect dan dihitung total pot + pajak bersama-sama.",
      "Fitur baru: /dw (drop win) -- manual, drop payout yang sudah dipotong pajak di posisi "
        .. "berdiri SEKARANG, tanpa teleport ke Pos1/Pos2. Jadi selain /w1 /w2, host bisa drop "
        .. "sendiri di mana saja setelah jumlahnya dihitung otomatis. Ada juga tombol DW di tab Host BJ.",
    },
  },
  {
    version = "v0.5",
    date = "2026-12-05",
    notes = {
      "Fitur baru: deteksi Wheel REAL/FAKE. Saat sebuah wheel dipukul, status [REAL] (hijau) atau "
        .. "[FAKE] (merah) ditampilkan, dicek langsung dari ItemDB game (flag spin/dice), bukan tebakan visual.",
      "Fitur baru: Auto Reme/Leme. Setiap spin wheel milik sendiri selesai, angka hasil + multiplier "
        .. "REME dan LEME ditampilkan otomatis (tanpa keterangan WIN/LOSE), memakai pesan hasil asli dari game.",
      "Tab baru 'Wheel' di GUI (toggle + riwayat). Command baru: /wheel [on|off], /reme [on|off].",
    },
  },
  {
    version = "v0.4",
    date = "2026-12-03",
    notes = {
      "Cek Gems disederhanakan: fitur tandai tile P1-P6 dihapus. Sekarang cukup 'Cek semua tile' (selalu aktif) yang menampilkan total gems di SETIAP tile secara langsung, turun/hilang sendiri saat di-collect.",
      "Command /setp1..6 dan /gemall dihapus (tidak ada lagi tile yang perlu diset).",
    },
  },
  {
    version = "v0.3",
    date = "2026-12-03",
    notes = {
      "Command drop lock: /wd [jumlah] World Lock, /dd [jumlah] Diamond Lock, /bg [jumlah] Blue Gem Lock, /daw drop semua WL + DL + BGL (Small / Big / Huge Lock tidak ikut). Jumlah kosong = 1, 'all' = semua. Tombol yang sama ada di tab Fitur.",
      "Cek Gems semua tile: setiap ada gems di tanah, total gems di tile itu langsung tampil di tile tersebut dan otomatis hilang / turun saat di-collect (tanpa tombol reset). Toggle 'Cek semua tile' atau /gemall.",
      "Total gems di P1-P6 sekarang = gems yang sedang ada di sekitar tile itu, jadi ikut reset sendiri saat di-collect. Tombol Reset total gems dihapus.",
    },
  },
  {
    version = "v0.2",
    date = "2026-12-03",
    notes = {
      "Fix Cek Gems: dihitung per selisih jumlah tiap drop gem (bukan jumlah drop), jadi break berikutnya tetap muncul walau gem sudah terambil atau digabung game. Angka tiap break + total gems per tile tampil di atas tile.",
      "Fix gems tiba-tiba ter-collect: Auto Collect Bet tidak lagi menghitung / mengambil gems (opsi 'Hitung gems sebagai bet'), dan gem di sekitar P1-P6 ditandai refused tiap frame supaya pickup otomatis game (berbasis sentuhan) melewatinya ('Lindungi gems').",
      "Fix bet di Display Block: drop yang ada di Display Block sekarang tetap di-collect (game mengambilnya lewat sentuhan displayTake).",
      "Fitur baru: Sesi. Pengaturan disimpan otomatis per world + tombol Simpan / Muat sesi (/simpan, /muat). Saat script dijalankan ulang di world yang sama, sesi dimuat otomatis. Pencocokan nama world dilonggarkan.",
      "Command baru: /simpan, /muat, /gemreset.",
    },
  },
  {
    version = "v0.1",
    date = "2026-12-03",
    notes = {
      "Rilis pertama PeexProxy | Growlock: Host BJ.",
      "Cek Gems: /setp1../setp6 menandai tempat break; jumlah gems tiap break muncul di atas tile.",
      "Pajak otomatis (/settax 10%), tile pemain /pos1 /pos2, Auto Collect Bet yang menghitung pot, pajak, dan payout.",
      "/w1 /w2: teleport ke pemenang dan drop payout (campuran WL / HL / BL / SL dari inventory). Nilai lock bisa diubah.",
      "Click TP.",
    },
  },
}

----------------------------------------------------------------------
-- CONFIG (disimpan kalau executor punya writefile/readfile)
----------------------------------------------------------------------
local CONFIG_FILE = "PeexProxy_Growlock.json"
local cfg = {
  prefix = "/",
  lockIds = {},
  clickTp = false,
  shiftOnly = false,
  gemOn = false,        -- Cek Gems aktif lagi otomatis saat script jalan
  gemAll = true,        -- Cek Gems menampilkan total gems di semua tile (otomatis reset saat di-collect)
  betGems = false,      -- hitung / ambil drop GEMS di zona Pos sebagai bet (default hanya lock)
  tax = 10,             -- persen pajak dari pot
  roundTo = 50,         -- payout dibulatkan ke bawah ke kelipatan ini (gems)
  betPos = {},          -- ["1"], ["2"] = { x, y, world }  (/pos1, /pos2)
  betOn = false,        -- Auto Collect Bet aktif lagi otomatis saat script jalan
  wheelOn = true,       -- deteksi REAL/FAKE wheel saat player punch
  remeOn = false,       -- Auto Reme: tulis total digit setelah angka spin
  lemeOn = false,       -- Auto Leme: sama, fitur terpisah
  wheelReal = {},       -- ["id item"] = true -> paksa REAL
  wheelFake = {},       -- ["id item"] = true -> paksa FAKE
  wheelVer = 0,
  assetSwaps = {},      -- ["id item asal"] = id item target (Change Item cache.assets)
  visual = {},          -- id item (string) -> jumlah item visual di inventory lokal (tab Visual)
  visualAmount = 1,     -- jumlah per tekan di tab Visual (1-200)
  values = { wl = 2000, huge = 500, big = 200, small = 50, dl = 0, bgl = 0 }, -- nilai lock dalam gems
  uiScale = 1,
  winX = 0,
  winY = 0,
  wrenchModeOn = false,   -- auto Pull/Kick/Ban saat wrench pemain lain
  wrenchAction = "pull",  -- "pull" | "kick" | "ban" (ban -> command server "wban")
  wrenchBlockTiles = true, -- Wrench Mode aktif: panel wrench blok (sign, pintu, vend) ikut diblok
}

local function LoadConfig()
  pcall(function()
    if readfile and isfile and isfile(CONFIG_FILE) then
      local data = HttpService:JSONDecode(readfile(CONFIG_FILE))
      if type(data) == "table" then
        for key, value in pairs(data) do
          if key == "values" and type(value) == "table" then
            for lockKey, amount in pairs(value) do
              if cfg.values[lockKey] ~= nil and tonumber(amount) then
                cfg.values[lockKey] = tonumber(amount)
              end
            end
          elseif cfg[key] ~= nil then
            cfg[key] = value
          end
        end
      end
    end
  end)
  for _, key in ipairs({ "lockIds", "betPos", "wheelReal", "wheelFake", "assetSwaps", "visual" }) do
    if type(cfg[key]) ~= "table" then
      cfg[key] = {}
    end
  end
  cfg.tax = math.clamp(tonumber(cfg.tax) or 10, 0, 100)
  cfg.roundTo = math.max(1, math.floor(tonumber(cfg.roundTo) or 50))
  cfg.gemAll = cfg.gemAll ~= false
  cfg.betGems = cfg.betGems == true
  cfg.wheelOn = cfg.wheelOn ~= false
  if (tonumber(cfg.wheelVer) or 0) < 7 then
    cfg.remeOn = false -- fitur reme / leme diubah: nyalakan lagi lewat /reme atau /leme
    cfg.lemeOn = false
    cfg.wheelVer = 7
  end
  cfg.remeOn = cfg.remeOn == true
  cfg.lemeOn = cfg.lemeOn == true
  cfg.uiScale = math.clamp(tonumber(cfg.uiScale) or 1, 0.6, 1.6)
  cfg.winX = tonumber(cfg.winX) or 0
  cfg.winY = tonumber(cfg.winY) or 0
  cfg.wrenchModeOn = cfg.wrenchModeOn == true
  cfg.wrenchBlockTiles = cfg.wrenchBlockTiles ~= false
  cfg.visualAmount = math.clamp(math.floor(tonumber(cfg.visualAmount) or 1), 1, 200)
  if cfg.wrenchAction ~= "pull" and cfg.wrenchAction ~= "kick" and cfg.wrenchAction ~= "ban" then
    cfg.wrenchAction = "pull"
  end
end

local SessionAutoSave = nil -- diisi nanti; dipanggil tiap config disimpan
local function SaveConfig()
  pcall(function()
    if writefile then
      writefile(CONFIG_FILE, HttpService:JSONEncode(cfg))
    end
  end)
  if SessionAutoSave then
    pcall(SessionAutoSave)
  end
end

LoadConfig()

-- UTIL
----------------------------------------------------------------------
local ToastFn = nil -- diisi nanti (toast di layar)
local function Notify(message)
  if ToastFn then
    pcall(ToastFn, tostring(message))
  end
  pcall(function()
    StarterGui:SetCore("SendNotification", {
      Title = "PeexProxy | Growlock", Text = tostring(message), Duration = 4,
    })
  end)
end

local function Trim(text)
  return (tostring(text):gsub("^%s+", ""):gsub("%s+$", ""))
end

local getgcFn = getgc or (debug and debug.getgc)
local getupvalueFn = (debug and debug.getupvalue) or getupvalue

local function Safe(fn, ...)
  if type(fn) ~= "function" then
    return nil
  end
  local ok, a, b, c = pcall(fn, ...)
  if ok then
    return a, b, c
  end
  return nil
end

local getupvaluesFn = (debug and debug.getupvalues) or getupvalues

local function ReadUpvalues(fn, limit)
  local list, count = {}, 0
  if type(fn) ~= "function" then
    return list, 0
  end
  limit = limit or 255
  if getupvalueFn then
    for i = 1, limit do
      local ok, value = pcall(getupvalueFn, fn, i)
      if not ok then
        break
      end
      list[i] = value
      count = i
    end
    -- executor yang tidak error di indeks berlebih mengisi nil: buang ekor nil
    while count > 0 and list[count] == nil do
      count -= 1
    end
  end
  if count == 0 and getupvaluesFn then
    local ok, all = pcall(getupvaluesFn, fn)
    if ok and type(all) == "table" then
      for key, value in pairs(all) do
        if type(key) == "number" and key >= 1 and key <= limit then
          list[key] = value
          if key > count then
            count = key
          end
        end
      end
    end
  end
  return list, count
end

local cache = {}
local function ScanGc(name, check)
  local cached = cache[name]
  if cached and check(cached) then
    return cached
  end
  if not getgcFn then
    return nil
  end
  for _, obj in ipairs(getgcFn(true)) do
    if type(obj) == "table" then
      local ok, valid = pcall(check, obj)
      if ok and valid then
        cache[name] = obj
        return obj
      end
    end
  end
  return nil
end

-- Tabel world game (enter, dropOk, goTo, name, w, h, fg, ghost, backpackNow)
local function IsWorldTable(t)
  return type(rawget(t, "enter")) == "function"
    and type(rawget(t, "dropOk")) == "function"
    and type(rawget(t, "goTo")) == "function"
end

-- Sudah "di dalam world" = ukuran + grid block sudah terisi (nama bisa saja kosong)
local function InWorld(world)
  return type(world) == "table"
    and type(rawget(world, "w")) == "number"
    and type(rawget(world, "h")) == "number"
    and type(rawget(world, "fg")) == "table"
end

local worldScanAt = 0
local function FindWorld()
  local cached = cache.world
  if cached and InWorld(cached) and IsWorldTable(cached) then
    return cached
  end
  if not getgcFn then
    return cached
  end
  -- jangan scan getgc terus-menerus kalau memang belum di world
  if cached and os.clock() - worldScanAt < 1.5 then
    return cached
  end
  worldScanAt = os.clock()
  local fallback = nil
  for _, obj in ipairs(getgcFn(true)) do
    if type(obj) == "table" then
      local ok, valid = pcall(IsWorldTable, obj)
      if ok and valid then
        if InWorld(obj) then
          cache.world = obj
          return obj
        end
        fallback = fallback or obj
      end
    end
  end
  if fallback then
    cache.world = fallback
  end
  return fallback
end

-- Tabel inventory game (onDrop, canDrop, isWorn)
local function FindInventory()
  return ScanGc("inventory", function(t)
    return type(rawget(t, "onDrop")) == "function"
      and type(rawget(t, "canDrop")) == "function"
      and type(rawget(t, "isWorn")) == "function"
  end)
end

-- Tabel "env" yang dikirim game ke modul UI (Trade): berisi inv, invUI, worn(), me(), PX.
-- Semua field publik, jadi tidak perlu upvalue / debug.info.
local function FindGameEnv()
  return ScanGc("env", function(t)
    return type(rawget(t, "worn")) == "function"
      and type(rawget(t, "me")) == "function"
      and type(rawget(t, "inv")) == "table"
      and type(rawget(t, "invUI")) == "table"
  end)
end

-- Tabel API menu game (profile, level, playerLevel, gems)
local function FindApi()
  return ScanGc("api", function(t)
    return type(rawget(t, "profile")) == "function"
      and type(rawget(t, "playerLevel")) == "function"
      and type(rawget(t, "level")) == "function"
  end)
end

-- Tabel "others" game (pemain lain di world)
local function FindOthers()
  return ScanGc("others", function(t)
    return type(rawget(t, "list")) == "function"
      and type(rawget(t, "playerAt")) == "function"
  end)
end

-- Modul log chat game (dipakai untuk menangkap pesan "spun the wheel and got X!")
local function FindChatLog()
  return ScanGc("chatLog", function(t)
    return type(rawget(t, "add")) == "function"
      and type(rawget(t, "nameCode")) == "function"
  end)
end

local ItemDB = nil
local ItemDBDiag = "belum dicoba"
local function GetItemDB()
  if ItemDB then
    return ItemDB
  end
  -- Jalur utama persis hub/dump: require(ReplicatedStorage.Shared.ItemDB).
  local ok, result = pcall(function()
    local shared = ReplicatedStorage:FindFirstChild("Shared") or ReplicatedStorage:WaitForChild("Shared", 5)
    if not shared then
      error("Shared tidak ada di ReplicatedStorage")
    end
    local mod = shared:FindFirstChild("ItemDB") or shared:WaitForChild("ItemDB", 5)
    if not mod then
      error("Shared.ItemDB tidak ada")
    end
    return require(mod)
  end)
  if ok and type(result) == "table" then
    ItemDB = result
    ItemDBDiag = "require(Shared.ItemDB)"
    return ItemDB
  end
  ItemDBDiag = "require gagal: " .. tostring(result)
  -- Cadangan: tabel ItemDB yang sudah dimuat game, dicari di getgc.
  -- Kriteria ketat supaya tidak salah ambil tabel lain: id 2 dan 242
  -- dua-duanya tabel bernama, dan total entri bernama > 100.
  local found = ScanGc("itemdb", function(tbl)
    local a, b = rawget(tbl, 2), rawget(tbl, 242)
    if type(a) ~= "table" or type(b) ~= "table" then
      return false
    end
    if type(rawget(a, "name")) ~= "string" or type(rawget(b, "name")) ~= "string" then
      return false
    end
    local named = 0
    for id, item in pairs(tbl) do
      if type(id) == "number" and type(item) == "table" and type(rawget(item, "name")) == "string" then
        named += 1
        if named > 100 then
          return true
        end
      end
    end
    return false
  end)
  if found then
    ItemDB = found
    ItemDBDiag = "getgc (require gagal)"
  end
  return ItemDB
end

local NetModule = nil
local function GetNet()
  if NetModule then
    return NetModule
  end
  local ok, result = pcall(function()
    local shared = ReplicatedStorage:WaitForChild("Shared", 5)
    return require(shared:WaitForChild("Net", 5))
  end)
  if ok and type(result) == "table" then
    NetModule = result
  end
  return NetModule
end

local function CurrentWorldName()
  local world = FindWorld()
  if not InWorld(world) then
    return ""
  end
  local name = rawget(world, "name")
  return (type(name) == "string" and name ~= "") and name or "?"
end

-- Posisi float (x, y, arah). Dibaca dari upvalue fungsi milik game:
--  B) world.goTo  -> dua angka pertama = posisi pemain (x, kaki y)  [utama]
--  A) inventory.canDrop / onDrop -> cadangan
-- Hasil divalidasi terhadap ukuran world supaya tidak salah baca.
local function ValidPos(world, x, y)
  if type(x) ~= "number" or type(y) ~= "number" or x ~= x or y ~= y then
    return false
  end
  local w, h = rawget(world, "w"), rawget(world, "h")
  if type(w) == "number" and type(h) == "number" then
    return x >= 0 and x <= w + 1 and y >= 0 and y <= h + 3
  end
  return true
end

-- Variabel posisi game (x, y kaki) adalah upvalue milik banyak fungsi. Dibaca dari
-- beberapa fungsi sekaligus lalu dicocokkan supaya tidak salah indeks:
--  1) world.goTo        -> numerik pertama: x, kedua: y
--  2) world.displayHere -> numerik pertama: y, kedua: x
--  3) pengirim PlayerPos (FireServer tiap 0.033 detik) -> [waktu, x, y, vx, vy, hadap]
--  4) inventory.canDrop / onDrop (cadangan lama)
-- Posisi dari paket PlayerPos yang dikirim game tiap 0.033 detik:
-- FireServer(x, y, vx, vy, flags, timestamp). flags: bit1 = hadap kanan, bit2 = di tanah.
-- Ditangkap lewat hook, jadi tidak bergantung pada upvalue / getgc sama sekali.
local PosHook = { last = nil, how = "belum terpasang", count = 0 }

local function PosRecord(x, y, vx, vy, flags)
  if type(x) == "number" and type(y) == "number" and x == x and y == y then
    PosHook.last = { x = x, y = y, vx = vx, vy = vy, flags = flags, t = os.clock() }
    PosHook.count += 1
  end
end

local function InstallPosHook()
  local wrap = newcclosure or function(f) return f end
  if hookmetamethod and getnamecallmethod then
    local okHook = pcall(function()
      local old
      old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
        if getnamecallmethod() == "FireServer" and typeof(self) == "Instance" and self.Name == "PlayerPos" then
          pcall(PosRecord, ...)
        end
        return old(self, ...)
      end))
    end)
    if okHook then
      PosHook.how = "hookmetamethod"
      return true
    end
  end
  if hookfunction then
    local okHook = pcall(function()
      local remote = Instance.new("RemoteEvent")
      local old
      old = hookfunction(remote.FireServer, wrap(function(self, ...)
        if typeof(self) == "Instance" and self.Name == "PlayerPos" then
          pcall(PosRecord, ...)
        end
        return old(self, ...)
      end))
    end)
    if okHook then
      PosHook.how = "hookfunction"
      return true
    end
  end
  PosHook.how = "tidak didukung executor"
  return false
end
pcall(InstallPosHook)

local posDebug = { sources = {}, picked = "-" }
local posSender = nil
local posSenderTry = 0

local function NumericUpvalues(fn, limit)
  local ups, count = ReadUpvalues(fn, limit)
  local nums = {}
  for i = 1, count do
    local value = ups[i]
    if type(value) == "number" and value == value then
      table.insert(nums, value)
    end
  end
  return nums
end

local function FindPosSender(world)
  if posSender then
    return posSender
  end
  if not getgcFn or os.clock() - posSenderTry < 6 then
    return nil
  end
  posSenderTry = os.clock()
  for _, fn in ipairs(getgcFn(true)) do
    if type(fn) == "function" then
      local ups, count = ReadUpvalues(fn, 16)
      local hasRemote, hasWorld = false, false
      for i = 1, count do
        local value = ups[i]
        if value == world then
          hasWorld = true
        elseif typeof(value) == "Instance" and value.Name == "PlayerPos" then
          hasRemote = true
        end
      end
      if hasRemote and hasWorld then
        posSender = fn
        return fn
      end
    end
  end
  return nil
end

local function GetGridState()
  local world = FindWorld()
  if not InWorld(world) then
    return nil, "Belum masuk world"
  end

  local facing = nil
  local found = {}
  local function add(name, x, y)
    if ValidPos(world, x, y) then
      table.insert(found, { name = name, x = x, y = y })
    end
  end

  -- sumber 0: fungsi me() milik game (posisi langsung, tanpa upvalue)
  local envEntry = nil
  local env = FindGameEnv()
  if env then
    local okMe, mx, my = pcall(env.me)
    if okMe then
      add("game.me", mx, my)
      envEntry = found[#found]
      if envEntry and (envEntry.x ~= mx or envEntry.y ~= my) then
        envEntry = nil
      end
    end
  end

  -- sumber utama: paket PlayerPos yang baru dikirim game
  local hookEntry, hookFresh = nil, false
  local last = PosHook.last
  if last and os.clock() - last.t < 3 then
    add("PlayerPos hook", last.x, last.y)
    hookEntry = found[#found]
    hookFresh = hookEntry ~= nil
    if hookFresh and type(last.flags) == "number" then
      facing = (last.flags % 2 == 1) and 1 or -1
    end
  end

  if type(world.goTo) == "function" then
    local n = NumericUpvalues(world.goTo, 24)
    add("goTo", n[1], n[2])
  end
  if type(rawget(world, "displayHere")) == "function" then
    local n = NumericUpvalues(world.displayHere, 24)
    add("displayHere", n[2], n[1])
  end
  -- sumber ketiga hanya dicari kalau dua sumber pertama belum sepakat
  local agreed = false
  for i = 1, #found do
    for j = i + 1, #found do
      if math.abs(found[i].x - found[j].x) < 1e-4 and math.abs(found[i].y - found[j].y) < 1e-4 then
        agreed = true
      end
    end
  end
  if not agreed and not hookFresh and not envEntry then
    local sender = FindPosSender(world)
    if sender then
      local n = NumericUpvalues(sender, 24)
      add("PlayerPos", n[2], n[3])
      if type(n[6]) == "number" and n[6] ~= 0 then
        facing = n[6] > 0 and 1 or -1
      end
    end
  end

  posDebug.sources = found
  local best = nil
  for i = 1, #found do
    for j = i + 1, #found do
      if not best and math.abs(found[i].x - found[j].x) < 1e-4 and math.abs(found[i].y - found[j].y) < 1e-4 then
        best = found[i]
      end
    end
  end
  best = envEntry or hookEntry or best or found[1]

  if not facing then
    local inv = FindInventory()
    if inv and type(inv.canDrop) == "function" then
      local up = ReadUpvalues(inv.canDrop, 12)
      if type(up[3]) == "number" then
        facing = (up[3] >= 0) and 1 or -1
      end
    end
  end
  facing = facing or 1

  if best then
    posDebug.picked = best.name .. (agreed and " (cocok)" or "")
    return best.x, best.y, facing
  end

  -- cadangan lama: inventory
  local inv = FindInventory()
  if inv and type(inv.canDrop) == "function" and type(inv.onDrop) == "function" then
    local canDropUp = ReadUpvalues(inv.canDrop, 12)
    local x = canDropUp[2]
    local dropUp, dropCount = ReadUpvalues(inv.onDrop, 40)
    local nums = {}
    for i = 1, dropCount do
      if type(dropUp[i]) == "number" then
        table.insert(nums, dropUp[i])
      end
    end
    local y = nums[3]
    if ValidPos(world, x, y) then
      posDebug.picked = "inventory"
      return x, y, facing
    end
  end
  posDebug.picked = "-"
  return nil, "Posisi pemain tidak terbaca (executor perlu getgc + debug.getupvalue)"
end

local function GetTile()
  local x, y = GetGridState()
  if not x then
    return nil
  end
  return math.floor(x), math.floor(y - 0.475)
end


local function ParseLock(text)
  local s = (tostring(text or ""):lower():gsub("[%s_%-]", ""))
  if s == "" then
    return nil
  end
  for _, lock in ipairs(LOCKS) do
    if s == lock.key or s == (lock.name:lower():gsub("%s", "")) then
      return lock
    end
    for _, alias in ipairs(lock.alias) do
      if s == alias then
        return lock
      end
    end
  end
  return nil
end

local function LockByKey(key)
  for _, lock in ipairs(LOCKS) do
    if lock.key == key then
      return lock
    end
  end
  return LOCKS[1]
end

local function ItemName(id)
  local db = GetItemDB()
  local item = db and db[id]
  return type(item) == "table" and type(item.name) == "string" and item.name or nil
end

local function FindItemIdByName(name)
  local db = GetItemDB()
  if not db then
    return nil
  end
  local want = name:lower()
  local partialId, partialLen = nil, math.huge
  for id, item in pairs(db) do
    if type(id) == "number" and type(item) == "table" and type(item.name) == "string" then
      local lower = item.name:lower()
      if lower == want then
        return id
      end
      if lower:find(want, 1, true) and #lower < partialLen then
        partialId, partialLen = id, #lower
      end
    end
  end
  return partialId
end

local lockCache = {}
local function ResolveLock(lock)
  local override = cfg.lockIds[lock.key]
  if type(override) == "number" then
    return override
  end
  if lockCache[lock.key] then
    return lockCache[lock.key]
  end
  local id = FindItemIdByName(lock.name)
  if id then
    lockCache[lock.key] = id
  end
  return id
end

-- Jumlah item di backpack (world.backpackNow -> { [slot] = { id, n } })
local function CountItem(id)
  local world = FindWorld()
  if not world or type(rawget(world, "backpackNow")) ~= "function" then
    return nil
  end
  local ok, bag = pcall(world.backpackNow)
  if not ok or type(bag) ~= "table" then
    return nil
  end
  local total = 0
  for _, slot in pairs(bag) do
    if type(slot) == "table" then
      local slotId = slot[1] or slot.id
      if slotId == id then
        total = total + (slot[2] or slot.n or 0)
      end
    end
  end
  return total
end

local dropBusy = false
local lastDropAt = 0
local STACK_MAX = 200 -- batas item per slot di inventory game

-- Click TP memeriksa Noclip.on (fitur Noclip tidak ada di skrip ini)
local Noclip = { on = false }

local cam = nil
local camError = nil

local function FindCameraScored()
  if cam then
    return cam
  end
  if not getconnections or not getupvalueFn then
    camError = "executor tidak punya getconnections/getupvalue"
    return nil
  end
  local px, py = GetGridState()
  if not px then
    camError = "posisi karakter belum terbaca (masuk world dulu)"
    return nil
  end
  local okConn, conns = pcall(getconnections, UserInputService.InputBegan)
  if not okConn or type(conns) ~= "table" then
    camError = "getconnections gagal"
    return nil
  end

  local best, bestScore = nil, math.huge
  for _, conn in ipairs(conns) do
    local fn = conn.Function
    if type(fn) == "function" then
      local ups, count = ReadUpvalues(fn)
      local frames, scales, numbers = {}, {}, {}
      for i = 1, count do
        local value = ups[i]
        if typeof(value) == "Instance" then
          if value:IsA("UIScale") then
            table.insert(scales, { i = i, o = value })
          elseif value:IsA("GuiObject") and value.AbsoluteSize.X > 100 and value.AbsoluteSize.Y > 80 then
            table.insert(frames, { i = i, o = value })
          end
        elseif type(value) == "number" and value == value and math.abs(value) < 100000 then
          table.insert(numbers, { i = i, v = value })
        end
      end
      if #frames > 0 and #scales > 0 and #numbers >= 3 and #numbers <= 120 then
        for _, f in ipairs(frames) do
          for _, sc in ipairs(scales) do
            if sc.o.Scale > 0 then
              local halfW = f.o.AbsoluteSize.X / sc.o.Scale / 2
              local halfH = f.o.AbsoluteSize.Y / sc.o.Scale / 2
              for _, t in ipairs(numbers) do
                if t.v >= 4 and t.v <= 512 then
                  for _, a in ipairs(numbers) do
                    local errX = math.abs(a.v + halfW / t.v - px)
                    if a.i ~= t.i and errX < 6 then
                      for _, b in ipairs(numbers) do
                        if b.i ~= t.i and b.i ~= a.i then
                          local errY = math.abs(b.v + halfH / t.v - py)
                          if errY < 8 and errX + errY < bestScore then
                            bestScore = errX + errY
                            best = {
                              fn = fn, iX = a.i, iY = b.i, iT = t.i,
                              iFrame = f.i, iScale = sc.i,
                            }
                          end
                        end
                      end
                    end
                  end
                end
              end
            end
          end
        end
      end
    end
  end
  if best then
    cam = best
    camError = nil
    return cam
  end
  camError = "kamera tidak cocok (berdiri di tengah world, jauh dari tepi, lalu coba lagi)"
  return nil
end

-- Handler klik bawaan game: upvalue berurutan ... frame, ItemDB, frame dunia, UIScale,
-- kameraX, ukuranTile, kameraY ... Dikenali dari upvalue world + UIScale. Tidak butuh
-- posisi pemain sama sekali.
local function FindCameraOrdered()
  if not getconnections or not getupvalueFn then
    return nil, "executor tidak punya getconnections/getupvalue"
  end
  local world = FindWorld()
  if not world then
    return nil, "tabel world tidak ketemu"
  end
  local okConn, conns = pcall(getconnections, UserInputService.InputBegan)
  if not okConn or type(conns) ~= "table" then
    return nil, "getconnections gagal"
  end
  local w, h = rawget(world, "w"), rawget(world, "h")
  for _, conn in ipairs(conns) do
    local fn = conn.Function
    if type(fn) == "function" then
      local ups, count = ReadUpvalues(fn, 80)
      local hasWorld, scaleIdx = false, nil
      for i = 1, count do
        local value = ups[i]
        if value == world then
          hasWorld = true
        elseif not scaleIdx and typeof(value) == "Instance" and value:IsA("UIScale") then
          scaleIdx = i
        end
      end
      if hasWorld and scaleIdx then
        local frameIdx = nil
        for i = scaleIdx - 1, 1, -1 do
          local value = ups[i]
          if typeof(value) == "Instance" and value:IsA("GuiObject") and value.AbsoluteSize.X > 100 then
            frameIdx = i
            break
          end
        end
        local nums = {}
        for i = scaleIdx + 1, count do
          if type(ups[i]) == "number" then
            table.insert(nums, i)
            if #nums == 3 then
              break
            end
          end
        end
        if frameIdx and #nums == 3 then
          local cx, size, cy = ups[nums[1]], ups[nums[2]], ups[nums[3]]
          local frame, scale = ups[frameIdx], ups[scaleIdx]
          if size >= 4 and size <= 512 and scale.Scale > 0 then
            local ccx = cx + frame.AbsoluteSize.X / scale.Scale / 2 / size
            local ccy = cy + frame.AbsoluteSize.Y / scale.Scale / 2 / size
            if type(w) == "number" and type(h) == "number"
              and ccx > -4 and ccx < w + 4 and ccy > -4 and ccy < h + 4 then
              return {
                fn = fn, iX = nums[1], iT = nums[2], iY = nums[3],
                iFrame = frameIdx, iScale = scaleIdx,
              }
            end
          end
        end
      end
    end
  end
  return nil, "handler klik game tidak cocok"
end

local function FindCameraUpvalues()
  if cam then
    return cam
  end
  local found, why = FindCameraOrdered()
  if found then
    cam = found
    camError = nil
    return cam
  end
  local scored = FindCameraScored()
  if scored then
    return scored
  end
  camError = tostring(why) .. "; " .. tostring(camError)
  return nil
end

-- Kamera dari tabel world.view = { kameraX, kameraY, lebarTile, tinggiTile } yang
-- diperbarui game tiap frame (field publik, tanpa upvalue). Ukuran tile = Assets.TileSize * 2.
local worldGuiCache, worldScaleCache = nil, nil
local function FindWorldGui()
  if worldGuiCache and worldGuiCache.Parent and worldScaleCache and worldScaleCache.Parent then
    return worldGuiCache, worldScaleCache
  end
  for _, obj in ipairs(PlayerGui:GetDescendants()) do
    if obj.Name == "World" and obj:IsA("GuiObject") then
      local scale = obj:FindFirstChildWhichIsA("UIScale", true)
      if scale then
        worldGuiCache, worldScaleCache = obj, scale
        return obj, scale
      end
    end
  end
  return nil
end

local tileSizeCache = nil
local function GameTileSize()
  if tileSizeCache then
    return tileSizeCache
  end
  local ok, value = pcall(function()
    local shared = ReplicatedStorage:WaitForChild("Shared", 3)
    return require(shared:WaitForChild("Assets", 3)).TileSize
  end)
  if ok and type(value) == "number" and value > 0 then
    tileSizeCache = value * 2
  end
  return tileSizeCache
end

local function ViewCam()
  local world = FindWorld()
  local view = world and rawget(world, "view")
  if type(view) ~= "table" or type(view[1]) ~= "number" or type(view[2]) ~= "number" then
    return nil
  end
  local gui, scale = FindWorldGui()
  if not gui or scale.Scale <= 0 then
    return nil
  end
  local size = GameTileSize()
  if not size and type(view[3]) == "number" and view[3] > 0 then
    size = gui.AbsoluteSize.X / scale.Scale / view[3]
  end
  if not size or size <= 0 then
    return nil
  end
  return view[1], view[2], size, gui, scale
end

local function FindCamera()
  if ViewCam() then
    camError = nil
    return { view = true }
  end
  local found = FindCameraUpvalues()
  if found then
    return found
  end
  camError = "world.view/UI World tidak ketemu; " .. tostring(camError)
  return nil
end

local function ScreenToTileLegacy(position)
  local c = FindCameraUpvalues()
  if not c then
    return nil
  end
  local ups = ReadUpvalues(c.fn)
  local cx, cy, size = ups[c.iX], ups[c.iY], ups[c.iT]
  local frame, scale = ups[c.iFrame], ups[c.iScale]
  if type(cx) ~= "number" or type(cy) ~= "number" or type(size) ~= "number" or size <= 0
    or typeof(frame) ~= "Instance" or typeof(scale) ~= "Instance" or scale.Scale <= 0 then
    cam = nil
    camError = "kalibrasi kamera hilang, klik lagi"
    return nil
  end
  -- kalibrasi salah (mis. dihitung saat kamera nempel tepi world)? ulangi di klik berikutnya
  local px, py = GetGridState()
  if px then
    local ccx = cx + frame.AbsoluteSize.X / scale.Scale / 2 / size
    local ccy = cy + frame.AbsoluteSize.Y / scale.Scale / 2 / size
    if math.abs(ccx - px) > 14 or math.abs(ccy - py) > 14 then
      cam = nil
      camError = "kalibrasi kamera melenceng, klik lagi"
      return nil
    end
  end
  local rel = (Vector2.new(position.X, position.Y) - frame.AbsolutePosition) / scale.Scale
  return math.floor(cx + rel.X / size), math.floor(cy + rel.Y / size)
end

local function ScreenToTile(position)
  local cx, cy, size, gui, scale = ViewCam()
  if cx then
    local rel = (Vector2.new(position.X, position.Y) - gui.AbsolutePosition) / scale.Scale
    return math.floor(cx + rel.X / size), math.floor(cy + rel.Y / size)
  end
  return ScreenToTileLegacy(position)
end

local clickConn = nil

local function TeleportToTile(tx, ty)
  local world = FindWorld()
  if not InWorld(world) then
    Notify("Belum masuk world.")
    return
  end
  local w, h, fg = rawget(world, "w"), rawget(world, "h"), rawget(world, "fg")
  if tx < 0 or ty < 0 or tx >= w or ty >= h then
    Notify("Di luar batas world.")
    return
  end
  if not Noclip.on then
    local row = type(fg) == "table" and fg[ty] or nil
    local cell = type(row) == "table" and row[tx] or nil
    if cell and cell ~= 0 then
      Notify("Tujuan tertutup block.")
      return
    end
  end
  local ok, err = pcall(world.goTo, tx, ty)
  if ok then
    Notify(string.format("TP ke %d, %d", tx, ty))
  else
    Notify("TP gagal: " .. tostring(err))
  end
end

local function OnClick(input, processed)
  if processed or not cfg.clickTp then
    return
  end
  if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
    return
  end
  if cfg.shiftOnly and not (UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
    or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)) then
    return
  end
  local tx, ty = ScreenToTile(input.Position)
  if not tx then
    Notify("Click TP: " .. tostring(camError or "posisi klik tidak terbaca"))
    return
  end
  TeleportToTile(tx, ty)
end

local function SetClickTp(on)
  if on then
    if not FindCamera() then
      Notify("Click TP belum siap: " .. tostring(camError))
      -- tetap diaktifkan; kalibrasi dicoba lagi di setiap klik
    end
    if not clickConn then
      clickConn = UserInputService.InputBegan:Connect(OnClick)
    end
    cfg.clickTp = true
  else
    cfg.clickTp = false
    if clickConn then
      clickConn:Disconnect()
      clickConn = nil
    end
  end
  SaveConfig()
  Notify("Click TP: " .. (cfg.clickTp and "AKTIF" or "mati"))
end


local function Diag()
  local world = FindWorld()
  local inWorld = InWorld(world)
  local x, y = GetGridState()
  local c = FindCamera()
  return string.format("World: %s | Posisi: %s | Hook: %s (%d paket) | Kamera: %s | Noclip: %s",
    inWorld and CurrentWorldName() or "BELUM (tabel world tidak ketemu / belum masuk)",
    x and string.format("%.1f, %.1f [%s]", x, y, posDebug.picked) or "tidak terbaca",
    PosHook.how, PosHook.count,
    c and "siap" or ("belum - " .. tostring(camError)),
    Noclip.on and "on" or "off")
end

----------------------------------------------------------------------

----------------------------------------------------------------------
-- WRENCH MODE (v0.10.1)
-- Alur game (Growlocks.lua, handler klik ~baris 10540): kalau inventory.selected == 32 (Wrench),
-- game memanggil others.wrenchAt(posisiKlik). Kalau kena pemain, game memutar suara dialog lalu
-- memanggil playerUi.openPlayer(target) -- inilah yang membuka panel Pull / Kick / Ban.
--
-- Versi lama menunggu InputBegan dengan syarat "processed == false". Klik di atas dunia game
-- sudah diproses GUI game (processed == true), jadi command tidak pernah terkirim dan panel
-- tetap muncul.
--
-- Sekarang playerUi.openPlayer diganti (hook) selama skrip jalan. Saat Wrench Mode aktif, fungsi itu
-- TIDAK membuka panel; ia langsung menjalankan aksi yang dipilih (pull / kick / wban) lewat
-- env.worldCommand milik game -- jalur yang sama dengan tombol di panel dan command chat. Saat mode
-- mati, openPlayer asli dipanggil seperti biasa. wrenchTile (panel wrench blok: sign, pintu, vend,
-- dll) ikut diblok kalau opsi "Blok GUI wrench blok" aktif.
-- Server tetap memutuskan: tanpa role Owner / Access / Staff, command ditolak dengan pesan biasa.
----------------------------------------------------------------------
cache.wrench = { ui = nil, wrapperPlayer = nil, wrapperTile = nil, hooked = false, lastAt = 0 }

do
  local Wrench = cache.wrench
  local RolesModule = nil
  local function GetRoles()
    if RolesModule then
      return RolesModule
    end
    local ok, result = pcall(function()
      local shared = ReplicatedStorage:WaitForChild("Shared", 5)
      return require(shared:WaitForChild("Roles", 5))
    end)
    if ok and type(result) == "table" then
      RolesModule = result
    end
    return RolesModule
  end

  -- Modul panel pemain: punya openPlayer + openProfile (hasil mount di game)
  local function FindPlayerUi()
    return ScanGc("playerUi", function(t)
      return type(rawget(t, "openPlayer")) == "function"
        and type(rawget(t, "openProfile")) == "function"
    end)
  end

  local function Describe(value)
    if type(value) ~= "table" then
      return typeof(value)
    end
    local keys = {}
    for key in pairs(value) do
      table.insert(keys, tostring(key))
      if #keys >= 8 then
        break
      end
    end
    return "tabel: " .. table.concat(keys, ",")
  end

  -- Hasil others.wrenchAt (Player / Character / userId / tabel / string) -> nama untuk command, Player
  local function ResolveTarget(result)
    local plr, name = nil, nil
    if type(result) == "string" then
      name = result
    elseif type(result) == "number" then
      plr = Players:GetPlayerByUserId(result)
    elseif typeof(result) == "Instance" then
      if result:IsA("Player") then
        plr = result
      else
        local ok, found = pcall(Players.GetPlayerFromCharacter, Players, result)
        if ok then
          plr = found
        end
        name = result.Name
      end
    elseif type(result) == "table" then
      local candidate = result.player or result.Player or result.plr
      if typeof(candidate) == "Instance" and candidate:IsA("Player") then
        plr = candidate
      end
      if not plr then
        local id = result.userId or result.UserId or result.uid or result.id
        if type(id) == "number" then
          plr = Players:GetPlayerByUserId(id)
        end
      end
      for _, key in ipairs({ "name", "Name", "username", "Username", "displayName", "DisplayName" }) do
        if not name and type(result[key]) == "string" and result[key] ~= "" then
          name = result[key]
        end
      end
    end
    if plr then
      local roles = GetRoles()
      if roles and type(roles.nameOf) == "function" then
        local ok, resolved = pcall(roles.nameOf, plr)
        if ok and type(resolved) == "string" and resolved ~= "" then
          name = resolved
        end
      end
      name = name or plr.Name
    end
    return name, plr
  end

  local function RunAction(name)
    local action = cfg.wrenchAction
    local serverCmd = (action == "ban") and "wban" or action
    -- jalur utama: env.worldCommand milik game (balasan server tampil di chat game)
    local env = FindGameEnv()
    if env and type(env.worldCommand) == "function" then
      if pcall(env.worldCommand, serverCmd, name) then
        Notify(string.format("Wrench Mode: %s %s", action, name))
        return
      end
    end
    -- cadangan: langsung Net.call
    local net = GetNet()
    if not net or type(net.call) ~= "function" then
      Notify("Wrench Mode: modul Net tidak ditemukan.")
      return
    end
    local ok, resp = pcall(net.call, "WorldCommand", serverCmd, name)
    if not ok then
      Notify(string.format("Wrench Mode (%s %s): gagal menghubungi server.", action, name))
    elseif type(resp) == "table" and resp.lines then
      for _, line in ipairs(resp.lines) do
        Notify(tostring(line))
      end
    elseif type(resp) == "string" then
      Notify(resp)
    else
      Notify(string.format("Wrench Mode: %s %s dikirim.", action, name))
    end
  end

  local function MakeOpenPlayer(original)
    return function(target, ...)
      if not cfg.wrenchModeOn then
        return original(target, ...)
      end
      local name, plr = ResolveTarget(target)
      if plr == Player then
        return original(target, ...) -- wrench diri sendiri: biarkan game
      end
      if not name then
        Notify("Wrench Mode: nama pemain tidak terbaca (" .. Describe(target) .. ").")
        return -- panel tetap diblok
      end
      if os.clock() - Wrench.lastAt < 0.4 then
        return -- debounce: satu klik jangan terkirim dobel
      end
      Wrench.lastAt = os.clock()
      task.spawn(RunAction, name)
    end
  end

  -- Pasang / pastikan hook terpasang. Return true kalau openPlayer berhasil di-hook.
  function Wrench.Install()
    local hooked = false
    local ui = FindPlayerUi()
    if ui then
      local current = rawget(ui, "openPlayer")
      if current ~= Wrench.wrapperPlayer then
        local wrapper = MakeOpenPlayer(current)
        if pcall(function()
          ui.openPlayer = wrapper
        end) and rawget(ui, "openPlayer") == wrapper then
          Wrench.wrapperPlayer = wrapper
          Wrench.ui = ui
          hooked = true
        end
      else
        hooked = true
      end
    end

    local world = FindWorld()
    if world and type(rawget(world, "wrenchTile")) == "function" then
      local current = rawget(world, "wrenchTile")
      if current ~= Wrench.wrapperTile then
        local original = current
        local wrapper = function(...)
          if cfg.wrenchModeOn and cfg.wrenchBlockTiles then
            return
          end
          return original(...)
        end
        if pcall(function()
          world.wrenchTile = wrapper
        end) then
          Wrench.wrapperTile = wrapper
        end
      end
    end

    Wrench.hooked = hooked
    return hooked
  end

  -- Dipanggil setiap Wrench Mode diubah (toggle / command)
  function Wrench.Apply(announce)
    if not cfg.wrenchModeOn then
      return
    end
    local ok = Wrench.Install()
    if announce then
      if ok then
        Notify("Wrench Mode aktif: panel wrench diblok, aksi " .. cfg.wrenchAction .. " otomatis.")
      else
        Notify("Wrench Mode aktif (mode cadangan): panel game tidak bisa diblok.")
      end
    end
  end

  task.spawn(function()
    task.wait(1)
    while true do
      if cfg.wrenchModeOn then
        pcall(Wrench.Install)
      end
      task.wait(2)
    end
  end)

  -- Cadangan kalau openPlayer tidak bisa di-hook (modul dibekukan): klik langsung lewat wrenchAt.
  -- Tanpa syarat "processed", tapi panel game tidak bisa diblok di mode ini.
  local function OnWrenchClick(input)
    if not cfg.wrenchModeOn or Wrench.hooked then
      return
    end
    if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
      return
    end
    local inv = FindInventory()
    local id = FindItemIdByName("Wrench") or 32
    if not inv or inv.selected ~= id then
      return
    end
    local others = FindOthers()
    if not others or type(others.wrenchAt) ~= "function" then
      return
    end
    local okHit, result = pcall(others.wrenchAt, Vector2.new(input.Position.X, input.Position.Y))
    if not okHit or not result then
      return
    end
    local name, plr = ResolveTarget(result)
    if not name or plr == Player or os.clock() - Wrench.lastAt < 0.4 then
      return
    end
    Wrench.lastAt = os.clock()
    task.spawn(RunAction, name)
  end
  UserInputService.InputBegan:Connect(OnWrenchClick)
end

local C = {
  window = Color3.fromRGB(255, 241, 204), -- krem
  header = Color3.fromRGB(255, 150, 60),  -- oranye
  card = Color3.fromRGB(255, 255, 255),
  cardOn = Color3.fromRGB(122, 220, 110), -- hijau permen
  accent = Color3.fromRGB(88, 172, 255),
  ink = Color3.fromRGB(70, 44, 32),       -- outline cokelat tua
  text = Color3.fromRGB(70, 44, 32),
  mute = Color3.fromRGB(128, 98, 80),
  ok = Color3.fromRGB(122, 220, 110),
  bad = Color3.fromRGB(255, 100, 100),
}
local FONT = Enum.Font.FredokaOne
local FONT_BODY = Enum.Font.GothamMedium

local ui = { gui = nil, window = nil, pages = {}, tabs = {}, refreshers = {}, orders = setmetatable({}, { __mode = "k" }) }

local function New(class, props, parent)
  local obj = Instance.new(class)
  for key, value in pairs(props) do
    obj[key] = value
  end
  obj.Parent = parent
  return obj
end

local function NextOrder(parent)
  local n = (ui.orders[parent] or 0) + 1
  ui.orders[parent] = n
  return n
end

local function Round(obj, radius)
  return New("UICorner", { CornerRadius = UDim.new(0, radius or 8) }, obj)
end

-- garis tepi tebal ala kartun
local function Outline(obj, thickness)
  return New("UIStroke", {
    Color = C.ink,
    Thickness = thickness or 2,
    ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
  }, obj)
end

local function AddLabel(parent, text, color, size)
  return New("TextLabel", {
    Size = UDim2.new(1, 0, 0, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    BackgroundTransparency = 1,
    Text = text,
    TextColor3 = color or C.mute,
    Font = FONT_BODY,
    TextSize = size or 10,
    TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left,
    LayoutOrder = NextOrder(parent),
  }, parent)
end

local function AddSection(parent, text)
  return New("TextLabel", {
    Size = UDim2.new(1, 0, 0, 14),
    BackgroundTransparency = 1,
    Text = "~ " .. text .. " ~",
    TextColor3 = C.header,
    Font = FONT,
    TextSize = 12,
    TextXAlignment = Enum.TextXAlignment.Left,
    LayoutOrder = NextOrder(parent),
  }, parent)
end

local function AddButton(parent, text, callback, color)
  local button = New("TextButton", {
    Size = UDim2.new(1, 0, 0, 26),
    BackgroundColor3 = color or C.card,
    Text = text,
    TextColor3 = C.text,
    Font = FONT,
    TextSize = 12,
    TextTruncate = Enum.TextTruncate.AtEnd,
    AutoButtonColor = true,
    BorderSizePixel = 0,
    LayoutOrder = NextOrder(parent),
  }, parent)
  Round(button, 8)
  Outline(button, 2)
  button.MouseButton1Click:Connect(callback)
  return button
end

local function AddToggle(parent, title, getState, onToggle)
  local button
  local function Paint()
    local on = getState()
    button.Text = title .. (on and "  [ON]" or "  [OFF]")
    button.BackgroundColor3 = on and C.cardOn or C.card
  end
  button = AddButton(parent, title, function()
    onToggle(not getState())
    Paint()
  end)
  Paint()
  table.insert(ui.refreshers, Paint)
  return button
end

local function AddInput(parent, title, value, placeholder, onCommit)
  local card = New("Frame", {
    Size = UDim2.new(1, 0, 0, 28),
    BackgroundColor3 = C.card,
    BorderSizePixel = 0,
    LayoutOrder = NextOrder(parent),
  }, parent)
  Round(card, 8)
  Outline(card, 2)
  New("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(8, 0),
    Size = UDim2.new(0.5, -8, 1, 0),
    Text = title,
    TextColor3 = C.text,
    Font = FONT,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
  }, card)
  local box = New("TextBox", {
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -5, 0.5, 0),
    Size = UDim2.new(0.44, 0, 0, 20),
    BackgroundColor3 = C.window,
    BorderSizePixel = 0,
    Text = tostring(value),
    PlaceholderText = placeholder or "",
    TextColor3 = C.text,
    PlaceholderColor3 = C.mute,
    Font = FONT_BODY,
    TextSize = 11,
    ClearTextOnFocus = false,
  }, card)
  Round(box, 6)
  box.FocusLost:Connect(function()
    onCommit(box.Text, box)
  end)
  return box
end

local function MakeBox(parent)
  local box = New("Frame", {
    Size = UDim2.new(1, 0, 0, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    BackgroundTransparency = 1,
    LayoutOrder = NextOrder(parent),
  }, parent)
  New("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, box)
  return box
end

local function ClearBox(box)
  for _, child in ipairs(box:GetChildren()) do
    if not child:IsA("UIListLayout") then
      child:Destroy()
    end
  end
  ui.orders[box] = 0
end

local function AddRows(parent, rows)
  local card = New("Frame", {
    Size = UDim2.new(1, 0, 0, #rows * 17 + 8),
    BackgroundColor3 = C.card,
    BorderSizePixel = 0,
    LayoutOrder = NextOrder(parent),
  }, parent)
  Round(card, 8)
  Outline(card, 2)
  local labels = {}
  for index, row in ipairs(rows) do
    local y = 4 + (index - 1) * 17
    New("TextLabel", {
      BackgroundTransparency = 1,
      Position = UDim2.fromOffset(8, y),
      Size = UDim2.new(0.38, -8, 0, 16),
      Text = row.label,
      TextColor3 = C.mute,
      Font = FONT_BODY,
      TextSize = 10,
      TextXAlignment = Enum.TextXAlignment.Left,
    }, card)
    labels[row.key] = New("TextLabel", {
      BackgroundTransparency = 1,
      Position = UDim2.new(0.38, 0, 0, y),
      Size = UDim2.new(0.62, -8, 0, 16),
      Text = row.value or "...",
      TextColor3 = C.text,
      Font = FONT_BODY,
      TextSize = 10,
      TextXAlignment = Enum.TextXAlignment.Left,
      TextTruncate = Enum.TextTruncate.AtEnd,
    }, card)
  end
  return labels
end

local function GetGui()
  if ui.gui and ui.gui.Parent then
    return ui.gui
  end
  ui.gui = New("ScreenGui", {
    Name = "PeexProxyGrowlock",
    ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    DisplayOrder = 999,
  }, nil)
  local okParent = pcall(function()
    ui.gui.Parent = (gethui and gethui()) or PlayerGui
  end)
  if not okParent or not ui.gui.Parent then
    ui.gui.Parent = PlayerGui
  end
  return ui.gui
end

----------------------------------------------------------------------
-- HOST BJ: NILAI LOCK, FORMAT, PAJAK
-- Nilai lock (gems) bisa diubah lewat /lockval atau tab Host BJ:
--   Small Lock 50 | Big Lock 200 | Huge Lock 500 | World Lock 2000
----------------------------------------------------------------------
local PAY_ORDER = { "wl", "huge", "big", "small" } -- urutan bayar: besar ke kecil
local GEM_ID = 112 -- id item Gem di game (drop gems)
local GEM_GAP = 0.6 -- jeda tanpa gem baru = satu break dianggap selesai (detik)
local BET_RX, BET_RY = 2, 1 -- zona bet di sekitar tile Pos (kiri-kanan, atas-bawah)

local function Commas(value)
  local s = tostring(math.floor((tonumber(value) or 0) + 0.5))
  local sign, digits = s:match("^(%-?)(%d+)$")
  if not digits then
    return s
  end
  local grouped = digits:reverse():gsub("(%d%d%d)", "%1,")
  grouped = grouped:reverse()
  grouped = grouped:gsub("^,", "")
  return sign .. grouped
end

local function Num(value)
  local s = string.format("%.2f", value)
  s = s:gsub("0+$", "")
  s = s:gsub("%.$", "")
  return s
end

local function LockValue(key)
  return tonumber(cfg.values[key]) or 0
end

local function GemsText(gems)
  local wl = LockValue("wl")
  if wl > 0 then
    return string.format("%s gems (%s WL)", Commas(gems), Num(gems / wl))
  end
  return Commas(gems) .. " gems"
end

local lockMap, lockMapAt = {}, -100
local function LockMap()
  if os.clock() - lockMapAt > 5 then
    lockMap = {}
    for _, lock in ipairs(LOCKS) do
      local id = ResolveLock(lock)
      if id then
        lockMap[id] = lock
      end
    end
    lockMapAt = os.clock()
  end
  return lockMap
end

-- nilai gems satu drop bet (gems atau lock yang nilainya sudah diset); nil = bukan bet
local function DropValue(drop)
  local n = (type(drop.n) == "number" and drop.n > 0) and drop.n or 1
  if drop.id == GEM_ID then
    if cfg.betGems then
      return n, "Gems"
    end
    return nil -- gems dari break tidak dianggap bet (dan tidak diambil)
  end
  local lock = LockMap()[drop.id]
  if lock then
    local value = LockValue(lock.key)
    if value > 0 then
      return value * n, lock.name
    end
  end
  return nil
end

local function TileText(spot)
  if type(spot) == "table" and type(spot.x) == "number" then
    return string.format("%d,%d", spot.x, spot.y)
  end
  return "-"
end

-- Spot tersimpan di cfg[kind][indeks] = { x, y, world }; hanya aktif di world yang sama
local function SpotAt(kind, index)
  local spot = cfg[kind][tostring(index)]
  if type(spot) == "table" and type(spot.x) == "number" and type(spot.y) == "number" then
    local name = CurrentWorldName()
    if name ~= "" and (spot.world == name or name == "?" or spot.world == "?" or spot.world == nil) then
      return spot
    end
  end
  return nil
end

local function SpotList(kind, count)
  local list = {}
  for index = 1, count do
    local spot = SpotAt(kind, index)
    if spot then
      table.insert(list, { i = index, x = spot.x, y = spot.y })
    end
  end
  return list
end

-- Simpan spot di tile berdiri (atau koordinat x y). arg: "clear" untuk menghapus
local function SetSpot(kind, index, a, b, label)
  if a == "clear" or a == "hapus" or a == "off" then
    cfg[kind][tostring(index)] = nil
    SaveConfig()
    Notify(label .. " dihapus.")
    return true
  end
  local x, y
  if tonumber(a) and tonumber(b) then
    x, y = math.floor(tonumber(a)), math.floor(tonumber(b))
  else
    x, y = GetTile()
  end
  local worldName = CurrentWorldName()
  if not x or worldName == "" then
    Notify("Masuk world dulu (posisi belum terbaca).")
    return false
  end
  cfg[kind][tostring(index)] = { x = x, y = y, world = worldName }
  SaveConfig()
  Notify(string.format("%s diset: %d, %d", label, x, y))
  return true
end

-- Pindah ke tile memakai world.goTo bawaan game (sama seperti Click TP)
local function GoTile(tx, ty)
  local world = FindWorld()
  if not InWorld(world) then
    return false
  end
  if not pcall(world.goTo, tx, ty) then
    return false
  end
  local started = os.clock()
  while os.clock() - started < 1 do
    local cx, cy = GetTile()
    if not cx then
      task.wait(0.3)
      return true
    end
    if math.abs(cx - tx) <= 1 and math.abs(cy - ty) <= 1 then
      return true
    end
    task.wait(0.05)
  end
  return false
end

-- Drop item sinkron lewat inventory.onDrop milik game. Return jumlah yang benar-benar keluar.
local function DropItemSync(id, amount)
  local inv = FindInventory()
  if not inv or type(inv.onDrop) ~= "function" then
    return 0, "Inventory game tidak ditemukan (executor perlu getgc)"
  end
  local okCan, canDrop = pcall(inv.canDrop)
  if okCan and canDrop == false then
    return 0, "Tidak bisa drop di posisi ini"
  end
  local before = CountItem(id)
  local remaining = amount
  while remaining > 0 do
    local gap = 0.34 - (os.clock() - lastDropAt)
    if gap > 0 then
      task.wait(gap)
    end
    local n = math.min(remaining, STACK_MAX)
    lastDropAt = os.clock()
    local ok, err = pcall(inv.onDrop, id, n)
    if not ok then
      return amount - remaining, tostring(err)
    end
    remaining -= n
  end
  task.wait(0.4)
  local after = CountItem(id)
  if before ~= nil and after ~= nil then
    return math.max(0, before - after)
  end
  return amount
end

----------------------------------------------------------------------
-- DROP LOCK CEPAT
--   /wd [jumlah]  World Lock     /dd [jumlah]  Diamond Lock     /bg [jumlah]  Blue Gem Lock
--   /sl [jumlah]  Small Lock     /bl [jumlah]  Big Lock         /hl [jumlah]  Huge Lock
--   /daw          semua WL + DL + BGL yang ada (Small / Big / Huge Lock tidak ikut)
-- Jumlah kosong = 1, "all" = semua yang dimiliki. Memakai inventory.onDrop milik game.
----------------------------------------------------------------------
local ALL_DROP_KEYS = { "wl", "dl", "bgl" }

local function DropLockCommand(key, amountArg)
  if dropBusy then
    Notify("Tunggu, drop sebelumnya belum selesai.")
    return
  end
  if CurrentWorldName() == "" then
    Notify("Kamu belum berada di dalam world.")
    return
  end
  local lock = LockByKey(key)
  local id = ResolveLock(lock)
  if not id then
    Notify(lock.name .. " tidak ditemukan di ItemDB game.")
    return
  end
  local have = CountItem(id)
  if have ~= nil and have <= 0 then
    Notify("Kamu tidak punya " .. lock.name .. ".")
    return
  end
  local word = tostring(amountArg or ""):lower()
  local amount
  if word == "" then
    amount = 1
  elseif word == "all" or word == "semua" then
    amount = have or 0
  else
    amount = math.floor(tonumber(word) or 0)
  end
  if amount < 1 then
    Notify(string.format("Jumlah tidak valid. Pakai: %s%s <jumlah|all>", cfg.prefix, ({ wl = "wd", dl = "dd", bgl = "bg", small = "sl", big = "bl", huge = "hl" })[key] or key))
    return
  end
  if have and amount > have then
    amount = have
  end
  dropBusy = true
  task.spawn(function()
    local dropped, why = DropItemSync(id, amount)
    dropBusy = false
    if why then
      Notify(lock.name .. ": " .. why)
    end
    if dropped > 0 then
      local left = CountItem(id)
      Notify(string.format("Drop %d %s (sisa %s)", dropped, lock.name, left ~= nil and tostring(left) or "?"))
    elseif not why then
      Notify("Jumlah " .. lock.name .. " tidak berkurang. Mungkin diblok game (cek posisi / lock world).")
    end
  end)
end

local function DropAllLocks()
  if dropBusy then
    Notify("Tunggu, drop sebelumnya belum selesai.")
    return
  end
  if CurrentWorldName() == "" then
    Notify("Kamu belum berada di dalam world.")
    return
  end
  local jobs = {}
  for _, key in ipairs(ALL_DROP_KEYS) do
    local lock = LockByKey(key)
    local id = ResolveLock(lock)
    local have = id and CountItem(id) or nil
    if id and have and have > 0 then
      table.insert(jobs, { lock = lock, id = id, have = have, key = key })
    end
  end
  if #jobs == 0 then
    Notify("Tidak ada World Lock / Diamond Lock / Blue Gem Lock di inventory.")
    return
  end
  dropBusy = true
  task.spawn(function()
    local parts = {}
    for _, job in ipairs(jobs) do
      local dropped, why = DropItemSync(job.id, job.have)
      if dropped > 0 then
        table.insert(parts, string.format("%d %s", dropped, ({ wl = "WL", dl = "DL", bgl = "BGL" })[job.key]))
      end
      if why then
        Notify(job.lock.name .. ": " .. why)
        break
      end
    end
    dropBusy = false
    Notify(#parts > 0 and ("Drop semua: " .. table.concat(parts, ", ")) or "Tidak ada lock yang keluar (cek posisi / lock world).")
  end)
end

----------------------------------------------------------------------
-- SESI (simpan / muat)
-- Semua pengaturan Host BJ (P1-P6, Pos1-2, pajak, nilai lock, pembulatan, opsi) disimpan
-- per nama world di PeexProxy_Session.json + satu sesi "terakhir". Disimpan otomatis tiap
-- ada perubahan; saat script dijalankan ulang dan kamu masuk world yang sama, sesi world itu
-- dimuat sendiri. Executor tanpa writefile memakai cadangan di memori (hilang saat rejoin).
----------------------------------------------------------------------
local SESSION_FILE = "PeexProxy_Session.json"
local Session = { store = { worlds = {}, last = nil }, mode = "belum disimpan", savedAt = nil }

local function DeepCopy(value)
  if type(value) ~= "table" then
    return value
  end
  local copy = {}
  for key, inner in pairs(value) do
    copy[key] = DeepCopy(inner)
  end
  return copy
end

local function SessionRead()
  local data
  pcall(function()
    if readfile and isfile and isfile(SESSION_FILE) then
      data = HttpService:JSONDecode(readfile(SESSION_FILE))
    end
  end)
  if type(data) ~= "table" and type(genv.PeexProxySessionMem) == "table" then
    data = DeepCopy(genv.PeexProxySessionMem)
  end
  if type(data) == "table" then
    Session.store.worlds = type(data.worlds) == "table" and data.worlds or {}
    Session.store.last = type(data.last) == "table" and data.last or nil
    if Session.store.last and tonumber(Session.store.last.saved) then
      Session.savedAt = tonumber(Session.store.last.saved)
      Session.mode = "dimuat dari penyimpanan"
    end
  end
end

local function SessionWrite()
  local okFile = false
  pcall(function()
    if writefile then
      writefile(SESSION_FILE, HttpService:JSONEncode(Session.store))
      okFile = true
    end
  end)
  genv.PeexProxySessionMem = DeepCopy(Session.store)
  Session.mode = okFile and "file" or "memori (executor tanpa writefile)"
  return okFile
end

local function RealWorldName()
  local name = CurrentWorldName()
  if name ~= "" and name ~= "?" then
    return name
  end
  return nil
end

local function SessionSnapshot()
  return {
    betPos = DeepCopy(cfg.betPos),
    tax = cfg.tax,
    roundTo = cfg.roundTo,
    values = DeepCopy(cfg.values),
    gemAll = cfg.gemAll,
    betGems = cfg.betGems,
    saved = os.time(),
  }
end

function Session.Save(silent)
  local snap = SessionSnapshot()
  local worldName = RealWorldName()
  Session.store.last = snap
  if worldName then
    Session.store.worlds[worldName] = DeepCopy(snap)
  end
  Session.savedAt = snap.saved
  SessionWrite()
  if not silent then
    Notify(string.format("Sesi disimpan%s [%s]. Saat script dijalankan ulang, pengaturan dimuat otomatis.",
      worldName and (" untuk world " .. worldName) or "", Session.mode))
  end
end

local function ApplySnapshot(snap)
  cfg.betPos = DeepCopy(snap.betPos or {})
  if tonumber(snap.tax) then
    cfg.tax = math.clamp(tonumber(snap.tax), 0, 100)
  end
  if tonumber(snap.roundTo) then
    cfg.roundTo = math.max(1, math.floor(tonumber(snap.roundTo)))
  end
  if type(snap.values) == "table" then
    for key, amount in pairs(snap.values) do
      if cfg.values[key] ~= nil and tonumber(amount) then
        cfg.values[key] = tonumber(amount)
      end
    end
  end
  if snap.gemAll ~= nil then
    cfg.gemAll = snap.gemAll == true
  end
  if snap.betGems ~= nil then
    cfg.betGems = snap.betGems == true
  end
  -- tulis ke config tanpa memicu simpan-ulang sesi
  pcall(function()
    if writefile then
      writefile(CONFIG_FILE, HttpService:JSONEncode(cfg))
    end
  end)
end

local function CountSet(map)
  local n = 0
  if type(map) == "table" then
    for _, spot in pairs(map) do
      if type(spot) == "table" and type(spot.x) == "number" then
        n += 1
      end
    end
  end
  return n
end

function Session.Load(silent)
  local worldName = RealWorldName()
  local snap = (worldName and Session.store.worlds[worldName]) or Session.store.last
  if type(snap) ~= "table" then
    if not silent then
      Notify("Belum ada sesi tersimpan. Atur dulu lalu tekan Simpan sesi.")
    end
    return false
  end
  ApplySnapshot(snap)
  if not silent then
    Notify(string.format("Sesi dimuat: %d tempat break (P), %d Pos, pajak %s%%.",
      CountSet(cfg.betPos), Num(cfg.tax)))
  end
  return true
end

function Session.Info()
  local worldName = RealWorldName()
  local saved = worldName and Session.store.worlds[worldName] ~= nil
  local stamp = "-"
  if Session.savedAt then
    pcall(function()
      stamp = os.date("%d/%m %H:%M:%S", Session.savedAt)
    end)
  end
  local has = next(Session.store.worlds) ~= nil or Session.store.last ~= nil
  return string.format("Sesi tersimpan: %s | Sesi world ini: %s | Terakhir: %s | Penyimpanan: %s",
    has and "ya" or "belum", saved and "ada" or "belum", stamp, Session.mode)
end

SessionRead()
SessionAutoSave = function()
  Session.Save(true)
end

-- Masuk / pindah world: muat sesi world itu kalau ada
task.spawn(function()
  local lastWorld = nil
  while true do
    local name = RealWorldName()
    if name and name ~= lastWorld then
      local first = lastWorld == nil
      lastWorld = name
      local snap = Session.store.worlds[name]
      if snap then
        ApplySnapshot(snap)
        Notify(string.format("Sesi world %s dimuat: %d tempat break, %d Pos, pajak %s%%.",
          name, CountSet(cfg.betPos), Num(cfg.tax)))
      elseif not first then
        Notify("World baru: " .. name .. ". Atur tempat break / Pos lalu simpan sesi.")
      end
    end
    task.wait(1)
  end
end)

if Session.store.last == nil and CountSet(cfg.betPos) > 0 then
  Session.Save(true)
end

----------------------------------------------------------------------
-- CEK GEMS
-- Gem yang keluar saat block di-break adalah drop dengan id 112 dan jumlah n
-- (world.dropList). Script memantau drop gem BARU yang muncul dekat spot P1..P6,
-- menjumlahkannya per break, lalu menampilkan angkanya di atas tile (overlay)
-- dan di tab Host BJ.
----------------------------------------------------------------------
local GemWatch = {
  on = false,
  token = 0,
  conn = nil,
  tiles = {}, -- ["x,y"] = { x, y, sum }  total gems yang sedang ada di tiap tile
}

-- Dihitung dari ISI tiap tile saat ini (jumlah gems di drop pada tile itu), jadi angkanya
-- turun / hilang sendiri tepat saat gems di-collect, tanpa perlu tombol reset.
local function GemTick(world)
  local ok, list = pcall(world.dropList)
  if not ok or type(list) ~= "table" then
    return
  end
  local tilesNow = {}
  for _, drop in ipairs(list) do
    if type(drop) == "table" and drop.id == GEM_ID and type(drop.x) == "number" and type(drop.y) == "number" then
      if not (drop.flown or drop.taking) then -- sedang diambil: anggap sudah tidak ada
        local n = (type(drop.n) == "number") and drop.n or 0
        local tx, ty = math.floor(drop.x), math.floor(drop.y)
        local key = tx .. "," .. ty
        local tile = tilesNow[key]
        if not tile then
          tile = { x = tx, y = ty, sum = 0 }
          tilesNow[key] = tile
        end
        tile.sum += n
      end
    end
  end
  GemWatch.tiles = tilesNow
end

function GemWatch.Stop()
  GemWatch.on = false
  GemWatch.token += 1
  if GemWatch.conn then
    GemWatch.conn:Disconnect()
    GemWatch.conn = nil
  end
end

function GemWatch.Start()
  if GemWatch.on then
    return true
  end
  local world = FindWorld()
  if not InWorld(world) then
    Notify("Belum masuk world.")
    return false
  end
  GemWatch.tiles = {}
  GemWatch.on = true
  GemWatch.token += 1
  GemWatch.conn = RunService.Heartbeat:Connect(function()
    local w = cache.world
    if w and InWorld(w) then
      pcall(GemTick, w)
    end
  end)
  return true
end

----------------------------------------------------------------------
-- ROUND BET: Pos 1 vs Pos 2, pajak, payout
----------------------------------------------------------------------
local BetRound = { bets = { { gems = 0, items = {} }, { gems = 0, items = {} } }, paid = 0, history = {} }
local Bet = {
  on = false,
  token = 0,
  status = "Mati",
  busy = false, -- true selama payout (auto collect berhenti sementara)
  readyToCollect = false, -- true setelah Pos1 DAN Pos2 sama-sama kedapatan bet di round ini
  ignore = setmetatable({}, { __mode = "k" }),
}

local function ResetRound()
  BetRound.bets = { { gems = 0, items = {} }, { gems = 0, items = {} } }
  BetRound.paid = 0
  Bet.readyToCollect = false
end

-- Hitung pot, pajak, dan payout. Payout dibulatkan KE BAWAH ke kelipatan cfg.roundTo,
-- sisa pembulatan jadi bagian host (ikut dihitung sebagai pajak efektif).
local function Calc()
  local pot = BetRound.bets[1].gems + BetRound.bets[2].gems
  local unit = math.max(1, math.floor(tonumber(cfg.roundTo) or 50))
  local net = pot - pot * (tonumber(cfg.tax) or 0) / 100
  local payout = math.floor(net / unit + 1e-9) * unit
  return {
    pot = pot,
    tax = pot - payout,
    payout = payout,
    owed = math.max(0, payout - BetRound.paid),
  }
end

-- Susun payout dari lock yang ada di inventory (WL, HL, BL, SL; besar ke kecil)
local function Plan(gems)
  local plan, left = {}, gems
  for _, key in ipairs(PAY_ORDER) do
    local value = LockValue(key)
    local lock = LockByKey(key)
    local id = value > 0 and ResolveLock(lock) or nil
    if id then
      local have = CountItem(id) or 0
      local use = math.min(have, math.floor(left / value))
      if use > 0 then
        table.insert(plan, { key = key, lock = lock, id = id, count = use, value = value })
        left -= use * value
      end
    end
  end
  return plan, left
end

local SHORT_NAME = { wl = "WL", huge = "HL", big = "BL", small = "SL" }
local function PlanText(plan)
  if #plan == 0 then
    return "-"
  end
  local parts = {}
  for _, entry in ipairs(plan) do
    table.insert(parts, string.format("%d %s", entry.count, SHORT_NAME[entry.key] or entry.key))
  end
  return table.concat(parts, " + ")
end

local function Announce()
  local c = Calc()
  local plan, short = Plan(c.owed)
  Notify(string.format("Bet P1 %s | P2 %s | Pot %s | Pajak %s%% = %s | Bayar %s = %s%s",
    GemsText(BetRound.bets[1].gems), GemsText(BetRound.bets[2].gems), GemsText(c.pot),
    Num(tonumber(cfg.tax) or 0), GemsText(c.tax), GemsText(c.owed), PlanText(plan),
    short > 0 and (" (kurang " .. Commas(short) .. " gems)") or ""))
end

local function ValidDrop(drop)
  return type(drop) == "table" and type(drop.id) == "number" and type(drop.x) == "number"
    and type(drop.y) == "number" and not drop.pending and not Bet.ignore[drop]
end

-- zona bet: milik Pos yang paling dekat
local function BetSide(tx, ty, pos)
  local best, bestDist
  for side = 1, 2 do
    local spot = pos[side]
    if spot then
      local dx, dy = math.abs(tx - spot.x), math.abs(ty - spot.y)
      if dx <= BET_RX and dy <= BET_RY then
        local dist = dx + dy * 2
        if not bestDist or dist < bestDist then
          best, bestDist = side, dist
        end
      end
    end
  end
  return best
end

local function RunBet(token)
  local function alive()
    return Bet.on and Bet.token == token
  end
  local skipUntil = setmetatable({}, { __mode = "k" })
  local home, collected, settleAt = nil, false, 0
  local warned = {}

  while alive() do
    local world = FindWorld()
    if Bet.busy then
      task.wait(0.2)
    elseif not InWorld(world) then
      Bet.status = "Belum masuk world"
      task.wait(0.5)
    else
      local pos = { SpotAt("betPos", 1), SpotAt("betPos", 2) }
      if not pos[1] and not pos[2] then
        Bet.status = "Set /pos1 dan /pos2 dulu"
        task.wait(0.5)
      else
        local now = os.clock()
        local cands = {}
        local ok, list = pcall(world.dropList)
        if ok and type(list) == "table" then
          for _, drop in ipairs(list) do
            if ValidDrop(drop) and (skipUntil[drop] or 0) < now then
              local tx, ty = math.floor(drop.x), math.floor(drop.y)
              local side = BetSide(tx, ty, pos)
              if side then
                local value, label = DropValue(drop)
                if value then
                  table.insert(cands, { drop = drop, side = side, value = value, label = label, tx = tx, ty = ty })
                elseif drop.id ~= GEM_ID and not warned[drop.id] then
                  warned[drop.id] = true
                  Notify(string.format("Item %s di zona bet tidak dihitung (bukan gems / lock bernilai). Atur nilainya dengan %slockval.",
                    tostring(ItemName(drop.id) or drop.id), cfg.prefix))
                end
              end
            end
          end
        end

        local haveSide, sideValue = { false, false }, { 0, 0 }
        for _, c in ipairs(cands) do
          haveSide[c.side] = true
          sideValue[c.side] += c.value
        end
        local bothHave = haveSide[1] and haveSide[2]
        local valuesMatch = bothHave and sideValue[1] == sideValue[2]

        if #cands == 0 then
          Bet.status = "Menunggu bet"
          if collected and os.clock() - settleAt > 1.2 then
            if home then
              GoTile(home.x, home.y)
              home = nil
            end
            collected = false
            Announce()
          end
          task.wait(0.15)
        elseif not Bet.readyToCollect and not valuesMatch then
          if bothHave then
            -- Pos1 dan Pos2 sama-sama ada bet, tapi NILAINYA beda (mis. 2 WL vs 1 WL):
            -- dibiarkan di tanah, tidak di-collect sampai nilainya sama persis.
            Bet.status = string.format("Nilai beda: Pos1 %s vs Pos2 %s (menunggu sama)",
              GemsText(sideValue[1]), GemsText(sideValue[2]))
            local mismatchKey = sideValue[1] .. ":" .. sideValue[2]
            if warned[mismatchKey] ~= true then
              warned[mismatchKey] = true
              Notify(string.format("Bet nilai beda: Pos1 %s, Pos2 %s. Tidak di-collect sampai sama.",
                GemsText(sideValue[1]), GemsText(sideValue[2])))
            end
          else
            -- Pos1 dan Pos2 belum SAMA-SAMA ada bet: dibiarkan dulu di tanah, belum
            -- di-collect, supaya tidak ambil sepihak sebelum lawannya ikut taruhan.
            Bet.status = string.format("Menunggu bet Pos%d juga (Pos%d sudah)",
              haveSide[1] and 2 or 1, haveSide[1] and 1 or 2)
          end
          task.wait(0.2)
        else
          if valuesMatch then
            Bet.readyToCollect = true
          end
          if not home then
            local hx, hy = GetTile()
            if hx then
              home = { x = hx, y = hy }
            end
          end
          table.sort(cands, function(a, b)
            if a.side ~= b.side then
              return a.side < b.side
            end
            if a.ty ~= b.ty then
              return a.ty < b.ty
            end
            return a.tx < b.tx
          end)
          local target = cands[1]
          Bet.status = "Collect bet P" .. target.side
          GoTile(target.tx, target.ty)
          local tracked = {}
          for _, c in ipairs(cands) do
            if c.tx == target.tx and c.ty == target.ty then
              table.insert(tracked, c)
            end
          end
          local waited = os.clock()
          while alive() and os.clock() - waited < 1.3 do
            local present, still = {}, false
            local ok2, list2 = pcall(world.dropList)
            if ok2 and type(list2) == "table" then
              for _, d in ipairs(list2) do
                present[d] = true
              end
            end
            for _, c in ipairs(tracked) do
              if not c.done then
                if present[c.drop] then
                  still = true
                else
                  c.done = true
                  local bet = BetRound.bets[c.side]
                  bet.gems += c.value
                  bet.items[c.label] = (bet.items[c.label] or 0)
                    + ((type(c.drop.n) == "number" and c.drop.n > 0) and c.drop.n or 1)
                  collected = true
                end
              end
            end
            if not still then
              break
            end
            task.wait(0.05)
          end
          for _, c in ipairs(tracked) do
            if not c.done then
              -- tidak terambil: coba lagi nanti (drop di Display Block lebih cepat)
              skipUntil[c.drop] = os.clock() + (c.drop.display and 3 or 10)
            end
          end
          settleAt = os.clock()
        end
      end
    end
  end
  Bet.status = "Mati"
end

-- Dipakai /cbet: cek & collect SEKALI JALAN, aturan sama dengan Auto Collect Bet
-- (nilai Pos1 dan Pos2 harus PERSIS SAMA, kalau tidak, tidak di-collect).
function Bet.CollectOnce()
  if Bet.busy then
    Notify("Bet: sedang proses payout, coba lagi sebentar.")
    return
  end
  local world = FindWorld()
  if not InWorld(world) then
    Notify("Bet: belum masuk world.")
    return
  end
  local pos = { SpotAt("betPos", 1), SpotAt("betPos", 2) }
  if not pos[1] or not pos[2] then
    Notify("Bet: set " .. cfg.prefix .. "pos1 dan " .. cfg.prefix .. "pos2 dulu.")
    return
  end
  local cands = {}
  local ok, list = pcall(world.dropList)
  if ok and type(list) == "table" then
    for _, drop in ipairs(list) do
      if ValidDrop(drop) then
        local tx, ty = math.floor(drop.x), math.floor(drop.y)
        local side = BetSide(tx, ty, pos)
        if side then
          local value, label = DropValue(drop)
          if value then
            table.insert(cands, { drop = drop, side = side, value = value, label = label, tx = tx, ty = ty })
          end
        end
      end
    end
  end
  local haveSide, sideValue = { false, false }, { 0, 0 }
  for _, c in ipairs(cands) do
    haveSide[c.side] = true
    sideValue[c.side] += c.value
  end
  if not (haveSide[1] and haveSide[2]) then
    Notify(string.format("Bet: Pos%d belum ada taruhan, tidak di-collect.", haveSide[1] and 2 or 1))
    return
  end
  if sideValue[1] ~= sideValue[2] then
    Notify(string.format("Bet: nilai beda, Pos1 %s vs Pos2 %s. Tidak di-collect.",
      GemsText(sideValue[1]), GemsText(sideValue[2])))
    return
  end

  Bet.readyToCollect = true
  local home
  do
    local hx, hy = GetTile()
    if hx then
      home = { x = hx, y = hy }
    end
  end
  table.sort(cands, function(a, b)
    if a.side ~= b.side then
      return a.side < b.side
    end
    if a.ty ~= b.ty then
      return a.ty < b.ty
    end
    return a.tx < b.tx
  end)

  local collectedAny = false
  for _, target in ipairs(cands) do
    GoTile(target.tx, target.ty)
    local waited = os.clock()
    local gone = false
    while os.clock() - waited < 1.3 do
      local present = false
      local ok2, list2 = pcall(world.dropList)
      if ok2 and type(list2) == "table" then
        for _, d in ipairs(list2) do
          if d == target.drop then
            present = true
            break
          end
        end
      end
      if not present then
        gone = true
        break
      end
      task.wait(0.05)
    end
    if gone then
      local bet = BetRound.bets[target.side]
      bet.gems += target.value
      bet.items[target.label] = (bet.items[target.label] or 0)
        + ((type(target.drop.n) == "number" and target.drop.n > 0) and target.drop.n or 1)
      collectedAny = true
    end
  end
  if home then
    GoTile(home.x, home.y)
  end
  if collectedAny then
    Announce()
  else
    Notify("Bet: tidak ada yang berhasil diambil (drop hilang duluan, coba lagi).")
  end
end

function Bet.Stop()
  Bet.on = false
  Bet.token += 1
  Bet.status = "Mati"
end

function Bet.Start()
  if Bet.on then
    return true
  end
  if not InWorld(FindWorld()) then
    Notify("Belum masuk world.")
    return false
  end
  if not SpotAt("betPos", 1) and not SpotAt("betPos", 2) then
    Notify("Set tile pemain dulu: berdiri di tile pemain 1 lalu /pos1, pemain 2 lalu /pos2")
    return false
  end
  Bet.on = true
  Bet.token += 1
  Bet.status = "Mulai"
  task.spawn(RunBet, Bet.token)
  return true
end

-- Inti payout, dipakai bareng oleh /w1, /w2 (teleport ke spot dulu) dan /dw (drop di
-- posisi berdiri sekarang, manual, tanpa teleport). label dipakai untuk pesan & riwayat.
local function PayoutCore(label, spot)
  if Bet.busy then
    Notify("Payout sebelumnya masih berjalan.")
    return
  end
  local world = FindWorld()
  if not InWorld(world) then
    Notify("Belum masuk world.")
    return
  end
  local c = Calc()
  if c.pot <= 0 then
    Notify("Belum ada bet di round ini (nyalakan Auto Collect Bet dulu).")
    return
  end
  if c.owed <= 0 then
    Notify("Payout round ini sudah lunas. Pakai " .. cfg.prefix .. "bjreset untuk round baru.")
    return
  end
  local plan, short = Plan(c.owed)
  if #plan == 0 then
    Notify("Lock di inventory tidak cukup untuk payout " .. GemsText(c.owed))
    return
  end
  Bet.busy = true
  task.spawn(function()
    local okRun, err = pcall(function()
      Notify(string.format("%s: drop %s = %s%s", label, GemsText(c.owed), PlanText(plan),
        short > 0 and (" (kurang " .. Commas(short) .. " gems)") or ""))
      local hx, hy = GetTile()
      if spot then
        GoTile(spot.x, spot.y)
        task.wait(0.15)
      end

      local before = {}
      local okL, listBefore = pcall(world.dropList)
      if okL and type(listBefore) == "table" then
        for _, d in ipairs(listBefore) do
          before[d] = true
        end
      end

      local droppedGems = 0
      for _, entry in ipairs(plan) do
        local n, why = DropItemSync(entry.id, entry.count)
        droppedGems += n * entry.value
        if why then
          Notify("Drop " .. entry.lock.name .. ": " .. why)
          break
        end
      end

      -- drop payout ditandai supaya Auto Collect Bet tidak mengambilnya lagi
      local untilAt = os.clock() + 2
      repeat
        task.wait(0.1)
        local okL2, listAfter = pcall(world.dropList)
        if okL2 and type(listAfter) == "table" then
          for _, d in ipairs(listAfter) do
            if not before[d] then
              Bet.ignore[d] = true
            end
          end
        end
      until os.clock() >= untilAt

      BetRound.paid += droppedGems
      if spot and hx then
        GoTile(hx, hy)
      end
      local now = Calc()
      local stamp = ""
      pcall(function()
        stamp = os.date("%H:%M:%S")
      end)
      table.insert(BetRound.history, 1, string.format("%s  %s  %s", stamp, label, GemsText(droppedGems)))
      while #BetRound.history > 8 do
        table.remove(BetRound.history)
      end
      if now.owed <= 0 then
        Notify(string.format("%s selesai: %s dibayar. Round di-reset.", label, GemsText(droppedGems)))
        ResetRound()
      else
        Notify(string.format("%s: baru %s terbayar, sisa %s (lock kurang). Isi inventory lalu ulangi.",
          label, GemsText(droppedGems), GemsText(now.owed)))
      end
    end)
    if not okRun then
      Notify("Payout error: " .. tostring(err))
    end
    Bet.busy = false
  end)
end

-- /w1 /w2: teleport ke pemain pemenang, drop payout (sudah dipotong pajak), lalu kembali
local function Win(side)
  local spot = SpotAt("betPos", side)
  if not spot then
    Notify(string.format("Pos%d belum diset (%spos%d).", side, cfg.prefix, side))
    return
  end
  PayoutCore("W" .. side, spot)
end

-- /dw: manual, drop payout (sudah dipotong pajak) di posisi berdiri SEKARANG, tanpa teleport
local function DropWin()
  PayoutCore("DW", nil)
end

----------------------------------------------------------------------
-- OVERLAY (kotak tile P1..P6 / Pos1-2 + angka gems di atas tile) dan TOAST
----------------------------------------------------------------------
local overlayGui = nil
local overlayFrames = {}
local tileLabels = {}

local function OverlayGui()
  if overlayGui and overlayGui.Parent then
    return overlayGui
  end
  overlayGui = New("ScreenGui", {
    Name = "PeexProxyOverlay",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    DisplayOrder = 998,
  }, nil)
  local okParent = pcall(function()
    overlayGui.Parent = (gethui and gethui()) or PlayerGui
  end)
  if not okParent or not overlayGui.Parent then
    overlayGui.Parent = PlayerGui
  end
  return overlayGui
end

-- Toast: pesan singkat di tengah atas layar (notifikasi game sering dimatikan)
local toastLabel, toastToken = nil, 0
ToastFn = function(message)
  local gui = OverlayGui()
  if not toastLabel or not toastLabel.Parent then
    toastLabel = New("TextLabel", {
      Name = "Toast",
      AnchorPoint = Vector2.new(0.5, 0),
      Position = UDim2.new(0.5, 0, 0, 14),
      Size = UDim2.fromOffset(380, 0),
      AutomaticSize = Enum.AutomaticSize.Y,
      BackgroundColor3 = C.window,
      TextColor3 = C.text,
      Font = FONT,
      TextSize = 13,
      TextWrapped = true,
      ZIndex = 20,
    }, gui)
    Round(toastLabel, 10)
    Outline(toastLabel, 2.5)
    New("UIPadding", {
      PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8),
      PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5),
    }, toastLabel)
  end
  toastToken += 1
  local token = toastToken
  toastLabel.Text = message
  toastLabel.Visible = true
  task.delay(5, function()
    if toastToken == token and toastLabel then
      toastLabel.Visible = false
    end
  end)
end

local function OverlayItem(key, kind)
  local item = overlayFrames[key]
  if item and item.box.Parent then
    return item
  end
  local gui = OverlayGui()
  local box = New("Frame", {
    BackgroundTransparency = 0.82,
    BackgroundColor3 = kind == "gem" and C.header or C.accent,
    BorderSizePixel = 0,
    Visible = false,
  }, gui)
  Outline(box, 2)
  local tag = New("TextLabel", {
    BackgroundTransparency = 1,
    Size = UDim2.fromScale(1, 1),
    Text = "",
    TextColor3 = Color3.new(1, 1, 1),
    Font = FONT,
    TextScaled = true,
    ZIndex = 2,
  }, box)
  New("UIStroke", { Color = C.ink, Thickness = 1.5 }, tag)
  local amount = New("TextLabel", {
    AnchorPoint = Vector2.new(0.5, 1),
    BackgroundTransparency = 1,
    Size = UDim2.fromOffset(160, 30),
    Text = "",
    TextColor3 = Color3.fromRGB(255, 225, 90),
    Font = FONT,
    TextSize = 22,
    Visible = false,
    ZIndex = 5,
  }, gui)
  New("UIStroke", { Color = C.ink, Thickness = 2.5 }, amount)
  local total = New("TextLabel", {
    AnchorPoint = Vector2.new(0.5, 0),
    BackgroundTransparency = 1,
    Size = UDim2.fromOffset(160, 18),
    Text = "",
    TextColor3 = Color3.new(1, 1, 1),
    Font = FONT,
    TextSize = 13,
    Visible = false,
    ZIndex = 5,
  }, gui)
  New("UIStroke", { Color = C.ink, Thickness = 2 }, total)
  item = { box = box, tag = tag, amount = amount, total = total }
  overlayFrames[key] = item
  return item
end

local function HideItem(item)
  item.box.Visible = false
  item.amount.Visible = false
  item.total.Visible = false
end

local function TileLabel(index)
  local label = tileLabels[index]
  if label and label.Parent then
    return label
  end
  label = New("TextLabel", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundTransparency = 1,
    Size = UDim2.fromOffset(110, 22),
    Text = "",
    TextColor3 = Color3.fromRGB(255, 225, 90),
    Font = FONT,
    TextSize = 16,
    Visible = false,
    ZIndex = 4,
  }, OverlayGui())
  New("UIStroke", { Color = C.ink, Thickness = 2.2 }, label)
  tileLabels[index] = label
  return label
end

local function HideOverlay()
  for _, item in pairs(overlayFrames) do
    HideItem(item)
  end
  for _, label in ipairs(tileLabels) do
    label.Visible = false
  end
end

local function TileToScreen(cam, tx, ty)
  local cx, cy, size, gui, scale = cam[1], cam[2], cam[3], cam[4], cam[5]
  if not cx then
    return nil
  end
  local px = gui.AbsolutePosition.X + (tx - cx) * size * scale.Scale
  local py = gui.AbsolutePosition.Y + (ty - cy) * size * scale.Scale
  return px, py, size * scale.Scale
end

RunService.RenderStepped:Connect(function()
  local windowOpen = ui.window and ui.window.Parent and ui.window.Visible
  local showGem = GemWatch.on or windowOpen
  local showPos = Bet.on or windowOpen
  if not (showGem or showPos) or not (cache.world and InWorld(cache.world)) then
    HideOverlay()
    return
  end
  local now = os.clock()
  local cam = { ViewCam() }
  local function Place(key, kind, spot, text)
    local item = OverlayItem(key, kind)
    local px, py, size = TileToScreen(cam, spot.x, spot.y)
    if not px then
      HideItem(item)
      return item
    end
    item.box.Position = UDim2.fromOffset(px, py)
    item.box.Size = UDim2.fromOffset(size, size)
    item.box.Visible = true
    item.tag.Text = text
    return item, px, py, size
  end
  -- total gems yang sedang ada di tiap tile (hilang / turun sendiri saat gems di-collect)
  local used = 0
  if GemWatch.on and cfg.gemAll and cam[1] then
    for _, tile in pairs(GemWatch.tiles) do
      if used >= 80 then
        break
      end
      local px, py, size = TileToScreen(cam, tile.x, tile.y)
      if px and tile.sum > 0 then
        used += 1
        local label = TileLabel(used)
        label.Text = Commas(tile.sum)
        label.Position = UDim2.fromOffset(px + size / 2, py + size / 2)
        label.Visible = true
      end
    end
  end
  for index = used + 1, #tileLabels do
    tileLabels[index].Visible = false
  end
  for side = 1, 2 do
    local spot = showPos and SpotAt("betPos", side) or nil
    if spot then
      Place("b" .. side, "bet", spot, "Pos" .. side)
    elseif overlayFrames["b" .. side] then
      HideItem(overlayFrames["b" .. side])
    end
  end
end)



----------------------------------------------------------------------
-- WHEEL: TAG REAL/FAKE + AUTO REME / LEME (ditulis langsung ke pesan spin game)
--
-- Cara kerja (dibaca dari Growlocks.lua):
--   * Server mengirim event WorldRemotes.WheelSpun(x, y, angka, nama, userId) ke semua pemain.
--     Listener milik kita ikut menempel di event itu. Dari (x, y) kita tahu item wheel di tile
--     tersebut (world.fg[y][x]) lalu dicek lewat ItemDB -> REAL / FAKE.
--   * Sekitar rollTime (+-2 detik) kemudian game menyusun pesan
--       [nama spun the wheel and got N!]
--     lalu memanggil notifikasi layar (upvalue milik onSay) dan log chat (chatLog.add).
--     Kedua jalur dibungkus, teksnya diganti jadi:
--       [REAL] [nama spun the wheel and got N [8]!]
--     ([REAL] hijau / [FAKE] merah; [8] = total reme / leme, hanya kalau fiturnya nyala).
--   * Total = jumlah digit angka, diambil digit terakhirnya: 36 -> 9, 17 -> 8, 19 -> 0, 29 -> 1.
--   * Fitur Reme dan Leme terpisah (toggle sendiri). Aturan menang / kalah masing-masing game
--     disimpan di WHEEL_RULES, tapi TIDAK ditampilkan di pesan (hanya angka total).
----------------------------------------------------------------------
local TAG_REAL = "`2[REAL]`` "
local TAG_FAKE = "`4[FAKE]`` "
local COLOR_REAL = Color3.fromRGB(110, 230, 140)
local COLOR_FAKE = Color3.fromRGB(255, 110, 110)

-- Aturan tiap game (berdasarkan TOTAL digit). Hanya info, tidak dipakai untuk label menang / kalah.
local WHEEL_RULES = {
  reme = {
    title = "REME",
    lines = {
      "Total 0 (angka 0 / 19 / 28) = x3",
      "Total 1 (angka 10 / 29) = kalah otomatis",
    },
  },
  leme = {
    title = "LEME",
    lines = {
      "Total 1 (angka 10 / 29) = x3",
      "Total 0 (angka 0 / 19 / 28) = x4",
      "Total 9 = kalah, ditampilkan sebagai 1",
      "Total 2 = kalah",
    },
  },
}

local FAKE_FLAGS = { "fake", "isFake", "rigged", "decoy", "prank", "dummy", "scam" }
local FAKE_WORDS = { "fake", "rigged", "palsu", "scam", "prank", "dummy", "decoy" }

local Wheel = {
  queue = {},      -- spin dari event WheelSpun yang pesannya belum muncul
  recent = {},     -- teks asli -> teks hasil ubah (supaya notifikasi + chat konsisten)
  log = {},        -- riwayat REAL / FAKE
  remeLog = {},    -- riwayat angka + total
  listener = nil,
  chatHooked = false,
  notifHooked = false,
  events = 0,
  rewritten = 0,
  infoText = "",
  testing = false,
  lastEvent = nil,
  lastMessage = nil,
}

local function WheelTimeText()
  local stamp = ""
  pcall(function()
    stamp = os.date("%H:%M:%S")
  end)
  return stamp
end

local function WheelPushLog(list, entry, limit)
  table.insert(list, 1, entry)
  while #list > limit do
    table.remove(list)
  end
end

-- Total reme / leme: jumlah digit, ambil digit terakhir
local function DigitTotal(n)
  n = math.abs(math.floor(tonumber(n) or 0))
  local sum = 0
  for digit in tostring(n):gmatch("%d") do
    sum += tonumber(digit)
  end
  return sum % 10
end

-- REAL / FAKE sebuah item wheel. Return real (boolean), alasan (teks)
local function WheelKind(id)
  local key = tostring(id)
  if cfg.wheelFake[key] then
    return false, "manual FAKE"
  end
  if cfg.wheelReal[key] then
    return true, "manual REAL"
  end
  local db = GetItemDB()
  local item = db and db[id]
  if type(item) ~= "table" then
    return true, "item tidak terbaca"
  end
  for _, flag in ipairs(FAKE_FLAGS) do
    if item[flag] then
      return false, "flag " .. flag
    end
  end
  local name = type(item.name) == "string" and item.name:lower() or ""
  for _, word in ipairs(FAKE_WORDS) do
    if name:find(word, 1, true) then
      return false, "nama '" .. word .. "'"
    end
  end
  return true, "server membalas spin"
end

-- Toast warna (dipakai peringatan FAKE saat punch dekorasi)
local wheelToastLabel, wheelToastToken = nil, 0
local function WheelToast(text, color)
  local gui = OverlayGui()
  if not wheelToastLabel or not wheelToastLabel.Parent then
    wheelToastLabel = New("TextLabel", {
      Name = "WheelToast",
      AnchorPoint = Vector2.new(0.5, 0),
      Position = UDim2.new(0.5, 0, 0, 62),
      Size = UDim2.fromOffset(260, 0),
      AutomaticSize = Enum.AutomaticSize.Y,
      BackgroundColor3 = C.window,
      TextColor3 = Color3.new(1, 1, 1),
      Font = FONT,
      TextSize = 18,
      TextWrapped = true,
      TextXAlignment = Enum.TextXAlignment.Center,
      Visible = false,
      ZIndex = 21,
    }, gui)
    Round(wheelToastLabel, 10)
    Outline(wheelToastLabel, 2.5)
    New("UIPadding", {
      PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10),
      PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6),
    }, wheelToastLabel)
  end
  wheelToastToken += 1
  local token = wheelToastToken
  wheelToastLabel.Text = text
  wheelToastLabel.TextColor3 = color
  wheelToastLabel.Visible = true
  task.delay(2.6, function()
    if wheelToastToken == token and wheelToastLabel then
      wheelToastLabel.Visible = false
    end
  end)
end

local function WheelOnFakePunch()
  if cfg.wheelOn then
    WheelToast("[FAKE]", COLOR_FAKE)
    WheelPushLog(Wheel.log, { ok = false, time = WheelTimeText(), note = "dekorasi (tidak mengirim spin)" }, 10)
  end
end

-- Ambil entri spin yang cocok dengan pesan: angka sama + nama pemain. Kalau nama salah satu pihak
-- tidak bisa dibaca (kosong / karakter non-ASCII), cukup angka yang dicocokkan.
local function NormName(text)
  return (tostring(text or ""):lower():gsub("[^%w]", ""))
end

local function TakeWheelEntry(n, name)
  local now = os.clock()
  for index = #Wheel.queue, 1, -1 do
    if now - Wheel.queue[index].t > 20 then
      table.remove(Wheel.queue, index)
    end
  end
  local want = NormName(name)
  for index, entry in ipairs(Wheel.queue) do
    if entry.n == n then
      local have = NormName(entry.name)
      if want == "" or have == "" or want:find(have, 1, true) or have:find(want, 1, true) then
        return table.remove(Wheel.queue, index)
      end
    end
  end
  return nil
end

local function InsertTotal(text, suffix)
  local head, tail = text:match("^(.*)(!%])$")
  if head then
    return head .. " " .. suffix .. tail
  end
  return text .. " " .. suffix
end

-- Nilai yang ditampilkan tiap game. REME = total digit. LEME = total digit, tapi total 9 dihitung 1
-- (kalah / 1).
local function ModeValue(mode, n)
  local total = DigitTotal(n)
  if mode == "leme" and total == 9 then
    return 1
  end
  return total
end

-- Ubah teks pesan spin game:
--   [REAL] / [FAKE] di depan: REAL kalau ada event WheelSpun dari server yang cocok (angka + nama),
--   FAKE kalau tidak ada (pesan palsu yang diketik pemain). Baru dinilai setelah listener pernah
--   menerima event, supaya listener yang rusak tidak membuat semua pesan jadi FAKE.
--   [8 REME] / [1 LEME] setelah angka kalau fiturnya nyala.
local function WheelRewrite(text)
  if type(text) ~= "string" or not (cfg.wheelOn or cfg.remeOn or cfg.lemeOn) then
    return text
  end
  if not text:lower():find("spun the wheel and got", 1, true) then
    return text
  end
  local now = os.clock()
  local cached = Wheel.recent[text]
  if cached and now - cached.t < 2.5 then
    return cached.out
  end
  local plain = (text:gsub("`.", ""))
  local n = tonumber(plain:match("[Gg]ot%s+(%-?%d+)"))
  if not n then
    return text
  end
  local name = plain:match("^%s*%[?%s*(.-)%s+[Ss]pun the wheel") or ""
  local entry = TakeWheelEntry(n, name)

  local out = text
  local parts = {}
  local remeValue, lemeValue = nil, nil
  if cfg.remeOn then
    remeValue = ModeValue("reme", n)
    table.insert(parts, string.format("[%d REME]", remeValue))
  end
  if cfg.lemeOn then
    lemeValue = ModeValue("leme", n)
    table.insert(parts, string.format("[%d LEME]", lemeValue))
  end
  if #parts > 0 then
    out = InsertTotal(out, table.concat(parts, " "))
    WheelPushLog(Wheel.remeLog, { n = n, reme = remeValue, leme = lemeValue, name = name, time = WheelTimeText() }, 10)
  end
  local judged = Wheel.events > 0 or Wheel.testing
  if cfg.wheelOn and judged then
    local real = entry ~= nil and entry.real
    out = (real and TAG_REAL or TAG_FAKE) .. out
    WheelPushLog(Wheel.log, {
      ok = real, n = n, name = name, time = WheelTimeText(),
      note = entry and entry.why or "tidak ada event server",
    }, 10)
  end
  Wheel.lastMessage = string.format("pesan n=%d nama='%s' -> %s", n, name,
    entry and "cocok dengan event server" or "TIDAK ada event server yang cocok")

  Wheel.rewritten += 1
  Wheel.recent[text] = { out = out, t = now }
  for key, value in pairs(Wheel.recent) do
    if now - value.t > 10 then
      Wheel.recent[key] = nil
    end
  end
  return out
end

-- Listener event WheelSpun milik server (ikut menempel di event yang sama dengan game)
local function InstallWheelListener()
  if Wheel.listener then
    return true
  end
  local remotes = ReplicatedStorage:FindFirstChild("WorldRemotes")
  local event = remotes and remotes:FindFirstChild("WheelSpun")
  if not event then
    return false
  end
  local ok, conn = pcall(function()
    return event.OnClientEvent:Connect(function(x, y, n, name, userId)
      Wheel.events += 1
      local id, real, why = nil, true, "item tidak terbaca"
      pcall(function()
        local world = FindWorld()
        local row = world and world.fg and world.fg[y]
        id = row and row[x]
        if id then
          real, why = WheelKind(id)
        end
      end)
      table.insert(Wheel.queue, {
        x = x, y = y, n = tonumber(n), name = name, userId = userId,
        id = id, real = real, why = why, t = os.clock(),
      })
      while #Wheel.queue > 40 do
        table.remove(Wheel.queue, 1)
      end
      Wheel.lastEvent = string.format("event n=%s nama=%s item=%s -> %s", tostring(n), tostring(name),
        tostring(id), real and "REAL" or "FAKE")
    end)
  end)
  if ok and conn then
    Wheel.listener = conn
    return true
  end
  return false
end

-- Hook log chat game (chatLog.add dipanggil lewat field tiap kali, jadi cukup ganti fieldnya)
local function InstallChatHook()
  if Wheel.chatHooked then
    return true
  end
  local log = FindChatLog()
  if not log or type(log.add) ~= "function" then
    return false
  end
  local original = log.add
  local ok = pcall(function()
    log.add = function(text, ...)
      local okRewrite, out = pcall(WheelRewrite, text)
      if okRewrite and type(out) == "string" then
        text = out
      end
      return original(text, ...)
    end
  end)
  Wheel.chatHooked = ok
  return ok
end

-- Hook notifikasi layar: fungsi notifikasi adalah upvalue milik onSay (dipakai juga oleh loop
-- yang menyusun pesan spin), jadi mengganti upvalue itu mengubah semua pemanggilnya.
local setupvalueFn = (debug and debug.setupvalue) or setupvalue
local function FindUiApi()
  return ScanGc("uiApi", function(t)
    return type(rawget(t, "onSay")) == "function"
      and type(rawget(t, "console")) == "function"
      and type(rawget(t, "bubble")) == "function"
  end)
end

local function InstallNotifyHook()
  if Wheel.notifHooked then
    return true
  end
  local api = FindUiApi()
  if not api or not setupvalueFn then
    return false
  end
  local ups, count = ReadUpvalues(api.onSay, 20)
  for index = 1, count do
    local original = ups[index]
    if type(original) == "function" then
      local ok = pcall(setupvalueFn, api.onSay, index, function(text, ...)
        local okRewrite, out = pcall(WheelRewrite, text)
        if okRewrite and type(out) == "string" then
          text = out
        end
        return original(text, ...)
      end)
      if ok then
        Wheel.notifHooked = true
        return true
      end
    end
  end
  return false
end

local function WheelStatusText()
  return string.format("Event WheelSpun: %s | Hook chat: %s | Hook notifikasi: %s | Event diterima: %d | Pesan diubah: %d\n%s\n%s",
    Wheel.listener and "ok" or "belum", Wheel.chatHooked and "ok" or "belum",
    Wheel.notifHooked and "ok" or "belum", Wheel.events, Wheel.rewritten,
    Wheel.lastEvent or "event terakhir: belum ada", Wheel.lastMessage or "pesan terakhir: belum ada")
end

-- Tes tampilan: kirim dua pesan contoh ke chat game lewat hook (satu dengan event palsu = REAL,
-- satu tanpa event = FAKE) supaya kelihatan apakah pesan memang bisa diubah.
local function WheelTest()
  local log = FindChatLog()
  if not log or type(log.add) ~= "function" then
    Notify("Chat game tidak ditemukan.")
    return
  end
  Wheel.testing = true
  table.insert(Wheel.queue, { n = 17, name = "Tes", real = true, why = "tes", t = os.clock() })
  local function Msg(n)
    return string.format("[`wTes`` spun the wheel and got `b`*%d`*``!]", n)
  end
  pcall(log.add, Msg(17))
  pcall(log.add, Msg(18))
  Wheel.testing = false
  Notify("Tes terkirim ke chat game. Cek kalau ada [REAL] / [FAKE] dan total di pesan.")
end

-- Daftar item wheel / dice di ItemDB beserta hasil klasifikasi REAL / FAKE
local function WheelInfoLines()
  local db = GetItemDB()
  if not db then
    return { "ItemDB tidak terbaca." }
  end
  local rows = {}
  for id, item in pairs(db) do
    if type(id) == "number" and type(item) == "table" then
      local name = type(item.name) == "string" and item.name or "?"
      local lower = name:lower()
      if item.spin or item.dice or lower:find("wheel", 1, true) or lower:find("dice", 1, true)
        or lower:find("roulette", 1, true) then
        local flags = {}
        if item.spin then table.insert(flags, "spin") end
        if item.dice then table.insert(flags, "dice") end
        for _, flag in ipairs(FAKE_FLAGS) do
          if item[flag] then
            table.insert(flags, flag)
          end
        end
        local real, why = WheelKind(id)
        table.insert(rows, {
          id = id,
          text = string.format("%d  %s  [%s]  -> %s (%s)", id, name, table.concat(flags, ","),
            real and "REAL" or "FAKE", why),
        })
      end
    end
  end
  table.sort(rows, function(a, b)
    return a.id < b.id
  end)
  local lines = {}
  for index, row in ipairs(rows) do
    if index > 60 then
      table.insert(lines, "... (dipotong, total " .. #rows .. " item)")
      break
    end
    table.insert(lines, row.text)
  end
  if #lines == 0 then
    lines[1] = "Tidak ada item wheel / dice di ItemDB."
  end
  return lines
end

local function WheelShowInfo()
  local text = table.concat(WheelInfoLines(), "\n")
  Wheel.infoText = text
  print("[PeexProxy] Item wheel / dice:\n" .. text)
  pcall(function()
    if setclipboard then
      setclipboard(text)
    end
  end)
  Notify("Daftar item wheel dicetak di console (F9) dan disalin ke clipboard.")
end

local function WheelRulesText()
  local parts = {}
  for _, key in ipairs({ "reme", "leme" }) do
    local rule = WHEEL_RULES[key]
    table.insert(parts, rule.title .. ": " .. table.concat(rule.lines, "; "))
  end
  return table.concat(parts, "\n")
end

-- Listener klik terpisah (tidak menelan event, tidak bentrok dengan Click TP) khusus untuk
-- dekorasi: tile dekat pemain yang namanya mengandung "wheel" tapi ItemDB-nya tidak ber-flag
-- spin/dice (punch tidak pernah dikirim ke server).
local function WheelFakeCheck(input, processed)
  if processed or not cfg.wheelOn then
    return
  end
  if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
    return
  end
  local world = FindWorld()
  if not InWorld(world) then
    return
  end
  local tx, ty = ScreenToTile(input.Position)
  if not tx then
    return
  end
  local px, py = GetTile()
  if not px or math.max(math.abs(tx - px), math.abs(ty - py)) > 1 then
    return
  end
  local row = world.fg and world.fg[ty]
  local id = row and row[tx]
  if not id or id == 0 then
    return
  end
  local db = GetItemDB()
  local item = db and db[id]
  if type(item) ~= "table" then
    return
  end
  if item.spin or item.dice then
    return -- wheel fungsional: tag REAL / FAKE muncul di pesan hasil spin
  end
  if type(item.name) == "string" and item.name:lower():find("wheel", 1, true) then
    WheelOnFakePunch()
  end
end

UserInputService.InputBegan:Connect(WheelFakeCheck)

task.spawn(function()
  local started = os.clock()
  while os.clock() - started < 600 do
    if not Wheel.listener then
      pcall(InstallWheelListener)
    end
    if not Wheel.chatHooked then
      pcall(InstallChatHook)
    end
    if not Wheel.notifHooked then
      pcall(InstallNotifyHook)
    end
    if Wheel.listener and Wheel.chatHooked and Wheel.notifHooked then
      break
    end
    task.wait(3)
  end
end)


----------------------------------------------------------------------
-- CHANGE ITEM ASSETS (visual saja)
--
-- Cara kerja (dibaca dari Growlocks.lua):
--   * Gambar item di dunia dan di UI berasal dari ItemDB[id]: atlas (nama sheet), tx / ty (kolom dan
--     baris cell di sheet), dan spread (aturan autotile). Frame tiap tile di dunia = ty * 32 + tx
--     (grid frame disimpan game, dihitung dari field itu).
--   * Mengganti gambar item A jadi gambar item B = menyalin atlas, tx, ty milik B ke A, dan spread A
--     dikosongkan (A tampil sebagai satu cell B). Nama, flag, solid, harga, dan semua fungsi item A
--     tidak disentuh, jadi HANYA visual yang berubah, dan hanya di layar kita.
--   * Item dengan gambar dinamis (lock, area, donasi, dice, placed) tidak boleh jadi item asal supaya
--     fungsinya tetap aman.
--   * Setelah diganti, grid frame tile A di world diperbarui + label tile yang sedang tampil langsung
--     diganti, jadi tidak perlu masuk ulang world. Mengembalikan item yang aslinya autotile (spread)
--     butuh masuk ulang world supaya sambungan tile dihitung ulang oleh game.
--   * Pilihan tersimpan (cfg.assetSwaps) dan dipasang lagi otomatis saat skrip dijalankan.
----------------------------------------------------------------------
cache.assets = {
  DYNAMIC = { "guildLock", "lock", "area", "donation", "dice", "placed", "achieveBlock", "steamTube" },
  PAGE_SIZE = 24,
  originals = {},  -- [id] = { atlas, tx, ty, spread } milik item asal sebelum diganti
  applied = {},    -- [id asal] = id target
  index = nil,     -- daftar item bernama + bergambar (untuk pencarian)
  indexRawTotal = nil, -- jumlah entri mentah ItemDB saat indeks dibangun
  gridCache = nil, -- grid frame tile fg / bg yang ditemukan lewat getgc
  sel = { source = nil, target = nil, mode = "source" },
  query = "",
  page = 1,
}

function cache.assets.GetAssetsModule()
  if cache.assets.assetsModule then
    return cache.assets.assetsModule
  end
  local ok, result = pcall(function()
    return require(ReplicatedStorage:WaitForChild("Shared", 5):WaitForChild("Assets", 5))
  end)
  if ok and type(result) == "table" then
    cache.assets.assetsModule = result
  end
  return cache.assets.assetsModule
end

-- Tulis field tabel item; kalau read-only coba dibuka dulu
function cache.assets.AssetSetField(tbl, key, value)
  local ok = pcall(function()
    tbl[key] = value
  end)
  if ok then
    return true
  end
  return (pcall(function()
    if setreadonly then
      setreadonly(tbl, false)
    end
    tbl[key] = value
  end))
end

-- Tampilan asli sebuah item (sebelum diganti kalau sedang diganti)
function cache.assets.AssetVisual(id)
  local saved = cache.assets.originals[id]
  if saved then
    return saved
  end
  local db = GetItemDB()
  local item = db and db[id]
  if type(item) ~= "table" then
    return nil
  end
  return { atlas = item.atlas, tx = item.tx, ty = item.ty, spread = item.spread }
end

function cache.assets.AssetSourceProblem(id)
  local db = GetItemDB()
  local item = db and db[id]
  if type(item) ~= "table" then
    return "Item asal tidak ditemukan."
  end
  if not item.atlas then
    return "Item asal tidak punya gambar."
  end
  for _, flag in ipairs(cache.assets.DYNAMIC) do
    if item[flag] then
      return "Gambar item ini dinamis (" .. flag .. "), tidak didukung supaya fungsinya tetap aman."
    end
  end
  return nil
end

function cache.assets.AssetTargetProblem(id)
  local visual = cache.assets.AssetVisual(id)
  if not visual or not visual.atlas or type(visual.tx) ~= "number" or type(visual.ty) ~= "number" then
    return "Item target tidak punya gambar."
  end
  return nil
end

-- Cari grid frame tile (fg / bg) milik game: tabel [y][x] = angka, bentuk sama dengan world.fg
function cache.assets.FrameGrids(world)
  local W, H = world.w, world.h
  local db = GetItemDB()
  if not (W and H and db and getgcFn) then
    return { fg = {}, bg = {} }
  end
  -- Nama lokalnya gridCache, BUKAN cache: "local cache = ..." men-shadow
  -- tabel cache file, sehingga cache.assets.* di bawah mengindeks
  -- gridCache (nil) dan error begitu masuk world.
  local gridCache = cache.assets.gridCache
  if gridCache and gridCache.fgRef == world.fg and gridCache.w == W and gridCache.h == H then
    return gridCache.grids
  end

  local function ShapeOk(t)
    if type(t) ~= "table" then
      return false
    end
    local first, last = rawget(t, 0), rawget(t, H - 1)
    if type(first) ~= "table" or type(last) ~= "table" or rawget(t, H) ~= nil then
      return false
    end
    return type(rawget(first, 0)) == "number" and type(rawget(first, W - 1)) == "number"
      and rawget(first, W) == nil
  end

  local function SimpleCell(id)
    if not id or id == 0 or cache.assets.applied[id] then
      return nil
    end
    local item = db[id]
    if type(item) ~= "table" or not item.atlas or item.spread ~= nil or item.spin then
      return nil
    end
    for _, flag in ipairs(cache.assets.DYNAMIC) do
      if item[flag] then
        return nil
      end
    end
    if type(item.tx) ~= "number" or type(item.ty) ~= "number" then
      return nil
    end
    return item.ty * 32 + item.tx
  end

  local function Ratio(grid, ids)
    local match, total = 0, 0
    for y = 0, H - 1, 2 do
      local rowIds, rowGrid = ids[y], grid[y]
      if rowIds and rowGrid then
        for x = 0, W - 1, 2 do
          local cell = SimpleCell(rowIds[x])
          if cell then
            total += 1
            if rowGrid[x] == cell then
              match += 1
            end
          end
        end
      end
    end
    return total, total > 0 and match / total or 0
  end

  local grids = { fg = {}, bg = {} }
  local okScan, list = pcall(getgcFn, true)
  if okScan and type(list) == "table" then
    for _, t in ipairs(list) do
      if type(t) == "table" and t ~= world.fg and t ~= world.bg and ShapeOk(t) then
        local total, ratio = Ratio(t, world.fg)
        if total >= 8 and ratio >= 0.7 then
          table.insert(grids.fg, t)
        end
        if world.bg then
          local totalBg, ratioBg = Ratio(t, world.bg)
          if totalBg >= 8 and ratioBg >= 0.7 then
            table.insert(grids.bg, t)
          end
        end
      end
    end
  end
  cache.assets.gridCache = { fgRef = world.fg, w = W, h = H, grids = grids }
  return grids
end

-- Perbarui tile id tertentu di world: grid frame + label yang sedang tampil.
-- Return jumlah tile, apakah perlu masuk ulang world
function cache.assets.RefreshId(id)
  local db = GetItemDB()
  local item = db and db[id]
  local world = FindWorld()
  if type(item) ~= "table" or not InWorld(world) then
    return 0, false
  end
  if item.spread ~= nil or type(item.tx) ~= "number" or type(item.ty) ~= "number" then
    return 0, true -- autotile: frame dihitung ulang oleh game saat masuk world
  end
  local cell = item.ty * 32 + item.tx
  local grids = cache.assets.FrameGrids(world)
  local count = 0
  for layer, ids in pairs({ fg = world.fg, bg = world.bg }) do
    local list = grids[layer]
    if ids and list and #list > 0 then
      for y = 0, world.h - 1 do
        local row = ids[y]
        if row then
          for x = 0, world.w - 1 do
            if row[x] == id then
              for _, grid in ipairs(list) do
                if grid[y] then
                  grid[y][x] = cell
                end
              end
              count += 1
            end
          end
        end
      end
    end
  end

  local assets = cache.assets.GetAssetsModule()
  local image = assets and type(assets.Atlas) == "table" and assets.Atlas[item.atlas]
  if image then
    local size = tonumber(assets.TileSize) or 64
    pcall(function()
      for _, d in ipairs(PlayerGui:GetDescendants()) do
        if d:IsA("ImageLabel") and d:GetAttribute("id") == id then
          local flipped = d.ImageRectSize.X < 0
          d.Image = image
          d.ImageRectOffset = Vector2.new((cell % 32) * size + (flipped and size or 0), (cell // 32) * size)
        end
      end
    end)
  end
  return count, false
end

function cache.assets.Apply(sourceId, targetId, silent)
  local db = GetItemDB()
  if not db then
    return false, "ItemDB belum terbaca."
  end
  if sourceId == targetId then
    return false, "Item asal dan target sama."
  end
  local problem = cache.assets.AssetSourceProblem(sourceId) or cache.assets.AssetTargetProblem(targetId)
  if problem then
    return false, problem
  end
  local item = db[sourceId]
  local visual = cache.assets.AssetVisual(targetId)
  if not cache.assets.originals[sourceId] then
    cache.assets.originals[sourceId] = { atlas = item.atlas, tx = item.tx, ty = item.ty, spread = item.spread }
  end
  local ok = cache.assets.AssetSetField(item, "atlas", visual.atlas) and cache.assets.AssetSetField(item, "tx", visual.tx)
    and cache.assets.AssetSetField(item, "ty", visual.ty) and cache.assets.AssetSetField(item, "spread", nil)
  if not ok then
    local saved = cache.assets.originals[sourceId]
    cache.assets.AssetSetField(item, "atlas", saved.atlas)
    cache.assets.AssetSetField(item, "tx", saved.tx)
    cache.assets.AssetSetField(item, "ty", saved.ty)
    cache.assets.AssetSetField(item, "spread", saved.spread)
    cache.assets.originals[sourceId] = nil
    return false, "ItemDB read-only: executor tidak bisa mengubah tabel item."
  end
  cache.assets.applied[sourceId] = targetId
  cfg.assetSwaps[tostring(sourceId)] = targetId
  if not silent then
    SaveConfig()
  end
  return true
end

function cache.assets.Revert(sourceId, silent)
  local saved = cache.assets.originals[sourceId]
  local db = GetItemDB()
  local item = db and db[sourceId]
  if not saved or type(item) ~= "table" then
    cfg.assetSwaps[tostring(sourceId)] = nil
    return false
  end
  cache.assets.AssetSetField(item, "atlas", saved.atlas)
  cache.assets.AssetSetField(item, "tx", saved.tx)
  cache.assets.AssetSetField(item, "ty", saved.ty)
  cache.assets.AssetSetField(item, "spread", saved.spread)
  cache.assets.originals[sourceId] = nil
  cache.assets.applied[sourceId] = nil
  cfg.assetSwaps[tostring(sourceId)] = nil
  if not silent then
    SaveConfig()
  end
  return true
end

function cache.assets.ApplyAll()
  local count, failed = 0, 0
  local pairsList = {}
  for key, target in pairs(cfg.assetSwaps) do
    local sourceId = tonumber(key)
    if sourceId and tonumber(target) then
      table.insert(pairsList, { sourceId, tonumber(target) })
    end
  end
  for _, pair in ipairs(pairsList) do
    local ok = cache.assets.Apply(pair[1], pair[2], true)
    if ok then
      count += 1
    else
      failed += 1
    end
  end
  return count, failed
end

-- Daftar item: PORT dari Visual.Items() PeexHubs GrowLock (sistem visual item
-- yang terbukti jalan di Pall). Cara bacanya sama persis: GetItemDB() ->
-- require(Shared.ItemDB), lalu pairs(db) dengan id NUMBER dan item.name string,
-- kategori dari lock/slot/kind, urut nama. Bedanya cuma dua, disengaja:
-- hasil kosong TIDAK di-cache (hub meng-cache apa pun; di sini itu yang bikin
-- daftar kosong selamanya), dan statistiknya disimpan buat baris status.
function cache.assets.AssetIndex()
  local db = GetItemDB()
  if cache.assets.index and #cache.assets.index > 0 then
    -- Indeks parsial (ItemDB belum keisi penuh saat pertama dibangun)
    -- tidak boleh beku selamanya: hitung entri mentah saja (tanpa
    -- menyortir ulang) dan bangun ulang hanya kalau jumlahnya berubah.
    local raw = 0
    if db then
      for _ in pairs(db) do
        raw += 1
      end
    end
    if raw == cache.assets.indexRawTotal then
      return cache.assets.index
    end
  end
  local list, total, source = {}, 0, "hub (id number + name)"
  local function CatOf(item)
    if item.lock then
      return "lock"
    elseif type(item.slot) == "string" then
      return "pakaian"
    elseif item.kind == "seed" then
      return "seed"
    elseif item.kind == "tool" then
      return "alat"
    end
    return "block"
  end
  local function Consume(container, loose)
    local added = 0
    for id, item in pairs(container) do
      local numId = loose and tonumber(id) or (type(id) == "number" and id or nil)
      local name = nil
      if type(item) == "table" then
        name = item.name
        if loose and type(name) ~= "string" then
          name = item.Name
        end
      end
      if numId and type(name) == "string" and name ~= "" then
        table.insert(list, { id = numId, name = name, lower = name:lower(), cat = CatOf(item) })
        added += 1
      end
    end
    return added
  end
  local sampleKeys = {}
  if db then
    for key in pairs(db) do
      total += 1
      if #sampleKeys < 8 then
        table.insert(sampleKeys, tostring(key) .. ":" .. type(key))
      end
    end
    Consume(db, false)
    if #list == 0 then
      -- Fallback HANYA kalau kriteria hub menghasilkan nol: id string,
      -- field Name, atau wadah items/Items/list/byId/all/db.
      source = "fallback longgar (id string/Name)"
      Consume(db, true)
    end
    if #list == 0 then
      for _, key in ipairs({ "items", "Items", "list", "byId", "all", "db" }) do
        local sub = rawget(db, key)
        if type(sub) == "table" and Consume(sub, true) > 0 then
          source = "fallback wadah db." .. key
          break
        end
      end
    end
    -- Buang duplikat id dari fallback, urut nama ala hub.
    local seen, dedup = {}, {}
    for _, entry in ipairs(list) do
      if not seen[entry.id] then
        seen[entry.id] = true
        table.insert(dedup, entry)
      end
    end
    list = dedup
    table.sort(list, function(a, b)
      if a.name == b.name then
        return a.id < b.id
      end
      return a.name < b.name
    end)
  end
  cache.assets.indexStats = {
    total = total, named = #list, dbOk = db ~= nil,
    source = source, diag = ItemDBDiag, sample = table.concat(sampleKeys, ","),
  }
  cache.assets.indexRawTotal = total
  cache.assets.index = #list > 0 and list or nil
  return list
end

-- Saring ala hub (plain find, case-insensitive) + cocok id persis di depan.
-- Query kosong = seluruh daftar (UI menampilkan 40 pertama).
function cache.assets.AssetSearch(query)
  local list = cache.assets.AssetIndex()
  local q = Trim(query or ""):lower()
  if q == "" then
    return list
  end
  local idQuery = tonumber(q)
  local exact, rest = {}, {}
  for _, entry in ipairs(list) do
    if (idQuery and entry.id == idQuery) or entry.lower == q then
      table.insert(exact, entry)
    elseif entry.lower:find(q, 1, true) or tostring(entry.id):find(q, 1, true) then
      table.insert(rest, entry)
    end
  end
  for _, entry in ipairs(rest) do
    table.insert(exact, entry)
  end
  return exact
end

----------------------------------------------------------------------
-- ITEM VISUAL (port dari PeexHubs GrowLock tab Visual)
-- Memasukkan item/block/lock ke objek inventory game (env.inv:add) supaya
-- muncul di inventory dan bisa di-equip/unequip lewat UI game seperti biasa.
-- Hanya ada di layarmu: server tidak tahu item ini, jadi tidak bisa
-- ditaruh/di-drop/di-trade. Game menyamakan inventory dengan server
-- (InventorySync) dan membuang kelebihannya, jadi item dipulihkan otomatis
-- (termasuk status dipakai). Daftar itemnya memakai indeks Asset yang sama
-- (port Visual.Items() hub), jadi satu sumber kebenaran buat dua tab.
----------------------------------------------------------------------
local Visual = { worn = {}, busy = false, hooked = nil }

function Visual.Items()
  local list = cache.assets.AssetIndex()
  if #list == 0 then
    return nil
  end
  return list
end

local function VisualInv()
  local env = FindGameEnv()
  local inv = env and env.inv
  if type(inv) == "table" and type(inv.add) == "function" and type(inv.count) == "function" then
    return inv
  end
  return nil
end

function Visual.Granted(id)
  local given = tonumber(cfg.visual[tostring(id)]) or 0
  if given <= 0 then
    return 0
  end
  local inv = VisualInv()
  if not inv then
    return 0
  end
  local ok, have = pcall(inv.count, inv, id)
  if ok and type(have) == "number" then
    return math.min(given, have)
  end
  return 0
end

function Visual.Give(id, amount)
  local inv = VisualInv()
  if not inv then
    Notify("Inventory game belum terbaca (masuk world dulu).")
    return false
  end
  amount = math.clamp(math.floor(tonumber(amount) or 1), 1, 200)
  local ok, added = pcall(inv.add, inv, id, amount)
  if not ok or type(added) ~= "number" or added <= 0 then
    Notify("Inventory penuh atau item tidak bisa ditambah.")
    return false
  end
  local key = tostring(id)
  cfg.visual[key] = (tonumber(cfg.visual[key]) or 0) + added
  SaveConfig()
  return true
end

function Visual.Take(id)
  local inv = VisualInv()
  local n = Visual.Granted(id)
  if inv and n > 0 and type(inv.remove) == "function" then
    pcall(inv.remove, inv, id, n)
  end
  cfg.visual[tostring(id)] = nil
  SaveConfig()
end

function Visual.Clear()
  local ids = {}
  for key in pairs(cfg.visual) do
    table.insert(ids, tonumber(key))
  end
  for _, id in ipairs(ids) do
    if id then
      Visual.Take(id)
    end
  end
  Notify("Semua item visual dihapus dari inventory.")
end

-- Pulihkan item visual yang dibuang game (sinkronisasi inventory dengan
-- server terjadi tiap place/break/jalan). Kalau item itu sebelumnya sedang
-- dipakai, langsung dipakai lagi. Kalau kamu sendiri yang melepas (item
-- masih ada di inventory), tidak dipasang ulang.
function Visual.Reapply()
  if Visual.busy then
    return
  end
  local env = FindGameEnv()
  local inv = VisualInv()
  if not env or not inv then
    return
  end
  Visual.busy = true
  local db = GetItemDB()
  local okWorn, worn = pcall(env.worn)
  local canWorn = okWorn and type(worn) == "table"
  local needRefresh = false
  for key, given in pairs(cfg.visual) do
    local id = tonumber(key)
    if id and type(given) == "number" and given > 0 then
      local okCount, have = pcall(inv.count, inv, id)
      if okCount and type(have) == "number" then
        local item = db and db[id]
        local slot = (type(item) == "table" and type(item.slot) == "string") and item.slot or nil
        if have < given then
          pcall(inv.add, inv, id, given - have)
          if slot and canWorn and Visual.worn[id] and worn[slot] ~= id then
            worn[slot] = id
            needRefresh = true
          end
        elseif slot and canWorn then
          Visual.worn[id] = (worn[slot] == id) or nil
        end
      end
    end
  end
  Visual.busy = false
  if needRefresh and type(env.invUI) == "table" and type(env.invUI.refresh) == "function" then
    pcall(env.invUI.refresh)
  end
end

function Visual.Hook()
  local inv = VisualInv()
  if not inv or Visual.hooked == inv then
    return
  end
  local okEvent, event = pcall(function()
    return inv.changed
  end)
  if okEvent and typeof(event) == "Instance" and event:IsA("BindableEvent") then
    Visual.hooked = inv
    event.Event:Connect(function()
      if next(cfg.visual) ~= nil then
        task.defer(Visual.Reapply)
      end
    end)
  end
end

task.spawn(function()
  while true do
    task.wait(0.2)
    pcall(Visual.Hook)
    if next(cfg.visual) ~= nil then
      pcall(Visual.Reapply)
    end
  end
end)

-- Tekan target / command: terapkan lalu perbarui tampilan
function cache.assets.AssetApplyAndRefresh(sourceId, targetId)
  local ok, why = cache.assets.Apply(sourceId, targetId)
  if not ok then
    Notify(why)
    return false
  end
  local count = cache.assets.RefreshId(sourceId)
  Notify(string.format("Gambar %s sekarang tampil seperti %s (visual saja).",
    ItemName(sourceId) or tostring(sourceId), ItemName(targetId) or tostring(targetId)))
  if count == 0 then
    -- tidak ada tile di world ini, atau grid belum ketemu: gambar tampil saat tile digambar ulang
    print("[PeexProxy] Asset: tidak ada tile id " .. tostring(sourceId) .. " yang perlu diperbarui sekarang.")
  end
  return true
end

function cache.assets.AssetRevertAndRefresh(sourceId)
  local original = cache.assets.originals[sourceId]
  local wasAutotile = original and original.spread ~= nil
  if not cache.assets.Revert(sourceId) then
    return false
  end
  local _, needRejoin = cache.assets.RefreshId(sourceId)
  if wasAutotile or needRejoin then
    Notify(string.format("Gambar %s dikembalikan. Masuk ulang world supaya sambungan tile dihitung ulang.",
      ItemName(sourceId) or tostring(sourceId)))
  else
    Notify(string.format("Gambar %s dikembalikan.", ItemName(sourceId) or tostring(sourceId)))
  end
  return true
end

----------------------------------------------------------------------
-- HALAMAN GUI
----------------------------------------------------------------------
local function BuildBJPage(page)
  -- 1) CEK GEMS
  AddSection(page, "Cek Gems (break)")
  AddToggle(page, "Cek Gems", function() return GemWatch.on end, function(on)
    if on then
      GemWatch.Start()
    else
      GemWatch.Stop()
    end
    cfg.gemOn = GemWatch.on
    SaveConfig()
  end)
  AddLabel(page, "Setiap ada gems di tanah, total gems di tile itu tampil langsung di atas tile dan "
    .. "otomatis hilang / turun saat di-collect. Tidak perlu set tile dulu.", C.mute, 10)

  -- 2) PAJAK & NILAI LOCK
  AddSection(page, "Pajak & nilai lock")
  AddInput(page, "Pajak (%)  /settax", cfg.tax, "10", function(text, box)
    local value = tonumber((tostring(text):gsub("%%", "")))
    if not value then
      box.Text = tostring(cfg.tax)
      Notify("Isi angka persen, contoh 10")
      return
    end
    cfg.tax = math.clamp(value, 0, 100)
    box.Text = tostring(cfg.tax)
    SaveConfig()
  end)
  for _, key in ipairs(PAY_ORDER) do
    local lock = LockByKey(key)
    AddInput(page, "Nilai " .. lock.name .. " (gems)", LockValue(key), "0", function(text, box)
      local value = tonumber(text)
      if not value or value < 0 then
        box.Text = tostring(LockValue(key))
        Notify("Isi angka gems, contoh 2000")
        return
      end
      cfg.values[key] = math.floor(value)
      box.Text = tostring(cfg.values[key])
      SaveConfig()
    end)
  end
  AddInput(page, "Pembulatan payout (gems)", cfg.roundTo, "50", function(text, box)
    local value = tonumber(text)
    if not value or value < 1 then
      box.Text = tostring(cfg.roundTo)
      return
    end
    cfg.roundTo = math.floor(value)
    box.Text = tostring(cfg.roundTo)
    SaveConfig()
  end)

  -- 3) BET: POS1 vs POS2
  AddSection(page, "Bet Pos1 vs Pos2")
  local posButtons = {}
  for side = 1, 2 do
    posButtons[side] = AddButton(page, "", function()
      SetSpot("betPos", side, nil, nil, "Pos" .. side)
      for _, refresh in ipairs(ui.refreshers) do
        pcall(refresh)
      end
    end)
  end
  local function PaintPos()
    for side = 1, 2 do
      local spot = cfg.betPos[tostring(side)]
      posButtons[side].Text = string.format("Set Pos%d (tile pemain %d) di posisiku   [%s]", side, side, TileText(spot))
      posButtons[side].BackgroundColor3 = (type(spot) == "table" and type(spot.x) == "number") and C.cardOn or C.card
    end
  end
  PaintPos()
  table.insert(ui.refreshers, PaintPos)
  AddToggle(page, "Auto Collect Bet", function() return Bet.on end, function(on)
    if on then
      Bet.Start()
    else
      Bet.Stop()
    end
    cfg.betOn = Bet.on
    SaveConfig()
  end)
  AddToggle(page, "Hitung gems sebagai bet", function() return cfg.betGems end, function(on)
    cfg.betGems = on
    SaveConfig()
  end)
  local rows = AddRows(page, {
    { key = "status", label = "Status" },
    { key = "bet1", label = "Bet Pos1" },
    { key = "bet2", label = "Bet Pos2" },
    { key = "pot", label = "Pot" },
    { key = "tax", label = "Pajak" },
    { key = "pay", label = "Bayar" },
    { key = "paid", label = "Sudah dibayar" },
    { key = "plan", label = "Komposisi lock" },
  })
  local function PaintRound()
    local c = Calc()
    local plan, short = Plan(c.owed)
    rows.status.Text = Bet.busy and "Payout berjalan" or Bet.status
    rows.bet1.Text = GemsText(BetRound.bets[1].gems)
    rows.bet2.Text = GemsText(BetRound.bets[2].gems)
    rows.pot.Text = GemsText(c.pot)
    rows.tax.Text = string.format("%s%% = %s", Num(tonumber(cfg.tax) or 0), GemsText(c.tax))
    rows.pay.Text = GemsText(c.payout)
    rows.paid.Text = GemsText(BetRound.paid)
    rows.plan.Text = PlanText(plan) .. (short > 0 and ("  (kurang " .. Commas(short) .. ")") or "")
  end
  PaintRound()
  table.insert(ui.refreshers, PaintRound)
  AddButton(page, "W1  bayar pemenang Pos1", function()
    Win(1)
  end, C.accent)
  AddButton(page, "W2  bayar pemenang Pos2", function()
    Win(2)
  end, C.accent)
  AddButton(page, "DW  drop payout manual (di posisiku sekarang)", function()
    DropWin()
  end, C.cardOn)
  AddButton(page, "Reset round (bet & pajak)", function()
    ResetRound()
    PaintRound()
    Notify("Round di-reset.")
  end)
  local winLog = AddLabel(page, "", C.mute, 10)
  local function PaintWinLog()
    winLog.Text = #BetRound.history == 0 and "Riwayat payout: belum ada."
      or ("Riwayat payout:\n" .. table.concat(BetRound.history, "\n"))
  end
  PaintWinLog()
  table.insert(ui.refreshers, PaintWinLog)

  -- 4) SESI
  AddSection(page, "Sesi (simpan pengaturan)")
  local sessionInfo = AddLabel(page, "", C.mute, 10)
  local function PaintSession()
    sessionInfo.Text = Session.Info()
  end
  PaintSession()
  table.insert(ui.refreshers, PaintSession)
  AddButton(page, "Simpan sesi  (/simpan)", function()
    Session.Save(false)
    PaintSession()
  end, C.cardOn)
  AddButton(page, "Muat sesi  (/muat)", function()
    if Session.Load(false) then
      for _, refresh in ipairs(ui.refreshers) do
        pcall(refresh)
      end
    end
  end)
  AddLabel(page, "Tersimpan otomatis tiap kamu mengubah Pos1-2, pajak, atau nilai lock. "
    .. "Saat script dijalankan ulang dan kamu masuk world yang sama, semuanya dimuat sendiri.", C.mute, 10)

  AddLabel(page, string.format("Command: %ssettax 10%%  %spos1  %spos2  %sw1  %sw2  %sbjreset  %sgems  %sbet  %slockval  %ssimpan  %smuat  %swd  %sdd  %sbg  %ssl  %sbl  %shl  %sdaw",
    cfg.prefix, cfg.prefix, cfg.prefix, cfg.prefix, cfg.prefix, cfg.prefix, cfg.prefix, cfg.prefix, cfg.prefix, cfg.prefix, cfg.prefix, cfg.prefix, cfg.prefix, cfg.prefix, cfg.prefix, cfg.prefix, cfg.prefix, cfg.prefix), C.mute, 10)

  task.spawn(function()
    while page.Parent do
      task.wait(0.4)
      if page.Visible then
        pcall(PaintRound)
        pcall(PaintWinLog)
        pcall(PaintSession)
      end
    end
  end)
end

local function BuildFeaturePage(page)
  AddSection(page, "Click TP")
  AddToggle(page, "Click TP", function() return cfg.clickTp end, function(on)
    SetClickTp(on)
  end)
  AddToggle(page, "Hanya saat tahan Shift (PC)", function() return cfg.shiftOnly end, function(on)
    cfg.shiftOnly = on
    SaveConfig()
  end)
  AddLabel(page, "Klik / tap tile mana saja di layar untuk teleport ke sana (world.goTo bawaan game).", C.mute, 10)
  AddSection(page, "Drop lock cepat")
  local dropAmount = "1"
  AddInput(page, "Jumlah (angka / all)", dropAmount, "1", function(text, box)
    dropAmount = Trim(text) ~= "" and Trim(text) or "1"
    box.Text = dropAmount
  end)
  AddButton(page, "Drop World Lock  (/wd)", function()
    DropLockCommand("wl", dropAmount)
  end, C.accent)
  AddButton(page, "Drop Diamond Lock  (/dd)", function()
    DropLockCommand("dl", dropAmount)
  end, C.accent)
  AddButton(page, "Drop Blue Gem Lock  (/bg)", function()
    DropLockCommand("bgl", dropAmount)
  end, C.accent)
  AddButton(page, "Drop Small Lock  (/sl)", function()
    DropLockCommand("small", dropAmount)
  end, C.accent)
  AddButton(page, "Drop Big Lock  (/bl)", function()
    DropLockCommand("big", dropAmount)
  end, C.accent)
  AddButton(page, "Drop Huge Lock  (/hl)", function()
    DropLockCommand("huge", dropAmount)
  end, C.accent)
  AddButton(page, "Drop semua WL + DL + BGL  (/daw)", function()
    DropAllLocks()
  end, C.cardOn)
  AddLabel(page, "Small / Big / Huge Lock tidak ikut /daw.", C.mute, 10)
  AddSection(page, "Tampilan")
  AddButton(page, "Reset posisi & skala GUI", function()
    if ui.resetLayout then
      ui.resetLayout()
    end
  end)
  AddSection(page, "Wrench Mode")
  AddToggle(page, "Wrench Mode", function() return cfg.wrenchModeOn end, function(on)
    cfg.wrenchModeOn = on
    SaveConfig()
    if on then
      cache.wrench.Apply(true)
    end
  end)
  AddToggle(page, "Blok GUI wrench blok (sign, pintu, vend)", function() return cfg.wrenchBlockTiles end, function(on)
    cfg.wrenchBlockTiles = on
    SaveConfig()
  end)
  local wrenchLabel = AddLabel(page, "", C.text, 11)
  local function PaintWrenchAction()
    local names = { pull = "Pull", kick = "Kick", ban = "Ban" }
    wrenchLabel.Text = "Aksi terpilih: " .. (names[cfg.wrenchAction] or cfg.wrenchAction)
  end
  PaintWrenchAction()
  table.insert(ui.refreshers, PaintWrenchAction)
  local wrenchBox = MakeBox(page)
  for _, pair in ipairs({ { "pull", "Pull" }, { "kick", "Kick" }, { "ban", "Ban" } }) do
    local key, label = pair[1], pair[2]
    AddButton(wrenchBox, label, function()
      cfg.wrenchAction = key
      SaveConfig()
      PaintWrenchAction()
    end, cfg.wrenchAction == key and C.cardOn or C.card)
  end
  AddLabel(page, "Saat aktif: wrench pemain lain (tool Wrench dipilih) langsung menjalankan aksi di atas, "
    .. "panel Pull / Kick / Ban bawaan game tidak muncul. Server tetap memutuskan -- butuh role "
    .. "Owner/Access/Staff yang sesuai di world itu. Wrench diri sendiri tetap membuka panel biasa.", C.mute, 10)

  AddSection(page, "Status")
  local status = AddLabel(page, "", C.mute, 10)
  local function PaintStatus()
    status.Text = Diag()
  end
  PaintStatus()
  table.insert(ui.refreshers, PaintStatus)
end

local function BuildWheelPage(page)
  AddSection(page, "Tag di pesan spin")
  AddToggle(page, "Tag [REAL] / [FAKE]", function() return cfg.wheelOn end, function(on)
    cfg.wheelOn = on
    SaveConfig()
  end)
  AddLabel(page, "Pesan spin game jadi: [REAL] peex spun the wheel and got 17. [REAL] hijau = ada event "
    .. "spin dari server yang cocok. [FAKE] merah = tidak ada event server (pesan palsu yang diketik "
    .. "pemain). Perubahan hanya terlihat di layar kita.", C.mute, 10)

  AddSection(page, "Auto Reme")
  AddToggle(page, "Hitung total Reme", function() return cfg.remeOn end, function(on)
    cfg.remeOn = on
    SaveConfig()
  end)
  for _, line in ipairs(WHEEL_RULES.reme.lines) do
    AddLabel(page, "REME: " .. line, C.mute, 10)
  end

  AddSection(page, "Auto Leme")
  AddToggle(page, "Hitung total Leme", function() return cfg.lemeOn end, function(on)
    cfg.lemeOn = on
    SaveConfig()
  end)
  for _, line in ipairs(WHEEL_RULES.leme.lines) do
    AddLabel(page, "LEME: " .. line, C.mute, 10)
  end
  AddLabel(page, "Total = jumlah digit angka, diambil digit terakhirnya (36 = 9, 19 = 0, 29 = 1). "
    .. "Contoh: got 17 [8 REME], got 18 [1 LEME] (di LEME total 9 dihitung 1). Menang / kalah tidak "
    .. "ditampilkan.", C.mute, 10)

  AddSection(page, "Riwayat")
  local wheelHistory = AddLabel(page, "", C.text, 10)
  local function PaintWheelHistory()
    local lines = {}
    for index, entry in ipairs(Wheel.log) do
      if index > 6 then
        break
      end
      table.insert(lines, string.format("%s %s  %s", entry.ok and "[REAL]" or "[FAKE]",
        entry.n and tostring(entry.n) or "", entry.time))
    end
    for index, entry in ipairs(Wheel.remeLog) do
      if index > 6 then
        break
      end
      local shown = {}
      if entry.reme then table.insert(shown, entry.reme .. " REME") end
      if entry.leme then table.insert(shown, entry.leme .. " LEME") end
      table.insert(lines, string.format("%d -> %s  %s", entry.n, table.concat(shown, ", "), entry.time))
    end
    wheelHistory.Text = #lines > 0 and table.concat(lines, "\n") or "Belum ada spin."
  end
  PaintWheelHistory()
  table.insert(ui.refreshers, PaintWheelHistory)

  AddSection(page, "Status")
  local wheelStatus = AddLabel(page, "", C.mute, 10)
  local function PaintWheelStatus()
    wheelStatus.Text = WheelStatusText()
  end
  PaintWheelStatus()
  table.insert(ui.refreshers, PaintWheelStatus)

  AddButton(page, "Tes pesan di chat game", WheelTest)
  local infoLabel = AddLabel(page, "", C.text, 9)
  AddButton(page, "Daftar item wheel (ID + REAL/FAKE)", function()
    WheelShowInfo()
    infoLabel.Text = Wheel.infoText
  end)
  AddLabel(page, "Command: " .. cfg.prefix .. "wheel  " .. cfg.prefix .. "reme  " .. cfg.prefix .. "leme  (on|off)   "
    .. cfg.prefix .. "wheelinfo  " .. cfg.prefix .. "wheelrules  " .. cfg.prefix .. "wheelreal <id>  "
    .. cfg.prefix .. "wheelfake <id>  " .. cfg.prefix .. "wheelclear <id>  " .. cfg.prefix .. "wheeltest", C.mute, 10)

  task.spawn(function()
    while page.Parent do
      task.wait(0.4)
      if page.Visible then
        pcall(PaintWheelHistory)
        pcall(PaintWheelStatus)
      end
    end
  end)
end

local function BuildLogPage(page)
  AddSection(page, "Update Log")
  for _, entry in ipairs(UPDATE_LOG) do
    AddLabel(page, entry.version .. "  (" .. entry.date .. ")", C.header, 11)
    for _, note in ipairs(entry.notes) do
      AddLabel(page, "- " .. note, C.text, 10)
    end
  end
end

function cache.assets.BuildPage(page)
  AddSection(page, "Ganti Gambar Item (visual saja)")
  local stepLabel = AddLabel(page, "", C.header, 11)
  local statusLabel = AddLabel(page, "ItemDB: belum dicek", C.mute, 10)
  local selLabel = AddLabel(page, "Asal: -  >>  Target: -", C.text, 11)

  local actions = New("Frame", {
    Size = UDim2.new(1, 0, 0, 26),
    BackgroundTransparency = 1,
    LayoutOrder = NextOrder(page),
  }, page)
  local function ActionButton(text, xScale, wScale, callback)
    local button = New("TextButton", {
      Position = UDim2.new(xScale, 0, 0, 0),
      Size = UDim2.new(wScale, -3, 1, 0),
      BackgroundColor3 = C.card,
      Text = text,
      TextColor3 = C.text,
      Font = FONT,
      TextSize = 11,
      TextTruncate = Enum.TextTruncate.AtEnd,
      BorderSizePixel = 0,
    }, actions)
    Round(button, 8)
    Outline(button, 2)
    button.MouseButton1Click:Connect(callback)
    return button
  end

  local PaintAll = nil
  local pickSource = ActionButton("Pilih Item Asal", 0, 0.5, function()
    cache.assets.sel.mode = "source"
    PaintAll()
  end)
  local pickTarget = ActionButton("Pilih Target (langsung ganti)", 0.5, 0.5, function()
    cache.assets.sel.mode = "target"
    PaintAll()
  end)

  -- Pencarian live per huruf. Kotak yang sama gayanya dengan AddInput hub,
  -- tapi sinyal Text langsung menyaring (hub menunggu FocusLost).
  local searchCard = New("Frame", {
    Size = UDim2.new(1, 0, 0, 28),
    BackgroundColor3 = C.card,
    BorderSizePixel = 0,
    LayoutOrder = NextOrder(page),
  }, page)
  Round(searchCard, 8)
  Outline(searchCard, 2)
  New("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(8, 0),
    Size = UDim2.new(0.5, -8, 1, 0),
    Text = "Cari item",
    TextColor3 = C.text,
    Font = FONT,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
  }, searchCard)
  local searchBox = New("TextBox", {
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -5, 0.5, 0),
    Size = UDim2.new(0.44, 0, 0, 20),
    BackgroundColor3 = C.window,
    BorderSizePixel = 0,
    Text = cache.assets.query,
    PlaceholderText = "nama item atau ID",
    TextColor3 = C.text,
    PlaceholderColor3 = C.mute,
    Font = FONT_BODY,
    TextSize = 11,
    ClearTextOnFocus = false,
  }, searchCard)
  Round(searchBox, 6)

  -- Daftar hasil: pola Fill() tab Visual PeexHubs persis -- MakeBox + tombol
  -- nama per baris, maks 40 ditampilkan. TANPA gambar/ikon asset sama sekali.
  local box = MakeBox(page)

  AddSection(page, "Gambar yang sedang diganti")
  local activeBox = MakeBox(page)
  AddLabel(page, "Hanya visual di layar kita. Nama, fungsi, dan semua sifat item tidak berubah. "
    .. "Item lock / area / donasi / dice tidak bisa dijadikan item asal.", C.mute, 9)

  local function PaintResults()
    ClearBox(box)
    local list = cache.assets.AssetSearch(cache.assets.query)
    local st = cache.assets.indexStats or {}
    local shown = 0
    for _, entry in ipairs(list) do
      shown += 1
      if shown > 40 then
        AddLabel(box, "Masih banyak, persempit pencarian (maks 40 ditampilkan).")
        break
      end
      local chosen = (cache.assets.sel.source == entry.id) or (cache.assets.sel.target == entry.id)
      local label = string.format("%s%s  (%s)  #%d", chosen and "[DIPILIH] " or "", entry.name, entry.cat, entry.id)
      local button = AddButton(box, label, function()
        local sel = cache.assets.sel
        if sel.mode == "source" then
          local problem = cache.assets.AssetSourceProblem(entry.id)
          if problem then
            Notify(problem)
            return
          end
          sel.source = entry.id
          sel.target = nil
          sel.mode = "target"
          PaintAll()
        else
          if not sel.source then
            Notify("Pilih item asal dulu.")
            sel.mode = "source"
            PaintAll()
            return
          end
          -- Tekan target = asset langsung keganti, tanpa tombol Terapkan.
          sel.target = entry.id
          if cache.assets.AssetApplyAndRefresh(sel.source, sel.target) then
            cache.assets.sel = { source = nil, target = nil, mode = "source" }
          end
          PaintAll()
        end
      end, chosen and C.cardOn or C.card)
      button.TextSize = 11
      button.TextXAlignment = Enum.TextXAlignment.Left
    end
    if not st.dbOk then
      statusLabel.Text = "ItemDB TIDAK terbaca | " .. tostring(st.diag or "?")
        .. " | masuk world dulu, daftar dicoba ulang otomatis. Hasil: 0"
      AddLabel(box, "ItemDB game belum terbaca (masuk world dulu). Screenshot baris status di atas kalau tetap kosong.")
    elseif (st.named or 0) == 0 then
      statusLabel.Text = string.format("ItemDB %d entri, 0 bernama | sumber: %s | contoh key: %s | hasil: 0",
        st.total or 0, tostring(st.source or "?"), tostring(st.sample or "-"))
      AddLabel(box, "ItemDB terbaca tapi tidak ada item bernama. Screenshot baris status di atas.")
    else
      statusLabel.Text = string.format("ItemDB: %d entri, %d bernama (%s) | mode: %s | hasil: %d",
        st.total or 0, st.named or 0, tostring(st.source or "?"),
        cache.assets.sel.mode == "source" and "ITEM ASAL" or "ITEM TARGET", #list)
      if #list == 0 then
        AddLabel(box, "Tidak ada item yang cocok dengan \"" .. cache.assets.query .. "\".")
      end
    end
  end

  local function PaintActive()
    ClearBox(activeBox)
    local ids = {}
    for id in pairs(cache.assets.applied) do
      table.insert(ids, id)
    end
    table.sort(ids)
    if #ids == 0 then
      AddLabel(activeBox, "Belum ada.", C.mute, 10)
      return
    end
    for _, id in ipairs(ids) do
      local targetId = cache.assets.applied[id]
      AddButton(activeBox, string.format("%s #%d  >>  %s #%d   [Reset]",
        ItemName(id) or "?", id, ItemName(targetId) or "?", targetId), function()
        cache.assets.AssetRevertAndRefresh(id)
        PaintAll()
      end, C.card).TextSize = 11
    end
    AddButton(activeBox, "Reset semua gambar", function()
      local list = {}
      for id in pairs(cache.assets.applied) do
        table.insert(list, id)
      end
      for _, id in ipairs(list) do
        cache.assets.AssetRevertAndRefresh(id)
      end
      PaintAll()
    end, C.card)
  end

  PaintAll = function()
    local sel = cache.assets.sel
    if sel.mode == "source" then
      stepLabel.Text = "Langkah 1: cari lalu tekan item yang gambarnya mau diganti."
    else
      stepLabel.Text = "Langkah 2: tekan item target, gambarnya langsung keganti."
    end
    selLabel.Text = string.format("Asal: %s  >>  Target: %s",
      sel.source and string.format("%s #%d", ItemName(sel.source) or "?", sel.source) or "-",
      sel.target and string.format("%s #%d", ItemName(sel.target) or "?", sel.target) or "-")
    pickSource.BackgroundColor3 = sel.mode == "source" and C.cardOn or C.card
    pickTarget.BackgroundColor3 = sel.mode == "target" and C.cardOn or C.card
    PaintResults()
    PaintActive()
  end

  searchBox:GetPropertyChangedSignal("Text"):Connect(function()
    cache.assets.query = searchBox.Text
    PaintResults()
  end)
  AddButton(page, "Muat ulang daftar item", function()
    cache.assets.index = nil
    cache.assets.indexRawTotal = nil
    PaintAll()
    local st = cache.assets.indexStats or {}
    Notify(string.format("Daftar item dimuat ulang: %d item bernama.", st.named or 0))
  end)

  -- Buka tab lagi = gambar ulang daftar (ItemDB mungkin baru kebaca).
  -- Selama daftar masih kosong, coba ulang tiap 2 detik sendiri, jadi
  -- Pall tidak perlu ketik/buka-tutup tab buat memicu baca ulang.
  table.insert(ui.refreshers, PaintAll)
  PaintAll()
  task.spawn(function()
    while box.Parent do
      task.wait(2)
      local st = cache.assets.indexStats
      if not st or (st.named or 0) == 0 then
        pcall(PaintResults)
      end
    end
  end)
end

-- Halaman: Visual (port BuildVisualPage PeexHubs, gaya UI PeexProxy) ----
local function BuildVisualPage(page)
  AddSection(page, "Item Visual")
  AddLabel(page, "Tekan item untuk memasukkannya ke inventory, tekan lagi untuk menghapus. "
    .. "Pakaian bisa kamu equip dan unequip sendiri dari inventory game. "
    .. "Hanya tampilan di layarmu: server tidak punya item ini, jadi tidak bisa ditaruh, di-drop, atau di-trade.")
  local statusLabel = AddLabel(page, "ItemDB: belum dicek", C.mute, 10)
  local query = ""
  local cats = { "semua", "pakaian", "block", "lock", "seed", "alat" }
  local catIndex = 1
  local box

  local function Fill()
    ClearBox(box)
    local list = Visual.Items()
    local st = cache.assets.indexStats or {}
    if not list then
      statusLabel.Text = "ItemDB TIDAK terbaca | " .. tostring(st.diag or "?") .. " | hasil: 0"
      AddLabel(box, "ItemDB game belum terbaca (masuk world dulu). Daftar dicoba ulang otomatis.")
      return
    end
    local shown, q, cat = 0, query:lower(), cats[catIndex]
    for _, entry in ipairs(list) do
      if (cat == "semua" or entry.cat == cat)
        and (q == "" or entry.lower:find(q, 1, true) or tostring(entry.id):find(q, 1, true)) then
        shown += 1
        if shown > 40 then
          AddLabel(box, "Masih banyak, persempit pencarian (maks 40 ditampilkan).")
          break
        end
        local granted = Visual.Granted(entry.id)
        local label = (granted > 0 and string.format("[ADA x%d] ", granted) or "")
          .. entry.name .. "  (" .. entry.cat .. ")  #" .. entry.id
        local button = AddButton(box, label, function()
          if Visual.Granted(entry.id) > 0 then
            Visual.Take(entry.id)
          else
            Visual.Give(entry.id, cfg.visualAmount)
          end
          Fill()
        end, granted > 0 and C.cardOn or C.card)
        button.TextSize = 11
        button.TextXAlignment = Enum.TextXAlignment.Left
      end
    end
    statusLabel.Text = string.format("ItemDB: %d entri, %d bernama | kategori: %s | hasil: %d",
      st.total or 0, st.named or 0, cat, shown)
    if shown == 0 then
      AddLabel(box, "Tidak ada item yang cocok.")
    end
  end

  -- Pencarian live per huruf (hub menunggu FocusLost; di sini langsung).
  local searchCard = New("Frame", {
    Size = UDim2.new(1, 0, 0, 28),
    BackgroundColor3 = C.card,
    BorderSizePixel = 0,
    LayoutOrder = NextOrder(page),
  }, page)
  Round(searchCard, 8)
  Outline(searchCard, 2)
  New("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(8, 0),
    Size = UDim2.new(0.5, -8, 1, 0),
    Text = "Cari item",
    TextColor3 = C.text,
    Font = FONT,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
  }, searchCard)
  local searchBox = New("TextBox", {
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -5, 0.5, 0),
    Size = UDim2.new(0.44, 0, 0, 20),
    BackgroundColor3 = C.window,
    BorderSizePixel = 0,
    Text = "",
    PlaceholderText = "nama item atau ID",
    TextColor3 = C.text,
    PlaceholderColor3 = C.mute,
    Font = FONT_BODY,
    TextSize = 11,
    ClearTextOnFocus = false,
  }, searchCard)
  Round(searchBox, 6)
  searchBox:GetPropertyChangedSignal("Text"):Connect(function()
    query = Trim(searchBox.Text)
    Fill()
  end)

  local catButton
  catButton = AddButton(page, "Kategori: semua", function()
    catIndex = catIndex % #cats + 1
    catButton.Text = "Kategori: " .. cats[catIndex]
    Fill()
  end)
  AddInput(page, "Jumlah per tekan (1-200)", cfg.visualAmount, "1", function(text, inputBox)
    local value = tonumber(text)
    if value then
      cfg.visualAmount = math.clamp(math.floor(value), 1, 200)
      SaveConfig()
    end
    inputBox.Text = tostring(cfg.visualAmount)
  end)
  AddButton(page, "Hapus semua item visual", function()
    Visual.Clear()
    Fill()
  end, C.bad)
  box = MakeBox(page)
  Fill()
  table.insert(ui.refreshers, Fill)
  task.spawn(function()
    while box.Parent do
      task.wait(2)
      local st = cache.assets.indexStats
      if not st or (st.named or 0) == 0 then
        pcall(Fill)
      end
    end
  end)
end

local TABS = {
  { id = "bj", label = "Host BJ", build = BuildBJPage },
  { id = "wheel", label = "Wheel", build = BuildWheelPage },
  { id = "asset", label = "Asset", build = cache.assets.BuildPage },
  { id = "visual", label = "Visual", build = BuildVisualPage },
  { id = "move", label = "Fitur", build = BuildFeaturePage },
  { id = "log", label = "Log", build = BuildLogPage },
}


local function SwitchTab(id)
  ui.active = id
  for tabId, page in pairs(ui.pages) do
    page.Visible = (tabId == id)
  end
  for tabId, button in pairs(ui.tabs) do
    button.BackgroundColor3 = (tabId == id) and C.cardOn or C.card
  end
  for _, refresh in ipairs(ui.refreshers) do
    pcall(refresh)
  end
end

local function OpenWindow(tabId)
  if ui.window and ui.window.Parent then
    ui.window.Visible = true
    SwitchTab(tabId or ui.active or "bj")
    return
  end
  local viewport = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(800, 600)
  -- landscape: lebar sekitar 60% layar, tinggi sekitar 64%, tidak pernah memenuhi layar
  local width = math.clamp(math.floor(viewport.X * 0.6), 380, 580)
  local height = math.clamp(math.floor(viewport.Y * 0.72), 270, 400)

  local window = New("Frame", {
    Name = "Window",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Size = UDim2.fromOffset(width, height),
    Position = UDim2.new(0.5, cfg.winX, 0.5, cfg.winY),
    BackgroundColor3 = C.window,
    BorderSizePixel = 0,
    Active = true,
  }, GetGui())
  Round(window, 14)
  Outline(window, 3)
  ui.window = window
  ui.pages, ui.tabs, ui.refreshers = {}, {}, {}

  -- skala GUI (tersimpan); dibatasi supaya window tidak melebihi layar
  local function MaxScale()
    local vp = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or viewport
    return math.max(0.6, math.min(1.6, vp.X * 0.92 / width, vp.Y * 0.92 / height))
  end
  local scaleObj = New("UIScale", { Scale = math.clamp(cfg.uiScale, 0.6, MaxScale()) }, window)
  function ui.setScale(value)
    value = math.floor((tonumber(value) or 1) * 20 + 0.5) / 20
    cfg.uiScale = math.clamp(value, 0.6, MaxScale())
    scaleObj.Scale = cfg.uiScale
    SaveConfig()
  end
  function ui.resetLayout()
    cfg.winX, cfg.winY = 0, 0
    window.Position = UDim2.new(0.5, 0, 0.5, 0)
    ui.setScale(1)
  end

  local header = New("Frame", {
    Size = UDim2.new(1, 0, 0, 28),
    BackgroundColor3 = C.header,
    BorderSizePixel = 0,
  }, window)
  Round(header, 14)
  -- tutup sudut bawah header supaya rata dengan isi
  New("Frame", {
    Position = UDim2.new(0, 0, 1, -10),
    Size = UDim2.new(1, 0, 0, 10),
    BackgroundColor3 = C.header,
    BorderSizePixel = 0,
  }, header)
  New("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(10, 0),
    Size = UDim2.new(1, -90, 1, 0),
    Text = "PeexProxy | Growlock " .. PP_VERSION,
    TextColor3 = Color3.new(1, 1, 1),
    Font = FONT,
    TextSize = 14,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 2,
  }, header)
  New("UIStroke", {
    Color = C.ink, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
  }, header:FindFirstChildOfClass("TextLabel"))
  local close = New("TextButton", {
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -6, 0.5, 0),
    Size = UDim2.fromOffset(20, 20),
    BackgroundColor3 = C.bad,
    Text = "X",
    TextColor3 = Color3.new(1, 1, 1),
    Font = FONT,
    TextSize = 12,
    BorderSizePixel = 0,
    ZIndex = 2,
  }, header)
  Round(close, 10)
  Outline(close, 2)
  close.MouseButton1Click:Connect(function()
    window.Visible = false
  end)
  local function HeaderButton(text, offset)
    local button = New("TextButton", {
      AnchorPoint = Vector2.new(1, 0.5),
      Position = UDim2.new(1, offset, 0.5, 0),
      Size = UDim2.fromOffset(20, 20),
      BackgroundColor3 = C.card,
      Text = text,
      TextColor3 = C.text,
      Font = FONT,
      TextSize = 13,
      BorderSizePixel = 0,
      ZIndex = 2,
    }, header)
    Round(button, 10)
    Outline(button, 2)
    return button
  end
  HeaderButton("+", -32).MouseButton1Click:Connect(function()
    ui.setScale(cfg.uiScale + 0.1)
  end)
  HeaderButton("-", -56).MouseButton1Click:Connect(function()
    ui.setScale(cfg.uiScale - 0.1)
  end)

  -- drag lewat header
  local dragging, dragStart, startPos = false, nil, nil
  header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
      dragging, dragStart, startPos = true, input.Position, window.Position
      input.Changed:Connect(function()
        if input.UserInputState == Enum.UserInputState.End then
          dragging = false
          cfg.winX, cfg.winY = window.Position.X.Offset, window.Position.Y.Offset
          SaveConfig()
        end
      end)
    end
  end)
  UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
      local delta = input.Position - dragStart
      local vp = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(800, 600)
      local limitX, limitY = vp.X / 2 - 30, vp.Y / 2 - 20
      window.Position = UDim2.new(0.5, math.clamp(startPos.X.Offset + delta.X, -limitX, limitX),
        0.5, math.clamp(startPos.Y.Offset + delta.Y, -limitY, limitY))
    end
  end)

  -- tab di sisi kiri (layout landscape)
  local tabBar = New("ScrollingFrame", {
    Position = UDim2.fromOffset(6, 34),
    Size = UDim2.new(0, 78, 1, -40),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 0,
    CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
  }, window)
  New("UIListLayout", {
    FillDirection = Enum.FillDirection.Vertical,
    Padding = UDim.new(0, 4),
    SortOrder = Enum.SortOrder.LayoutOrder,
  }, tabBar)

  local body = New("Frame", {
    Position = UDim2.fromOffset(90, 34),
    Size = UDim2.new(1, -94, 1, -38),
    BackgroundTransparency = 1,
    ClipsDescendants = true,
  }, window)

  for index, tab in ipairs(TABS) do
    local button = New("TextButton", {
      Size = UDim2.new(1, 0, 0, 25),
      BackgroundColor3 = C.card,
      Text = tab.label,
      TextColor3 = C.text,
      Font = FONT,
      TextSize = 11,
      BorderSizePixel = 0,
      LayoutOrder = index,
    }, tabBar)
    Round(button, 7)
    Outline(button, 2)
    button.MouseButton1Click:Connect(function()
      SwitchTab(tab.id)
    end)
    ui.tabs[tab.id] = button

    local page = New("ScrollingFrame", {
      Size = UDim2.fromScale(1, 1),
      BackgroundTransparency = 1,
      BorderSizePixel = 0,
      ScrollBarThickness = 3,
      ScrollBarImageColor3 = C.ink,
      CanvasSize = UDim2.new(),
      AutomaticCanvasSize = Enum.AutomaticSize.Y,
      Visible = false,
    }, body)
    New("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, page)
    New("UIPadding", {
      PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 9),
      PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 8),
    }, page)
    ui.pages[tab.id] = page
    local okBuild, err = pcall(tab.build, page)
    if not okBuild then
      AddLabel(page, "Gagal memuat halaman: " .. tostring(err), C.bad)
    end
  end
  SwitchTab(tabId or "bj")
end

local function ToggleWindow()
  if ui.window and ui.window.Parent and ui.window.Visible then
    ui.window.Visible = false
  else
    OpenWindow()
  end
end
genv.PeexProxyReopen = ToggleWindow

local function BuildLauncher()
  local button = New("TextButton", {
    Name = "PeexProxyLauncher",
    Position = UDim2.new(0, 8, 0.5, -16),
    Size = UDim2.fromOffset(32, 32),
    BackgroundColor3 = C.header,
    Text = "PP",
    TextColor3 = Color3.new(1, 1, 1),
    Font = FONT,
    TextSize = 13,
    BorderSizePixel = 0,
  }, GetGui())
  Round(button, 16)
  Outline(button, 2.5)
  button.MouseButton1Click:Connect(ToggleWindow)
end


----------------------------------------------------------------------
-- COMMAND
----------------------------------------------------------------------
local function WantedState(arg, current)
  if arg == "on" then
    return true
  elseif arg == "off" then
    return false
  end
  return not current
end

local function RefreshAll()
  for _, refresh in ipairs(ui.refreshers) do
    pcall(refresh)
  end
end

local function HandleMessage(text)
  text = Trim(text)
  local prefix = cfg.prefix
  if text == "" or text:sub(1, #prefix) ~= prefix then
    return false
  end
  local body = text:sub(#prefix + 1)
  local command, rest = body:match("^(%S+)%s*(.-)%s*$")
  if not command then
    return false
  end
  command = command:lower()
  local args = {}
  for word in rest:gmatch("%S+") do
    table.insert(args, word)
  end

  local spotIndex = command:match("^setp([1-6])$")
  if spotIndex then
    local index = tonumber(spotIndex)
    SetSpot("gemSpots", index, args[1], args[2], "P" .. index)
    RefreshAll()
    return true
  end

  if command == "settax" or command == "tax" then
    local value = tonumber((tostring(args[1] or ""):gsub("%%", "")))
    if not value then
      Notify(string.format("Pajak sekarang %s%%. Pakai: %ssettax 10%%", Num(tonumber(cfg.tax) or 0), prefix))
    else
      cfg.tax = math.clamp(value, 0, 100)
      SaveConfig()
      Notify(string.format("Pajak diset %s%%", Num(cfg.tax)))
    end
    RefreshAll()
    return true

  elseif command == "pos1" or command == "pos2" then
    local side = tonumber(command:sub(4))
    SetSpot("betPos", side, args[1], args[2], "Pos" .. side)
    RefreshAll()
    return true

  elseif command == "w1" or command == "w2" then
    Win(tonumber(command:sub(2)))
    return true

  elseif command == "dw" or command == "dropwin" then
    DropWin()
    return true

  elseif command == "bjreset" or command == "reset" then
    ResetRound()
    Notify("Round di-reset.")
    RefreshAll()
    return true

  elseif command == "bjinfo" or command == "info" then
    Announce()
    return true

  elseif command == "gems" or command == "cekgems" then
    local want = WantedState(args[1], GemWatch.on)
    if want then
      GemWatch.Start()
    else
      GemWatch.Stop()
    end
    cfg.gemOn = GemWatch.on
    SaveConfig()
    Notify("Cek Gems: " .. (GemWatch.on and "AKTIF" or "mati"))
    RefreshAll()
    return true

  elseif command == "cbet" then
    Bet.CollectOnce()
    return true

  elseif command == "bet" or command == "bjcollect" then
    local want = WantedState(args[1], Bet.on)
    if want then
      Bet.Start()
    else
      Bet.Stop()
    end
    cfg.betOn = Bet.on
    SaveConfig()
    Notify("Auto Collect Bet: " .. (Bet.on and "AKTIF" or "mati"))
    RefreshAll()
    return true

  elseif command == "simpan" or command == "savesesi" or command == "save" then
    Session.Save(false)
    RefreshAll()
    return true

  elseif command == "muat" or command == "loadsesi" or command == "load" then
    Session.Load(false)
    RefreshAll()
    return true



  elseif command == "wd" then
    DropLockCommand("wl", args[1])
    return true

  elseif command == "dd" then
    DropLockCommand("dl", args[1])
    return true

  elseif command == "bg" then
    DropLockCommand("bgl", args[1])
    return true

  elseif command == "sl" then
    DropLockCommand("small", args[1])
    return true

  elseif command == "bl" then
    DropLockCommand("big", args[1])
    return true

  elseif command == "hl" then
    DropLockCommand("huge", args[1])
    return true

  elseif command == "daw" then
    DropAllLocks()
    return true

  elseif command == "lockval" then
    local lock = ParseLock(args[1])
    local value = tonumber(args[2])
    if not lock or not value or value < 0 then
      local parts = {}
      for _, key in ipairs(PAY_ORDER) do
        table.insert(parts, string.format("%s=%d", SHORT_NAME[key], LockValue(key)))
      end
      Notify(string.format("Nilai lock: %s. Pakai: %slockval <lock> <gems>", table.concat(parts, ", "), prefix))
    else
      cfg.values[lock.key] = math.floor(value)
      SaveConfig()
      Notify(string.format("Nilai %s = %d gems", lock.name, cfg.values[lock.key]))
      RefreshAll()
    end
    return true

  elseif command == "wrenchmode" then
    local arg = (args[1] or ""):lower()
    if arg == "on" then
      cfg.wrenchModeOn = true
    elseif arg == "off" then
      cfg.wrenchModeOn = false
    else
      cfg.wrenchModeOn = not cfg.wrenchModeOn
    end
    SaveConfig()
    RefreshAll()
    if cfg.wrenchModeOn then
      cache.wrench.Apply(true)
    else
      Notify("Wrench Mode: mati")
    end
    return true

  elseif command == "wrenchaction" then
    local arg = (args[1] or ""):lower()
    if arg == "pull" or arg == "kick" or arg == "ban" then
      cfg.wrenchAction = arg
      SaveConfig()
      RefreshAll()
      Notify("Wrench Mode aksi: " .. arg)
    else
      Notify("Pakai: " .. cfg.prefix .. "wrenchaction pull|kick|ban")
    end
    return true

  elseif command == "asset" then
    OpenWindow("asset")
  elseif command == "visual" then
    OpenWindow("visual")
    return true

  elseif command == "assetswap" then
    local a, b = rest:match("^(.-)%s*>%s*(.-)$")
    if not a or a == "" or b == "" then
      Notify("Pakai: " .. prefix .. "assetswap <item asal> > <item target>  (nama atau ID)")
      return true
    end
    local sourceId = tonumber(a) or FindItemIdByName(a)
    local targetId = tonumber(b) or FindItemIdByName(b)
    if not sourceId or not ItemName(sourceId) then
      Notify("Item asal tidak ditemukan: " .. a)
      return true
    end
    if not targetId or not ItemName(targetId) then
      Notify("Item target tidak ditemukan: " .. b)
      return true
    end
    cache.assets.AssetApplyAndRefresh(sourceId, targetId)
    RefreshAll()
    return true

  elseif command == "assetreset" then
    local what = Trim(rest)
    if what == "" or what:lower() == "all" then
      local list = {}
      for id in pairs(cache.assets.applied) do
        table.insert(list, id)
      end
      for _, id in ipairs(list) do
        cache.assets.AssetRevertAndRefresh(id)
      end
      Notify(#list > 0 and "Semua gambar item dikembalikan." or "Tidak ada gambar yang diganti.")
    else
      local id = tonumber(what) or FindItemIdByName(what)
      if id and cache.assets.applied[id] then
        cache.assets.AssetRevertAndRefresh(id)
      else
        Notify("Item itu tidak sedang diganti gambarnya.")
      end
    end
    RefreshAll()
    return true

  elseif command == "assetlist" then
    local lines = {}
    for id, targetId in pairs(cache.assets.applied) do
      table.insert(lines, string.format("%s (#%d) >> %s (#%d)", ItemName(id) or "?", id,
        ItemName(targetId) or "?", targetId))
    end
    table.sort(lines)
    print("[PeexProxy] Gambar item yang diganti:\n" .. (#lines > 0 and table.concat(lines, "\n") or "(kosong)"))
    Notify(string.format("%d gambar item sedang diganti (detail di console).", #lines))
    return true

  elseif command == "ctp" then
    SetClickTp(WantedState(args[1], cfg.clickTp))
    RefreshAll()
    return true

  elseif command == "wheel" then
    cfg.wheelOn = WantedState(args[1], cfg.wheelOn)
    SaveConfig()
    Notify("Tag REAL/FAKE wheel: " .. (cfg.wheelOn and "AKTIF" or "mati"))
    RefreshAll()
    return true

  elseif command == "reme" then
    cfg.remeOn = WantedState(args[1], cfg.remeOn)
    SaveConfig()
    Notify("Auto Reme: " .. (cfg.remeOn and "AKTIF" or "mati"))
    RefreshAll()
    return true

  elseif command == "leme" then
    cfg.lemeOn = WantedState(args[1], cfg.lemeOn)
    SaveConfig()
    Notify("Auto Leme: " .. (cfg.lemeOn and "AKTIF" or "mati"))
    RefreshAll()
    return true

  elseif command == "wheelinfo" then
    WheelShowInfo()
    return true

  elseif command == "wheeltest" then
    WheelTest()
    return true

  elseif command == "wheelrules" then
    local text = WheelRulesText()
    print("[PeexProxy] Aturan wheel:\n" .. text)
    Notify(text)
    return true

  elseif command == "wheelreal" or command == "wheelfake" or command == "wheelclear" then
    local id = tonumber(args[1])
    if not id then
      Notify("Pakai: " .. cfg.prefix .. command .. " <id item>. ID dilihat lewat " .. cfg.prefix .. "wheelinfo.")
      return true
    end
    local key = tostring(math.floor(id))
    cfg.wheelReal[key], cfg.wheelFake[key] = nil, nil
    if command == "wheelreal" then
      cfg.wheelReal[key] = true
    elseif command == "wheelfake" then
      cfg.wheelFake[key] = true
    end
    SaveConfig()
    local real, why = WheelKind(math.floor(id))
    Notify(string.format("Item %s sekarang %s (%s).", key, real and "REAL" or "FAKE", why))
    return true

  elseif command == "gstatus" then
    Notify(Diag())
    return true

  elseif command == "log" then
    OpenWindow("log")
    return true

  elseif command == "gt" or command == "px" or command == "peex" then
    ToggleWindow()
    return true
  end
  return false
end

----------------------------------------------------------------------
-- DETEKSI CHAT (chat game memakai TextBox sendiri, jadi hook semua TextBox)
----------------------------------------------------------------------
local hooked = {}
local lastMessage, lastHandled = nil, 0

local function Process(text)
  if type(text) ~= "string" then
    return
  end
  local normalized = Trim(text):lower()
  if normalized == lastMessage and os.clock() - lastHandled < 1.5 then
    return
  end
  if HandleMessage(text) then
    lastMessage = normalized
    lastHandled = os.clock()
  end
end

local function HookTextBox(box)
  if hooked[box] or not box:IsA("TextBox") then
    return
  end
  if ui.gui and box:IsDescendantOf(ui.gui) then
    return
  end
  hooked[box] = true
  local lastText = ""
  box:GetPropertyChangedSignal("Text"):Connect(function()
    if box.Text ~= "" then
      lastText = box.Text
    end
  end)
  box.FocusLost:Connect(function(enterPressed)
    if enterPressed then
      local text = box.Text ~= "" and box.Text or lastText
      lastText = ""
      Process(text)
    end
  end)
end

for _, descendant in ipairs(PlayerGui:GetDescendants()) do
  HookTextBox(descendant)
end
PlayerGui.DescendantAdded:Connect(HookTextBox)
Player.Chatted:Connect(Process)

print("[PeexProxy Growlock] Membuat tombol launcher (PP)...")

-- Change Item cache.assets: pasang lagi pilihan tersimpan, lalu perbarui tile world yang sedang tampil
task.spawn(function()
  local waited = 0
  while not GetItemDB() and waited < 60 do
    task.wait(1)
    waited += 1
  end
  if not GetItemDB() then
    return
  end
  local count, failed = cache.assets.ApplyAll()
  if count > 0 or failed > 0 then
    Notify(string.format("Asset: %d gambar item dipasang%s.", count,
      failed > 0 and (", " .. failed .. " gagal") or ""))
  end
  local started = os.clock()
  while os.clock() - started < 120 and not InWorld(FindWorld()) do
    task.wait(1)
  end
  if InWorld(FindWorld()) then
    task.wait(2)
    for id in pairs(cache.assets.applied) do
      pcall(cache.assets.RefreshId, id)
    end
  end
end)

BuildLauncher()
-- Launcher/GUI siap: baru sekarang flag sukses + versi dipasang.
genv.PeexProxyLoaded = true
genv.PeexProxyVersion = PP_VERSION
genv.PeexProxyLoadingAt = nil
print("[PeexProxy Growlock] Berhasil dimuat " .. PP_VERSION .. ". Ketik /gt atau tekan tombol PP di pinggir layar.")
if cfg.clickTp then
  clickConn = UserInputService.InputBegan:Connect(OnClick)
end

-- Pulihkan fitur yang terakhir aktif begitu sudah masuk world
task.spawn(function()
  local started = os.clock()
  while os.clock() - started < 120 and not InWorld(FindWorld()) do
    task.wait(1)
  end
  if not InWorld(FindWorld()) then
    return
  end
  task.wait(1.5)
  if cfg.gemOn then
    pcall(GemWatch.Start)
  end
  if cfg.betOn then
    pcall(Bet.Start)
  end
  if next(cfg.visual) ~= nil then
    pcall(Visual.Reapply)
  end
  RefreshAll()
end)

if FindInventory() or InWorld(FindWorld()) then
  Notify("PeexProxy | Growlock " .. PP_VERSION .. " aktif. Ketik " .. cfg.prefix .. "gt atau tekan tombol PP.")
else
  Notify("Aktif. Belum masuk world / inventory belum terbaca; ketik " .. cfg.prefix .. "gstatus untuk cek.")
end
