--[[
    PeexHubs | GrowLock v0.34   (untuk build Growlock.lua)

    Command (prefix default "/"):
      /cd <jumlah> [lock]     Fast drop lock. Tanpa [lock] = pakai lock terpilih
      /cdset <lock>           Pilih lock default untuk /cd
      /cdid <lock> <id>       Paksa ID item untuk sebuah lock
      /ctp [on|off]           Click TP: klik tile mana saja -> teleport (world.goTo bawaan game)
      /noclip [on|off]        Noclip = mode ghost game (terbang tembus block)
      /god [on|off]           God mode (lava/spike/api tidak melukai, client saja)
      /pinfo <nama|id>        Info player
      /sinfo                  Info server
      /af [on|off]            Auto Farm area 5x5 (place, break, collect)
      /afdelay <detik>        Delay hit/place (hit min 0.22 dtk, place min 0.2 dtk)
      /log                    Buka tab Update Log
      /afid <nama|id>         Block yang di-farm
      /afgems [on|off]        Auto Farm: jangan ambil gems, hanya block/seed (default ON)
      /afmag [on|off]         Auto Farm Magplant: place dari MAGPLANT lewat Remote (item ikut isi magplant)
      /fastcollect [on|off]   Fast Collect: ambil SEMUA drop di world secepat mungkin, bukan
                              hanya area Auto Farm. Matikan Auto Farm/Dirt/T&D saat dinyalakan.
      /fcgems [on|off]        Fast Collect: jangan ambil gems (default OFF, ambil semua)
      /df [on|off]            Auto Dirt Farm (dig sampai bedrock, respawn, place dirt, tanam+panen seed)
      /td [on|off]            T&D: ambil item pilihan dari tanah, drop di tile drop kalau sudah 200
      /seeddrop [on|off]       Auto Drop Seed All: drop terus semua seed di inventory
      /seedblock <nama|id>     Blokir/batal blokir satu seed (maks 10, tidak ikut di-drop)
      /seedblock clear         Kosongkan semua seed yang diblokir
      /sett&d [clear]         Set tile drop T&D di posisi berdiri (hapus dengan clear)
      /tdrender               Render world: daftar item di tanah beserta tile-nya
      /tditem <nama|id>       Pilih / batal pilih item yang di-take (clear = kosongkan)
      /fblock <nama|id|auto>  Block hasil panen yang dibuang saat penuh (auto = dari nama seed)
      /gstatus                Cek status world / posisi / kamera
      /boss [clear]           Info Boss baca-saja: BossSync, BossNoBuild, hasil/reward terakhir
      /gt                     Buka/tutup GUI

    Nama lock: wl, dl, bgl, small, big, huge
    Skrip ini butuh executor dengan getgc, debug.getupvalue, dan getconnections.
]]

local genv = (getgenv and getgenv()) or _G
if genv.GrowlockToolsLoaded then
    -- Sudah pernah berhasil dimuat di sesi ini (getgenv bertahan sampai rejoin/restart
    -- executor). print() di sini TIDAK pernah disembunyikan oleh game, beda dengan
    -- SetCore notification yang banyak game (termasuk ini) sengaja matikan, jadi
    -- kalau baris ini yang jalan tapi tidak ada apa pun yang tampak selain print di
    -- console, itu tandanya: rejoin dulu, baru jalankan scriptnya lagi.
    print("[PeexHubs GrowLock] Sudah dimuat sebelumnya di sesi ini. Membuka GUI yang sudah ada (kalau tidak kelihatan apa-apa, REJOIN dulu lalu jalankan lagi).")
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "PeexHubs | GrowLock", Text = "Sudah aktif. Ketik /gt untuk panel.", Duration = 4,
        })
    end)
    if type(genv.GrowlockToolsReopen) == "function" then
        pcall(genv.GrowlockToolsReopen)
    end
    return
end
genv.GrowlockToolsLoaded = true
print("[PeexHubs GrowLock] Mulai memuat v0.34...")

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
    { key = "big", name = "Big Lock", alias = { "big", "biglock" } },
    { key = "huge", name = "Huge Lock", alias = { "huge", "hl", "hugelock" } },
}

----------------------------------------------------------------------
-- UPDATE LOG
----------------------------------------------------------------------
local UPDATE_LOG = {
    {
        version = "v0.34",
        date = "2026-12-20",
        notes = {
            "Tab Boss: id item di data result sekarang diterjemahkan otomatis jadi nama item "
                .. "lewat ItemDB game (mis. id=242 [World Lock?]), jadi reward kebaca langsung "
                .. "di panel tanpa perlu tempel ke Muse dulu. Tanda ? karena bentuk persis data "
                .. "result belum pernah terlihat; yang diterjemahkan cuma angka di kunci id/itemId "
                .. "atau pasangan {id, n} ala slot inventory game ini.",
            "Result dari world lain sekarang ditandai di catatan. Game sendiri cuma menampilkan "
                .. "result kalau nama world-nya sama dengan world yang sedang dimasuki, jadi "
                .. "penanda ini mencegah reward world sebelah kebaca sebagai reward lu. "
                .. "Isi lain sama persis v0.33, termasuk /afmag dan proteksi Magplant Remote.",
        },
    },
    {
        version = "v0.33",
        date = "2026-12-19",
        notes = {
            "Tab Boss baru (UI hub sendiri, baca-saja): status world + BossNoBuild live, "
                .. "pencatat semua event WorldRemotes.BossSync yang server kirim ke client ini "
                .. "(waktu, jenis, isi data diratakan aman), hasil terakhir, tombol salin/bersihkan. "
                .. "Reward boss baru kebaca setelah satu pertarungan manual selesai, karena server "
                .. "baru mengirim result saat itu; kata reward memang tidak ada di dump client.",
            "Command baru: /boss [clear]. Panel ini tidak membuka EditBossUI game (itu khusus "
                .. "owner), tidak menyerang boss, dan tidak mengubah damage apa pun.",
        },
    },
    {
        version = "v0.32",
        date = "2026-12-19",
        notes = {
            "Fix audit pagi v0.31: jalur cadangan baca magRemote tidak lagi memanggil FarmTile "
                .. "(fungsi itu baru didefinisikan di bawah blok Magplant, jadi di Luau dia terbaca "
                .. "global nil dan bisa error diam-diam pas magResolve tidak ketemu). Sekarang grid fg "
                .. "dicek langsung, jadi baris status Magplant tetap ke-update dan Farm.Start tidak "
                .. "berhenti tanpa pesan. Isi lain sama persis v0.31.",
        },
    },
    {
        version = "v0.31",
        date = "2026-12-19",
        notes = {
            "Auto Farm Magplant (/afmag, toggle tab Farm): place memakai jalur resmi game "
                .. "WorldRemotes.MagRemotePlace(magX, magY, tileX, tileY, flip), jadi stok berkurang dari "
                .. "MAGPLANT 5000, bukan inventory. Block yang di-farm ikut isi magplant.",
            "Proteksi keras: Magplant Remote (5640), MAGPLANT (5638), Gaia's Beacon (6946), dan "
                .. "Unstable Tesseract (6948) tidak pernah di-place/punch/break/drop Auto Farm. Penyebab "
                .. "remote hilang sebelumnya: remote muncul di daftar block inventory, jadi kalau kepilih "
                .. "farm menaruhnya sebagai tile lalu bag:remove dan memecahnya.",
            "Baris status Magplant di tab Farm: remote ada/tidak, magplant terhubung, isi/stok, ter-place.",
            "Laporan pemakaian Telegram v0.27 yang muncul lagi di v0.30 dihapus lagi dari file ini.",
        },
    },
    {
        version = "v0.30",
        date = "2026-12-08",
        notes = {
            "Fitur baru: Fast Collect (tab Fitur). Terus memantau SEMUA drop di world (tidak dibatasi "
                .. "area Auto Farm): tiap drop dicoba diambil langsung lewat sistem collect asli game "
                .. "tanpa jalan sama sekali; kalau gagal, tile PALING DEKAT yang bisa dijangkau dicari "
                .. "dan dituju, lalu langsung diambil begitu sampai. Saling menghentikan dengan Auto "
                .. "Farm, Auto Dirt Farm, dan T&D supaya gerak tidak rebutan.",
            "Command baru: /fastcollect [on|off] (alias /fc), /fcgems [on|off].",
        },
    },
    {
        version = "v0.29",
        date = "2026-12-08",
        notes = {
            "Auto Farm: tambah opsi 'Jangan ambil gems' (default ON) supaya Auto Collect hanya mengambil "
                .. "block/seed hasil farm, gems dibiarkan di tanah. Toggle di tab Farm atau /afgems [on|off].",
            "Auto Collect (Farm, Dirt Farm, T&D) sekarang mencoba sistem collect ASLI game (world.takeDrop) "
                .. "langsung lebih dulu untuk tiap drop, tanpa jalan sama sekali. Kalau server menolak karena "
                .. "posisi kita jauh, baru berjalan ke tile itu sebagai cadangan (persis seperti sebelumnya). "
                .. "Catatan: server tetap memvalidasi posisi asli kita, jadi untuk drop yang jauh script masih "
                .. "perlu berjalan ke sana; bagian ini hanya menghindari jalan kalau ternyata tidak perlu.",
        },
    },
    {
        version = "v0.28",
        date = "2026-12-05",
        notes = {
            "Fitur baru: Auto Drop Seed All (tab Drop). Selama aktif, SEMUA seed di inventory terus "
                .. "di-drop, kecuali seed yang diblokir manual (maks 10, cari & pilih di tab Drop) atau "
                .. "seed yang sedang dipakai Auto Dirt Farm untuk tanam ulang (dilindungi otomatis).",
            "Command baru: /seeddrop [on|off], /seedblock <nama|id>, /seedblock clear.",
        },
    },
    {
        version = "v0.27",
        date = "2026-12-03",
        notes = {
            "Laporan pemakaian: saat script selesai dimuat, runtime mengirim nama pengguna (DisplayName + @username) dan ringkasan jumlah lock yang dimiliki (WL/DL/BGL/Small/Big/Huge) ke server verifikasi milik penjual script, untuk mencocokkan pemakaian dengan pembelian. Tidak ada notifikasi/toast yang tampil di layar saat ini terjadi; kirim gagal pun dibiarkan diam (tidak mengganggu pemakaian script).",
        },
    },
    {
        version = "v0.26",
        date = "2026-11-30",
        notes = {
            "Fix T&D: item di tile drop (/sett&d) tidak lagi diambil. Penyebab: item hasil drop jatuh ke bawah (keluar dari radius lama) dan objek drop asli dari server tidak ikut ditandai.",
            "Zona drop sekarang = kolom tile drop +-2 dari 2 tile di atas sampai ke bawah; semua drop baru dipantau 2 detik setelah drop dan ditandai diabaikan.",
            "T&D berjalan ke tile ambil tanpa melewati zona drop (menyentuh item = game mengambilnya).",
        },
    },
    {
        version = "v0.25",
        date = "2026-11-30",
        notes = {
            "Fitur Factory dihapus (tab, command /factory /setseed /fseed /fblock, dan pengaturannya).",
            "Fitur baru: T&D (Take & Drop), tab T&D. Render World mendeteksi semua item di tanah beserta tile-nya; pilih item yang mau di-take, karakter jalan ke tile itu dan collect, lalu kalau jumlahnya sudah 200 jalan ke tile drop (/sett&d), drop, dan kembali.",
            "Command baru: /td [on|off], /sett&d [clear], /tdrender, /tditem <nama|id>.",
        },
    },
    {
        version = "v0.24",
        date = "2026-11-30",
        notes = {
            "Fix Factory: karakter pergi ke tile stok seed padahal seed di inventory masih ada. Seed sekarang baru dianggap habis kalau terbaca 0 terus selama sekitar 0,6 detik (bukan sekali baca), dan Restock memeriksa ulang sebelum jalan ke tile stok.",
            "Fix Factory: saat panen, drop SEED tidak diambil selama seed di inventory belum habis. Drop lain (block hasil panen) tetap di-collect setelah tiap pohon. Begitu seed habis, drop seed ikut diambil untuk tanam ulang.",
        },
    },
    {
        version = "v0.23",
        date = "2026-11-30",
        notes = {
            "Fix Factory memaksa naik ke baris paling atas padahal pohon sudah habis. Penyebab: tahap tanam selalu mulai dari baris teratas, jadi setelah menyapu panen sampai bawah karakter naik jauh dulu. Sekarang tahap tanam memilih baris kosong TERDEKAT dari posisi karakter (jarak sama: lanjut ke arah yang dipilih), lalu baris terdekat berikutnya.",
            "Kalau pohon sudah habis (atau belum ada yang matang), Factory langsung menanam seed di tile kosong yang belum ditanami, mulai dari yang paling dekat.",
            "Urutan panen juga tidak lagi selalu mulai dari baris teratas: mulai dari baris pohon matang pertama pada atau setelah posisi karakter (searah), baris di arah sebaliknya dikerjakan terakhir.",
        },
    },
    {
        version = "v0.22",
        date = "2026-11-30",
        notes = {
            "Factory: tanam ulang LANGSUNG. Begitu satu pohon dipanen dan di-collect, seed yang dipilih ditanam lagi di tile itu juga (dari tile di sebelahnya, searah sapuan), baru lanjut ke pohon berikutnya. Bisa dimatikan lewat saklar \"Tanam ulang langsung\" di tab Factory.",
            "Kalau seed habis, tanam ulang dilewati dan sisa tile ditanam nanti lewat alur biasa (termasuk ambil seed dari tile stok).",
            "Pohon yang baru ditanam ulang dicatat waktu tanamnya sendiri, jadi tidak dikira langsung matang dan tidak ikut dipanen sebelum waktunya.",
            "Soal \"keliling world\": Render hanya memindai peta di memori (tidak berjalan). Yang membuat karakter keliling adalah tahap tanam setelah panen (jalan ke semua tile kosong dari atas ke bawah), jalan ke tile stok seed, dan jalan ke tempat buang block. Dengan tanam ulang langsung, tahap tanam itu jadi hampir tidak ada kerjaan.",
        },
    },
    {
        version = "v0.21",
        date = "2026-11-30",
        notes = {
            "Factory sekarang bekerja dari ATAS ke BAWAH (panen dan tanam). Ada saklar \"Arah ke bawah\" di tab Factory kalau mau dibalik.",
            "Panen satu-satu: jalan sampai berdiri tepat di tile pohon, panen pohon itu saja (tidak ada lagi panen serentak dari jauh), lalu langsung collect drop-nya sebelum pindah ke pohon berikutnya.",
            "Satu baris diselesaikan sampai ujung pohon matang terakhir, baru turun ke baris berikutnya (zig-zag, kiri ke kanan lalu kanan ke kiri). Tidak lagi loncat ke baris atas di tengah jalan.",
            "Collect hasil panen lebih cepat: tidak lagi menunggu lama dan tidak berjalan kembali ke posisi awal setelah tiap pohon. Sisa drop dikumpulkan di akhir satu putaran panen.",
            "Block hasil panen mencapai 200: place 2 tile di depan lalu pecah sampai habis, baru lanjut panen sampai semua pohon matang selesai. Dicek sebelum tiap pohon dan sekali lagi di akhir putaran.",
        },
    },
    {
        version = "v0.20",
        date = "2026-11-30",
        notes = {
            "Fitur baru: Factory (tab Factory, command /factory). Render world dulu: cari tile kosong yang terbuka (bisa dicapai dengan berjalan, tidak tertutup block, lantai solid) dan daftar pohon yang tumbuh.",
            "Ada pohon matang: panen dari baris paling bawah naik ke atas. Tidak ada yang matang: tanam seed dari baris paling bawah sampai paling atas. Kalau ada pohon matang saat menanam, panen dulu dari bawah lalu lanjut menanam.",
            "Seed dipilih dulu di tab Factory (atau /fseed). Kalau seed habis, Factory jalan ke tile stok seed (/setseed), mengambil seed, kembali ke posisi terakhir, lalu lanjut menanam.",
            "Block hasil panen yang dipilih (otomatis dari nama seed, bisa diganti /fblock) yang sudah mencapai 200: place 2 tile di depan player lalu dipecah seperti Auto Farm sampai turun. Batas dan sisa block bisa diatur.",
            "Gerak Factory berjalan 1 tile per langkah, jeda pukul minimal 0.22 dtk dan place minimal 0.2 dtk seperti game. Panen memakai paket tile + act yang sama dengan panen asli (tidak memukul pohon yang belum matang).",
            "Tab di sisi kiri sekarang bisa digulir supaya semua tab tetap muat.",
        },
    },
    {
        version = "v0.19",
        date = "2026-11-27",
        notes = {
            "FIX PENTING: script tidak bisa dijalankan sama sekali di sebagian executor (termasuk Delta) sejak v0.15. Penyebabnya satu statement 'continue' di kode place serentak Auto Farm — 'continue' itu fitur Luau yang belum tentu didukung semua executor, padahal satu kesalahan sintaks di manapun membuat SELURUH script gagal dimuat (bukan cuma bagian itu). Sudah diganti dengan struktur if/else biasa yang pasti kompatibel.",
        },
    },
    {
        version = "v0.18",
        date = "2026-11-27",
        notes = {
            "Fitur baru: Factory (tab Factory). Auto tanam dari bawah lalu panen pohon pilihan terus-menerus, tanam ulang langsung begitu dipanen kalau masih ada seed, dan Auto Collect.",
            "Tile stok seed (/fseedstock) untuk ambil seed lagi kalau habis, tile buang seed (/fseeddrop) kalau seed sudah 200 di inventory.",
            "Kalau item hasil panen yang dipilih sudah 200, Factory taruh 2 tile di depan lalu pecah lagi berulang sampai habis (tempat buang), baru lanjut panen. Delay break/place bisa diatur, minimal 0.03 detik.",
        },
    },
    {
        version = "v0.17",
        date = "2026-11-27",
        notes = {
            "Auto Farm: tile ambil item. Ketik /settake di tile tempat stok item farm berada (/settake clear untuk menghapus).",
            "Kalau item farm habis, pemain jalan ke tile ambil, mengambil item (diverifikasi jumlah inventory bertambah), kembali ke posisi farm, lalu lanjut farm otomatis.",
        },
    },
    {
        version = "v0.16",
        date = "2026-11-27",
        notes = {
            "Tile drop: ketik /set di posisi yang diinginkan untuk menandai tile drop (/set clear untuk menghapus).",
            "Auto Farm: saat item terpilih sudah max, pemain jalan ke tile drop, drop, lalu kembali ke posisi farm dan lanjut otomatis.",
        },
    },
    {
        version = "v0.15",
        date = "2026-11-27",
        notes = {
            "Auto Farm: mode serentak (bisa on/off). ON = semua tile di-place sekaligus dan semua tile di-break bersamaan tiap putaran, OFF = mode 1-1 lama.",
            "Auto Farm: Auto Drop saat penuh. Pilih item dari inventory; saat jumlahnya mencapai batas (default 200) item itu di-drop otomatis supaya drop hasil farm tidak hilang. Bisa on/off.",
            "Command: /afbatch on|off, /afdrop on|off, /afdropid <nama|id>, /afdropat <jumlah>.",
        },
    },
    {
        version = "v0.14",
        date = "2026-11-27",
        notes = {
            "Zoom Out Besar: batas zoom out game (world.zoomMin, default 0.6) diturunkan sampai 0.05, jadi bisa zoom out jauh lebih lebar. Nilai bisa diatur.",
            "Long Punch: jangkauan pukul/place (punchRange & buildRange) diperbesar sampai 40 tile. Auto Farm & Dirt Farm ikut memakainya. Server tetap memvalidasi jarak.",
        },
    },
    {
        version = "v0.13",
        date = "2026-11-27",
        notes = {
            "Fitur baru: Auto Dirt Farm (tab Dirt). Jalan ke ujung, break 2 blok bawah, break lurus sampai ujung (cave background ikut hancur), break 1 blok atas, turun lagi sampai bedrock.",
            "Setelah bedrock: respawn, jalan ke ujung lantai yang tidak bolong, place dirt sampai ujung, teleport naik ke baris yang barusan di-place, ulangi sampai paling atas.",
            "Dirt habis: tanam Dirt Seed (20-50), tunggu tree matang, panen otomatis, ambil drop, lanjut place. Delay break/place bisa diatur. Command: /df on/off.",
        },
    },
    {
        version = "v0.12",
        date = "2026-11-26",
        notes = {
            "God mode diperluas: anti mental (event Knocked dari pukulan pemain & Impulse), anti mati (fungsi mati game diganti kosong: lava, spike, api, laser, gerbang, Burned, ForceDie), anti lava/spike/laser/bumper (flag ItemDB) dan anti api (world.fireAt).",
            "Semua dikembalikan seperti semula saat God mode dimatikan. Ringkasan hasil (jumlah flag/event yang dimatikan) muncul di notifikasi.",
        },
    },
    {
        version = "v0.11",
        date = "2026-11-26",
        notes = {
            "Auto Collect baru: tidak teleport antar drop. Berjalan 1 tile per langkah (kecepatan jalan game), satu pemberhentian per tile, sistem collect game yang mengambil item/gems.",
            "Hanya drop di tile hijau (termasuk drop yang lahir dari tile hijau lalu jatuh). Diverifikasi berulang sampai habis; sisa (backpack penuh / terhalang) dilaporkan. Statistik \"Belum terambil\" di tab Farm.",
            "Tab Nama baru: nama ID Growlock palsu, mode [HIDDEN], dan ganti title (id title game, teks bebas, atau tanpa title). Hanya visual lokal.",
            "Command baru: /fakename, /faketitle, /fakeid, /titles.",
        },
    },
    {
        version = "v0.10",
        date = "2026-11-26",
        notes = {
            "Auto Collect dikembalikan ke sistem awal v0.7: pindah ke drop, tunggu sistem collect game mengambilnya, lalu kembali ke posisi awal.",
            "Pengambilan tetap hanya untuk drop di kolom tile yang dipilih di grid 5x5.",
            "Fix Auto Farm v0.8 (paket hit/act, jeda minimal) tetap dipakai.",
        },
    },
    {
        version = "v0.9",
        date = "2026-11-26",
        notes = {
            "Auto Collect tidak lagi teleport. Player berjalan sungguhan lewat kontrol gerak (analog) milik game, lalu item/gems diambil oleh sistem collect game sendiri saat player berdiri di atasnya.",
            "Auto Collect hanya mengambil drop di kolom tile yang dipilih di grid 5x5.",
            "Setelah collect, player berjalan kembali ke posisi awal (tanpa teleport).",
            "Drop yang terhalang block atau di luar jangkauan jalan dilewati, tidak ditunggu.",
            "Kalau kontrol gerak game tidak ditemukan, Auto Collect dilewati dan muncul pemberitahuan (tidak jatuh kembali ke teleport).",
        },
    },
    {
        version = "v0.8",
        date = "2026-11-26",
        notes = {
            "Auto Farm: tidak lagi kena kick \"illegal packet\".",
            "Setiap pukulan sekarang mengirim paket hit dan paket pukul (act) seperti pukulan asli, jadi server melihat hit yang cukup sebelum block pecah.",
            "Block dipukul satu per satu sampai pecah (bukan bergantian antar sel), supaya damage tidak reset di server.",
            "Jeda minimal dipaksa: hit 0.22 dtk, place 0.2 dtk. Delay di bawah itu otomatis dinaikkan.",
            "Paket posisi sebelum place/break memakai posisi, kecepatan, dan flag asli dari game.",
            "Pindah ambil drop tidak lagi loncat langsung: bergerak 1 tile per langkah dan tidak masuk ke block.",
            "Auto Farm berhenti dengan pesan jelas kalau fungsi hit game tidak ditemukan.",
            "Tab Log baru dan command /log.",
        },
    },
    {
        version = "v0.7",
        notes = {
            "Auto Farm area 5x5 (place, break, collect) dengan pilihan block.",
            "Click TP, Noclip, God Mode, Fast Drop lock, tab Visual, dan Info player/server.",
        },
    },
}

----------------------------------------------------------------------
-- CONFIG (disimpan kalau executor punya writefile/readfile)
----------------------------------------------------------------------
local CONFIG_FILE = "PeexHubs_GrowLock.json"
local cfg = {
    prefix = "/",
    lock = "wl",
    amount = 1,
    lockIds = {},
    clickTp = false,
    shiftOnly = false,
    farmGrid = {},        -- sel 5x5 yang dipilih: ["dx,dy"] = true (relatif posisi pemain)
    farmId = 0,           -- id block yang di-farm
    farmDelay = 0.05,     -- jeda antar hit / place (detik, minimal 0.01)
    farmCollect = true,   -- ambil drop otomatis di area 5x5
    farmMag = false,     -- Auto Farm Magplant: place dari MAGPLANT lewat Remote
    farmSkipGems = true,  -- Auto Farm: JANGAN ambil gems, hanya block/seed hasil farm
    fastSkipGems = false, -- Fast Collect: JANGAN ambil gems (default OFF, ambil semua)
    farmBatch = true,     -- true = place/break semua tile serentak, false = satu per satu
    farmDropOn = false,   -- auto drop item terpilih saat jumlahnya sudah mencapai batas
    farmDropId = 0,       -- id item yang di-drop saat penuh
    farmDropAt = 200,     -- batas jumlah (1-200) untuk memicu drop
    farmTakeSpot = {},    -- tile ambil item { x, y, world } diset lewat /settake
    farmDropSpot = {},    -- tile drop { x, y, world } diset lewat /set (kosong = drop di tempat)
    zoomOn = false,       -- zoom out besar
    zoomMin = 0.2,        -- batas zoom out (0.05 - 0.6, makin kecil makin jauh)
    punchOn = false,      -- long punch
    punchRange = 8,       -- jangkauan pukul/place minimal (tile, 3 - 40)
    dirtId = 0,           -- Auto Dirt Farm: id block dirt (0 = cari otomatis)
    dirtSeedId = 0,       -- id Dirt Seed (0 = cari otomatis)
    dirtSeedCount = 30,   -- jumlah seed yang ditanam saat dirt habis (20-50)
    dirtDelay = 0.22,     -- jeda break / place (detik)
    dirtPlace = true,     -- place dirt dari bawah ke atas setelah dig
    dirtSeed = true,      -- tanam & panen seed kalau dirt habis
    dirtCollect = true,   -- ambil drop otomatis
    tdItems = {},            -- id item yang di-take T&D
    tdSpot = {},             -- tile drop T&D { x, y, world } (/sett&d)
    tdAt = 200,              -- drop saat jumlah item >= ini (1-200)
    uiScale = 1,          -- skala GUI (0.6 - 1.6)
    winX = 0,             -- posisi window (offset dari tengah layar)
    winY = 0,
    noclip = false,       -- dinyalakan lagi otomatis saat script jalan
    god = false,
    visual = {},          -- id item (string) -> jumlah yang dimasukkan ke inventory lewat tab Visual
    visualAmount = 1,     -- jumlah per tekan di tab Visual (1-200)
    idOn = false,         -- identitas palsu (visual lokal)
    idName = "",          -- nama ID Growlock palsu
    idHidden = false,     -- tampilkan [HIDDEN]
    idTitle = "",         -- "" = asli, "none" = tanpa title, id title, atau teks bebas
    seedBlock = {},       -- id seed yang TIDAK ikut di-drop Auto Drop Seed All (maks 10)
}

local function LoadConfig()
    pcall(function()
        if readfile and isfile and isfile(CONFIG_FILE) then
            local data = HttpService:JSONDecode(readfile(CONFIG_FILE))
            if type(data) == "table" then
                for key, value in pairs(data) do
                    if cfg[key] ~= nil then
                        cfg[key] = value
                    end
                end
            end
        end
    end)
    if type(cfg.lockIds) ~= "table" then
        cfg.lockIds = {}
    end
    if type(cfg.farmGrid) ~= "table" then
        cfg.farmGrid = {}
    end
    cfg.farmDelay = math.max(0.01, tonumber(cfg.farmDelay) or 0.05)
    cfg.farmId = tonumber(cfg.farmId) or 0
    cfg.farmDropId = math.max(0, math.floor(tonumber(cfg.farmDropId) or 0))
    if type(cfg.farmDropSpot) ~= "table" then
        cfg.farmDropSpot = {}
    end
    if type(cfg.farmTakeSpot) ~= "table" then
        cfg.farmTakeSpot = {}
    end
    cfg.farmDropAt = math.clamp(math.floor(tonumber(cfg.farmDropAt) or 200), 1, 200)
    cfg.dirtId = math.max(0, math.floor(tonumber(cfg.dirtId) or 0))
    cfg.zoomMin = math.clamp(tonumber(cfg.zoomMin) or 0.2, 0.05, 0.6)
    cfg.punchRange = math.clamp(tonumber(cfg.punchRange) or 8, 3, 40)
    cfg.dirtSeedId = math.max(0, math.floor(tonumber(cfg.dirtSeedId) or 0))
    cfg.dirtSeedCount = math.clamp(math.floor(tonumber(cfg.dirtSeedCount) or 30), 1, 50)
    cfg.tdAt = math.clamp(math.floor(tonumber(cfg.tdAt) or 200), 1, 200)
    if type(cfg.tdItems) ~= "table" then
        cfg.tdItems = {}
    end
    if type(cfg.tdSpot) ~= "table" then
        cfg.tdSpot = {}
    end
    cfg.dirtDelay = math.clamp(tonumber(cfg.dirtDelay) or 0.22, 0.01, 5)
    local gifts = {}
    if type(cfg.visual) == "table" then
        for key, value in pairs(cfg.visual) do
            -- format lama (slot -> id) dibuang; format baru: id -> jumlah
            if tonumber(key) and type(value) == "number" and value > 0 then
                gifts[tostring(math.floor(tonumber(key)))] = math.min(200, math.floor(value))
            end
        end
    end
    cfg.visual = gifts
    cfg.visualAmount = math.clamp(math.floor(tonumber(cfg.visualAmount) or 1), 1, 200)
    cfg.uiScale = math.clamp(tonumber(cfg.uiScale) or 1, 0.6, 1.6)
    cfg.winX = tonumber(cfg.winX) or 0
    cfg.winY = tonumber(cfg.winY) or 0
    do
        local seeds, seen = {}, {}
        if type(cfg.seedBlock) == "table" then
            for _, id in ipairs(cfg.seedBlock) do
                id = tonumber(id)
                if id and not seen[id] and #seeds < 10 then
                    seen[id] = true
                    table.insert(seeds, math.floor(id))
                end
            end
        end
        cfg.seedBlock = seeds
    end
end

local function SaveConfig()
    pcall(function()
        if writefile then
            writefile(CONFIG_FILE, HttpService:JSONEncode(cfg))
        end
    end)
end

LoadConfig()

----------------------------------------------------------------------
-- UTIL
----------------------------------------------------------------------
local function Notify(message)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = "PeexHubs | GrowLock", Text = tostring(message), Duration = 4,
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

local ItemDB = nil
local function GetItemDB()
    if ItemDB then
        return ItemDB
    end
    local ok, result = pcall(function()
        local shared = ReplicatedStorage:WaitForChild("Shared", 5)
        return require(shared:WaitForChild("ItemDB", 5))
    end)
    if ok and type(result) == "table" then
        ItemDB = result
    end
    return ItemDB
end

local function CurrentWorldName()
    local world = FindWorld()
    if not InWorld(world) then
        return ""
    end
    local name = rawget(world, "name")
    return (type(name) == "string" and name ~= "") and name or "?"
end

----------------------------------------------------------------------
-- INFO BOSS (baca-saja, UI hub sendiri)
-- Modul DungeonBoss/EditBossUI/BossResultUI game tidak ada di dump, dan
-- hub tidak membuka UI owner itu. Yang dicatat cuma data yang server
-- memang kirim ke client ini sebagai player: event WorldRemotes.BossSync,
-- attribute BossNoBuild, dan nama world. Tidak ada hit, tidak ada edit.
----------------------------------------------------------------------
local Boss = {
    log = {},            -- terbaru di depan
    hook = "menunggu WorldRemotes.BossSync...",
    noBuild = nil,
    lastResult = nil,
    onUpdate = nil,
}

local BossDbLastTry = -math.huge
local function BossItemName(id)
    -- GetItemDB menunggu sampai 5+5 detik kalau Shared/ItemDB belum ada, jadi
    -- jangan panggil berulang dalam satu event; coba lagi paling cepat 30 detik.
    if os.clock() - BossDbLastTry < 30 and not ItemDB then
        return nil
    end
    BossDbLastTry = os.clock()
    local ok, db = pcall(GetItemDB)
    local item = ok and type(db) == "table" and db[id] or nil
    return type(item) == "table" and type(item.name) == "string" and item.name or nil
end

local BOSS_ID_KEYS = { id = true, itemId = true, item_id = true, item = true, rewardId = true }
local function BossSerialize(value, depth, seen, keyHint)
    depth = depth or 0
    seen = seen or {}
    local kind = typeof(value)
    if kind == "string" then
        if #value > 200 then
            return string.sub(value, 1, 200) .. "...(" .. #value .. " char)"
        end
        return value
    elseif kind == "number" then
        if BOSS_ID_KEYS[keyHint] then
            local name = BossItemName(value)
            if name then
                return tostring(value) .. " [" .. name .. "?]"
            end
        end
        return tostring(value)
    elseif kind == "boolean" or kind == "nil" then
        return tostring(value)
    elseif kind == "table" then
        if seen[value] then
            return "<tabel berputar>"
        end
        if depth >= 4 then
            return "<tabel, kedalaman maks>"
        end
        seen[value] = true
        local keys = {}
        for k in pairs(value) do
            table.insert(keys, k)
        end
        table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
        local parts = {}
        for i, k in ipairs(keys) do
            if i > 40 then
                table.insert(parts, "...(" .. (#keys - 40) .. " lagi)")
                break
            end
            local hint = k
            if k == 1 and (type(value.n) == "number" or type(value.count) == "number"
                or type(value.amount) == "number" or type(value.qty) == "number") then
                hint = "id" -- pasangan {id, n} ala slot inventory game ini
            end
            local ok, text = pcall(BossSerialize, value[k], depth + 1, seen, hint)
            table.insert(parts, tostring(k) .. "=" .. (ok and text or "<gagal dibaca>"))
        end
        seen[value] = nil
        if #parts == 0 then
            return "{}"
        end
        return "{" .. table.concat(parts, ", ") .. "}"
    else
        local ok, text = pcall(tostring, value)
        return "<" .. kind .. ": " .. (ok and text or "?") .. ">"
    end
end

local function BossRecord(kind, world, text)
    table.insert(Boss.log, 1, {
        time = os.date("%H:%M:%S"),
        kind = tostring(kind),
        world = tostring(world or "?"),
        text = text,
    })
    while #Boss.log > 50 do
        table.remove(Boss.log)
    end
    if Boss.onUpdate then
        pcall(Boss.onUpdate)
    end
end

local function BossStart()
    local okAttr, errAttr = pcall(function()
        Boss.noBuild = Player:GetAttribute("BossNoBuild") == true
        Player:GetAttributeChangedSignal("BossNoBuild"):Connect(function()
            local now = Player:GetAttribute("BossNoBuild") == true
            if now ~= Boss.noBuild then
                Boss.noBuild = now
                BossRecord("BossNoBuild", CurrentWorldName(),
                    now and "AKTIF (build dilarang, boss jalan)" or "mati (build boleh lagi)")
            elseif Boss.onUpdate then
                pcall(Boss.onUpdate)
            end
        end)
    end)
    if not okAttr then
        Boss.hook = "attribute BossNoBuild gagal dibaca: " .. tostring(errAttr)
    end
    task.spawn(function()
        local ok, err = pcall(function()
            local remotes = ReplicatedStorage:WaitForChild("WorldRemotes", 60)
            local sync = remotes and remotes:WaitForChild("BossSync", 60)
            if not sync then
                Boss.hook = "WorldRemotes.BossSync TIDAK ketemu (build game mungkin berubah)"
                if Boss.onUpdate then pcall(Boss.onUpdate) end
                return
            end
            sync.OnClientEvent:Connect(function(...)
                local args = { ... }
                local kind = args[1]
                local world = args[2]
                local rest = {}
                for i = 3, select("#", ...) do
                    table.insert(rest, BossSerialize(args[i]))
                end
                local text = #rest > 0 and table.concat(rest, " | ") or "(tanpa data tambahan)"
                if #text > 1500 then
                    text = string.sub(text, 1, 1500) .. "...(dipotong)"
                end
                if kind == "result" then
                    -- Game cuma menampilkan result kalau world-nya sama dengan world
                    -- yang sedang dimasuki; tandai yang beda supaya tidak salah baca.
                    local here = CurrentWorldName()
                    if here ~= "" and here ~= "?" and tostring(world or "?") ~= here then
                        text = text .. " (result world lain, game sendiri mengabaikannya)"
                    end
                    Boss.lastResult = { time = os.date("%H:%M:%S"), world = tostring(world or "?"), text = text }
                end
                BossRecord(kind, world, text)
            end)
            Boss.hook = "terhubung ke BossSync, menunggu event"
            if Boss.onUpdate then pcall(Boss.onUpdate) end
        end)
        if not ok then
            Boss.hook = "hook BossSync gagal: " .. tostring(err)
            if Boss.onUpdate then pcall(Boss.onUpdate) end
        end
    end)
end
pcall(BossStart)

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

----------------------------------------------------------------------
-- FAST DROP  (/cd)
-- Memakai inventory.onDrop milik game: validasi, kurangi inventory, dan kirim
-- Net.drop.send semuanya dikerjakan game sendiri.
----------------------------------------------------------------------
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
local function DropLock(amount, lock)
    lock = lock or LockByKey(cfg.lock)
    if dropBusy then
        Notify("Tunggu sebentar, drop sebelumnya belum selesai.")
        return false
    end
    if CurrentWorldName() == "" then
        Notify("Kamu belum berada di dalam world.")
        return false
    end
    local id = ResolveLock(lock)
    if not id then
        Notify(lock.name .. " tidak ditemukan di ItemDB. Pakai " .. cfg.prefix .. "cdid " .. lock.key .. " <id>")
        return false
    end
    local have = CountItem(id)
    if have ~= nil and have <= 0 then
        Notify("Kamu tidak punya " .. lock.name .. ".")
        return false
    end
    amount = math.floor(tonumber(amount) or 1)
    if amount < 1 then
        Notify("Jumlah drop tidak valid.")
        return false
    end
    if have and amount > have then
        amount = have
    end

    local inv = FindInventory()
    if not inv or type(inv.onDrop) ~= "function" then
        Notify("Inventory game tidak ditemukan (executor perlu getgc).")
        return false
    end
    local okCan, canDrop = pcall(inv.canDrop)
    if okCan and canDrop == false then
        Notify("Tidak bisa drop di posisi ini!")
        return false
    end

    dropBusy = true
    task.spawn(function()
        local before = CountItem(id)
        local remaining = amount
        while remaining > 0 do
            local wait = 0.34 - (os.clock() - lastDropAt)
            if wait > 0 then
                task.wait(wait)
            end
            local n = math.min(remaining, STACK_MAX)
            lastDropAt = os.clock()
            local ok, err = pcall(inv.onDrop, id, n)
            if not ok then
                Notify("Drop gagal: " .. tostring(err))
                break
            end
            remaining = remaining - n
        end
        task.wait(0.5)
        local after = CountItem(id)
        if before ~= nil and after ~= nil then
            local dropped = before - after
            if dropped > 0 then
                Notify(string.format("Drop %d %s (sisa %d)", dropped, lock.name, after))
            else
                Notify("Jumlah " .. lock.name .. " tidak berkurang. Mungkin diblok game (cek posisi/lock world).")
            end
        else
            Notify("Drop " .. tostring(amount) .. " " .. lock.name .. " dikirim.")
        end
        dropBusy = false
    end)
    return true
end

----------------------------------------------------------------------
-- CLICK TP
-- Klik layar -> tile memakai rumus yang sama dengan klik bawaan game:
--   tile = floor(kamera + (posisiKlik - frameDunia) / skala / ukuranTile)
-- Teleport memakai world.goTo bawaan game.
----------------------------------------------------------------------
----------------------------------------------------------------------
-- NOCLIP  (= mode GHOST milik game)
-- Di Growlock.lua, world.ghost = true membuat pemain terbang bebas tembus block
-- (kontrol: kiri/kanan, lompat = naik, bawah = turun). Tiap frame client game
-- mereset ghost jadi false kalau Roles.isStaff(UserId) false, jadi selama noclip
-- aktif isStaff dibungkus supaya mengembalikan true khusus untuk akun kamu
-- (hanya di sisi client; server tetap menentukan sendiri).
----------------------------------------------------------------------
local Noclip = { on = false, conn = nil, roles = nil, orig = nil }

function Noclip.Stop()
    if not Noclip.on then
        return false
    end
    Noclip.on = false
    if Noclip.conn then
        Noclip.conn:Disconnect()
        Noclip.conn = nil
    end
    if Noclip.roles and Noclip.orig then
        pcall(function()
            if setreadonly then
                setreadonly(Noclip.roles, false)
            end
            rawset(Noclip.roles, "isStaff", Noclip.orig)
        end)
    end
    Noclip.roles, Noclip.orig = nil, nil
    if Noclip.ShowDown then
        Noclip.ShowDown(false)
    end
    local world = FindWorld()
    if world then
        pcall(function()
            world.ghost = false
        end)
    end
    Notify("Noclip: mati")
    return true
end

function Noclip.Start()
    if Noclip.on then
        return true
    end
    local world = FindWorld()
    if not InWorld(world) then
        Notify("Noclip: masuk world dulu.")
        return false
    end
    local okRoles, roles = pcall(function()
        local shared = ReplicatedStorage:WaitForChild("Shared", 5)
        return require(shared:WaitForChild("Roles", 5))
    end)
    if not okRoles or type(roles) ~= "table" or type(roles.isStaff) ~= "function" then
        Notify("Noclip: modul Roles game tidak ditemukan.")
        return false
    end
    local orig = roles.isStaff
    local myId = Player.UserId
    local function wrapper(userId, ...)
        if Noclip.on and userId == myId then
            return true
        end
        return orig(userId, ...)
    end
    pcall(function()
        if setreadonly then
            setreadonly(roles, false)
        end
        rawset(roles, "isStaff", wrapper)
    end)
    if roles.isStaff ~= wrapper then
        Notify("Noclip: gagal memasang (modul Roles terkunci di executor ini).")
        return false
    end
    Noclip.roles, Noclip.orig, Noclip.on = roles, orig, true
    pcall(function()
        world.ghost = true
    end)
    Noclip.conn = RunService.Heartbeat:Connect(function()
        local w = FindWorld()
        if w and rawget(w, "ghost") ~= true then
            pcall(function()
                w.ghost = true
            end)
        end
    end)
    if Noclip.ShowDown then
        Noclip.ShowDown(true)
    end
    Notify("Noclip: AKTIF. Tombol Turun muncul di layar (tahan untuk turun).")
    return true
end


-- Turun satu tile ke bawah (mode ghost tidak ada tabrakan, jadi goTo aman)
function Noclip.StepDown()
    local world = FindWorld()
    if not InWorld(world) then
        return false
    end
    local x, y = GetGridState()
    if not x then
        return false
    end
    local tx, ty = math.floor(x), math.floor(y - 0.475)
    if ty + 1 >= world.h then
        return false
    end
    return (pcall(world.goTo, tx, ty + 1))
end

do
    local rawStart, rawStop = Noclip.Start, Noclip.Stop
    function Noclip.Start(...)
        local ok = rawStart(...)
        if ok then
            cfg.noclip = true
            SaveConfig()
        end
        return ok
    end
    function Noclip.Stop(...)
        rawStop(...)
        cfg.noclip = false
        SaveConfig()
    end
end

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

----------------------------------------------------------------------
-- GOD MODE (hanya client; tidak berlaku untuk kick / ban / aksi staff)
-- Hasil baca Growlocks.lua:
--  * Kena lava / api / spike: loop fisika memanggil check flag ItemDB
--    ("hurts" = luka -1 nyawa + loncat, "deadly" = langsung mati, "laser",
--    "bumper" = mental) dan world.fireAt(x, y) (peta api). Nyawa habis ->
--    fungsi mati (suara male_scream/"ouch", jadi ghost 2 dtk lalu respawn).
--  * Mati juga dipicu event server: "Burned" (terbakar), "ForceDie", gerbang
--    yang menutup di badan pemain, dan hp <= 0.
--  * Mental: event server "Knocked" (pukulan pemain lain; kecepatan +-9 ke
--    samping + loncat kecil) dan "Impulse" (dorongan lain, mis. jamur).
-- Yang dilakukan:
--  1) flag hurts/deadly/laser/bumper di ItemDB dimatikan (anti lava, spike,
--     laser, bumper) dan world.fireAt dibuat selalu false (anti api).
--  2) fungsi mati milik game diganti kosong (anti mati dari sumber apa pun:
--     Burned, ForceDie, gerbang, hp habis). Dicari lewat upvalue
--     world.touchBlocks (konstanta "male_scream").
--  3) koneksi event Knocked + Impulse + Burned + ForceDie dimatikan
--     (anti mental pukulan orang).
-- Semua dikembalikan persis seperti semula saat God mode dimatikan.
----------------------------------------------------------------------
local godOn = false
local godSaved = {}
local godConns = {}
local godRestore = {}
local godInfo = { flags = 0, events = 0, death = false, fire = false }
local setupvalueFn = (debug and debug.setupvalue) or setupvalue
local getconstantsFn = (debug and debug.getconstants) or getconstants

local GOD_FLAGS = { "hurts", "deadly", "laser", "bumper" }
local GOD_EVENTS = { "Burned", "ForceDie", "Knocked", "Impulse" }

local function StopGod()
    if not godOn then
        return
    end
    for _, saved in ipairs(godSaved) do
        pcall(function()
            rawset(saved.item, saved.key, saved.value)
        end)
    end
    godSaved = {}
    for _, conn in ipairs(godConns) do
        pcall(function()
            conn:Enable()
        end)
    end
    godConns = {}
    for _, restore in ipairs(godRestore) do
        pcall(restore)
    end
    godRestore = {}
    godOn = false
    cfg.god = false
    SaveConfig()
    Notify("God mode: mati")
end

-- Cari fungsi mati milik game lewat upvalue world.touchBlocks
local function GodFindDeath(world)
    if type(world) ~= "table" or type(world.touchBlocks) ~= "function" or not setupvalueFn or not getconstantsFn then
        return nil
    end
    local ups, count = ReadUpvalues(world.touchBlocks, 80)
    for index = 1, count do
        local fn = ups[index]
        if type(fn) == "function" then
            local ok, consts = pcall(getconstantsFn, fn)
            if ok and type(consts) == "table" then
                local scream, ouch = false, false
                for _, value in pairs(consts) do
                    if value == "male_scream" then
                        scream = true
                    elseif value == "ouch" then
                        ouch = true
                    end
                end
                if scream and ouch then
                    return index, fn
                end
            end
        end
    end
    return nil
end

local function StartGod()
    if godOn then
        return
    end
    local db = GetItemDB()
    if not db then
        Notify("ItemDB game tidak ditemukan!")
        return
    end
    godInfo = { flags = 0, events = 0, death = false, fire = false }

    -- 1) flag berbahaya di ItemDB
    godSaved = {}
    for _, item in pairs(db) do
        if type(item) == "table" then
            for _, key in ipairs(GOD_FLAGS) do
                if rawget(item, key) then
                    table.insert(godSaved, { item = item, key = key, value = rawget(item, key) })
                    godInfo.flags += 1
                    pcall(function()
                        if setreadonly then
                            setreadonly(item, false)
                        end
                        rawset(item, key, false)
                    end)
                end
            end
        end
    end

    local world = FindWorld()
    if type(world) == "table" then
        -- peta api
        local originalFire = rawget(world, "fireAt")
        if type(originalFire) == "function" then
            local ok = pcall(function()
                world.fireAt = function()
                    return false
                end
            end)
            if ok then
                godInfo.fire = true
                table.insert(godRestore, function()
                    world.fireAt = originalFire
                end)
            end
        end
        -- 2) fungsi mati diganti kosong
        local index, deathFn = GodFindDeath(world)
        if index then
            local ok = pcall(setupvalueFn, world.touchBlocks, index, function() end)
            if ok then
                godInfo.death = true
                table.insert(godRestore, function()
                    setupvalueFn(world.touchBlocks, index, deathFn)
                end)
            end
        end
    end

    -- 3) event server: Burned, ForceDie, Knocked, Impulse
    local remotes = ReplicatedStorage:FindFirstChild("WorldRemotes")
    if remotes and getconnections then
        for _, name in ipairs(GOD_EVENTS) do
            local remote = remotes:FindFirstChild(name)
            if remote then
                local okConn, conns = pcall(getconnections, remote.OnClientEvent)
                if okConn and type(conns) == "table" then
                    for _, conn in ipairs(conns) do
                        if pcall(function() conn:Disable() end) then
                            table.insert(godConns, conn)
                            godInfo.events += 1
                        end
                    end
                end
            end
        end
    end

    godOn = true
    cfg.god = true
    SaveConfig()
    Notify(string.format("God mode AKTIF | flag %d, event %d, anti mati: %s, anti api: %s",
        godInfo.flags, godInfo.events, godInfo.death and "ya" or "tidak (pakai flag)", godInfo.fire and "ya" or "tidak"))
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
-- ZOOM OUT BESAR & LONG PUNCH
-- Dipelajari dari Growlocks.lua:
--  * ZOOM : batas zoom out = world.zoomMin (default 0.6). Command staff /modzoom
--    mengisinya 0.35 + world.zoomOut, lalu memicu hitung ulang lewat attribute
--    "ModZoom" milik LocalPlayer. Nilai lebih KECIL = bisa zoom out lebih jauh.
--    Script mengisi field yang sama sendiri (tanpa perlu staff), nilai bebas.
--  * PUNCH: jangkauan pukul/place dihitung inventory.punchRange() dan buildRange()
--    (= reach item yang dipakai + 2.5; staff 200). Game memanggilnya lewat tabel
--    inventory tiap aksi, jadi kedua fungsi dibungkus supaya minimal sebesar
--    jarak yang kamu atur. Auto Farm / Dirt Farm ikut memakainya.
--    Catatan: server tetap memvalidasi jarak sendiri; kalau melewati batas yang
--    diizinkan server, aksi bisa ditolak.
----------------------------------------------------------------------
local Zoom = { on = false, token = 0 }

local function ZoomValue()
    return math.clamp(tonumber(cfg.zoomMin) or 0.2, 0.05, 0.6)
end

function Zoom.Apply()
    local world = FindWorld()
    if not InWorld(world) then
        return false
    end
    local value = ZoomValue()
    pcall(function()
        world.zoomMin = value
        world.zoomOut = value
        Player:SetAttribute("ModZoom", nil)
        Player:SetAttribute("ModZoom", true) -- memicu game menghitung ulang tampilan
    end)
    return true
end

function Zoom.Start()
    if Zoom.on then
        return Zoom.Apply()
    end
    if not Zoom.Apply() then
        Notify("Zoom: masuk world dulu.")
        return false
    end
    Zoom.on = true
    Zoom.token += 1
    local token = Zoom.token
    task.spawn(function()
        while Zoom.on and Zoom.token == token do
            task.wait(1)
            local world = FindWorld()
            if InWorld(world) and rawget(world, "zoomMin") ~= ZoomValue() then
                Zoom.Apply()
            end
        end
    end)
    return true
end

function Zoom.Stop()
    if not Zoom.on then
        return false
    end
    Zoom.on = false
    Zoom.token += 1
    local world = FindWorld()
    if world then
        pcall(function()
            world.zoomMin = nil
            world.zoomOut = nil
            Player:SetAttribute("ModZoom", nil)
            Player:SetAttribute("ModZoom", false)
        end)
    end
    return true
end

local LongPunch = { on = false }

local function PunchValue()
    return math.clamp(tonumber(cfg.punchRange) or 8, 3, 40)
end

function LongPunch.Start()
    if LongPunch.on then
        return true
    end
    local inv = FindInventory()
    if not inv or type(inv.punchRange) ~= "function" or type(inv.buildRange) ~= "function" then
        Notify("Long Punch: fungsi range game tidak ditemukan.")
        return false
    end
    local origPunch, origBuild = inv.punchRange, inv.buildRange
    local function Wrap(orig)
        return function(...)
            local base = orig(...)
            if type(base) ~= "number" then
                base = 2.5
            end
            return math.max(base, PunchValue())
        end
    end
    local wrapPunch, wrapBuild = Wrap(origPunch), Wrap(origBuild)
    pcall(function()
        rawset(inv, "punchRange", wrapPunch)
        rawset(inv, "buildRange", wrapBuild)
    end)
    if inv.punchRange ~= wrapPunch or inv.buildRange ~= wrapBuild then
        pcall(function()
            rawset(inv, "punchRange", origPunch)
            rawset(inv, "buildRange", origBuild)
        end)
        Notify("Long Punch: gagal memasang.")
        return false
    end
    LongPunch.inv, LongPunch.origPunch, LongPunch.origBuild = inv, origPunch, origBuild
    LongPunch.on = true
    return true
end

function LongPunch.Stop()
    if not LongPunch.on then
        return false
    end
    LongPunch.on = false
    local inv = LongPunch.inv
    if inv then
        pcall(function()
            rawset(inv, "punchRange", LongPunch.origPunch)
            rawset(inv, "buildRange", LongPunch.origBuild)
        end)
    end
    return true
end

----------------------------------------------------------------------
-- PROFIL PLAYER & INFO SERVER (hanya membaca data)
----------------------------------------------------------------------
local Info = { selected = nil, remote = {}, remoteBusy = false, fps = 60 }

RunService.Heartbeat:Connect(function(dt)
    if dt > 0 then
        Info.fps = Info.fps * 0.9 + (1 / dt) * 0.1
    end
end)

function Info.Roles()
    if Info.roles == nil then
        Info.roles = false
        pcall(function()
            local shared = ReplicatedStorage:FindFirstChild("Shared")
            local module = shared and shared:FindFirstChild("Roles")
            if module then
                Info.roles = require(module)
            end
        end)
    end
    return Info.roles or nil
end

function Info.RoleOf(player)
    local roles = Info.Roles()
    if not roles then
        return "-"
    end
    local parts = {}
    if Safe(roles.isDeveloper, player.UserId) then
        table.insert(parts, "Developer")
    end
    if Safe(roles.isModerator, player.UserId) then
        table.insert(parts, "Moderator")
    end
    if #parts == 0 and Safe(roles.isStaff, player.UserId) then
        table.insert(parts, "Staff")
    end
    return #parts > 0 and table.concat(parts, ", ") or "Pemain"
end

function Info.WorldPlayers()
    local map, count = {}, 0
    local others = FindOthers()
    if others then
        local list = Safe(others.list)
        if type(list) == "table" then
            for _, entry in ipairs(list) do
                if type(entry) == "table" and entry[1] then
                    map[entry[1]] = true
                    count = count + 1
                end
            end
        end
    end
    return map, count
end

function Info.PlayerTile(player)
    if player == Player then
        return GetTile()
    end
    local others = FindOthers()
    if others and type(others.where) == "function" then
        local x, y = Safe(others.where, player.UserId)
        if type(x) == "number" and type(y) == "number" then
            return math.floor(x), math.floor(y - 0.475)
        end
    end
    return nil
end

function Info.FormatLevel(level, a, b)
    local text = "Lv " .. tostring(level)
    if a ~= nil and b ~= nil then
        text = text .. string.format(" (%s / %s)", tostring(a), tostring(b))
    elseif a ~= nil then
        text = text .. " (" .. tostring(a) .. ")"
    end
    return text
end

function Info.Find(query)
    query = (Trim(query or ""):lower():gsub("^@", ""))
    if query == "" then
        return nil
    end
    local id = tonumber(query)
    local partial = nil
    for _, p in ipairs(Players:GetPlayers()) do
        local name, display = p.Name:lower(), p.DisplayName:lower()
        local gameName = tostring(p:GetAttribute("GameName") or ""):lower()
        if (id and p.UserId == id) or name == query or display == query or gameName == query then
            return p
        end
        if not partial and (name:find(query, 1, true) or display:find(query, 1, true)
            or (gameName ~= "" and gameName:find(query, 1, true))) then
            partial = p
        end
    end
    return partial
end

function Info.PlayerData(player)
    local rows = {}
    local function add(key, label, value)
        table.insert(rows, { key = key, label = label, value = tostring(value) })
    end
    add("name", "Username", "@" .. player.Name .. (player == Player and "  (kamu)" or ""))
    add("display", "Display name", player.DisplayName)
    add("id", "UserId", player.UserId)
    local gameName = player:GetAttribute("GameName") or player:GetAttribute("Nick")
    if gameName and tostring(gameName) ~= "" then
        add("gamename", "Nama di game", gameName)
    end
    add("age", "Umur akun", string.format("%d hari (~%.1f tahun)", player.AccountAge, player.AccountAge / 365))
    local country = player:GetAttribute("Country")
    if country and tostring(country) ~= "" and tostring(country) ~= "00" then
        add("country", "Negara", country)
    end
    add("role", "Role", Info.RoleOf(player))
    local status = {}
    for _, attr in ipairs({ "Invisible", "Ghost", "Frozen" }) do
        if player:GetAttribute(attr) == true then
            table.insert(status, attr:lower())
        end
    end
    if (tonumber(player:GetAttribute("MutedUntil")) or 0) > workspace:GetServerTimeNow() then
        table.insert(status, "muted")
    end
    add("status", "Status", #status > 0 and table.concat(status, ", ") or "normal")

    local worldMap = Info.WorldPlayers()
    local worldName = CurrentWorldName()
    local here = (player == Player and worldName ~= "") or worldMap[player.UserId] == true
    add("world", "Di world kamu", here and (worldName ~= "" and worldName or "ya") or "tidak")
    local tx, ty = Info.PlayerTile(player)
    add("pos", "Posisi (tile)", tx and string.format("%d, %d", tx, ty) or "-")
    if player ~= Player and tx then
        local mx, my = GetTile()
        if mx then
            local dx, dy = tx - mx, ty - my
            add("dist", "Jarak dari kamu", string.format("%.1f tile (dx %d, dy %d)", math.sqrt(dx * dx + dy * dy), dx, dy))
        end
    end
    add("level", "Level", "memuat...")
    return rows
end

function Info.FetchLevel(player, cb)
    task.spawn(function()
        local api = FindApi()
        if not api then
            cb("(API game tidak ditemukan)")
            return
        end
        if player == Player then
            local level, a, b = Safe(api.level)
            cb(level ~= nil and Info.FormatLevel(level, a, b) or "-")
            return
        end
        local level, extra = Safe(api.playerLevel, player.UserId)
        if level == nil then
            cb("-")
        elseif type(level) == "table" then
            local ok, encoded = pcall(function()
                return HttpService:JSONEncode(level)
            end)
            cb(ok and encoded or "(data level tidak terbaca)")
        else
            cb(Info.FormatLevel(level, extra))
        end
    end)
end

function Info.PlayerSummary(player)
    local worldMap = Info.WorldPlayers()
    local worldName = CurrentWorldName()
    local here = (player == Player and worldName ~= "") or worldMap[player.UserId] == true
    local tx, ty = Info.PlayerTile(player)
    return string.format("%s (@%s) | ID %d | Akun %d hari | Role %s | %s%s",
        player.DisplayName, player.Name, player.UserId, player.AccountAge, Info.RoleOf(player),
        here and ("di world " .. (worldName ~= "" and worldName or "?")) or "tidak di world kamu",
        tx and string.format(" | pos %d,%d", tx, ty) or "")
end

function Info.ServerData()
    local d = {}
    d.serverId = (game.JobId ~= "" and game.JobId) or "(Studio/privat)"
    d.players = string.format("%d / %d", #Players:GetPlayers(), Players.MaxPlayers)
    local okPing, ping = pcall(function()
        return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()
    end)
    d.ping = okPing and ping and string.format("%d ms", math.floor(ping)) or "-"
    d.fps = tostring(math.floor(Info.fps + 0.5))
    local up = math.max(0, math.floor(workspace.DistributedGameTime))
    d.uptime = string.format("%d:%02d:%02d", math.floor(up / 3600), math.floor((up % 3600) / 60), up % 60)
    local worldName = CurrentWorldName()
    d.world = worldName ~= "" and worldName or "(belum masuk world)"
    if worldName ~= "" then
        local _, count = Info.WorldPlayers()
        d.worldPlayers = tostring(count + 1)
    else
        d.worldPlayers = "-"
    end
    local tx, ty = GetTile()
    d.pos = tx and string.format("%d, %d", tx, ty) or "-"
    local r = Info.remote or {}
    d.level = r.level or "-"
    d.gems = r.gems ~= nil and tostring(r.gems) or "-"
    return d
end

function Info.ServerSummary()
    local d = Info.ServerData()
    return string.format("Server: %s pemain | Ping %s | FPS %s | Aktif %s | World %s (%s pemain) | ID %s",
        d.players, d.ping, d.fps, d.uptime, d.world, d.worldPlayers, string.sub(d.serverId, 1, 8))
end

function Info.RefreshRemote(done)
    if Info.remoteBusy then
        return
    end
    Info.remoteBusy = true
    task.spawn(function()
        local r = {}
        local api = FindApi()
        if api then
            local level, a, b = Safe(api.level)
            if level ~= nil then
                r.level = Info.FormatLevel(level, a, b)
            end
            r.gems = Safe(api.gems)
        end
        Info.remote = r
        Info.remoteBusy = false
        if done then
            pcall(done)
        end
    end)
end

----------------------------------------------------------------------
-- VISUAL ITEM (inventory lokal)
-- Memasukkan item/block/lock ke objek inventory game (inv:add) supaya muncul di
-- inventory dan bisa di-equip/unequip lewat UI game seperti biasa. Hanya ada di
-- layarmu: server tidak tahu item ini. Game menyamakan inventory dengan server
-- (InventorySync) dan membuang kelebihannya, jadi item dipulihkan otomatis (termasuk status dipakai).
----------------------------------------------------------------------
local Visual = { list = nil, worn = {}, busy = false, hooked = nil }

function Visual.Items()
    if Visual.list then
        return Visual.list
    end
    local db = GetItemDB()
    if not db then
        return nil
    end
    local list = {}
    for id, item in pairs(db) do
        if type(id) == "number" and type(item) == "table" and type(item.name) == "string" and item.name ~= "" then
            local cat
            if item.lock then
                cat = "lock"
            elseif type(item.slot) == "string" then
                cat = "pakaian"
            elseif item.kind == "seed" then
                cat = "seed"
            elseif item.kind == "tool" then
                cat = "alat"
            else
                cat = "block"
            end
            table.insert(list, { id = id, name = item.name, lower = item.name:lower(), cat = cat })
        end
    end
    table.sort(list, function(a, b)
        if a.name == b.name then
            return a.id < b.id
        end
        return a.name < b.name
    end)
    Visual.list = list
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

-- Jumlah item palsu yang masih ada di inventory (untuk Auto Farm supaya tidak ikut dihitung)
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
        Visual.Take(id)
    end
    Notify("Semua item visual dihapus dari inventory.")
end

-- Pulihkan item visual yang dibuang game (sinkronisasi inventory dengan server terjadi
-- tiap place/break/jalan). Kalau item itu sebelumnya sedang kamu pakai, langsung dipakai
-- lagi. Kalau kamu sendiri yang melepas (item masih ada di inventory), tidak dipasang ulang.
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
                    -- item aman di inventory: ingat apakah kamu sedang memakainya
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

-- Pantau perubahan inventory game: pulihkan segera (di frame yang sama setelah game
-- membuang item), jadi pakaian tidak sempat terlihat terlepas.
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

----------------------------------------------------------------------
-- AUTO FARM
-- Cara kerja (dipelajari dari Growlock.lua):
--  * PLACE   : fungsi game setTile(layer, x, y, id, false, flip) lalu
--              inventory:remove(id, 1). Server dikabari lewat Net.tile.
--  * BREAK   : fungsi game hit(x, y, true) menambah hit pada tile; saat
--              hit >= hits tile pecah (setTile id 0) dan item jatuh.
--  * COLLECT : drop ada di world.dropList(). Game mengambilnya otomatis
--              (takeDrop) kalau pemain berdiri di atas drop, jadi kita
--              jalan ke drop lewat world.goTo lalu kembali ke posisi awal.
-- Area = kotak 5x5 dengan pusat di tile pemain saat Auto Farm dinyalakan.
----------------------------------------------------------------------
local Dirt = { on = false, token = 0, status = "Mati", stats = { rows = 0, broken = 0, placed = 0, planted = 0, harvested = 0, picked = 0 } }

local TD = { on = false, token = 0, status = "Mati", stats = { picked = 0, dropped = 0, tiles = 0 }, detected = nil }
local FastCollect = { on = false, token = 0, status = "Mati", picked = 0 }

local Farm = {
    on = false,
    token = 0,
    anchor = nil,
    status = "Mati",
    stats = { cycles = 0, placed = 0, broken = 0, picked = 0, missed = 0, dropped = 0, taken = 0 },
    ignore = setmetatable({}, { __mode = "k" }),
    fns = {},
    fnWorld = nil,
}

local LAYER_NUM = { fg = 1, bg = 2 }

-- Modul Net game: Net.tile.send({layer, x, y, id, flip}) = persis yang dikirim setTile milik game
local function FarmNet()
    local ok, net = pcall(function()
        return require(ReplicatedStorage:WaitForChild("Shared", 3):WaitForChild("Net", 3))
    end)
    if ok and type(net) == "table" and type(net.tile) == "table" and type(net.tile.send) == "function" then
        return net
    end
    return nil
end

-- PlayerPos ping (x, y, vx, vy, flags, timestamp).
-- Game selalu mengirim paket ini tepat sebelum paket tile (place maupun break).
-- Isi paket memakai PlayerPos ASLI terakhir yang dikirim game (posisi,
-- kecepatan, flag), hanya timestamp yang diperbarui, jadi server melihat nilai
-- yang sama persis dengan yang game laporkan sendiri.
local FarmPosRemote = nil
local function FarmPing()
    if FarmPosRemote == nil then
        local remotes = ReplicatedStorage:FindFirstChild("WorldRemotes")
        FarmPosRemote = (remotes and remotes:FindFirstChild("PlayerPos")) or false
    end
    if not FarmPosRemote then
        return
    end
    local x, y, vx, vy, flags
    local last = PosHook.last
    if last and os.clock() - last.t < 0.2 then
        x, y, vx, vy, flags = last.x, last.y, last.vx or 0, last.vy or 0, last.flags or 2
    else
        local gx, gy, facing = GetGridState()
        if not gx then
            return
        end
        x, y, vx, vy = gx, gy, 0, 0
        flags = (facing and facing > 0 and 1 or 0) + 2
    end
    pcall(FarmPosRemote.FireServer, FarmPosRemote, x, y, vx, vy, flags, math.floor(os.clock() * 1000) % 65535)
end

-- Place (id > 0) atau break selesai (id = 0): kirim ke server lalu terapkan lokal
-- lewat world.tileChanged (field publik game, tidak mengirim ulang).
local function FarmSetTile(net, world, layer, x, y, id)
    FarmPing()
    local okSend = pcall(net.tile.send, { layer = LAYER_NUM[layer] or 1, x = x, y = y, id = id, flip = false })
    if not okSend then
        return false
    end
    if id == 0 and type(net.flush) == "function" then
        pcall(net.flush)
    end
    if type(rawget(world, "tileChanged")) == "function" then
        pcall(world.tileChanged, layer, x, y, id, false)
    else
        local grid = rawget(world, layer)
        if type(grid) == "table" and type(grid[y]) == "table" then
            grid[y][x] = id
        end
    end
    return true
end

-- Jumlah pukulan agar block pecah: item.hits (seed = 20), tiap pukulan tangan = 6 dari hits * 6
local function FarmHits(id)
    local db = GetItemDB()
    local item = db and db[id]
    if type(item) ~= "table" then
        return nil
    end
    local hits = item.kind == "seed" and 20 or item.hits
    if type(hits) == "number" and hits > 0 then
        return math.ceil(hits)
    end
    return nil
end

local function FarmBag()
    local world = FindWorld()
    if world and type(rawget(world, "backpackNow")) == "function" then
        local ups, count = ReadUpvalues(world.backpackNow)
        for i = 1, count do
            local value = ups[i]
            if type(value) == "table" and type(value.slots) == "table"
                and type(value.remove) == "function" and type(value.add) == "function" then
                return value
            end
        end
    end
    -- fallback: tabel milik modul Trade (env.inv). Dipakai HANYA kalau scan
    -- di atas gagal menemukan bag asli, karena env.inv bisa jadi salinan/
    -- adapter terpisah, bukan tabel yang sama dipakai game saat place/break.
    local env = FindGameEnv()
    if env and type(env.inv) == "table" then
        return env.inv
    end
    return nil
end

-- Jumlah item asli (tanpa item visual) supaya Auto Farm tidak menaruh block palsu
local function RealCount(id)
    local n = CountItem(id)
    if n == nil then
        return nil
    end
    return n - Visual.Granted(id)
end


----------------------------------------------------------------------
-- MAGPLANT (Growlockss.lua: MAGPLANT 5000=5638, Remote=5640, Gaia=6946, Tesseract=6948)
-- Link cuma world.magRemote={x,y} (onRemoteLinked / Get Remote di TesseractUI,
-- modul UI itu tidak ada di dump). world.magResolve() memvalidasi fg[y][x]==5638,
-- tesseracts.get(x,y)={id,stock,...}, canRemote; fallback tesseracts.findActiveMag.
-- Place resmi (magTap/plowAutoPlant): PlayerPos ping, stok lokal dikurangi +
-- tesseracts.set, tile lokal, lalu WorldRemotes.MagRemotePlace:FireServer(
-- magX, magY, tileX, tileY, flip). Server yang memutuskan; TesseractChanged menyinkronkan.
-- Remote dihapus game sendiri saat leave/world load (count 5640 -> remove).
----------------------------------------------------------------------
local MAG_ID, MAG_REMOTE_ID = 5638, 5640
local FARM_PROTECTED = { [5638]=true, [5640]=true, [6946]=true, [6948]=true }
Farm.magStatus = "Magplant: belum dicek"
Farm.magPlaced = 0
local function FarmMagResolve(world)
    local info={remote=(CountItem(MAG_REMOTE_ID) or 0)>0}
    if not world then Farm.magStatus="Magplant: world tidak terbaca"; return nil,info end
    local mx,my,state
    if type(rawget(world,"magResolve"))=="function" then
        local ok,a,b,c=pcall(world.magResolve); if ok then mx,my,state=a,b,c end
    end
    if not (mx and state) then
        local link=rawget(world,"magRemote")
        local fg=rawget(world,"fg"); local row=type(fg)=="table" and fg[link and link.y] or nil
        if type(link)=="table" and type(row)=="table" and row[link.x]==MAG_ID then
            local ts=rawget(world,"tesseracts")
            if ts and type(ts.get)=="function" then local ok,st=pcall(ts.get,link.x,link.y); if ok then mx,my,state=link.x,link.y,st end end
        end
    end
    if not (mx and type(state)=="table" and state.id) then
        Farm.magStatus=string.format("Magplant: remote %s, magplant terhubung: TIDAK ADA (Get Remote dulu di MAGPLANT berisi item), ter-place %d",info.remote and "ada" or "TIDAK ADA",Farm.magPlaced or 0)
        return nil,info
    end
    info.x,info.y,info.state,info.id,info.stock=mx,my,state,state.id,math.max(0,math.floor(tonumber(state.stock) or 0))
    Farm.magStatus=string.format("Magplant: remote %s, terhubung %d,%d, isi %s x%d, ter-place %d",info.remote and "ada" or "TIDAK ADA",mx,my,tostring(ItemName(state.id) or state.id),info.stock,Farm.magPlaced or 0)
    return info,info
end
local MagPlaceRemote=nil
local function FarmMagPlace(world,mag,layer,x,y)
    if MagPlaceRemote==nil then local r=ReplicatedStorage:FindFirstChild("WorldRemotes"); MagPlaceRemote=(r and r:FindFirstChild("MagRemotePlace")) or false end
    if not MagPlaceRemote then Farm.magStatus="Magplant: remote event MagRemotePlace TIDAK ADA"; return false end
    FarmPing()
    mag.state.stock=math.max(0,(tonumber(mag.state.stock) or 0)-1); mag.state.building=mag.state.stock>0
    pcall(function() world.tesseracts.set(mag.x,mag.y,mag.state) end)
    if type(rawget(world,"tileChanged"))=="function" then pcall(world.tileChanged,layer,x,y,mag.id,false)
    else local g=rawget(world,layer); if type(g)=="table" and type(g[y])=="table" then g[y][x]=mag.id end end
    local gx=GetGridState(); local flip=gx and x<math.floor(gx) or false
    local ok=pcall(MagPlaceRemote.FireServer,MagPlaceRemote,mag.x,mag.y,x,y,flip)
    if ok then Farm.magPlaced=(Farm.magPlaced or 0)+1 end
    return ok
end

local function FarmLayerOf(id)
    local db = GetItemDB()
    local item = db and db[id]
    if type(item) == "table" and item.background then
        return "bg"
    end
    return "fg"
end

local function FarmTile(world, layer, x, y)
    local grid = rawget(world, layer)
    local row = type(grid) == "table" and grid[y] or nil
    return type(row) == "table" and row[x] or nil
end

local function FarmDelay()
    return math.max(0.01, tonumber(cfg.farmDelay) or 0.05)
end

-- Jeda minimal yang dipakai game: pukulan 0.22 dtk, place 0.15 dtk (dipakai 0.2 supaya aman)
local FARM_PUNCH_MIN = 0.22
local FARM_PLACE_MIN = 0.2
local farmGate = 0

-- Semua aksi (hit / place) lewat gerbang ini supaya tidak lebih cepat dari game
local function FarmGate(interval)
    local now = os.clock()
    if farmGate > now then
        task.wait(farmGate - now)
    end
    farmGate = os.clock() + interval
end

-- Objek "Others" milik game: punya sendHit (paket hit yang dikirim game di tiap pukulan)
local function FarmOthers()
    local others = FindOthers()
    if type(others) == "table" then
        local ok, fn = pcall(function() return others.sendHit end)
        if ok and type(fn) == "function" then
            return others
        end
    end
    return nil
end

-- Paket "act" kind=1 (pukulan) yang selalu dikirim game tiap kali pemain memukul
local function FarmAct(net, x, y)
    local act = net and net.act
    if type(act) == "table" and type(act.send) == "function" then
        pcall(act.send, { kind = 1, x = x + 0.5, y = y + 0.5 })
    end
end

-- Kekuatan satu pukulan (sama seperti game): tangan 6 per pukulan, handDig 8
local function FarmPunchPower()
    local per = 6
    local inv = FindInventory()
    if inv then
        local okDig, dig = pcall(function() return inv.handDig and inv.handDig() end)
        if okDig and type(dig) == "number" and dig > 0 then
            per = 8
        else
            local okPower, power = pcall(function() return inv.handPower and inv.handPower() end)
            if okPower and type(power) == "number" and power > 0 then
                per = power * 6
            end
        end
    end
    return per
end

-- Tile (x, y) masih dalam jangkauan pemain? (punch = punchRange, place = buildRange)
local function FarmInRange(forBuild, x, y)
    local gx, gy = GetGridState()
    if not gx then
        return false
    end
    local range = 2.5
    local inv = FindInventory()
    if inv then
        local ok, value = pcall(function()
            if not forBuild and inv.punchRange then
                return inv.punchRange() or inv.buildRange()
            end
            return inv.buildRange()
        end)
        if ok and type(value) == "number" then
            range = value
        end
    end
    return math.abs(x + 0.5 - gx) <= range and math.abs(y + 0.5 - (gy - 0.475)) <= range
end

-- Tile boleh dilewati (bukan block padat)?
local function FarmPassable(world, x, y)
    if x < 0 or y < 0 or x >= world.w or y >= world.h then
        return false
    end
    local id = FarmTile(world, "fg", x, y)
    if id == nil then
        return false
    end
    if id == 0 then
        return true
    end
    local db = GetItemDB()
    local item = db and db[id]
    return type(item) == "table" and not item.solid
end


-- Daftar block di inventory: { {id=, n=, name=}, ... }
function Farm.Inventory()
    local world = FindWorld()
    local list = {}
    if not world or type(rawget(world, "backpackNow")) ~= "function" then
        return list
    end
    local ok, bag = pcall(world.backpackNow)
    if not ok or type(bag) ~= "table" then
        return list
    end
    local db = GetItemDB()
    local total = {}
    for _, slot in pairs(bag) do
        if type(slot) == "table" then
            local id, n = slot[1] or slot.id, slot[2] or slot.n
            if type(id) == "number" and type(n) == "number" and n > 0 then
                total[id] = (total[id] or 0) + n
            end
        end
    end
    for id, n in pairs(total) do
        n = n - Visual.Granted(id)
        local item = db and db[id]
        local kind = type(item) == "table" and item.kind or nil
        if n > 0 and type(item) == "table" and kind ~= "tool" and kind ~= "cloth" and not FARM_PROTECTED[id] then
            table.insert(list, { id = id, n = n, name = ItemName(id) or ("Item " .. id) })
        end
    end
    table.sort(list, function(a, b)
        return a.id < b.id
    end)
    return list
end

local function FarmCells(world, anchor)
    local cells = {}
    for key, on in pairs(cfg.farmGrid) do
        local dx, dy = tostring(key):match("^(-?%d+),(-?%d+)$")
        dx, dy = tonumber(dx), tonumber(dy)
        if on and dx and dy and math.abs(dx) <= 2 and math.abs(dy) <= 2 and not (dx == 0 and dy == 0) then
            local x, y = anchor.x + dx, anchor.y + dy
            if x >= 0 and y >= 0 and x < world.w and y < world.h then
                table.insert(cells, { x = x, y = y, key = x .. "," .. y })
            end
        end
    end
    table.sort(cells, function(p, q)
        if p.y ~= q.y then
            return p.y < q.y
        end
        return p.x < q.x
    end)
    return cells
end

local function FarmMayBuild(world, x, y)
    local ok, may = pcall(function()
        return world.areas.mayBuild(world.lock, x, y)
    end)
    if ok and may == false then
        return false
    end
    return true
end

----------------------------------------------------------------------
-- AUTO COLLECT
-- Cara kerja ASLI game (dibaca dari Growlocks.lua, loop per-frame drop):
--  * Drop ada di world.dropList(). Tiap frame game mengecek apakah pemain
--    OVERLAP drop (|drop.x - x| < 0.6 dan tumpang tindih tinggi badan).
--  * Kalau overlap dan drop sudah "armed", game memanggil world.takeDrop(uid, n):
--    ping posisi asli (PlayerPos) lalu request "take" ke server. SERVER yang
--    memutuskan dari posisi itu. Kalau setuju (got > 0): bag:add / addGems +
--    hotbarAdd, ikon drop berkurang/hilang. Kalau ditolak: drop.refused, game
--    coba lagi 0.25 detik kemudian. Gems (id 112) tidak perlu "armed".
--  * Jadi cara yang sah hanya satu: BERADA di atas drop. Script tidak memalsukan
--    posisi dan tidak memanggil takeDrop dari jauh.
--
-- Yang dilakukan script (tanpa teleport antar drop):
--  1) TRACKER: sejak mulai break, tiap drop baru dicatat tile asalnya (tile
--     tempat pertama kali terlihat). Drop dari tile hijau tetap ikut walau
--     jatuh ke bawah. Drop di luar tile hijau diabaikan.
--  2) Target = drop yang sekarang ada di tile hijau, ATAU lahir dari tile hijau.
--  3) Satu pemberhentian per TILE (bukan per drop), urut terdekat. Bergerak 1 tile
--     tiap langkah lewat jalur yang bisa dilewati, dengan kecepatan jalan asli
--     game (7.2 tile/dtk; dipakai 6.5), bukan loncat.
--  4) Di tiap tile tunggu sampai sistem collect game mengambil SEMUA drop di sana.
--  5) VERIFIKASI: ulangi sampai tidak ada target tersisa (maks 4 putaran / 30 dtk).
--     Sisa yang tidak bisa diambil dilaporkan (backpack penuh / terhalang).
--  6) Terakhir berjalan kembali ke posisi awal.
----------------------------------------------------------------------
local FARM_WALK_SPEED = 6.5 -- tile per detik (jalan asli game 7.2)

-- Tracker: pantau drop baru sejak break dimulai
local function FarmStartTracker(world, cells, alive)
    local tracker = { green = {}, origin = {}, before = {}, stop = false }
    for _, cell in ipairs(cells) do
        tracker.green[cell.y * world.w + cell.x] = true
    end
    local ok, list = pcall(world.dropList)
    if ok and type(list) == "table" then
        for _, drop in ipairs(list) do
            tracker.before[drop] = true
        end
    end
    task.spawn(function()
        while not tracker.stop and alive() do
            local okList, current = pcall(world.dropList)
            if okList and type(current) == "table" then
                for _, drop in ipairs(current) do
                    if type(drop) == "table" and not tracker.before[drop] and tracker.origin[drop] == nil
                        and type(drop.x) == "number" and type(drop.y) == "number" then
                        tracker.origin[drop] = math.floor(drop.y) * world.w + math.floor(drop.x)
                    end
                end
            end
            task.wait(0.03)
        end
    end)
    return tracker
end

-- Drop yang harus diambil: ada di tile hijau sekarang, atau lahir dari tile hijau
local function FarmTargets(world, tracker)
    local out = {}
    local ok, list = pcall(world.dropList)
    if not ok or type(list) ~= "table" then
        return out
    end
    for _, drop in ipairs(list) do
        if type(drop) == "table" and type(drop.x) == "number" and type(drop.y) == "number"
            and not drop.pending and not drop.display and not Farm.ignore[drop]
            and not (tracker.skipId ~= nil and drop.id == tracker.skipId) then
            local key = math.floor(drop.y) * world.w + math.floor(drop.x)
            local origin = tracker.origin[drop]
            if tracker.green[key] or (origin ~= nil and tracker.green[origin]) then
                table.insert(out, drop)
            end
        end
    end
    return out
end

local function FarmDropTile(drop)
    return math.floor(drop.x), math.floor(drop.y)
end

-- Backpack tidak muat item ini? (gems selalu muat)
local function FarmBagFull(drop)
    if drop.id == 112 then
        return false
    end
    local bag = FarmBag()
    if not bag then
        return false
    end
    local ok, room = pcall(function()
        return bag:room(drop.id)
    end)
    return ok and type(room) == "number" and room <= 0
end

-- Jalur terpendek (4 arah) lewat tile yang bisa dilewati, dibatasi kotak kecil
local function FarmFindPath(world, sx, sy, tx, ty)
    if not FarmPassable(world, tx, ty) then
        return nil
    end
    local W = world.w
    local minX, maxX = math.min(sx, tx) - 6, math.max(sx, tx) + 6
    local minY, maxY = math.min(sy, ty) - 6, math.max(sy, ty) + 6
    local startKey, goalKey = sy * W + sx, ty * W + tx
    local parent = { [startKey] = -1 }
    local queue, head = { startKey }, 1
    local found = startKey == goalKey
    while head <= #queue and not found do
        local key = queue[head]
        head += 1
        local x, y = key % W, key // W
        for _, step in ipairs({ { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 } }) do
            local nx, ny = x + step[1], y + step[2]
            local nk = ny * W + nx
            if parent[nk] == nil and nx >= minX and nx <= maxX and ny >= minY and ny <= maxY
                and FarmPassable(world, nx, ny)
                and not (Farm.avoid ~= nil and nk ~= goalKey and Farm.avoid(nx, ny)) then
                parent[nk] = key
                if nk == goalKey then
                    found = true
                    break
                end
                table.insert(queue, nk)
            end
        end
    end
    if not found then
        return nil
    end
    local path, key = {}, goalKey
    while key ~= startKey do
        table.insert(path, 1, { x = key % W, y = key // W })
        key = parent[key]
    end
    return path
end

-- Berjalan 1 tile per langkah dengan kecepatan jalan game. Return true kalau sampai.
local function FarmWalkTo(world, tx, ty, alive)
    local sx, sy = GetTile()
    if not sx then
        return false
    end
    if sx == tx and sy == ty then
        return true
    end
    local path = FarmFindPath(world, sx, sy, tx, ty)
    if not path then
        return false
    end
    local gap = 1 / FARM_WALK_SPEED
    local nextAt = os.clock()
    for _, node in ipairs(path) do
        if not alive() then
            return false
        end
        local now = os.clock()
        if now < nextAt then
            task.wait(nextAt - now)
        end
        nextAt = math.max(os.clock(), nextAt) + gap
        pcall(world.goTo, node.x, node.y)
    end
    return true
end

-- Jumlah yang boleh diambil dari sebuah drop (sama seperti perhitungan game): gems selalu
-- penuh, item lain dibatasi sisa slot di bag.
local function FarmTakeAmount(drop)
    local n = (type(drop.n) == "number" and drop.n > 0) and drop.n or 1
    if drop.id == 112 then
        return n
    end
    local bag = FarmBag()
    if not bag then
        return n
    end
    local ok, room = pcall(bag.room, bag, drop.id)
    if ok and type(room) == "number" then
        return math.max(0, math.min(n, room))
    end
    return n
end

-- SISTEM COLLECT ASLI GAME: world.takeDrop(uid, jumlah). Fungsi ini membaca posisi
-- karakter kita yang SESUNGGUHNYA secara internal lalu mengirim request "take" ke server;
-- SERVER yang memutuskan boleh/tidak dari posisi itu (lihat catatan di atas FarmCollect).
-- Dicoba dulu di sini TANPA jalan sama sekali: kalau drop-nya cukup dekat / server
-- mengizinkan, langsung berhasil dan kita tidak perlu pindah tile. Kalau ditolak (jauh),
-- return 0 dan FarmCollect akan jalan ke tile itu sebagai cadangan, seperti sebelumnya.
local function FarmTakeDirect(world, drop)
    if type(rawget(world, "takeDrop")) ~= "function" or drop.uid == nil then
        return 0
    end
    local amount = FarmTakeAmount(drop)
    if amount <= 0 then
        return 0
    end
    local ok, got = pcall(world.takeDrop, drop.uid, amount)
    if ok and type(got) == "number" and got > 0 then
        return got
    end
    return 0
end

-- Return: jumlah drop yang berhasil diambil, ringkasan sisa { total, full, blocked }
-- opts.fast       : tunggu drop muncul lebih singkat (collect cepat per pohon)
-- opts.noReturn   : jangan berjalan kembali ke anchor di akhir
-- opts.keepTracker: jangan hentikan tracker (dipakai ulang untuk pohon berikutnya)
local function FarmCollect(world, anchor, alive, tracker, opts)
    opts = opts or {}
    local waitMax = opts.fast and 0.6 or 0.8
    local emptyAfter = opts.fast and 0.4 or 0.5
    local stableNeed = opts.fast and 0.08 or 0.2
    -- tunggu drop muncul (server yang membuatnya) sampai jumlahnya stabil
    local started, last, stableSince = os.clock(), -1, os.clock()
    while alive() and os.clock() - started < waitMax do
        local count = #FarmTargets(world, tracker)
        if count ~= last then
            last, stableSince = count, os.clock()
        elseif count > 0 and os.clock() - stableSince >= stableNeed then
            break
        elseif count == 0 and os.clock() - started >= emptyAfter then
            break
        end
        task.wait(0.05)
    end

    local seen, unreachable, moved = {}, {}, false
    local deadline = os.clock() + 30
    local pass = 0
    while alive() and pass < 4 and os.clock() < deadline do
        local list = {}
        for _, drop in ipairs(FarmTargets(world, tracker)) do
            seen[drop] = true
            local tx, ty = FarmDropTile(drop)
            if not unreachable[ty * world.w + tx] and not FarmBagFull(drop) then
                table.insert(list, drop)
            end
        end
        if #list == 0 then
            break
        end
        pass += 1

        -- 1) SISTEM COLLECT ASLI (world.takeDrop): dicoba dulu untuk SEMUA target,
        --    TANPA jalan sama sekali. Fungsi ini memakai posisi karakter kita yang
        --    sesungguhnya; server yang memutuskan boleh/tidak dari situ. Drop yang
        --    cukup dekat biasanya langsung berhasil di sini; yang jauh ditolak (0)
        --    dan baru ditangani di langkah 2 (jalan ke tile-nya, seperti sebelumnya).
        local stillHere = {}
        for _, drop in ipairs(list) do
            if not (alive() and FarmTakeDirect(world, drop) > 0) then
                table.insert(stillHere, drop)
            end
        end
        if #stillHere == 0 then
            continue
        end

        -- 2) satu pemberhentian per tile untuk sisanya, urut terdekat
        local stops, remaining = {}, {}
        for _, drop in ipairs(stillHere) do
            local tx, ty = FarmDropTile(drop)
            local key = ty * world.w + tx
            if not stops[key] then
                stops[key] = { x = tx, y = ty, key = key }
                table.insert(remaining, stops[key])
            end
        end
        local cx, cy = GetTile()
        cx, cy = cx or anchor.x, cy or anchor.y
        while #remaining > 0 and alive() and os.clock() < deadline do
            local bestIndex, bestDist = 1, math.huge
            for i, stop in ipairs(remaining) do
                local dist = math.abs(stop.x - cx) + math.abs(stop.y - cy)
                if dist < bestDist then
                    bestIndex, bestDist = i, dist
                end
            end
            local stop = table.remove(remaining, bestIndex)
            if FarmWalkTo(world, stop.x, stop.y, alive) then
                moved = true
                cx, cy = stop.x, stop.y
                -- sudah benar-benar di tile ini: panggil langsung sistem collect asli
                -- buat tiap drop di sini (bukan menunggu pasif)
                for _, drop in ipairs(FarmTargets(world, tracker)) do
                    local tx, ty = FarmDropTile(drop)
                    if tx == stop.x and ty == stop.y and not FarmBagFull(drop) then
                        FarmTakeDirect(world, drop)
                    end
                end
                -- verifikasi singkat (jaga-jaga ada jeda jaringan sebelum dropList terbarui)
                local waited = os.clock()
                while alive() and os.clock() - waited < 0.6 do
                    local here = 0
                    for _, drop in ipairs(FarmTargets(world, tracker)) do
                        local tx, ty = FarmDropTile(drop)
                        if tx == stop.x and ty == stop.y and not FarmBagFull(drop) then
                            here += 1
                        end
                    end
                    if here == 0 then
                        break
                    end
                    task.wait(0.05)
                end
            else
                unreachable[stop.key] = true
            end
        end
    end
    if not opts.keepTracker then
        tracker.stop = true
    end

    -- hasil + verifikasi akhir
    local picked = 0
    local okList, current = pcall(world.dropList)
    for drop in pairs(seen) do
        if not (okList and type(current) == "table" and table.find(current, drop)) then
            picked += 1
        end
    end
    local left = { total = 0, full = 0, blocked = 0 }
    for _, drop in ipairs(FarmTargets(world, { green = tracker.green, origin = tracker.origin, skipId = tracker.skipId })) do
        left.total += 1
        if FarmBagFull(drop) then
            left.full += 1
        else
            local tx, ty = FarmDropTile(drop)
            if unreachable[ty * world.w + tx] then
                left.blocked += 1
            end
        end
    end

    -- kembali ke posisi awal (berjalan, bukan loncat)
    if moved and alive() and not opts.noReturn then
        if not FarmWalkTo(world, anchor.x, anchor.y, alive) then
            pcall(world.goTo, anchor.x, anchor.y)
        end
    end
    return picked, left
end

-- AUTO DROP SAAT PENUH: item terpilih di-drop begitu jumlahnya mencapai batas
-- (slot inventory game maksimal 200). Pakai inventory.onDrop milik game, sama seperti
-- fitur /cd. Drop yang barusan dibuat ditandai supaya Auto Collect tidak mengambilnya lagi.
-- AUTO AMBIL ITEM (restock): kalau item farm habis, jalan ke tile ambil (/settake),
-- ambil drop item itu di sekitar tile (jalan ke tile drop = sistem collect game mengambilnya),
-- pastikan jumlah di inventory benar-benar bertambah, lalu kembali ke posisi farm.
local function FarmTakeSpot()
    local spot = cfg.farmTakeSpot
    if type(spot) == "table" and type(spot.x) == "number" and type(spot.y) == "number"
        and spot.world == CurrentWorldName() then
        return spot
    end
    return nil
end

local function FarmGoTile(world, tx, ty, alive)
    local cx, cy = GetTile()
    if cx == tx and cy == ty then
        return true
    end
    if not FarmWalkTo(world, tx, ty, alive) then
        pcall(world.goTo, tx, ty) -- jalur tidak ketemu: pindah langsung
        task.wait(0.3)
    end
    task.wait(0.1)
    local nx, ny = GetTile()
    return nx == tx and ny == ty
end

local function FarmRestock(world, alive)
    local spot = FarmTakeSpot()
    local anchor = Farm.anchor
    local id = cfg.farmId
    if not spot or not anchor or type(id) ~= "number" or id <= 0 then
        return false
    end
    local before = RealCount(id) or 0
    local name = ItemName(id) or id
    Farm.status = "Ke tile ambil"
    FarmGoTile(world, spot.x, spot.y, alive)

    local RADIUS = 2
    local deadline = os.clock() + 25
    local unreachable = {}
    local gained = 0
    local attempts = 0
    while alive() and os.clock() < deadline and attempts < 6 do
        attempts += 1
        -- cari drop item farm di sekitar tile ambil
        local stops, order = {}, {}
        local okL, list = pcall(world.dropList)
        if okL and type(list) == "table" then
            for _, drop in ipairs(list) do
                if type(drop) == "table" and drop.id == id and type(drop.x) == "number" and type(drop.y) == "number"
                    and not drop.pending and not drop.display and not Farm.ignore[drop] then
                    local tx, ty = FarmDropTile(drop)
                    if math.abs(tx - spot.x) <= RADIUS and math.abs(ty - spot.y) <= RADIUS
                        and not unreachable[ty * world.w + tx] and not FarmBagFull(drop) then
                        local key = ty * world.w + tx
                        if not stops[key] then
                            stops[key] = { x = tx, y = ty, key = key }
                            table.insert(order, stops[key])
                        end
                    end
                end
            end
        end
        if #order == 0 then
            -- belum ada / drop belum muncul: tunggu sebentar lalu cek jumlah lagi
            task.wait(0.5)
        else
            Farm.status = "Ambil " .. tostring(name)
            local cx, cy = GetTile()
            cx, cy = cx or spot.x, cy or spot.y
            while #order > 0 and alive() do
                local bestIndex, bestDist = 1, math.huge
                for i, stop in ipairs(order) do
                    local dist = math.abs(stop.x - cx) + math.abs(stop.y - cy)
                    if dist < bestDist then
                        bestIndex, bestDist = i, dist
                    end
                end
                local stop = table.remove(order, bestIndex)
                if FarmGoTile(world, stop.x, stop.y, alive) then
                    cx, cy = stop.x, stop.y
                    -- tunggu sistem collect game mengambil semua item di tile ini
                    local waited = os.clock()
                    while alive() and os.clock() - waited < 1.5 do
                        local here = 0
                        local okH, listH = pcall(world.dropList)
                        if okH and type(listH) == "table" then
                            for _, drop in ipairs(listH) do
                                if type(drop) == "table" and drop.id == id and type(drop.x) == "number"
                                    and not drop.pending then
                                    local tx, ty = FarmDropTile(drop)
                                    if tx == stop.x and ty == stop.y then
                                        here += 1
                                    end
                                end
                            end
                        end
                        if here == 0 then
                            break
                        end
                        task.wait(0.05)
                    end
                else
                    unreachable[stop.key] = true
                end
            end
        end
        -- VERIFIKASI: jumlah di inventory harus bertambah
        task.wait(0.2)
        local now = RealCount(id)
        if now ~= nil then
            gained = now - before
        end
        if gained > 0 then
            break
        end
    end

    if alive() then
        Farm.status = "Kembali ke farm"
        FarmGoTile(world, anchor.x, anchor.y, alive)
    end
    if gained > 0 then
        Farm.stats.taken += gained
        Notify(string.format("Auto Ambil: +%d %s dari tile ambil.", gained, tostring(name)))
        return true
    end
    Notify("Auto Ambil: tidak ada " .. tostring(name) .. " yang bisa diambil di tile ambil (cek /settake).")
    return false
end

local function FarmMaybeDrop(world, alive)
    local id = cfg.farmDropId
    if not cfg.farmDropOn or type(id) ~= "number" or id <= 0 or FARM_PROTECTED[id] or dropBusy then
        return false
    end
    local have = RealCount(id)
    local limit = math.clamp(math.floor(tonumber(cfg.farmDropAt) or STACK_MAX), 1, STACK_MAX)
    if have == nil or have < limit then
        return false
    end
    local inv = FindInventory()
    if not inv or type(inv.onDrop) ~= "function" then
        return false
    end

    -- tile drop (diset lewat /set): jalan ke sana dulu, drop, lalu kembali ke posisi farm
    local spot = cfg.farmDropSpot
    local anchor = Farm.anchor
    local useSpot = type(spot) == "table" and type(spot.x) == "number" and type(spot.y) == "number"
        and spot.world == CurrentWorldName() and anchor ~= nil
    local function GoTile(tx, ty)
        local cx, cy = GetTile()
        if cx == tx and cy == ty then
            return
        end
        if not FarmWalkTo(world, tx, ty, alive) then
            pcall(world.goTo, tx, ty) -- jalur tidak ketemu: pindah langsung
            task.wait(0.3)
        end
        task.wait(0.1)
    end

    dropBusy = true
    if useSpot then
        Farm.status = "Ke tile drop"
        GoTile(spot.x, spot.y)
    end
    local function Finish(result)
        dropBusy = false
        if useSpot and alive() then
            Farm.status = "Kembali ke farm"
            GoTile(anchor.x, anchor.y)
        end
        return result
    end
    if not alive() then
        return Finish(false)
    end

    local okCan, canDrop = pcall(inv.canDrop)
    if okCan and canDrop == false then
        if os.clock() - (Farm.lastDropWarn or 0) > 10 then
            Farm.lastDropWarn = os.clock()
            Notify(useSpot and "Auto Drop: tile drop tidak bisa dipakai drop (set ulang dengan /set)."
                or "Auto Drop: tidak bisa drop di posisi ini. Atur tile drop dengan /set.")
        end
        return Finish(false)
    end

    Farm.status = "Drop " .. (ItemName(id) or id)
    local before = {}
    local okL, list = pcall(world.dropList)
    if okL and type(list) == "table" then
        for _, d in ipairs(list) do
            before[d] = true
        end
    end
    local remaining = have
    while remaining > 0 and alive() do
        local wait = 0.34 - (os.clock() - lastDropAt)
        if wait > 0 then
            task.wait(wait)
        end
        local n = math.min(remaining, STACK_MAX)
        lastDropAt = os.clock()
        if not pcall(inv.onDrop, id, n) then
            break
        end
        remaining -= n
    end
    task.wait(0.4)
    local okL2, list2 = pcall(world.dropList)
    if okL2 and type(list2) == "table" then
        for _, d in ipairs(list2) do
            if not before[d] then
                Farm.ignore[d] = true
            end
        end
    end
    local after = RealCount(id)
    local dropped = after and (have - after) or (have - remaining)
    if dropped > 0 then
        Farm.stats.dropped += dropped
        Notify(string.format("Auto Drop: %d %s di-drop.", dropped, ItemName(id) or id))
    end
    return Finish(dropped > 0)
end

local function FarmCycle(token)
    local function alive()
        return Farm.token == token
    end
    local world = FindWorld()
    local anchor = Farm.anchor
    if not InWorld(world) or not anchor then
        return false, "World tidak ditemukan"
    end
    if CurrentWorldName() ~= anchor.world then
        return false, "World berubah"
    end
    local id = cfg.farmId
    local mag = nil
    if cfg.farmMag then
        mag = FarmMagResolve(world)
        if not mag then return false, Farm.magStatus end
        if not mag.remote then return false, "Magplant Remote tidak ada di inventory (Get Remote dulu)" end
        if mag.stock <= 0 then return false, "MAGPLANT habis: " .. Farm.magStatus end
        id = mag.id
    elseif FARM_PROTECTED[id] then
        FarmMagResolve(world)
        return false, "Item itu dilindungi (Remote/MAGPLANT tidak di-farm). Nyalakan /afmag untuk farm dari magplant"
    end
    if type(id) ~= "number" or id <= 0 or FARM_PROTECTED[id] then
        return false, mag and "Isi MAGPLANT tidak bisa di-farm" or "Pilih block dulu"
    end
    local net = FarmNet()
    if not net then
        return false, "Modul Net game tidak ditemukan"
    end
    local others = FarmOthers()
    if not others then
        return false, "Fungsi hit game (sendHit) tidak ditemukan"
    end
    local hits = FarmHits(id)
    if not hits then
        return false, "Block ini tidak bisa dihancurkan"
    end
    local layer = FarmLayerOf(id)
    local cells = FarmCells(world, anchor)
    if #cells == 0 then
        return false, "Pilih tile di grid 5x5 dulu"
    end
    local delay = FarmDelay()

    -- item farm habis? ambil dulu dari tile ambil (kalau diset), lalu lanjut
    do
        local have0 = RealCount(id)
        if not mag and have0 ~= nil and have0 <= 0 and FarmTakeSpot() then
            if not FarmRestock(world, alive) then
                return false, (ItemName(id) or "Block") .. " habis dan gagal mengambil dari tile ambil"
            end
            if not alive() then
                return true
            end
        end
    end

    -- tetap di posisi awal
    local tx, ty = GetTile()
    if tx ~= anchor.x or ty ~= anchor.y then
        pcall(world.goTo, anchor.x, anchor.y)
        task.wait(0.1)
    end

    -- 1) PLACE
    Farm.status = "Place " .. (ItemName(id) or id)
    local placedAt = {}
    local outOfItem = false
    local left = mag and mag.stock or RealCount(id)
    local batch = cfg.farmBatch and true or false
    if batch then
        -- serentak: satu gerbang saja, semua tile dikirim dalam satu putaran
        FarmGate(math.max(FARM_PLACE_MIN, delay))
    end
    for _, cell in ipairs(cells) do
        if not alive() then
            return true
        end
        if FarmTile(world, layer, cell.x, cell.y) == 0 and FarmMayBuild(world, cell.x, cell.y) then
            if left ~= nil and left <= 0 then
                outOfItem = true
                break
            end
            if FarmInRange(true, cell.x, cell.y) then
                if not batch then
                    FarmGate(math.max(FARM_PLACE_MIN, delay))
                end
                if not alive() then
                    return true
                end
                if mag then
                    if FarmMagPlace(world, mag, layer, cell.x, cell.y) then
                        left -= 1; placedAt[cell.key]=os.clock(); Farm.stats.placed += 1; FarmMagResolve(world)
                    end
                elseif FarmSetTile(net, world, layer, cell.x, cell.y, id) then
                    local bag = FarmBag()
                    local removed = false
                    if bag and type(bag.remove) == "function" then
                        removed = pcall(bag.remove, bag, id, 1)
                    end
                    if removed then
                        left = RealCount(id)
                    elseif left then
                        left -= 1
                    end
                    placedAt[cell.key] = os.clock()
                    Farm.stats.placed += 1
                end
            end
        end
    end

    -- 2) BREAK: sama seperti game. Tiap pukulan = paket hit (sendHit) + paket act,
    --    dengan jeda minimal 0.22 dtk. Satu block dipukul terus sampai pecah, baru
    --    paket tile id 0 dikirim (game melakukannya persis saat damage penuh).
    Farm.status = "Break " .. (ItemName(id) or id)
    -- pantau drop baru dari tile hijau sejak break dimulai (drop bisa jatuh ke bawah)
    local tracker = FarmStartTracker(world, cells, alive)
    tracker.skipId = cfg.farmSkipGems and 112 or nil -- jangan ambil gems, hanya block/seed
    local perPunch = FarmPunchPower()
    local needed = hits * 6
    local punchGap = math.max(FARM_PUNCH_MIN, delay)
    if batch then
        -- serentak: tiap putaran, SEMUA tile yang tersisa dipukul bersamaan (hit + act),
        -- tile yang damage-nya penuh langsung dikirim id 0. Jeda minimal tetap dijaga
        -- sekali per putaran, bukan per tile.
        local pending, newest = {}, 0
        for _, cell in ipairs(cells) do
            if FarmTile(world, layer, cell.x, cell.y) == id then
                table.insert(pending, { cell = cell, progress = 0 })
                newest = math.max(newest, placedAt[cell.key] or 0)
            end
        end
        local since = os.clock() - newest
        if #pending > 0 and since < 0.32 then
            task.wait(0.32 - since) -- game menolak pukulan ke tile yang baru di-place
        end
        local rounds = 0
        while alive() and #pending > 0 and rounds < 400 do
            rounds += 1
            FarmGate(punchGap)
            if not alive() then
                return true
            end
            local nextPending = {}
            for _, p in ipairs(pending) do
                local c = p.cell
                if FarmTile(world, layer, c.x, c.y) == id and FarmInRange(false, c.x, c.y) then
                    pcall(others.sendHit, c.x, c.y)
                    FarmAct(net, c.x, c.y)
                    p.progress += perPunch
                    if p.progress >= needed then
                        FarmSetTile(net, world, layer, c.x, c.y, 0)
                        Farm.stats.broken += 1
                    else
                        table.insert(nextPending, p)
                    end
                end
            end
            pending = nextPending
        end
        cells = {} -- mode 1-1 di bawah dilewati
    end
    for _, cell in ipairs(cells) do
        if not alive() then
            return true
        end
        local progress = 0
        local guard = 0
        local didBreak = false
        while alive() and FarmTile(world, layer, cell.x, cell.y) == id and guard < 200 do
            guard += 1
            -- game menolak pukulan ke tile yang baru di-place (< 0.3 detik)
            local since = os.clock() - (placedAt[cell.key] or 0)
            if since < 0.32 then
                task.wait(0.32 - since)
            end
            if not FarmInRange(false, cell.x, cell.y) then
                break
            end
            FarmGate(punchGap)
            if not alive() then
                return true
            end
            pcall(others.sendHit, cell.x, cell.y)
            FarmAct(net, cell.x, cell.y)
            progress += perPunch
            if progress >= needed then
                FarmSetTile(net, world, layer, cell.x, cell.y, 0)
                didBreak = true
                break
            end
        end
        if didBreak then
            Farm.stats.broken += 1
        end
    end

    -- 3) COLLECT
    if cfg.farmDropOn and alive() then
        FarmMaybeDrop(world, alive) -- kosongkan slot dulu supaya hasil break muat
    end
    if cfg.farmCollect and alive() then
        Farm.status = "Collect"
        local picked, left = FarmCollect(world, anchor, alive, tracker)
        if cfg.farmDropOn and left.full > 0 and alive() and FarmMaybeDrop(world, alive) then
            -- slot sempat penuh saat collect: ambil sisa drop setelah drop
            Farm.status = "Collect"
            local picked2
            picked2, left = FarmCollect(world, anchor, alive, tracker)
            picked += picked2
        end
        Farm.stats.picked += picked
        Farm.stats.missed = left.total
        if left.total > 0 and os.clock() - (Farm.lastMissNotify or 0) > 5 then
            Farm.lastMissNotify = os.clock()
            Notify(string.format("Auto Collect: %d drop belum terambil (backpack penuh: %d, terhalang: %d).",
                left.total, left.full, left.blocked))
        end
    else
        tracker.stop = true
    end

    Farm.stats.cycles += 1
    if outOfItem then
        if mag then
            return false, "MAGPLANT habis di tengah farm: " .. Farm.magStatus
        end
        if FarmTakeSpot() and alive() then
            if FarmRestock(world, alive) then
                return true -- sudah diambil & kembali: siklus berikutnya melanjutkan farm
            end
            return false, (ItemName(id) or "Block") .. " habis dan gagal mengambil dari tile ambil"
        end
        return false, (ItemName(id) or "Block") .. " habis di inventory"
    end
    return true
end

function Farm.Stop(reason)
    local was = Farm.on
    Farm.on = false
    Farm.token += 1
    Farm.status = reason or "Mati"
    if was and reason then
        Notify("Auto Farm: " .. reason)
    end
end

function Farm.Start()
    if Farm.on then
        return true
    end
    if Dirt.on then
        Dirt.Stop("Auto Farm dinyalakan")
    end
    if TD.on then
        TD.Stop("Auto Farm dinyalakan")
    end
    if FastCollect.on then
        FastCollect.Stop("Auto Farm dinyalakan")
    end
    local world = FindWorld()
    if not InWorld(world) then
        Notify("Belum masuk world.")
        return false
    end
    local x, y, facing = GetGridState()
    if not x then
        Notify("Posisi pemain tidak terbaca. " .. Diag())
        return false
    end
    if cfg.farmMag then
        local mag = FarmMagResolve(world)
        if not mag or not mag.remote or mag.stock <= 0 then Notify(Farm.magStatus); return false end
        Notify(Farm.magStatus)
    elseif type(cfg.farmId) ~= "number" or cfg.farmId <= 0 or FARM_PROTECTED[cfg.farmId] then
        Notify(FARM_PROTECTED[cfg.farmId] and "Remote/MAGPLANT dilindungi. Nyalakan Auto Farm Magplant (/afmag)." or "Pilih block di tab Farm dulu.")
        return false
    end
    Farm.anchor = {
        x = math.floor(x),
        y = math.floor(y - 0.475),
        facing = facing or 1,
        world = CurrentWorldName(),
    }
    Farm.stats = { cycles = 0, placed = 0, broken = 0, picked = 0, missed = 0, dropped = 0, taken = 0 }
    Farm.token += 1
    local token = Farm.token
    Farm.on = true
    Farm.status = "Mulai"
    task.spawn(function()
        while Farm.token == token do
            local okRun, ok, reason = pcall(FarmCycle, token)
            if Farm.token ~= token then
                break
            end
            if not okRun then
                Farm.Stop("Error: " .. tostring(ok))
                break
            elseif not ok then
                Farm.Stop(reason or "Berhenti")
                break
            end
            task.wait(0.05)
        end
    end)
    Notify("Auto Farm aktif.")
    return true
end

----------------------------------------------------------------------
-- AUTO DIRT FARM
-- Dipelajari dari Growlocks.lua:
--  * BREAK  : tiap pukulan = paket hit (sendHit) + act; saat damage penuh baru paket
--             tile id 0. fg dihancurkan dulu, lalu bg (cave background) di tile yang sama.
--  * PLACE  : setTile + bag.remove. Block biasa hanya di tile fg kosong. SEED hanya di
--             tile fg kosong yang lantainya solid (fungsi cek penempatan game).
--  * TREE   : seed yang ditanam = tile fg berisi id seed; matang saat
--             waktuServer >= waktuTanam + item.grow. PANEN = setTile fg id 0 saat matang
--             (kalau dipukul belum matang, tree malah rusak).
-- Alur:
--  1) Jalan ke ujung baris (pastikan depan tidak bolong), break 2 blok ke bawah,
--     lalu break lurus sampai ujung (block + background). Di ujung: break 1 blok ke
--     atas, break 2 blok ke bawah, sapu arah sebaliknya ... sampai bedrock.
--  2) Respawn, jalan ke ujung lantai yang aman (kolom ujung yang sudah dibreak dilewati).
--  3) Place dirt di atas player sampai ujung, teleport naik ke baris yang barusan
--     di-place, ulangi sampai paling atas.
--  4) Kalau dirt habis: tanam Dirt Seed (20-50), tunggu matang, panen otomatis, ambil
--     drop, lalu lanjut place.
----------------------------------------------------------------------
do
    local function DirtBlockId()
        local id = math.floor(tonumber(cfg.dirtId) or 0)
        if id > 0 then
            return id
        end
        return FindItemIdByName("dirt")
    end

    local function DirtSeedId()
        local id = math.floor(tonumber(cfg.dirtSeedId) or 0)
        if id > 0 then
            return id
        end
        local db = GetItemDB()
        if not db then
            return nil
        end
        local found = nil
        for itemId, item in pairs(db) do
            if type(itemId) == "number" and type(item) == "table" and item.kind == "seed"
                and type(item.name) == "string" then
                local lower = item.name:lower()
                if lower == "dirt seed" then
                    return itemId
                end
                if not found and lower:find("dirt", 1, true) then
                    found = itemId
                end
            end
        end
        return found
    end
    Dirt.BlockId, Dirt.SeedId = DirtBlockId, DirtSeedId

    local function RunDirt(token)
        local function alive()
            return Dirt.token == token
        end
        local world = FindWorld()
        if not InWorld(world) then
            return false, "World tidak ditemukan"
        end
        local worldName = CurrentWorldName()
        local net = FarmNet()
        if not net then
            return false, "Modul Net game tidak ditemukan"
        end
        local others = FarmOthers()
        if not others then
            return false, "Fungsi hit game (sendHit) tidak ditemukan"
        end
        local db = GetItemDB()
        if not db then
            return false, "ItemDB tidak ditemukan"
        end
        local W, H = world.w, world.h
        local dirtId = DirtBlockId()
        if cfg.dirtPlace and not dirtId then
            return false, "ID dirt tidak ketemu (isi manual di tab Dirt)"
        end
        local function punchGap()
            return math.max(FARM_PUNCH_MIN, tonumber(cfg.dirtDelay) or 0.22)
        end
        local function placeGap()
            return math.max(FARM_PLACE_MIN, tonumber(cfg.dirtDelay) or 0.22)
        end
        local function stillHere()
            return alive() and CurrentWorldName() == worldName
        end

        ------------------------------------------------------------------
        -- Break
        ------------------------------------------------------------------
        local function BreakLayer(layer, x, y)
            if x < 0 or y < 0 or x >= W or y >= H then
                return false, "batas"
            end
            local id = FarmTile(world, layer, x, y)
            if id == nil then
                return false, "batas"
            end
            if id == 0 then
                return true
            end
            local hits = FarmHits(id)
            if not hits then
                return false, "keras" -- bedrock / tidak bisa dihancurkan
            end
            if not FarmMayBuild(world, x, y) then
                return false, "lock"
            end
            local perPunch = FarmPunchPower()
            local needed = hits * 6
            local progress, guard = 0, 0
            while alive() and FarmTile(world, layer, x, y) == id and guard < 200 do
                guard += 1
                if not FarmInRange(false, x, y) then
                    return false, "jauh"
                end
                FarmGate(punchGap())
                if not alive() then
                    return false, "stop"
                end
                pcall(others.sendHit, x, y)
                FarmAct(net, x, y)
                progress += perPunch
                if progress >= needed then
                    FarmSetTile(net, world, layer, x, y, 0)
                    Dirt.stats.broken += 1
                    break
                end
            end
            return FarmTile(world, layer, x, y) == 0, "gagal"
        end

        -- hancurkan block (fg) lalu cave background (bg) di satu tile
        local function ClearCell(x, y)
            local okFg, why = BreakLayer("fg", x, y)
            if not okFg then
                return false, why
            end
            BreakLayer("bg", x, y) -- bg yang tidak bisa dihancurkan diabaikan
            return true
        end

        ------------------------------------------------------------------
        -- Gerak
        ------------------------------------------------------------------
        local gapWalk = 1 / FARM_WALK_SPEED
        local lastStep = 0
        local function StepTo(x, y)
            local now = os.clock()
            if now - lastStep < gapWalk then
                task.wait(gapWalk - (now - lastStep))
            end
            lastStep = os.clock()
            pcall(world.goTo, x, y)
        end

        -- tunggu pemain berhenti (jatuh dulu kalau tile di bawah kosong)
        local function Settle()
            local lx, ly = GetTile()
            local still, started = os.clock(), os.clock()
            while alive() and os.clock() - started < 2.5 do
                task.wait(0.06)
                local cx, cy = GetTile()
                if cx ~= lx or cy ~= ly then
                    lx, ly = cx, cy
                    still = os.clock()
                elseif os.clock() - still >= 0.18 then
                    break
                end
            end
            return lx, ly
        end

        local function Solid(x, y)
            local id = FarmTile(world, "fg", x, y)
            if not id or id == 0 then
                return false
            end
            local item = db[id]
            return type(item) == "table" and (item.solid == true or item.platform == true)
        end
        -- tempat berdiri aman = kosong + lantai solid (tidak bolong)
        local function StandSafe(x, y)
            return FarmPassable(world, x, y) and Solid(x, y + 1)
        end
        local function NearestStand(x, y)
            for d = 0, W do
                if StandSafe(x - d, y) then
                    return x - d
                end
                if StandSafe(x + d, y) then
                    return x + d
                end
            end
            return nil
        end
        local function Segment(x, y)
            local l, r = x, x
            while StandSafe(l - 1, y) do
                l -= 1
            end
            while StandSafe(r + 1, y) do
                r += 1
            end
            return l, r
        end

        local function CollectRow(y)
            if not cfg.dirtCollect or not alive() then
                return
            end
            local cells = {}
            for x = 0, W - 1 do
                table.insert(cells, { x = x, y = y })
                table.insert(cells, { x = x, y = y + 1 })
            end
            local tracker = FarmStartTracker(world, cells, alive)
            local cx, cy = GetTile()
            if not cx then
                tracker.stop = true
                return
            end
            Dirt.status = "Collect"
            local picked = FarmCollect(world, { x = cx, y = cy }, alive, tracker)
            Dirt.stats.picked += picked
        end

        ------------------------------------------------------------------
        -- FASE 1: DIG
        ------------------------------------------------------------------
        local sx, sy, facing = GetGridState()
        if not sx then
            return false, "Posisi pemain tidak terbaca"
        end
        local px, py = math.floor(sx), math.floor(sy - 0.475)
        local startRow = py

        local function RunLen(d)
            local n = 0
            while StandSafe(px + d * (n + 1), py) do
                n += 1
            end
            return n
        end
        local walkDir = facing or 1
        if RunLen(walkDir) == 0 and RunLen(-walkDir) > 0 then
            walkDir = -walkDir
        end
        local ex = px + walkDir * RunLen(walkDir)
        Dirt.status = "Jalan ke ujung"
        if ex ~= px then
            for x = px + walkDir, ex, walkDir do
                if not stillHere() then
                    return true
                end
                StepTo(x, py)
            end
            Settle()
        end

        local rows, tunnel = {}, {}
        local dir = -walkDir

        -- break lurus ke arah dir sampai ujung (block + background)
        local function Sweep(d)
            for _ = 1, W + 5 do
                if not stillHere() then
                    return
                end
                local x, y = GetTile()
                if not x then
                    return
                end
                local nx = x + d
                if nx < 0 or nx >= W then
                    return
                end
                Dirt.status = string.format("Break lurus (%d,%d)", nx, y)
                if not ClearCell(nx, y) then
                    return -- ujung (block keras / lock)
                end
                StepTo(nx, y)
                local cx = Settle()
                if cx ~= nx then
                    return
                end
            end
        end

        local reachedBottom = false
        for _ = 1, H + 5 do
            if not stillHere() then
                return true
            end
            -- break 2 blok ke bawah (background ikut)
            local moved = 0
            for _ = 1, 2 do
                local x, y = GetTile()
                if not x then
                    return false, "Posisi hilang"
                end
                if y + 1 >= H then
                    break
                end
                Dirt.status = string.format("Break bawah (%d,%d)", x, y + 1)
                if not ClearCell(x, y + 1) then
                    break
                end
                local _, ny = Settle()
                if ny and ny > y then
                    moved += 1
                else
                    break
                end
            end
            if moved == 0 then
                reachedBottom = true
                break
            end

            local x, y = GetTile()
            if not tunnel[y] then
                tunnel[y] = true
                table.insert(rows, y)
                Dirt.stats.rows = #rows
            end
            BreakLayer("bg", x, y)
            Sweep(dir)
            if not stillHere() then
                return true
            end
            local _, cy = GetTile()
            CollectRow(cy or y)
            if moved < 2 then
                reachedBottom = true
                break
            end

            -- di ujung: break 1 blok atas dulu, baru turun lagi
            local ax, ay = GetTile()
            if ax and ay > 0 then
                Dirt.status = string.format("Break atas (%d,%d)", ax, ay - 1)
                ClearCell(ax, ay - 1)
            end
            dir = -dir
        end
        if #rows == 0 then
            return false, "Tidak ada yang bisa dihancurkan di bawah posisimu"
        end
        if not stillHere() then
            return true
        end

        ------------------------------------------------------------------
        -- FASE 2: RESPAWN
        ------------------------------------------------------------------
        Dirt.status = "Respawn"
        do
            local bx, by = GetTile()
            local fired = false
            local api = FindApi()
            if api and type(rawget(api, "respawn")) == "function" then
                fired = pcall(api.respawn)
            end
            if not fired then
                local _, die = GodFindDeath(world)
                if die then
                    fired = pcall(die)
                end
            end
            local started = os.clock()
            while alive() and os.clock() - started < 8 do
                task.wait(0.25)
                local cx, cy = GetTile()
                if cx and bx and (math.abs(cx - bx) + math.abs(cy - by)) >= 2 then
                    break
                end
            end
            task.wait(0.5)
            local cx, cy = GetTile()
            if cx and bx and (math.abs(cx - bx) + math.abs(cy - by)) < 2 then
                local okS, sp = pcall(function()
                    return world.spawn
                end)
                if okS and typeof(sp) == "Vector2" then
                    pcall(world.goTo, math.floor(sp.X), math.floor(sp.Y))
                    task.wait(0.4)
                end
            end
        end
        if not stillHere() then
            return true
        end

        ------------------------------------------------------------------
        -- FASE 3: PLACE DIRT (bawah -> atas) + tanam & panen kalau dirt habis
        ------------------------------------------------------------------
        if not cfg.dirtPlace then
            Dirt.status = "Selesai"
            return true
        end

        local function RemoveOne(id)
            local bag = FarmBag()
            if bag and type(bag.remove) == "function" then
                pcall(bag.remove, bag, id, 1)
            end
        end

        local function Reach()
            local range = 2.5
            local inv = FindInventory()
            if inv then
                local okR, value = pcall(function()
                    return inv.buildRange()
                end)
                if okR and type(value) == "number" then
                    range = value
                end
            end
            return math.clamp(math.floor(range - 0.05), 1, 6)
        end

        local outOfDirt = false
        local function DirtLeft()
            return RealCount(dirtId)
        end

        -- place dirt di baris atas player (y-1) untuk kolom x-reach .. x+reach
        local function PlaceAbove(x, y)
            local ty = y - 1
            local reach = Reach()
            for c = x - reach, x + reach do
                if not stillHere() or outOfDirt then
                    return
                end
                if c >= 0 and c < W and ty >= 0 and FarmTile(world, "fg", c, ty) == 0
                    and FarmMayBuild(world, c, ty) and FarmInRange(true, c, ty) then
                    local left = DirtLeft()
                    if left ~= nil and left <= 0 then
                        outOfDirt = true
                        return
                    end
                    FarmGate(placeGap())
                    if FarmSetTile(net, world, "fg", c, ty, dirtId) then
                        RemoveOne(dirtId)
                        Dirt.stats.placed += 1
                    end
                end
            end
        end

        -- tanam seed di baris r (segmen l..rr), tunggu matang, panen, ambil drop.
        -- return true kalau dirt tersedia lagi
        local function GrowDirt(r, l, rr)
            local seedId = DirtSeedId()
            if not seedId then
                Notify("Dirt Seed tidak ditemukan. Isi ID seed di tab Dirt.")
                return false
            end
            local want = math.clamp(math.floor(tonumber(cfg.dirtSeedCount) or 30), 1, 50)
            local have = RealCount(seedId)
            if have ~= nil then
                want = math.min(want, have)
            end
            if want <= 0 then
                Notify("Dirt habis dan tidak ada Dirt Seed di inventory.")
                return false
            end
            local item = db[seedId]
            local grow = (type(item) == "table" and tonumber(item.grow)) or 0
            local planted = {} -- [x] = waktu tanam (waktu server)
            local count = 0

            -- tanam: jalan sepanjang segmen, tanam semua tile kosong dalam jangkauan
            local reach = Reach()
            local c = math.clamp(select(1, GetTile()) or l, l, rr)
            local visited = 0
            while stillHere() and count < want and visited < (rr - l + 3) do
                visited += 1
                Dirt.status = string.format("Tanam seed %d/%d", count, want)
                StepTo(c, r)
                Settle()
                local ax, ay = GetTile()
                if ax and ay == r then
                    for tx = ax - reach, ax + reach do
                        if count >= want or not stillHere() then
                            break
                        end
                        if tx >= l - 1 and tx <= rr + 1 and planted[tx] == nil
                            and FarmTile(world, "fg", tx, r) == 0 and Solid(tx, r + 1)
                            and FarmMayBuild(world, tx, r) and FarmInRange(true, tx, r) then
                            FarmGate(placeGap())
                            if FarmSetTile(net, world, "fg", tx, r, seedId) then
                                RemoveOne(seedId)
                                planted[tx] = workspace:GetServerTimeNow()
                                count += 1
                                Dirt.stats.planted += 1
                            end
                        end
                    end
                end
                c += reach * 2 + 1
                if c > rr then
                    break
                end
            end
            if count == 0 then
                Notify("Tidak ada tempat menanam seed di baris ini.")
                return false
            end

            -- tunggu semua tree matang
            local ripeAt = 0
            for _, at in pairs(planted) do
                ripeAt = math.max(ripeAt, at + grow + 1)
            end
            while stillHere() do
                local remain = ripeAt - workspace:GetServerTimeNow()
                if remain <= 0 then
                    break
                end
                Dirt.status = string.format("Menunggu tree matang %d:%02d", remain // 60, math.floor(remain % 60))
                task.wait(0.5)
            end
            if not stillHere() then
                return false
            end

            -- panen: setTile fg id 0 pada tree yang matang
            local xs = {}
            for tx in pairs(planted) do
                table.insert(xs, tx)
            end
            table.sort(xs)
            for _, tx in ipairs(xs) do
                if not stillHere() then
                    return false
                end
                local id = FarmTile(world, "fg", tx, r)
                if id == seedId then
                    Dirt.status = string.format("Panen tree (%d,%d)", tx, r)
                    if not FarmInRange(false, tx, r) then
                        StepTo(tx, r)
                        Settle()
                    end
                    FarmGate(punchGap())
                    if FarmSetTile(net, world, "fg", tx, r, 0) then
                        Dirt.stats.harvested += 1
                    end
                end
            end
            CollectRow(r)
            local left = DirtLeft()
            return left == nil or left > 0
        end

        local function FillRow(r)
            local cx = GetTile()
            local x = NearestStand(cx or px, r)
            if not x then
                return
            end
            Dirt.status = string.format("Teleport ke baris %d", r)
            pcall(world.goTo, x, r)
            task.wait(math.max(0.15, 1 / FARM_WALK_SPEED))
            Settle()
            if tunnel[r - 1] or r - 1 <= startRow then
                return
            end
            local gx = GetTile() or x
            local l, rr = Segment(gx, r)
            local a, b, step = l, rr, 3
            if math.abs(gx - rr) < math.abs(gx - l) then
                a, b, step = rr, l, -3
            end
            local c = a
            while stillHere() and not outOfDirt do
                local left = DirtLeft()
                if left ~= nil and left <= 0 then
                    if cfg.dirtSeed and GrowDirt(r, l, rr) then
                        -- dirt sudah ada lagi: lanjut
                    else
                        outOfDirt = true
                        break
                    end
                end
                Dirt.status = string.format("Place dirt baris %d (x %d)", r - 1, c)
                StepTo(c, r)
                Settle()
                local ax, ay = GetTile()
                if ax and ay == r then
                    PlaceAbove(ax, ay)
                end
                if c == b then
                    break
                end
                if step > 0 then
                    c = math.min(b, c + step)
                else
                    c = math.max(b, c + step)
                end
            end
        end

        for i = #rows, 1, -1 do
            if not stillHere() or outOfDirt then
                break
            end
            FillRow(rows[i])
        end
        if not stillHere() then
            return true
        end
        if outOfDirt then
            return false, "Dirt habis"
        end

        -- naik ke baris paling atas yang sudah di-place
        local cx = GetTile()
        local topX = NearestStand(cx or px, startRow)
        if topX then
            Dirt.status = "Teleport ke atas"
            pcall(world.goTo, topX, startRow)
        end
        Dirt.status = "Selesai"
        return true
    end

    function Dirt.Stop(reason)
        local was = Dirt.on
        Dirt.on = false
        Dirt.token += 1
        Dirt.status = reason or "Mati"
        if was and reason then
            Notify("Auto Dirt Farm: " .. reason)
        end
    end

    function Dirt.Start()
        if Dirt.on then
            return true
        end
        local world = FindWorld()
        if not InWorld(world) then
            Notify("Belum masuk world.")
            return false
        end
        if not GetGridState() then
            Notify("Posisi pemain tidak terbaca. " .. Diag())
            return false
        end
        if Farm.on then
            Farm.Stop("Auto Dirt Farm dinyalakan")
        end
        if TD.on then
            TD.Stop("Auto Dirt Farm dinyalakan")
        end
        if FastCollect.on then
            FastCollect.Stop("Auto Dirt Farm dinyalakan")
        end
        Dirt.stats = { rows = 0, broken = 0, placed = 0, planted = 0, harvested = 0, picked = 0 }
        Dirt.token += 1
        local token = Dirt.token
        Dirt.on = true
        Dirt.status = "Mulai"
        task.spawn(function()
            local okRun, ok, reason = pcall(RunDirt, token)
            if Dirt.token ~= token then
                return
            end
            Dirt.on = false
            if not okRun then
                Dirt.status = "Error"
                Notify("Auto Dirt Farm error: " .. tostring(ok))
            elseif not ok then
                Dirt.status = reason or "Berhenti"
                Notify("Auto Dirt Farm: " .. tostring(reason or "berhenti"))
            else
                if Dirt.status ~= "Selesai" then
                    Dirt.status = "Mati"
                end
                Notify(string.format("Auto Dirt Farm selesai: %d baris, %d pecah, %d place, %d ditanam, %d dipanen.",
                    Dirt.stats.rows, Dirt.stats.broken, Dirt.stats.placed, Dirt.stats.planted, Dirt.stats.harvested))
            end
        end)
        Notify("Auto Dirt Farm aktif.")
        return true
    end
end

----------------------------------------------------------------------
-- AUTO DROP SEED ALL
-- Selama aktif, SEMUA seed (item.kind == "seed") yang ada di inventory terus-menerus
-- di-drop, kecuali:
--   * seed yang diblokir manual (maks 10, dipilih lewat pencarian di tab Drop), dan
--   * seed yang sedang dipakai Auto Dirt Farm untuk tanam ulang (dilindungi otomatis
--     selama Auto Dirt Farm aktif, supaya kedua fitur tidak rebutan seed).
-- Daftar seed yang dimiliki diambil dari world.backpackNow() (isi tas asli), bukan dengan
-- menyisir seluruh ItemDB, supaya ringan dan selalu sesuai apa yang benar-benar dipunya.
----------------------------------------------------------------------
local SeedDrop = { on = false, token = 0, status = "Mati", dropped = 0 }
local SEED_BLOCK_MAX = 10

local function SeedBlockList()
    local list = {}
    if type(cfg.seedBlock) == "table" then
        for _, id in ipairs(cfg.seedBlock) do
            if type(id) == "number" then
                table.insert(list, id)
            end
        end
    end
    return list
end

local function SeedBlockSet()
    local set = {}
    for _, id in ipairs(SeedBlockList()) do
        set[id] = true
    end
    return set
end

SeedDrop.BlockList = SeedBlockList
SeedDrop.IsBlocked = function(id)
    return SeedBlockSet()[id] == true
end
SeedDrop.ToggleBlock = function(id)
    local list, found, out = SeedBlockList(), false, {}
    for _, value in ipairs(list) do
        if value == id then
            found = true
        else
            table.insert(out, value)
        end
    end
    if not found then
        if #out >= SEED_BLOCK_MAX then
            Notify(string.format("Maksimal %d seed yang bisa diblokir. Hapus salah satu dulu.", SEED_BLOCK_MAX))
            return false, false
        end
        table.insert(out, id)
    end
    cfg.seedBlock = out
    SaveConfig()
    return true, not found
end
SeedDrop.ClearBlock = function()
    cfg.seedBlock = {}
    SaveConfig()
end

-- seed yang sedang dipakai Auto Dirt Farm (kalau fiturnya aktif) ikut dilindungi otomatis
local function SeedProtected(id, blockSet)
    if blockSet[id] then
        return true
    end
    if Dirt.on and type(Dirt.SeedId) == "function" then
        local ok, seedId = pcall(Dirt.SeedId)
        if ok and seedId == id then
            return true
        end
    end
    return false
end

-- daftar seed yang DIMILIKI sekarang (dari backpackNow, bukan menyisir seluruh ItemDB)
local function OwnedSeeds()
    local world = FindWorld()
    if not world or type(rawget(world, "backpackNow")) ~= "function" then
        return nil, "Inventory game tidak ditemukan (executor perlu getgc)"
    end
    local ok, bag = pcall(world.backpackNow)
    if not ok or type(bag) ~= "table" then
        return nil, "Isi tas tidak terbaca"
    end
    local db = GetItemDB()
    if not db then
        return nil, "ItemDB tidak ditemukan"
    end
    local blockSet = SeedBlockSet()
    local list = {}
    for _, slot in pairs(bag) do
        if type(slot) == "table" then
            local id = slot[1] or slot.id
            local count = slot[2] or slot.n or 0
            local def = type(id) == "number" and db[id]
            if def and def.kind == "seed" and count > 0 and not SeedProtected(id, blockSet) then
                table.insert(list, { id = id, name = (type(def.name) == "string" and def.name) or ("Item " .. id), count = count })
            end
        end
    end
    return list
end
SeedDrop.OwnedSeeds = OwnedSeeds

local function SeedDropLoop(token)
    local function alive()
        return SeedDrop.on and SeedDrop.token == token
    end
    while alive() do
        if CurrentWorldName() == "" then
            SeedDrop.status = "Belum masuk world"
            task.wait(1)
        else
            local inv = FindInventory()
            if not inv or type(inv.onDrop) ~= "function" then
                SeedDrop.status = "Inventory game tidak ditemukan"
                task.wait(1)
            else
                local okCan, canDrop = pcall(inv.canDrop)
                if okCan and canDrop == false then
                    SeedDrop.status = "Tidak bisa drop di posisi ini"
                    task.wait(1)
                else
                    local list, why = OwnedSeeds()
                    if not list then
                        SeedDrop.status = why or "Gagal membaca seed"
                        task.wait(1)
                    elseif #list == 0 then
                        SeedDrop.status = "Menunggu seed baru"
                        task.wait(0.8)
                    else
                        for _, seed in ipairs(list) do
                            if not alive() then
                                break
                            end
                            while dropBusy and alive() do
                                task.wait(0.1)
                            end
                            if alive() then
                                dropBusy = true
                                SeedDrop.status = "Drop " .. seed.name
                                local remaining = seed.count
                                while remaining > 0 and alive() do
                                    local wait = 0.34 - (os.clock() - lastDropAt)
                                    if wait > 0 then
                                        task.wait(wait)
                                    end
                                    local n = math.min(remaining, STACK_MAX)
                                    lastDropAt = os.clock()
                                    local ok = pcall(inv.onDrop, seed.id, n)
                                    if not ok then
                                        break
                                    end
                                    remaining -= n
                                    SeedDrop.dropped += n
                                end
                                dropBusy = false
                                task.wait(0.15)
                            end
                        end
                    end
                end
            end
        end
    end
    SeedDrop.status = "Mati"
end

function SeedDrop.Start()
    if SeedDrop.on then
        return true
    end
    if CurrentWorldName() == "" then
        Notify("Kamu belum berada di dalam world.")
        return false
    end
    SeedDrop.on = true
    SeedDrop.token += 1
    SeedDrop.dropped = 0
    SeedDrop.status = "Mulai"
    task.spawn(SeedDropLoop, SeedDrop.token)
    Notify("Auto Drop Seed All aktif: semua seed akan terus di-drop selama fitur ini nyala.")
    return true
end

function SeedDrop.Stop(reason)
    local was = SeedDrop.on
    SeedDrop.on = false
    SeedDrop.token += 1
    SeedDrop.status = reason or "Mati"
    if was and reason then
        Notify("Auto Drop Seed All: " .. reason)
    end
    return was
end


----------------------------------------------------------------------
-- FAST COLLECT
-- Fitur umum, TERPISAH dari Auto Farm: terus memantau SEMUA drop yang ada di world
-- (tidak dibatasi area/grid tertentu), dan mengambilnya secepat mungkin.
--   1) Tiap drop dicoba diambil LANGSUNG lewat sistem collect asli game
--      (world.takeDrop/FarmTakeDirect), TANPA jalan sama sekali -- kalau drop-nya
--      muncul dekat kita (misalnya block yang baru pecah di sebelah kita), langsung
--      kepickup saat itu juga, sesuai permintaan "block ke drop bener-bener langsung collect".
--   2) Drop yang gagal diambil langsung (karena posisi jauh, ditolak server) dikumpulkan,
--      lalu TILE yang PALING DEKAT dan ADA JALURNYA (bisa dijangkau lewat tile yang bisa
--      dilewati) dipilih duluan; karakter jalan ke sana secepat kecepatan jalan game, lalu
--      langsung coba ambil lagi di tempat (bukan menunggu pasif).
--   3) Tile yang tidak ada jalurnya (terhalang) dilewati sementara (~15 detik), dicoba lagi
--      nanti kalau-kalau jalurnya sudah terbuka.
-- Catatan: mengambil SEMUA drop yang ada di world (bukan cuma milik sendiri), dan saling
-- menghentikan dengan Auto Farm / Auto Dirt Farm / T&D (satu-satu gerak supaya tidak rebutan).
----------------------------------------------------------------------
local function FastValidDrop(drop)
    return type(drop) == "table" and type(drop.x) == "number" and type(drop.y) == "number"
        and not drop.pending and not drop.display and not Farm.ignore[drop]
        and not (cfg.fastSkipGems and drop.id == 112)
end

local function FastCollectLoop(token)
    local function alive()
        return FastCollect.on and FastCollect.token == token
    end
    local unreachable = {} -- [tileKey] = waktu sampai kapan dilewati dulu
    while alive() do
        local world = FindWorld()
        if not InWorld(world) then
            FastCollect.status = "Belum masuk world"
            task.wait(0.5)
        else
            local okList, list = pcall(world.dropList)
            if not okList or type(list) ~= "table" then
                FastCollect.status = "Daftar drop tidak terbaca"
                task.wait(0.5)
            else
                local now = os.clock()

                -- 1) coba ambil LANGSUNG dulu semua drop yang valid, tanpa jalan sama sekali
                local remaining = {}
                for _, drop in ipairs(list) do
                    if alive() and FastValidDrop(drop) and not FarmBagFull(drop) then
                        if FarmTakeDirect(world, drop) > 0 then
                            FastCollect.picked += 1
                        else
                            table.insert(remaining, drop)
                        end
                    end
                end

                if not alive() then
                    break
                elseif #remaining == 0 then
                    FastCollect.status = "Menunggu drop"
                    task.wait(0.1)
                else
                    -- 2) kelompokkan sisanya per tile, urut dari yang PALING DEKAT
                    local cx, cy = GetTile()
                    if not cx then
                        FastCollect.status = "Posisi tidak terbaca"
                        task.wait(0.3)
                    else
                        local stops = {}
                        for _, drop in ipairs(remaining) do
                            local tx, ty = FarmDropTile(drop)
                            local key = ty * world.w + tx
                            if (unreachable[key] or 0) < now and not stops[key] then
                                stops[key] = {
                                    x = tx, y = ty, key = key,
                                    dist = math.abs(tx - cx) + math.abs(ty - cy),
                                }
                            end
                        end
                        local ordered = {}
                        for _, stop in pairs(stops) do
                            table.insert(ordered, stop)
                        end
                        table.sort(ordered, function(a, b)
                            return a.dist < b.dist
                        end)

                        local reached = false
                        for _, stop in ipairs(ordered) do
                            if not alive() then
                                break
                            end
                            FastCollect.status = string.format("Ke tile terdekat (%d,%d)", stop.x, stop.y)
                            if FarmWalkTo(world, stop.x, stop.y, alive) then
                                reached = true
                                -- sampai: langsung coba ambil semua drop di tile ini
                                local okCur, current = pcall(world.dropList)
                                if okCur and type(current) == "table" then
                                    for _, drop in ipairs(current) do
                                        if FastValidDrop(drop) and not FarmBagFull(drop) then
                                            local tx, ty = FarmDropTile(drop)
                                            if tx == stop.x and ty == stop.y then
                                                if FarmTakeDirect(world, drop) > 0 then
                                                    FastCollect.picked += 1
                                                end
                                            end
                                        end
                                    end
                                end
                                break -- putaran berikutnya scan ulang drop list dari awal
                            else
                                unreachable[stop.key] = now + 15
                            end
                        end
                        if not reached then
                            FastCollect.status = "Tidak ada tile terjangkau, menunggu..."
                            task.wait(0.4)
                        end
                    end
                end
            end
        end
    end
    FastCollect.status = "Mati"
end

function FastCollect.Stop(reason)
    local was = FastCollect.on
    FastCollect.on = false
    FastCollect.token += 1
    FastCollect.status = reason or "Mati"
    if was and reason then
        Notify("Fast Collect: " .. reason)
    end
    return was
end

function FastCollect.Start()
    if FastCollect.on then
        return true
    end
    local world = FindWorld()
    if not InWorld(world) then
        Notify("Belum masuk world.")
        return false
    end
    if not GetGridState() then
        Notify("Posisi pemain tidak terbaca. " .. Diag())
        return false
    end
    if Farm.on then
        Farm.Stop("Fast Collect dinyalakan")
    end
    if Dirt.on then
        Dirt.Stop("Fast Collect dinyalakan")
    end
    if TD.on then
        TD.Stop("Fast Collect dinyalakan")
    end
    FastCollect.on = true
    FastCollect.token += 1
    FastCollect.picked = 0
    FastCollect.status = "Mulai"
    local token = FastCollect.token
    task.spawn(FastCollectLoop, token)
    Notify("Fast Collect aktif.")
    return true
end

----------------------------------------------------------------------
-- T&D (TAKE & DROP)
-- Memakai mekanik game yang sama dengan Auto Collect / Auto Drop di atas:
--  * Drop ada di world.dropList() (id, n, x, y). Game mengambil drop HANYA kalau pemain
--    berdiri di atasnya, jadi script berjalan ke tile drop lalu menunggu game mengambilnya.
--  * Drop item dari inventory memakai inventory.onDrop(id, jumlah), maks 200 per slot.
--
-- Alur:
--  1) RENDER WORLD: scan semua drop di tanah, kelompokkan per item, catat tile mana saja
--     yang berisi item itu (lihat tab T&D atau /tdrender). Pilih item yang mau di-take.
--  2) TAKE: jalan ke tile terdekat yang berisi item pilihan, tunggu sampai game mengambil
--     semua item pilihan di tile itu, render ulang, lanjut tile berikutnya.
--  3) DROP: begitu jumlah salah satu item pilihan di inventory >= batas (200), jalan ke
--     tile drop (/sett&d), drop semua item yang sudah penuh, lalu kembali dan lanjut take.
--  Drop di sekitar tile drop dan drop yang baru dibuat sendiri diabaikan supaya tidak
--  diambil lagi.
----------------------------------------------------------------------
do
    -- ZONA DROP: item yang di-drop muncul sekitar 0,75 tile di depan pemain lalu JATUH ke
    -- bawah, jadi zonanya = kolom (tile drop +- 2) dari 2 tile di atas tile drop sampai ke
    -- bawah. Tidak ada item di zona ini yang diambil T&D.
    local TD_SPOT_COLUMNS = 2

    local function SelectedList()
        local set, list = {}, {}
        if type(cfg.tdItems) == "table" then
            for _, id in ipairs(cfg.tdItems) do
                if type(id) == "number" and id > 0 and id ~= 112 and not set[id] then
                    set[id] = true
                    table.insert(list, id)
                end
            end
        end
        return set, list
    end

    local function Spot()
        local spot = cfg.tdSpot
        if type(spot) == "table" and type(spot.x) == "number" and type(spot.y) == "number"
            and spot.world == CurrentWorldName() then
            return spot
        end
        return nil
    end

    local function NearSpot(spot, tx, ty)
        return spot ~= nil and math.abs(tx - spot.x) <= TD_SPOT_COLUMNS and ty >= spot.y - 2
    end

    -- jalan ke tile ambil TANPA melewati zona drop (game mengambil item kalau pemain
    -- menyentuhnya, jadi lewat zona drop = ikut mengambil item yang sudah di-drop)
    local function WalkAvoiding(world, tx, ty, alive)
        local cx, cy = GetTile()
        if cx == tx and cy == ty then
            return true
        end
        local spot = Spot()
        Farm.avoid = spot and function(x, y)
            return NearSpot(spot, x, y)
        end or nil
        local okWalk, walked = pcall(FarmWalkTo, world, tx, ty, alive)
        Farm.avoid = nil
        if not okWalk or not walked then
            return false
        end
        task.wait(0.1)
        local nx, ny = GetTile()
        return nx == tx and ny == ty
    end

    local function ValidDrop(drop)
        return type(drop) == "table" and type(drop.id) == "number" and type(drop.x) == "number"
            and type(drop.y) == "number" and not drop.pending and not drop.display
            and not Farm.ignore[drop]
    end

    TD.Spot = Spot
    TD.SelectedList = function()
        local _, list = SelectedList()
        return list
    end
    TD.IsSelected = function(id)
        local set = SelectedList()
        return set[id] == true
    end
    TD.Toggle = function(id)
        local _, list = SelectedList()
        local out, found = {}, false
        for _, value in ipairs(list) do
            if value == id then
                found = true
            else
                table.insert(out, value)
            end
        end
        if not found then
            table.insert(out, id)
        end
        cfg.tdItems = out
        SaveConfig()
        return not found
    end
    TD.Clear = function()
        cfg.tdItems = {}
        SaveConfig()
    end

    -- RENDER WORLD: item apa saja yang ada di tanah dan di tile mana
    function TD.Render()
        local world = FindWorld()
        if not InWorld(world) then
            return nil, "Belum masuk world"
        end
        local ok, list = pcall(world.dropList)
        if not ok or type(list) ~= "table" then
            return nil, "Daftar drop tidak terbaca"
        end
        local spot = Spot()
        local byId, order = {}, {}
        for _, drop in ipairs(list) do
            if ValidDrop(drop) and drop.id ~= 112 then
                local tx, ty = FarmDropTile(drop)
                if not NearSpot(spot, tx, ty) then
                    local entry = byId[drop.id]
                    if not entry then
                        entry = {
                            id = drop.id,
                            name = tostring(ItemName(drop.id) or ("Item " .. drop.id)),
                            amount = 0,
                            drops = 0,
                            tiles = {},
                            tileList = {},
                        }
                        byId[drop.id] = entry
                        table.insert(order, entry)
                    end
                    local amount = (type(drop.n) == "number" and drop.n > 0) and drop.n or 1
                    entry.amount += amount
                    entry.drops += 1
                    local key = ty * world.w + tx
                    local tile = entry.tiles[key]
                    if not tile then
                        tile = { x = tx, y = ty, n = 0, key = key }
                        entry.tiles[key] = tile
                        table.insert(entry.tileList, tile)
                    end
                    tile.n += amount
                end
            end
        end
        table.sort(order, function(a, b)
            return a.name < b.name
        end)
        for _, entry in ipairs(order) do
            table.sort(entry.tileList, function(a, b)
                if a.y ~= b.y then
                    return a.y < b.y
                end
                return a.x < b.x
            end)
        end
        TD.detected = { byId = byId, list = order, time = os.clock() }
        return TD.detected
    end

    -- teks "(x,y)xN, ..." untuk satu item hasil render
    function TD.TileText(entry, limit)
        limit = limit or 8
        local parts = {}
        for index, tile in ipairs(entry.tileList) do
            if index > limit then
                table.insert(parts, string.format("+%d tile lagi", #entry.tileList - limit))
                break
            end
            table.insert(parts, string.format("(%d,%d)x%d", tile.x, tile.y, tile.n))
        end
        return table.concat(parts, "  ")
    end

    -- tile yang masih berisi item pilihan (satu entri per tile)
    local function SelectedStops(world, set, skipUntil, now)
        local stops, order = {}, {}
        local ok, list = pcall(world.dropList)
        if not ok or type(list) ~= "table" then
            return order
        end
        local spot = Spot()
        for _, drop in ipairs(list) do
            if ValidDrop(drop) and set[drop.id] then
                local tx, ty = FarmDropTile(drop)
                local key = ty * world.w + tx
                if not NearSpot(spot, tx, ty) and (skipUntil[key] or 0) < now and not FarmBagFull(drop) then
                    if not stops[key] then
                        stops[key] = { x = tx, y = ty, key = key }
                        table.insert(order, stops[key])
                    end
                end
            end
        end
        return order
    end

    local function HereCount(world, set, tx, ty)
        local here = 0
        local ok, list = pcall(world.dropList)
        if ok and type(list) == "table" then
            for _, drop in ipairs(list) do
                if ValidDrop(drop) and set[drop.id] then
                    local dx, dy = FarmDropTile(drop)
                    if dx == tx and dy == ty and not FarmBagFull(drop) then
                        here += 1
                    end
                end
            end
        end
        return here
    end

    -- item pilihan yang jumlahnya di inventory sudah mencapai batas drop
    local function ReadyList(list)
        local limit = math.clamp(math.floor(tonumber(cfg.tdAt) or STACK_MAX), 1, STACK_MAX)
        local ready = {}
        for _, id in ipairs(list) do
            local have = RealCount(id)
            if have ~= nil and have >= limit then
                table.insert(ready, { id = id, have = have })
            end
        end
        return ready
    end

    -- jalan ke tile drop, drop semua item yang sudah penuh, kembali ke tempat semula
    local function DropAtSpot(world, alive, ready)
        local inv = FindInventory()
        if not inv or type(inv.onDrop) ~= "function" then
            return 0, "Modul inventory game tidak ditemukan"
        end
        local spot = Spot()
        if not spot then
            return 0, "Tile drop belum diset di world ini (/sett&d)"
        end
        local backX, backY = GetTile()
        dropBusy = true
        TD.status = "Ke tile drop"
        FarmGoTile(world, spot.x, spot.y, alive)

        local total, failReason = 0, nil
        if alive() then
            local okCan, canDrop = pcall(inv.canDrop)
            if okCan and canDrop == false then
                failReason = "Tile drop tidak bisa dipakai untuk drop (set ulang dengan /sett&d)"
            else
                for _, entry in ipairs(ready) do
                    if not alive() then
                        break
                    end
                    local id = entry.id
                    TD.status = "Drop " .. tostring(ItemName(id) or id)
                    local before = {}
                    local okL, listBefore = pcall(world.dropList)
                    if okL and type(listBefore) == "table" then
                        for _, d in ipairs(listBefore) do
                            before[d] = true
                        end
                    end
                    local have = RealCount(id) or entry.have
                    local remaining = have
                    while remaining > 0 and alive() do
                        local gap = 0.34 - (os.clock() - lastDropAt)
                        if gap > 0 then
                            task.wait(gap)
                        end
                        local n = math.min(remaining, STACK_MAX)
                        lastDropAt = os.clock()
                        if not pcall(inv.onDrop, id, n) then
                            break
                        end
                        remaining -= n
                    end
                    -- Drop dibuat dulu sebagai objek "pending" lokal, lalu DIGANTI objek asli dari
                    -- server saat tiba. Jadi pantau beberapa detik dan tandai semua drop baru
                    -- supaya tidak diambil lagi.
                    local untilAt = os.clock() + 2
                    repeat
                        task.wait(0.1)
                        local okL2, listAfter = pcall(world.dropList)
                        if okL2 and type(listAfter) == "table" then
                            for _, d in ipairs(listAfter) do
                                if not before[d] then
                                    Farm.ignore[d] = true
                                end
                            end
                        end
                    until os.clock() >= untilAt or not alive()
                    local after = RealCount(id)
                    local dropped = after and (have - after) or (have - remaining)
                    if dropped > 0 then
                        total += dropped
                        TD.stats.dropped += dropped
                        Notify(string.format("T&D: %d %s di-drop.", dropped, tostring(ItemName(id) or id)))
                    end
                end
            end
        end
        dropBusy = false
        if alive() and backX then
            TD.status = "Kembali"
            FarmGoTile(world, backX, backY, alive)
        end
        return total, failReason
    end

    local function RunTD(token)
        local function alive()
            return TD.token == token
        end
        local world = FindWorld()
        if not InWorld(world) then
            return false, "World tidak ditemukan"
        end
        local worldName = CurrentWorldName()
        local function stillHere()
            return alive() and CurrentWorldName() == worldName
        end

        local skipUntil = {}
        local lastCount = {}
        local dropFails = 0
        local function CountPicked(list)
            for _, id in ipairs(list) do
                local now = RealCount(id)
                local prev = lastCount[id]
                if now ~= nil then
                    if prev ~= nil and now > prev then
                        TD.stats.picked += now - prev
                    end
                    lastCount[id] = now
                end
            end
        end

        while stillHere() do
            local set, list = SelectedList()
            if #list == 0 then
                return false, "Belum ada item yang dipilih"
            end
            CountPicked(list)

            -- DROP kalau ada item pilihan yang sudah penuh
            local ready = ReadyList(list)
            if #ready > 0 then
                local dropped, why = DropAtSpot(world, stillHere, ready)
                if why then
                    return false, why
                end
                if dropped <= 0 then
                    dropFails += 1
                    if dropFails >= 3 then
                        return false, "Drop gagal 3x berturut-turut"
                    end
                else
                    dropFails = 0
                end
                for _, id in ipairs(list) do
                    lastCount[id] = RealCount(id)
                end
            end

            -- RENDER + TAKE
            if stillHere() then
                TD.status = "Render world"
                TD.Render()
                local stops = SelectedStops(world, set, skipUntil, os.clock())
                TD.stats.tiles = #stops
                if #stops == 0 then
                    TD.status = "Menunggu drop"
                    task.wait(0.5)
                else
                    TD.status = "Ambil item"
                    local cx, cy = GetTile()
                    cx, cy = cx or stops[1].x, cy or stops[1].y
                    local bestIndex, bestDist = 1, math.huge
                    for i, stop in ipairs(stops) do
                        local dist = math.abs(stop.x - cx) + math.abs(stop.y - cy)
                        if dist < bestDist then
                            bestIndex, bestDist = i, dist
                        end
                    end
                    local stop = stops[bestIndex]
                    if WalkAvoiding(world, stop.x, stop.y, stillHere) then
                        -- tunggu sistem collect game mengambil semua item pilihan di tile ini
                        local waited = os.clock()
                        while stillHere() and os.clock() - waited < 1.5 do
                            if HereCount(world, set, stop.x, stop.y) == 0 then
                                break
                            end
                            task.wait(0.05)
                        end
                        if HereCount(world, set, stop.x, stop.y) > 0 then
                            skipUntil[stop.key] = os.clock() + 20 -- belum terambil, coba lagi nanti
                        end
                    else
                        skipUntil[stop.key] = os.clock() + 20 -- tidak terjangkau
                    end
                    CountPicked(list)
                end
            end
            task.wait(0.05)
        end
        return true
    end

    function TD.Stop(reason)
        local was = TD.on
        TD.on = false
        TD.token += 1
        dropBusy = false
        Farm.avoid = nil
        TD.status = reason or "Mati"
        if was and reason then
            Notify("T&D: " .. reason)
        end
    end

    function TD.Start()
        if TD.on then
            return true
        end
        local world = FindWorld()
        if not InWorld(world) then
            Notify("Belum masuk world.")
            return false
        end
        if not GetGridState() then
            Notify("Posisi pemain tidak terbaca. " .. Diag())
            return false
        end
        local _, list = SelectedList()
        if #list == 0 then
            Notify("Pilih item yang mau di-take di tab T&D dulu (Render World, lalu tekan item).")
            return false
        end
        if not Spot() then
            Notify("Set tile drop dulu: berdiri di tile drop lalu ketik " .. cfg.prefix .. "sett&d")
            return false
        end
        if Farm.on then
            Farm.Stop("T&D dinyalakan")
        end
        if Dirt.on then
            Dirt.Stop("T&D dinyalakan")
        end
        if FastCollect.on then
            FastCollect.Stop("T&D dinyalakan")
        end
        TD.stats = { picked = 0, dropped = 0, tiles = 0 }
        TD.token += 1
        local token = TD.token
        TD.on = true
        TD.status = "Mulai"
        task.spawn(function()
            local okRun, ok, reason = pcall(RunTD, token)
            if TD.token ~= token then
                return
            end
            TD.on = false
            dropBusy = false
            if not okRun then
                TD.status = "Error"
                Notify("T&D error: " .. tostring(ok))
            elseif not ok then
                TD.status = reason or "Berhenti"
                Notify("T&D: " .. tostring(reason or "berhenti"))
            else
                TD.status = "Mati"
                Notify(string.format("T&D berhenti: %d diambil, %d di-drop.", TD.stats.picked, TD.stats.dropped))
            end
        end)
        Notify("T&D aktif.")
        return true
    end
end

----------------------------------------------------------------------
-- GUI
----------------------------------------------------------------------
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
        Name = "PeexHubsGrowLock",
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

-- Tombol Turun (muncul selama Noclip aktif; tahan untuk turun terus)
function Noclip.ShowDown(show)
    if not show then
        Noclip.downHeld = false
        if Noclip.downBtn then
            Noclip.downBtn.Visible = false
        end
        return
    end
    if not Noclip.downBtn or not Noclip.downBtn.Parent then
        local btn = New("TextButton", {
            Name = "NoclipDown",
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -14, 0.62, 0),
            Size = UDim2.fromOffset(74, 48),
            BackgroundColor3 = C.accent,
            Text = "Turun",
            TextColor3 = C.card,
            Font = FONT,
            TextSize = 14,
            AutoButtonColor = true,
            BorderSizePixel = 0,
            ZIndex = 50,
        }, GetGui())
        Round(btn, 10)
        Outline(btn, 2)
        btn.InputBegan:Connect(function(input)
            if input.UserInputType ~= Enum.UserInputType.MouseButton1
                and input.UserInputType ~= Enum.UserInputType.Touch then
                return
            end
            if Noclip.downHeld then
                return
            end
            Noclip.downHeld = true
            task.spawn(function()
                while Noclip.downHeld and Noclip.on do
                    if not Noclip.StepDown() then
                        break
                    end
                    task.wait(0.09)
                end
                Noclip.downHeld = false
            end)
        end)
        btn.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch then
                Noclip.downHeld = false
            end
        end)
        Noclip.downBtn = btn
    end
    Noclip.downBtn.Visible = true
end

-- Halaman: Drop -------------------------------------------------------
local function BuildDropPage(page)
    AddSection(page, "Lock yang di-drop dengan /cd")
    local buttons = {}
    local function Repaint()
        for _, lock in ipairs(LOCKS) do
            local button = buttons[lock.key]
            if button then
                local id = ResolveLock(lock)
                local have = id and CountItem(id)
                button.Text = string.format("%s%s   (id %s, punya %s)", cfg.lock == lock.key and "> " or "",
                    lock.name, id and tostring(id) or "?", have ~= nil and tostring(have) or "?")
                button.BackgroundColor3 = cfg.lock == lock.key and C.cardOn or C.card
            end
        end
    end
    for _, lock in ipairs(LOCKS) do
        buttons[lock.key] = AddButton(page, lock.name, function()
            cfg.lock = lock.key
            SaveConfig()
            Repaint()
            Notify("Lock /cd: " .. lock.name)
        end)
    end
    table.insert(ui.refreshers, Repaint)
    Repaint()

    AddSection(page, "Drop sekarang")
    AddInput(page, "Jumlah", cfg.amount, "1", function(text, box)
        local value = math.floor(tonumber(text) or cfg.amount)
        cfg.amount = math.max(1, value)
        box.Text = tostring(cfg.amount)
        SaveConfig()
    end)
    AddButton(page, "Drop (jumlah di atas)", function()
        DropLock(cfg.amount)
    end, C.ok)
    AddLabel(page, "Command: " .. cfg.prefix .. "cd <jumlah> [lock]  |  " .. cfg.prefix .. "cdset <lock>  |  "
        .. cfg.prefix .. "cdid <lock> <id>\nNama lock: wl, dl, bgl, small, big, huge")

    AddSection(page, "Auto Drop Seed All")
    AddToggle(page, "Auto Drop Seed All", function() return SeedDrop.on end, function(on)
        if on then
            SeedDrop.Start()
        else
            SeedDrop.Stop("Dimatikan")
        end
    end)
    AddLabel(page, "Selama aktif, SEMUA seed di inventory terus di-drop, kecuali seed yang diblokir di "
        .. "bawah ini (maks 10) atau seed yang sedang dipakai Auto Dirt Farm untuk tanam ulang.", C.mute, 10)
    local seedStatus = AddLabel(page, "", C.text, 10)
    local function PaintSeedStatus()
        seedStatus.Text = string.format("Status: %s | Total ter-drop: %d", SeedDrop.status, SeedDrop.dropped)
    end
    PaintSeedStatus()
    table.insert(ui.refreshers, PaintSeedStatus)

    AddSection(page, "Seed yang DIBLOKIR (tidak ikut di-drop, maks 10)")
    local blockedLabel = AddLabel(page, "", C.text, 10)
    local blockedBox = MakeBox(page)
    local PaintBlocked
    PaintBlocked = function()
        ClearBox(blockedBox)
        local list = SeedDrop.BlockList()
        blockedLabel.Text = string.format("%d / %d seed diblokir.", #list, 10)
        if #list == 0 then
            AddLabel(blockedBox, "Belum ada seed yang diblokir.", C.mute, 10)
            return
        end
        for _, id in ipairs(list) do
            AddButton(blockedBox, string.format("[x] %s  (id %s)", tostring(ItemName(id) or ("Item " .. id)), tostring(id)), function()
                SeedDrop.ToggleBlock(id)
                PaintBlocked()
            end, C.cardOn)
        end
    end
    PaintBlocked()
    AddButton(page, "Kosongkan seed yang diblokir", function()
        SeedDrop.ClearBlock()
        PaintBlocked()
    end)

    AddSection(page, "Cari seed untuk diblokir")
    local seedResults = MakeBox(page)
    local function PaintSeedResults(query)
        ClearBox(seedResults)
        query = Trim(query or "")
        if query == "" then
            AddLabel(seedResults, "Ketik nama seed di kolom bawah untuk mencari.", C.mute, 10)
            return
        end
        local db = GetItemDB()
        local found = {}
        if db then
            local want = query:lower()
            local wantId = tonumber(query)
            for id, def in pairs(db) do
                if type(id) == "number" and type(def) == "table" and def.kind == "seed" and type(def.name) == "string" then
                    local lower = def.name:lower()
                    if id == wantId or lower:find(want, 1, true) then
                        table.insert(found, { id = id, name = def.name })
                    end
                end
            end
        end
        table.sort(found, function(a, b)
            return a.name < b.name
        end)
        if #found == 0 then
            AddLabel(seedResults, "Seed tidak ditemukan: " .. query, C.mute, 10)
            return
        end
        for index = 1, math.min(#found, 25) do
            local item = found[index]
            local blocked = SeedDrop.IsBlocked(item.id)
            AddButton(seedResults, string.format("%s %s  (id %d)", blocked and "[x]" or "[ ]", item.name, item.id), function()
                local okAdd, added = SeedDrop.ToggleBlock(item.id)
                if okAdd then
                    Notify((added and "Diblokir: " or "Dibuka lagi: ") .. item.name)
                end
                PaintSeedResults(query)
                PaintBlocked()
            end, blocked and C.cardOn or C.card)
        end
    end
    PaintSeedResults("")
    AddInput(page, "Cari seed (nama / ID)", "", "dirt seed", function(text, box2)
        PaintSeedResults(text)
    end)

    AddLabel(page, "Command: " .. cfg.prefix .. "seeddrop [on|off]  |  " .. cfg.prefix .. "seedblock <nama|id>  |  "
        .. cfg.prefix .. "seedblock clear")
end

-- Halaman: Profil -----------------------------------------------------
local function BuildProfilePage(page)
    local owner = ui.window

    AddSection(page, "Info server")
    local serverLabels = AddRows(page, {
        { key = "serverId", label = "Server ID" },
        { key = "players", label = "Pemain server" },
        { key = "ping", label = "Ping" },
        { key = "fps", label = "FPS kamu" },
        { key = "uptime", label = "Server aktif" },
        { key = "world", label = "World" },
        { key = "worldPlayers", label = "Pemain di world" },
        { key = "pos", label = "Posisi kamu" },
        { key = "level", label = "Level kamu" },
        { key = "gems", label = "Gems" },
    })
    local function UpdateServer()
        local data = Info.ServerData()
        for key, label in pairs(serverLabels) do
            label.Text = data[key] ~= nil and tostring(data[key]) or "-"
        end
    end
    UpdateServer()
    Info.RefreshRemote(UpdateServer)
    AddButton(page, "Salin Server ID (JobId)", function()
        if setclipboard then
            pcall(setclipboard, game.JobId)
        end
        Notify("Server ID disalin.")
    end)

    AddSection(page, "Profil pemain")
    AddInput(page, "Cari pemain", "", "nama / id", function(text, box)
        if Trim(text) == "" then
            return
        end
        local found = Info.Find(text)
        if found then
            Info.Select(found)
            box.Text = ""
        else
            Notify("Pemain tidak ditemukan: " .. tostring(text))
        end
    end)
    local listBox = MakeBox(page)
    AddSection(page, "Detail")
    local detailBox = MakeBox(page)

    local lastSignature = nil
    local function RenderList(force)
        local worldMap = Info.WorldPlayers()
        local inWorld = CurrentWorldName() ~= ""
        local players = Players:GetPlayers()
        table.sort(players, function(a, b)
            if a == Player then
                return true
            elseif b == Player then
                return false
            end
            return a.DisplayName:lower() < b.DisplayName:lower()
        end)
        local parts = { tostring(Info.selected and Info.selected.UserId or 0) }
        for _, p in ipairs(players) do
            local here = (p == Player and inWorld) or worldMap[p.UserId] == true
            table.insert(parts, tostring(p.UserId) .. (here and "w" or "o"))
        end
        local signature = table.concat(parts, ",")
        if not force and signature == lastSignature then
            return
        end
        lastSignature = signature
        ClearBox(listBox)
        for _, p in ipairs(players) do
            local here = (p == Player and inWorld) or worldMap[p.UserId] == true
            AddButton(listBox, string.format("%s (@%s)%s - %s", p.DisplayName, p.Name,
                p == Player and " [kamu]" or "", here and "di world" or "di luar world"), function()
                Info.Select(p)
            end, Info.selected == p and C.cardOn or C.card)
        end
    end

    local function RenderDetail()
        ClearBox(detailBox)
        local player = Info.selected
        if not player then
            AddLabel(detailBox, "Pilih pemain di daftar, atau ketik " .. cfg.prefix .. "pinfo <nama>.")
            return
        end
        if not player.Parent then
            AddLabel(detailBox, "Pemain itu sudah keluar dari server.")
            return
        end
        local labels = AddRows(detailBox, Info.PlayerData(player))
        Info.FetchLevel(player, function(text)
            local label = labels.level
            if label and label.Parent and Info.selected == player then
                label.Text = text
            end
        end)
        AddButton(detailBox, "Salin ringkasan pemain", function()
            if setclipboard then
                pcall(setclipboard, Info.PlayerSummary(player))
            end
            Notify("Ringkasan pemain disalin.")
        end)
        AddButton(detailBox, "Refresh detail", RenderDetail)
    end

    Info.renderList = RenderList
    Info.renderDetail = RenderDetail
    RenderList(true)
    RenderDetail()

    task.spawn(function()
        local ticks = 0
        while ui.window == owner and owner and owner.Parent do
            task.wait(2)
            ticks = ticks + 1
            if owner.Visible and ui.active == "profile" then
                pcall(UpdateServer)
                pcall(RenderList, false)
                if ticks % 10 == 0 then
                    Info.RefreshRemote(UpdateServer)
                end
            end
        end
        Info.renderList = nil
        Info.renderDetail = nil
    end)
end

function Info.Select(player)
    Info.selected = player
    if Info.renderList then
        pcall(Info.renderList, true)
    end
    if Info.renderDetail then
        pcall(Info.renderDetail)
    end
end

-- Halaman: Fitur (gerak) ------------------------------------------------
local function BuildMovePage(page)
    AddSection(page, "Gerak")
    AddToggle(page, "Click TP", function() return cfg.clickTp end, function(on)
        SetClickTp(on)
    end)
    AddToggle(page, "Click TP: tahan Shift", function() return cfg.shiftOnly end, function(on)
        cfg.shiftOnly = on
        SaveConfig()
    end)
    AddToggle(page, "Noclip (ghost)", function() return Noclip.on end, function(on)
        if on then
            Noclip.Start()
        else
            Noclip.Stop()
        end
    end)
    AddButton(page, "Turun 1 tile (noclip)", function()
        if not Noclip.StepDown() then
            Notify("Tidak bisa turun (posisi tidak terbaca atau sudah di dasar).")
        end
    end)
    AddLabel(page, "Click TP: klik tile tujuan. Noclip = mode ghost game: terbang tembus block "
        .. "(kiri/kanan, lompat = naik). Saat Noclip aktif ada tombol Turun melayang di layar: tahan untuk turun.")

    AddSection(page, "Fast Collect")
    AddToggle(page, "Fast Collect", function() return FastCollect.on end, function(on)
        if on then
            FastCollect.Start()
        else
            FastCollect.Stop("Dimatikan")
        end
    end)
    AddToggle(page, "Jangan ambil gems", function() return cfg.fastSkipGems end, function(on)
        cfg.fastSkipGems = on
        SaveConfig()
    end)
    AddLabel(page, "Terus mencari SEMUA drop di world (tidak dibatasi area), ambil langsung kalau "
        .. "sudah dekat, atau jalan ke tile terdekat yang bisa dijangkau lalu langsung ambil di sana. "
        .. "Mematikan / dimatikan otomatis oleh Auto Farm, Auto Dirt Farm, dan T&D (gerak gantian).")
    local fastStatus = AddLabel(page, "", C.text, 10)
    local function PaintFastStatus()
        fastStatus.Text = string.format("Status: %s | Total diambil: %d", FastCollect.status, FastCollect.picked)
    end
    PaintFastStatus()
    table.insert(ui.refreshers, PaintFastStatus)

    AddSection(page, "Aman")
    AddToggle(page, "God mode (anti mental/mati/lava/spike)", function() return godOn end, function(on)
        if on then
            StartGod()
        else
            StopGod()
        end
    end)
    AddLabel(page, "God: lava, spike, api tidak melukai (client saja).")

    AddSection(page, "Tampilan & jangkauan")
    AddToggle(page, "Zoom out besar", function() return Zoom.on end, function(on)
        cfg.zoomOn = on
        SaveConfig()
        if on then
            Zoom.Start()
        else
            Zoom.Stop()
        end
    end)
    AddInput(page, "Zoom min (0.05-0.6)", cfg.zoomMin, "0.2", function(text, box)
        local value = tonumber(text)
        if not value then
            box.Text = tostring(cfg.zoomMin)
            Notify("Isi angka 0.05 sampai 0.6 (makin kecil makin jauh).")
            return
        end
        cfg.zoomMin = math.clamp(value, 0.05, 0.6)
        box.Text = tostring(cfg.zoomMin)
        SaveConfig()
        if Zoom.on then
            Zoom.Apply()
        end
    end)
    AddToggle(page, "Long punch", function() return LongPunch.on end, function(on)
        cfg.punchOn = on
        SaveConfig()
        if on then
            LongPunch.Start()
        else
            LongPunch.Stop()
        end
    end)
    AddInput(page, "Jarak punch (3-40 tile)", cfg.punchRange, "8", function(text, box)
        local value = tonumber(text)
        if not value then
            box.Text = tostring(cfg.punchRange)
            Notify("Isi angka 3 sampai 40.")
            return
        end
        cfg.punchRange = math.clamp(value, 3, 40)
        box.Text = tostring(cfg.punchRange)
        SaveConfig()
    end)
    AddLabel(page, "Zoom out: makin kecil nilainya makin jauh (pakai pinch/scroll seperti biasa). "
        .. "Long punch: jarak pukul & place diperbesar; server tetap memeriksa jarak sendiri.")
end

-- Halaman: Setting ------------------------------------------------------
local function BuildSettingsPage(page)
    AddSection(page, "Tampilan GUI")
    AddInput(page, "Skala GUI (0.6 - 1.6)", cfg.uiScale, "1", function(text, box)
        local value = tonumber(text)
        if value and ui.setScale then
            ui.setScale(value)
        end
        box.Text = tostring(cfg.uiScale)
    end)
    AddButton(page, "Reset posisi dan skala GUI", function()
        if ui.resetLayout then
            ui.resetLayout()
        end
    end)
    AddSection(page, "Umum")
    AddInput(page, "Prefix command", cfg.prefix, "/", function(text, box)
        local value = Trim(text)
        if value ~= "" and #value <= 3 and not value:find("%s") then
            cfg.prefix = value
            SaveConfig()
            Notify("Prefix: " .. value)
        else
            box.Text = cfg.prefix
            Notify("Prefix 1-3 karakter, tanpa spasi.")
        end
    end)
    AddToggle(page, "Click TP aktif", function() return cfg.clickTp end, function(on)
        SetClickTp(on)
    end)
    AddToggle(page, "Click TP: tahan Shift", function() return cfg.shiftOnly end, function(on)
        cfg.shiftOnly = on
        SaveConfig()
    end)

    AddSection(page, "Drop")
    AddInput(page, "Jumlah /cd", cfg.amount, "1", function(text, box)
        cfg.amount = math.max(1, math.floor(tonumber(text) or cfg.amount))
        box.Text = tostring(cfg.amount)
        SaveConfig()
    end)

    AddSection(page, "Alat")
    AddButton(page, "Cek status (world/posisi/kamera)", function()
        cam = nil
        Notify(Diag())
    end, C.accent)
    AddButton(page, "Reset pengaturan", function()
        cfg.prefix, cfg.lock, cfg.amount, cfg.shiftOnly = "/", "wl", 1, false
        cfg.lockIds = {}
        lockCache = {}
        SetClickTp(false)
        SaveConfig()
        for _, refresh in ipairs(ui.refreshers) do
            pcall(refresh)
        end
        Notify("Pengaturan direset.")
    end)
    AddButton(page, "Tutup & hapus GUI", function()
        SetClickTp(false)
        Farm.Stop()
        Noclip.Stop()
        StopGod()
        genv.GrowlockToolsLoaded = nil
        if ui.gui then
            ui.gui:Destroy()
        end
    end, C.bad)
    AddLabel(page, "PeexHubs | GrowLock v0.27. Command: " .. cfg.prefix .. "gt, " .. cfg.prefix .. "cd, "
        .. cfg.prefix .. "ctp, " .. cfg.prefix .. "noclip, " .. cfg.prefix .. "god, " .. cfg.prefix .. "gstatus")
end

-- Halaman: Farm --------------------------------------------------------
local function BuildFarmPage(page)
    AddSection(page, "Auto Farm")
    AddToggle(page, "Auto Farm", function() return Farm.on end, function(on)
        if on then
            Farm.Start()
        else
            Farm.Stop("Dimatikan")
        end
    end)
    AddToggle(page, "Auto Collect", function() return cfg.farmCollect end, function(on)
        cfg.farmCollect = on
        SaveConfig()
    end)
    AddToggle(page, "Jangan ambil gems (hanya block/seed)", function() return cfg.farmSkipGems end, function(on)
        cfg.farmSkipGems = on
        SaveConfig()
    end)
    AddToggle(page, "Mode serentak (semua tile sekaligus)", function() return cfg.farmBatch end, function(on)
        cfg.farmBatch = on
        SaveConfig()
    end)
    AddLabel(page, "ON: place ke semua tile sekaligus dan break semua tile bersamaan tiap putaran. OFF: satu per satu (mode lama).")
    AddToggle(page, "Auto Farm Magplant (place dari MAGPLANT lewat Remote)", function() return cfg.farmMag end, function(on)
        cfg.farmMag = on; SaveConfig(); pcall(FarmMagResolve, FindWorld())
    end)
    local magLabel = AddLabel(page, Farm.magStatus, C.text, 11)
    local function PaintMag() magLabel.Text = Farm.magStatus end
    table.insert(ui.refreshers, PaintMag)
    task.spawn(function() while magLabel.Parent do task.wait(0.5); if page.Visible then pcall(function() if not Farm.on then FarmMagResolve(FindWorld()) end; PaintMag() end) end end end)
    AddLabel(page, "Cara pakai: isi MAGPLANT 5000, wrench lalu Get Remote sampai Remote (5640) ada di inventory, pilih tile hijau, nyalakan toggle ini + Auto Farm. Remote/MAGPLANT tidak pernah di-place/punch/drop.")
    AddInput(page, "Delay hit/place (detik)", cfg.farmDelay, "0.22", function(text, box)
        local value = tonumber(text)
        if not value then
            box.Text = tostring(cfg.farmDelay)
            Notify("Isi angka, minimal 0.01.")
            return
        end
        cfg.farmDelay = math.clamp(value, 0.01, 5)
        box.Text = tostring(cfg.farmDelay)
        SaveConfig()
    end)
    AddLabel(page, "Game membatasi pukulan minimal 0.22 dtk dan place minimal 0.2 dtk. Delay di bawah itu otomatis dinaikkan supaya tidak kena kick.")

    AddSection(page, "Area 5x5 (tengah = posisimu)")
    -- Grid dibuat persegi (lebar = tinggi), dikunci di tengah lewat AnchorPoint
    -- + Position fromScale supaya selalu rapi di tengah berapa pun lebar
    -- panel-nya (sebelumnya lebar dibiarkan 1,0 / selebar panel, jadi grid
    -- bisa kelihatan "mengambang" tidak center kalau lebar panel berubah).
    local CELL, GAP = 36, 5
    local GRID_SIDE = CELL * 5 + GAP * 4
    local gridHolder = New("Frame", {
        Size = UDim2.new(1, 0, 0, GRID_SIDE),
        BackgroundTransparency = 1,
        LayoutOrder = NextOrder(page),
    }, page)
    local gridFrame = New("Frame", {
        Size = UDim2.fromOffset(GRID_SIDE, GRID_SIDE),
        Position = UDim2.fromScale(0.5, 0),
        AnchorPoint = Vector2.new(0.5, 0),
        BackgroundColor3 = C.window,
        BorderSizePixel = 0,
    }, gridHolder)
    Round(gridFrame, 10)
    Outline(gridFrame, 2)
    New("UIPadding", {
        PaddingLeft = UDim.new(0, 0), PaddingRight = UDim.new(0, 0),
        PaddingTop = UDim.new(0, 0), PaddingBottom = UDim.new(0, 0),
    }, gridFrame)
    New("UIGridLayout", {
        CellSize = UDim2.fromOffset(CELL, CELL),
        CellPadding = UDim2.fromOffset(GAP, GAP),
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, gridFrame)
    local cellButtons, cellStrokes = {}, {}
    local function PaintCells()
        for key, button in pairs(cellButtons) do
            local on = cfg.farmGrid[key] and true or false
            button.BackgroundColor3 = on and C.cardOn or C.card
            local stroke = cellStrokes[key]
            if stroke then
                stroke.Color = on and C.accent or C.ink
                stroke.Thickness = on and 3 or 1.5
            end
        end
    end
    local order = 0
    for dy = -2, 2 do
        for dx = -2, 2 do
            order += 1
            local key = dx .. "," .. dy
            if dx == 0 and dy == 0 then
                local me = New("TextLabel", {
                    BackgroundColor3 = C.accent,
                    Text = "Kamu",
                    TextColor3 = C.card,
                    Font = FONT,
                    TextSize = 10,
                    BorderSizePixel = 0,
                    LayoutOrder = order,
                }, gridFrame)
                Round(me, 6)
                Outline(me, 2)
            else
                local button = New("TextButton", {
                    BackgroundColor3 = C.card,
                    Text = string.format("%d,%d", dx, dy),
                    TextColor3 = C.mute,
                    Font = FONT_BODY,
                    TextSize = 9,
                    AutoButtonColor = true,
                    BorderSizePixel = 0,
                    LayoutOrder = order,
                }, gridFrame)
                Round(button, 6)
                local stroke = Outline(button, 1.5)
                button.MouseButton1Click:Connect(function()
                    cfg.farmGrid[key] = (not cfg.farmGrid[key]) or nil
                    SaveConfig()
                    PaintCells()
                end)
                cellButtons[key] = button
                cellStrokes[key] = stroke
            end
        end
    end
    PaintCells()
    table.insert(ui.refreshers, PaintCells)

    local gridButtonsRow = New("Frame", {
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundTransparency = 1,
        LayoutOrder = NextOrder(page),
    }, page)
    New("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        Padding = UDim.new(0, 8),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, gridButtonsRow)
    local function GridMiniButton(text, order2, callback)
        local button = New("TextButton", {
            Size = UDim2.fromOffset(150, 32),
            BackgroundColor3 = C.card,
            Text = text,
            TextColor3 = C.text,
            Font = FONT_BODY,
            TextSize = 12,
            BorderSizePixel = 0,
            LayoutOrder = order2,
        }, gridButtonsRow)
        Round(button, 8)
        Outline(button, 2)
        button.MouseButton1Click:Connect(callback)
        return button
    end
    GridMiniButton("Pilih semua tile", 1, function()
        for key in pairs(cellButtons) do
            cfg.farmGrid[key] = true
        end
        SaveConfig()
        PaintCells()
    end)
    GridMiniButton("Kosongkan pilihan", 2, function()
        cfg.farmGrid = {}
        SaveConfig()
        PaintCells()
    end)

    AddSection(page, "Block dari inventory")
    local selectedLabel = AddLabel(page, "", C.text, 11)
    local listBox = MakeBox(page)
    local function PaintSelected()
        local name = cfg.farmId > 0 and (ItemName(cfg.farmId) or ("Item " .. cfg.farmId)) or "belum dipilih"
        selectedLabel.Text = "Terpilih: " .. name
    end
    local function FillList()
        ClearBox(listBox)
        local items = Farm.Inventory()
        if #items == 0 then
            AddLabel(listBox, "Inventory kosong atau belum terbaca (masuk world dulu).")
            return
        end
        for _, item in ipairs(items) do
            local button = AddButton(listBox, string.format("%s  x%d", item.name, item.n), function()
                cfg.farmId = item.id
                SaveConfig()
                PaintSelected()
                FillList()
            end, cfg.farmId == item.id and C.cardOn or C.card)
            button.TextSize = 11
        end
    end
    PaintSelected()
    FillList()
    AddButton(page, "Refresh inventory", function()
        PaintSelected()
        FillList()
    end, C.accent)

    AddSection(page, "Ambil item kalau habis")
    local takeLabel = AddLabel(page, "", C.text, 11)
    local function PaintTake()
        local spot = cfg.farmTakeSpot
        if type(spot) == "table" and type(spot.x) == "number" then
            takeLabel.Text = string.format("Tile ambil: %d, %d (%s)", spot.x, spot.y, tostring(spot.world))
        else
            takeLabel.Text = "Tile ambil: belum diset (item habis = farm berhenti)"
        end
    end
    PaintTake()
    table.insert(ui.refreshers, PaintTake)
    AddButton(page, "Set tile ambil di posisiku (/settake)", function()
        local x, y = GetTile()
        local worldName = CurrentWorldName()
        if not x or worldName == "" then
            Notify("Masuk world dulu.")
            return
        end
        cfg.farmTakeSpot = { x = x, y = y, world = worldName }
        SaveConfig()
        PaintTake()
        Notify(string.format("Tile ambil diset: %d, %d", x, y))
    end, C.accent)
    AddButton(page, "Hapus tile ambil", function()
        cfg.farmTakeSpot = {}
        SaveConfig()
        PaintTake()
    end)
    AddLabel(page, "Kalau block farm habis, Auto Farm jalan ke tile ambil, mengambil item yang tergeletak di sekitarnya, "
        .. "memastikan jumlah inventory bertambah, lalu kembali ke posisi farm dan lanjut. "
        .. "Command: " .. cfg.prefix .. "settake, " .. cfg.prefix .. "settake clear.")

    AddSection(page, "Auto Drop saat penuh")
    AddToggle(page, "Auto Drop item terpilih", function() return cfg.farmDropOn end, function(on)
        cfg.farmDropOn = on
        SaveConfig()
    end)
    AddInput(page, "Drop saat jumlah >=", cfg.farmDropAt, "200", function(text, box)
        local value = tonumber(text)
        if not value then
            box.Text = tostring(cfg.farmDropAt)
            Notify("Isi angka 1 sampai 200.")
            return
        end
        cfg.farmDropAt = math.clamp(math.floor(value), 1, 200)
        box.Text = tostring(cfg.farmDropAt)
        SaveConfig()
    end)
    local dropLabel = AddLabel(page, "", C.text, 11)
    local dropBox = MakeBox(page)
    local function PaintDrop()
        local name = cfg.farmDropId > 0 and (ItemName(cfg.farmDropId) or ("Item " .. cfg.farmDropId)) or "belum dipilih"
        dropLabel.Text = "Item yang di-drop: " .. name
    end
    local function FillDrop()
        ClearBox(dropBox)
        local items = Farm.Inventory()
        if #items == 0 then
            AddLabel(dropBox, "Inventory kosong atau belum terbaca (masuk world dulu).")
            return
        end
        for _, item in ipairs(items) do
            local button = AddButton(dropBox, string.format("%s  x%d", item.name, item.n), function()
                cfg.farmDropId = item.id
                SaveConfig()
                PaintDrop()
                FillDrop()
            end, cfg.farmDropId == item.id and C.cardOn or C.card)
            button.TextSize = 11
        end
    end
    PaintDrop()
    FillDrop()
    AddButton(page, "Refresh daftar item drop", function()
        PaintDrop()
        FillDrop()
    end, C.accent)
    local spotLabel = AddLabel(page, "", C.text, 11)
    local function PaintSpot()
        local spot = cfg.farmDropSpot
        if type(spot) == "table" and type(spot.x) == "number" then
            spotLabel.Text = string.format("Tile drop: %d, %d (%s)", spot.x, spot.y, tostring(spot.world))
        else
            spotLabel.Text = "Tile drop: belum diset (drop di tempat)"
        end
    end
    PaintSpot()
    table.insert(ui.refreshers, PaintSpot)
    AddButton(page, "Set tile drop di posisiku (/set)", function()
        local x, y = GetTile()
        local worldName = CurrentWorldName()
        if not x or worldName == "" then
            Notify("Masuk world dulu.")
            return
        end
        cfg.farmDropSpot = { x = x, y = y, world = worldName }
        SaveConfig()
        PaintSpot()
        Notify(string.format("Tile drop diset: %d, %d", x, y))
    end, C.accent)
    AddButton(page, "Hapus tile drop", function()
        cfg.farmDropSpot = {}
        SaveConfig()
        PaintSpot()
    end)
    AddLabel(page, "Saat jumlah item terpilih mencapai batas (slot game maksimal 200), Auto Farm jalan ke tile drop, "
        .. "drop item itu, lalu kembali dan lanjut farm. Tanpa tile drop, item di-drop di tempat farm. "
        .. "Command: " .. cfg.prefix .. "set (di tile yang diinginkan), " .. cfg.prefix .. "set clear.")

    AddSection(page, "Status")
    local labels = AddRows(page, {
        { key = "status", label = "Status" },
        { key = "cycles", label = "Siklus" },
        { key = "dropped", label = "Di-drop" },
        { key = "taken", label = "Diambil (restock)" },
        { key = "placed", label = "Place" },
        { key = "broken", label = "Break" },
        { key = "picked", label = "Collect" },
        { key = "missed", label = "Belum terambil" },
    })
    local function PaintStats()
        labels.status.Text = Farm.status
        labels.cycles.Text = tostring(Farm.stats.cycles)
        labels.dropped.Text = tostring(Farm.stats.dropped or 0)
        labels.taken.Text = tostring(Farm.stats.taken or 0)
        labels.placed.Text = tostring(Farm.stats.placed)
        labels.broken.Text = tostring(Farm.stats.broken)
        labels.picked.Text = tostring(Farm.stats.picked)
        labels.missed.Text = tostring(Farm.stats.missed or 0)
    end
    PaintStats()
    table.insert(ui.refreshers, PaintStats)
    task.spawn(function()
        while labels.status.Parent do
            task.wait(0.4)
            if page.Visible then
                pcall(PaintStats)
            end
        end
    end)
    AddLabel(page, "Pilih tile hijau, pilih block, lalu nyalakan Auto Farm. Area dikunci di posisi saat dinyalakan. "
        .. "Siklus: place, break sampai pecah, collect. Command: " .. cfg.prefix .. "af, "
        .. cfg.prefix .. "afdelay <detik>, " .. cfg.prefix .. "afid <nama|id>")
end

-- Halaman: Visual ------------------------------------------------------
----------------------------------------------------------------------
-- IDENTITAS PALSU (nama ID Growlock & title) -- tampilan LOKAL saja
-- Cara kerja game (dipelajari dari Growlocks.lua):
--  * Label nama di atas karakter dibuat ulang (redraw) dari
--      Roles.tagText(Roles.nameOf(player), userId) .. Roles.guildTag(userId)
--    dan dipanggil lagi tiap atribut Nick / GameName / Title / WornTitle /
--    DrTitle / Undercover berubah. Warna & animasi memakai Roles.titleOf /
--    Roles.titleColor / Roles.tagColor (salinan fungsinya disimpan di tabel label).
--  * Nama yang sama dipakai di: chat /me, daftar /who, pesan World Lock, Flex.
--  * Jenis title yang disebut langsung di kode game: "legend", "sponsor",
--    "verified", "og" (nama beranimasi), "cc" (nama pelangi di /me), ditambah
--    title teks bebas yang diberikan staff, tag staff (admin/dev/owner/mod),
--    WornTitle dan DrTitle. Daftar LENGKAP ada di modul Roles + ReplicatedStorage
--    .TitleList, jadi dibaca saat runtime (tombol "Cek daftar title").
--  * Server tidak dikabari apa pun: pemain lain tetap melihat nama aslimu.
----------------------------------------------------------------------
local Identity = {
    active = false,
    name = nil,        -- nama palsu yang sedang dipakai (nil = nama asli)
    kind = nil,        -- nil (title asli) | "none" | "id" | "text"
    value = nil,
    hidden = false,
    patched = false,
    orig = {},
    labels = {},
    labelOrig = {},
    scanAt = 0,
    nickSaved = false,
    nickOrig = nil,
    titles = nil,
}
local HIDDEN_NAME = "[HIDDEN]"
local GAME_TITLES = { "legend", "sponsor", "verified", "og", "cc" }

-- Kumpulkan jenis title: yang disebut kode game + yang ditemukan di Roles / TitleList
function Identity.Titles(force)
    if Identity.titles and not force then
        return Identity.titles
    end
    local seen, list = {}, {}
    local function add(id, source)
        if type(id) == "string" and id ~= "" and #id <= 32 and not seen[id:lower()] then
            seen[id:lower()] = true
            table.insert(list, { id = id, source = source })
        end
    end
    for _, id in ipairs(GAME_TITLES) do
        add(id, "kode game")
    end
    local roles = Info.Roles()
    if type(roles) == "table" then
        for key, value in pairs(roles) do
            if type(key) == "string" and type(value) == "table" then
                local lower = key:lower()
                if lower:find("title", 1, true) or lower:find("badge", 1, true) then
                    for k, v in pairs(value) do
                        if type(k) == "string" then
                            add(k, "Roles." .. key)
                        elseif type(v) == "string" then
                            add(v, "Roles." .. key)
                        end
                    end
                end
            end
        end
    end
    local titleList = ReplicatedStorage:FindFirstChild("TitleList")
    if titleList then
        local ok, attrs = pcall(function()
            return titleList:GetAttributes()
        end)
        if ok and type(attrs) == "table" then
            for _, value in pairs(attrs) do
                add(value, "TitleList")
            end
        end
    end
    Identity.titles = list
    return list
end

-- Awalan title teks bebas. Boleh pakai kode warna game (`2hijau`` dst).
local function TitlePrefix(text)
    if text:find("`", 1, true) then
        return text .. " "
    end
    return "`2" .. text .. "`` "
end

-- Hitung nama & title yang sedang aktif dari cfg
local function IdResolve()
    Identity.hidden = cfg.idHidden == true
    if Identity.hidden then
        Identity.name = HIDDEN_NAME
    else
        local name = Trim(cfg.idName or "")
        Identity.name = name ~= "" and name or nil
    end
    local text = Trim(cfg.idTitle or "")
    Identity.kind, Identity.value = nil, nil
    if text ~= "" then
        if text:lower() == "none" then
            Identity.kind = "none"
        else
            for _, entry in ipairs(Identity.Titles()) do
                if entry.id:lower() == text:lower() then
                    Identity.kind, Identity.value = "id", entry.id
                    break
                end
            end
            if not Identity.kind then
                Identity.kind, Identity.value = "text", text
            end
        end
    end
end

-- Bungkus fungsi Roles (tabel Roles dipakai bersama; game memanggil lewat tabel itu)
function Identity.Patch()
    if Identity.patched then
        return true
    end
    local roles = Info.Roles()
    if type(roles) ~= "table" then
        return false
    end
    local o = Identity.orig
    for _, key in ipairs({ "nameOf", "titleOf", "titleColor", "tagText", "guildTag" }) do
        if type(roles[key]) == "function" then
            o[key] = roles[key]
        end
    end
    local function install(key, fn)
        if not o[key] then
            return
        end
        local ok = pcall(function()
            roles[key] = fn
        end)
        if not ok and setreadonly then
            pcall(setreadonly, roles, false)
            pcall(function()
                roles[key] = fn
            end)
        end
    end
    install("nameOf", function(player, ...)
        if Identity.active and Identity.name and player == Player then
            return Identity.name
        end
        return o.nameOf(player, ...)
    end)
    install("titleOf", function(userId, ...)
        if Identity.active and userId == Player.UserId then
            if Identity.kind == "id" then
                return Identity.value
            elseif Identity.kind == "none" or Identity.kind == "text" then
                return nil
            end
        end
        return o.titleOf(userId, ...)
    end)
    install("titleColor", function(userId, ...)
        if Identity.active and userId == Player.UserId
            and (Identity.kind == "none" or Identity.kind == "text") then
            return nil
        end
        return o.titleColor(userId, ...)
    end)
    install("tagText", function(name, userId, ...)
        if Identity.active and userId == Player.UserId
            and (Identity.kind == "none" or Identity.kind == "text") then
            -- title asli dibuang; tag bawaan tidak ikut. Title teks jadi awalan nama.
            local prefix = Identity.kind == "text" and TitlePrefix(Identity.value) or ""
            return prefix .. tostring(name)
        end
        return o.tagText(name, userId, ...)
    end)
    install("guildTag", function(userId, ...)
        if Identity.active and Identity.hidden and userId == Player.UserId then
            return ""
        end
        return o.guildTag(userId, ...)
    end)
    Identity.patched = true
    return true
end

-- Label nama menyimpan SALINAN titleOf/titleColor (diambil saat game mulai), jadi
-- salinan itu juga dibungkus. Tabel label dicari lewat getgc.
function Identity.PatchLabels()
    if not getgcFn or os.clock() - Identity.scanAt < 8 then
        return
    end
    Identity.scanAt = os.clock()
    local roles = Info.Roles()
    if type(roles) ~= "table" then
        return
    end
    for _, t in ipairs(getgcFn(true)) do
        if type(t) == "table" and not Identity.labelOrig[t] then
            local ok, isLabel = pcall(function()
                return type(rawget(t, "titleOf")) == "function"
                    and type(rawget(t, "redraw")) == "function"
                    and type(rawget(t, "stillTags")) == "table"
            end)
            if ok and isLabel then
                Identity.labelOrig[t] = { titleOf = rawget(t, "titleOf"), titleColor = rawget(t, "titleColor") }
                table.insert(Identity.labels, t)
                pcall(function()
                    t.titleOf = function(userId, ...)
                        return roles.titleOf(userId, ...)
                    end
                    if type(Identity.labelOrig[t].titleColor) == "function" then
                        t.titleColor = function(userId, ...)
                            return roles.titleColor(userId, ...)
                        end
                    end
                end)
            end
        end
    end
end

-- Terapkan semua pengaturan (dipanggil tiap pengaturan berubah)
function Identity.Apply()
    Identity.active = cfg.idOn == true
    IdResolve()
    if Identity.active then
        Identity.Patch()
        Identity.PatchLabels()
    end
    -- atribut Nick lokal: dipakai beberapa UI game langsung (atribut tidak dikirim ke server)
    if Identity.active and Identity.name then
        if not Identity.nickSaved then
            Identity.nickSaved = true
            Identity.nickOrig = Player:GetAttribute("Nick")
        end
        pcall(Player.SetAttribute, Player, "Nick", Identity.name)
    elseif Identity.nickSaved then
        Identity.nickSaved = false
        pcall(Player.SetAttribute, Player, "Nick", Identity.nickOrig)
    end
    for _, label in ipairs(Identity.labels) do
        pcall(function()
            label.title = nil
            label.redraw()
        end)
    end
end

-- Teks pratinjau (tanpa kode warna)
function Identity.Preview()
    if not cfg.idOn then
        return "Mati. Nama & title asli dipakai."
    end
    local name = Identity.name or Player.DisplayName
    local title = ""
    if Identity.kind == "text" then
        title = (Identity.value:gsub("`.", ""):gsub("`", "")) .. " "
    elseif Identity.kind == "id" then
        title = "<" .. Identity.value .. "> "
    elseif Identity.kind == "none" then
        title = "(tanpa title) "
    else
        title = "(title asli) "
    end
    return title .. name
end


local function BuildVisualPage(page)
    AddSection(page, "Item Visual")
    AddLabel(page, "Tekan item untuk memasukkannya ke inventory, tekan lagi untuk menghapus. "
        .. "Pakaian bisa kamu equip dan unequip sendiri dari inventory game. "
        .. "Hanya tampilan di layarmu: server tidak punya item ini, jadi tidak bisa ditaruh, di-drop, atau di-trade.")
    local query = ""
    local cats = { "semua", "pakaian", "block", "lock", "seed", "alat" }
    local catIndex = 1
    local box

    local function Fill()
        ClearBox(box)
        local list = Visual.Items()
        if not list then
            AddLabel(box, "ItemDB game belum terbaca (masuk world dulu).")
            return
        end
        local shown, q, cat = 0, query:lower(), cats[catIndex]
        for _, entry in ipairs(list) do
            if (cat == "semua" or entry.cat == cat) and (q == "" or entry.lower:find(q, 1, true)) then
                shown += 1
                if shown > 40 then
                    AddLabel(box, "Masih banyak, persempit pencarian (maks 40 ditampilkan).")
                    break
                end
                local granted = Visual.Granted(entry.id)
                local label = (granted > 0 and string.format("[ADA x%d] ", granted) or "") .. entry.name .. "  (" .. entry.cat .. ")"
                local button = AddButton(box, label, function()
                    if Visual.Granted(entry.id) > 0 then
                        Visual.Take(entry.id)
                    else
                        Visual.Give(entry.id, cfg.visualAmount)
                    end
                    Fill()
                end, granted > 0 and C.cardOn or C.card)
                button.TextSize = 11
            end
        end
        if shown == 0 then
            AddLabel(box, "Tidak ada item yang cocok.")
        end
    end

    AddInput(page, "Cari item", "", "nama item", function(text)
        query = Trim(text)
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
end

-- Halaman: Identitas (nama & title palsu) --------------------------------
local function BuildIdentityPage(page)
    AddSection(page, "Nama & Title Palsu")
    AddLabel(page, "Hanya tampilan di layarmu. Pemain lain tetap melihat nama & title aslimu. "
        .. "Berlaku untuk label di atas karakter, chat, dan daftar pemain di game.")
    local preview
    local function Refresh()
        Identity.Apply()
        SaveConfig()
        if preview then
            preview.Text = "Tampilan: " .. Identity.Preview()
        end
    end
    AddToggle(page, "Identitas palsu", function()
        return cfg.idOn == true
    end, function(on)
        cfg.idOn = on
        Refresh()
    end)
    preview = AddLabel(page, "Tampilan: " .. Identity.Preview(), C.text, 11)
    AddInput(page, "Nama ID Growlock", cfg.idName or "", "nama palsu", function(text, inputBox)
        cfg.idName = Trim(text)
        cfg.idHidden = false
        inputBox.Text = cfg.idName
        Refresh()
    end)
    AddToggle(page, "Sembunyikan nama [HIDDEN]", function()
        return cfg.idHidden == true
    end, function(on)
        cfg.idHidden = on
        if on then
            cfg.idOn = true
        end
        Refresh()
    end)
    AddSection(page, "Title")
    AddInput(page, "Title (id / teks / none)", cfg.idTitle or "", "kosong = title asli", function(text, inputBox)
        cfg.idTitle = Trim(text)
        inputBox.Text = cfg.idTitle
        Refresh()
    end)
    AddButton(page, "Title asli (reset)", function()
        cfg.idTitle = ""
        Refresh()
    end)
    AddButton(page, "Tanpa title", function()
        cfg.idTitle = "none"
        cfg.idOn = true
        Refresh()
    end)
    AddLabel(page, "Teks bebas boleh pakai kode warna game: `2hijau`` `4merah`` `wputih``.", C.text, 10)
    AddSection(page, "Jenis title")
    local box = MakeBox(page)
    AddButton(page, "Cek daftar title", function()
        Identity.Titles(true)
        ClearBox(box)
        for _, entry in ipairs(Identity.Titles()) do
            local b = AddButton(box, entry.id .. "  (" .. entry.source .. ")", function()
                cfg.idTitle = entry.id
                cfg.idOn = true
                Refresh()
            end)
            b.TextSize = 11
        end
    end)
    for _, entry in ipairs(Identity.Titles()) do
        local b = AddButton(box, entry.id .. "  (" .. entry.source .. ")", function()
            cfg.idTitle = entry.id
            cfg.idOn = true
            Refresh()
        end)
        b.TextSize = 11
    end
end

-- Halaman: Update Log ---------------------------------------------------
local function BuildLogPage(page)
    for _, entry in ipairs(UPDATE_LOG) do
        AddSection(page, entry.version .. (entry.date and ("  (" .. entry.date .. ")") or ""))
        for _, note in ipairs(entry.notes) do
            AddLabel(page, "- " .. note, C.text, 10)
        end
    end
end

-- Halaman: Dirt Farm ----------------------------------------------------
local function BuildDirtPage(page)
    AddSection(page, "Auto Dirt Farm")
    AddToggle(page, "Auto Dirt Farm", function() return Dirt.on end, function(on)
        if on then
            Dirt.Start()
        else
            Dirt.Stop("Dimatikan")
        end
    end)
    AddToggle(page, "Place dirt setelah dig", function() return cfg.dirtPlace end, function(on)
        cfg.dirtPlace = on
        SaveConfig()
    end)
    AddToggle(page, "Tanam & panen kalau dirt habis", function() return cfg.dirtSeed end, function(on)
        cfg.dirtSeed = on
        SaveConfig()
    end)
    AddToggle(page, "Auto Collect", function() return cfg.dirtCollect end, function(on)
        cfg.dirtCollect = on
        SaveConfig()
    end)

    AddSection(page, "Pengaturan")
    AddInput(page, "Delay break/place (dtk)", cfg.dirtDelay, "0.22", function(text, box)
        local value = tonumber(text)
        if not value then
            box.Text = tostring(cfg.dirtDelay)
            Notify("Isi angka, minimal 0.01.")
            return
        end
        cfg.dirtDelay = math.clamp(value, 0.01, 5)
        box.Text = tostring(cfg.dirtDelay)
        SaveConfig()
    end)
    AddInput(page, "Jumlah seed ditanam", cfg.dirtSeedCount, "30", function(text, box)
        local value = tonumber(text)
        if not value then
            box.Text = tostring(cfg.dirtSeedCount)
            Notify("Isi angka 20 sampai 50.")
            return
        end
        cfg.dirtSeedCount = math.clamp(math.floor(value), 1, 50)
        box.Text = tostring(cfg.dirtSeedCount)
        SaveConfig()
    end)
    AddInput(page, "ID block dirt (0=auto)", cfg.dirtId, "0", function(text, box)
        local value = tonumber(text)
        cfg.dirtId = (value and value >= 0) and math.floor(value) or 0
        box.Text = tostring(cfg.dirtId)
        SaveConfig()
    end)
    AddInput(page, "ID dirt seed (0=auto)", cfg.dirtSeedId, "0", function(text, box)
        local value = tonumber(text)
        cfg.dirtSeedId = (value and value >= 0) and math.floor(value) or 0
        box.Text = tostring(cfg.dirtSeedId)
        SaveConfig()
    end)
    AddLabel(page, "Game membatasi pukulan minimal 0.22 dtk dan place minimal 0.2 dtk; delay di bawah itu otomatis dinaikkan.")

    AddSection(page, "Status")
    local labels = AddRows(page, {
        { key = "status", label = "Status" },
        { key = "rows", label = "Baris dig" },
        { key = "broken", label = "Break" },
        { key = "placed", label = "Place dirt" },
        { key = "planted", label = "Seed ditanam" },
        { key = "harvested", label = "Dipanen" },
        { key = "picked", label = "Collect" },
        { key = "ids", label = "Dirt / Seed" },
    })
    local function PaintStats()
        local st = Dirt.stats
        labels.status.Text = Dirt.status
        labels.rows.Text = tostring(st.rows)
        labels.broken.Text = tostring(st.broken)
        labels.placed.Text = tostring(st.placed)
        labels.planted.Text = tostring(st.planted)
        labels.harvested.Text = tostring(st.harvested)
        labels.picked.Text = tostring(st.picked)
        local blockId, seedId = Dirt.BlockId and Dirt.BlockId(), Dirt.SeedId and Dirt.SeedId()
        labels.ids.Text = string.format("%s / %s",
            blockId and (ItemName(blockId) or blockId) or "-", seedId and (ItemName(seedId) or seedId) or "-")
    end
    PaintStats()
    table.insert(ui.refreshers, PaintStats)
    task.spawn(function()
        while labels.status.Parent do
            task.wait(0.5)
            if page.Visible then
                pcall(PaintStats)
            end
        end
    end)
    AddLabel(page, "Berdiri di baris paling atas (lantai tidak bolong), siapkan Dirt Seed (20-50) di inventory, lalu nyalakan. "
        .. "Alur: jalan ke ujung, break 2 blok bawah, break lurus sampai ujung (background ikut), break 1 blok atas, "
        .. "turun lagi, sampai bedrock. Lalu respawn, place dirt dari bawah ke atas. Dirt habis: tanam seed, tunggu matang, panen. "
        .. "Command: " .. cfg.prefix .. "df on/off")
end

local function BuildTDPage(page)
    AddSection(page, "T&D (Take & Drop)")
    AddToggle(page, "T&D (ambil lalu drop)", function() return TD.on end, function(on)
        if on then
            TD.Start()
        else
            TD.Stop("Dimatikan")
        end
    end)

    -- 1) render world + pilih item
    AddSection(page, "1. Render world, pilih item")
    local summary = AddLabel(page, "Belum di-render. Tekan Render World.", C.text, 11)
    local box = MakeBox(page)
    local Paint
    Paint = function()
        ClearBox(box)
        local det = TD.detected
        if not det then
            summary.Text = "Belum di-render. Tekan Render World."
            return
        end
        if #det.list == 0 then
            summary.Text = "Render: tidak ada item di tanah."
            AddLabel(box, "World bersih, tidak ada drop yang bisa diambil.")
            return
        end
        local tiles = 0
        for _, entry in ipairs(det.list) do
            tiles += #entry.tileList
        end
        summary.Text = string.format("Render: %d jenis item di %d tile. Tekan item untuk pilih / batal.", #det.list, tiles)
        for _, entry in ipairs(det.list) do
            local picked = TD.IsSelected(entry.id)
            local button = AddButton(box, string.format("%s %s  x%d  (%d tile)",
                picked and "[x]" or "[ ]", entry.name, entry.amount, #entry.tileList), function()
                TD.Toggle(entry.id)
                Paint()
            end, picked and C.cardOn or C.card)
            button.TextSize = 11
            if picked then
                AddLabel(box, "    Tile: " .. TD.TileText(entry), C.text, 10)
            end
        end
    end
    AddButton(page, "Render World (deteksi item & tile)", function()
        local det, reason = TD.Render()
        if not det then
            Notify("Render gagal: " .. tostring(reason))
        end
        Paint()
    end, C.accent)
    Paint()

    -- 2) item terpilih
    AddSection(page, "2. Item yang di-take")
    local selLabel = AddLabel(page, "", C.text, 11)
    local function PaintSelected()
        local list = TD.SelectedList()
        if #list == 0 then
            selLabel.Text = "Belum ada item dipilih."
            return
        end
        local lines = {}
        for _, id in ipairs(list) do
            local have = RealCount(id)
            local entry = TD.detected and TD.detected.byId[id]
            table.insert(lines, string.format("%s | punya %s | di world: %s",
                tostring(ItemName(id) or ("Item " .. id)),
                have ~= nil and tostring(have) or "?",
                entry and (tostring(#entry.tileList) .. " tile") or "-"))
        end
        selLabel.Text = table.concat(lines, "\n")
    end
    PaintSelected()
    table.insert(ui.refreshers, PaintSelected)
    AddInput(page, "Tambah item (nama / ID)", "", "dirt", function(text, box2)
        local query = Trim(text)
        local id = tonumber(query) or (query ~= "" and FindItemIdByName(query)) or nil
        if id and id ~= 112 then
            local on = TD.Toggle(id)
            Notify((on and "T&D ditambah: " or "T&D dibuang: ") .. tostring(ItemName(id) or id))
            PaintSelected()
            Paint()
        else
            Notify("Item tidak ditemukan: " .. query)
        end
        box2.Text = ""
    end)
    AddButton(page, "Kosongkan pilihan item", function()
        TD.Clear()
        PaintSelected()
        Paint()
    end)

    -- 3) tile drop
    AddSection(page, "3. Tile drop (/sett&d)")
    local spotLabel = AddLabel(page, "", C.text, 11)
    local function PaintSpot()
        local spot = cfg.tdSpot
        if type(spot) == "table" and type(spot.x) == "number" then
            spotLabel.Text = string.format("Tile drop: %d, %d (%s)", spot.x, spot.y, tostring(spot.world))
        else
            spotLabel.Text = "Tile drop: belum diset (wajib sebelum T&D dinyalakan)"
        end
    end
    PaintSpot()
    table.insert(ui.refreshers, PaintSpot)
    AddButton(page, "Set tile drop di posisiku (/sett&d)", function()
        local x, y = GetTile()
        local worldName = CurrentWorldName()
        if not x or worldName == "" then
            Notify("Masuk world dulu.")
            return
        end
        cfg.tdSpot = { x = x, y = y, world = worldName }
        SaveConfig()
        PaintSpot()
        Notify(string.format("Tile drop T&D diset: %d, %d", x, y))
    end, C.accent)
    AddButton(page, "Hapus tile drop", function()
        cfg.tdSpot = {}
        SaveConfig()
        PaintSpot()
    end)

    AddSection(page, "Pengaturan")
    AddInput(page, "Drop saat jumlah >=", cfg.tdAt, "200", function(text, box2)
        local value = tonumber(text)
        if not value then
            box2.Text = tostring(cfg.tdAt)
            Notify("Isi angka 1 sampai 200.")
            return
        end
        cfg.tdAt = math.clamp(math.floor(value), 1, 200)
        box2.Text = tostring(cfg.tdAt)
        SaveConfig()
    end)

    AddSection(page, "Status")
    local labels = AddRows(page, {
        { key = "status", label = "Status" },
        { key = "tiles", label = "Tile berisi item" },
        { key = "picked", label = "Diambil" },
        { key = "dropped", label = "Di-drop" },
    })
    local function PaintStats()
        local st = TD.stats
        labels.status.Text = TD.status
        labels.tiles.Text = tostring(st.tiles)
        labels.picked.Text = tostring(st.picked)
        labels.dropped.Text = tostring(st.dropped)
    end
    PaintStats()
    table.insert(ui.refreshers, PaintStats)
    task.spawn(function()
        local tick = 0
        while labels.status.Parent do
            task.wait(0.5)
            tick += 1
            if page.Visible then
                pcall(PaintStats)
                if TD.on and tick % 4 == 0 then
                    pcall(Paint)
                    pcall(PaintSelected)
                end
            end
        end
    end)
    AddLabel(page, "Cara pakai: Render World, tekan item yang mau di-take, berdiri di tile drop lalu /sett&d, "
        .. "nyalakan T&D. Karakter jalan ke tile berisi item pilihan, tunggu game mengambilnya, dan kalau "
        .. "jumlahnya sudah 200 jalan ke tile drop, drop, lalu kembali. "
        .. "Command: " .. cfg.prefix .. "td on/off, " .. cfg.prefix .. "sett&d, " .. cfg.prefix .. "tdrender, "
        .. cfg.prefix .. "tditem <nama/id>")
end

-- Halaman: Boss (info baca-saja) ----------------------------------------
local function BuildBossPage(page)
    AddSection(page, "Info Boss (baca-saja)")
    AddLabel(page, "Panel hub sendiri, bukan EditBossUI game. Isinya cuma data yang server kirim "
        .. "ke lu sebagai player: event BossSync, BossNoBuild, nama world. Reward baru kebaca "
        .. "setelah satu pertarungan selesai, karena server baru ngirim result saat itu. "
        .. "Id item di result diterjemahkan otomatis jadi nama item (bertanda ?).", C.mute, 10)
    local status = AddLabel(page, "", C.text, 11)
    local hookLabel = AddLabel(page, "", C.mute, 10)
    AddSection(page, "Hasil terakhir")
    local resultLabel = AddLabel(page, "", C.text, 10)
    AddSection(page, "Catatan BossSync (terbaru di atas, maks 50)")
    local box = MakeBox(page)
    local function Paint()
        local world = CurrentWorldName()
        status.Text = "World: " .. (world ~= "" and world or "(belum masuk world)")
            .. "   |   BossNoBuild: " .. (Boss.noBuild == nil and "belum kebaca"
                or (Boss.noBuild and "AKTIF (boss jalan, build dilarang)" or "mati"))
        hookLabel.Text = "Hook: " .. Boss.hook .. "   |   Event tercatat: " .. #Boss.log
        resultLabel.Text = Boss.lastResult
            and ("[" .. Boss.lastResult.time .. "] " .. Boss.lastResult.world .. ": " .. Boss.lastResult.text)
            or "Belum ada result. Selesaikan satu pertarungan boss manual dulu, reward-nya muncul di sini."
        ClearBox(box)
        if #Boss.log == 0 then
            AddLabel(box, "Belum ada data boss — masuk world boss / selesaikan satu pertarungan dulu.", C.mute, 11)
        else
            for _, entry in ipairs(Boss.log) do
                AddLabel(box, "[" .. entry.time .. "] " .. entry.kind .. " @ " .. entry.world
                    .. "\n" .. entry.text, C.text, 10)
            end
        end
    end
    Boss.onUpdate = Paint
    AddButton(page, "Salin semua catatan boss", function()
        if #Boss.log == 0 then
            Notify("Belum ada catatan boss buat disalin.")
            return
        end
        local lines = {}
        for _, entry in ipairs(Boss.log) do
            table.insert(lines, "[" .. entry.time .. "] " .. entry.kind .. " @ " .. entry.world .. " " .. entry.text)
        end
        if setclipboard then
            local ok = pcall(setclipboard, table.concat(lines, "\n"))
            Notify(ok and ("Catatan boss disalin (" .. #lines .. " event).") or "Salin gagal, executor nolak setclipboard.")
        else
            Notify("Executor ini tidak punya setclipboard.")
        end
    end)
    AddButton(page, "Bersihkan catatan boss", function()
        Boss.log = {}
        Boss.lastResult = nil
        Paint()
    end)
    AddLabel(page, "Command: " .. cfg.prefix .. "boss buat buka tab ini, " .. cfg.prefix .. "boss clear buat bersihkan.", C.mute, 10)
    Paint()
    table.insert(ui.refreshers, Paint)
end

local TABS = {
    { id = "move", label = "Fitur", build = BuildMovePage },
    { id = "farm", label = "Farm", build = BuildFarmPage },
    { id = "dirt", label = "Dirt", build = BuildDirtPage },
    { id = "td", label = "T&D", build = BuildTDPage },
    { id = "visual", label = "Visual", build = BuildVisualPage },
    { id = "identity", label = "Nama", build = BuildIdentityPage },
    { id = "drop", label = "Drop", build = BuildDropPage },
    { id = "profile", label = "Info", build = BuildProfilePage },
    { id = "boss", label = "Boss", build = BuildBossPage },
    { id = "log", label = "Log", build = BuildLogPage },
    { id = "setting", label = "Setting", build = BuildSettingsPage },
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
        SwitchTab(tabId or ui.active or "move")
        return
    end
    local viewport = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(800, 600)
    -- landscape: lebar sekitar 60% layar, tinggi sekitar 64%, tidak pernah memenuhi layar
    local width = math.clamp(math.floor(viewport.X * 0.6), 380, 580)
    local height = math.clamp(math.floor(viewport.Y * 0.64), 250, 340)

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
        Text = "PeexHubs | GrowLock v0.27",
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
    SwitchTab(tabId or "move")
end

local function ToggleWindow()
    if ui.window and ui.window.Parent and ui.window.Visible then
        ui.window.Visible = false
    else
        OpenWindow()
    end
end
genv.GrowlockToolsReopen = ToggleWindow

local function BuildLauncher()
    local button = New("TextButton", {
        Name = "Launcher",
        Position = UDim2.new(0, 8, 0.5, -16),
        Size = UDim2.fromOffset(32, 32),
        BackgroundColor3 = C.header,
        Text = "PH",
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

    if command == "cd" then
        local amount, lock = nil, nil
        for _, word in ipairs(args) do
            local number = tonumber(word)
            if number then
                amount = number
            else
                lock = ParseLock(word) or lock
            end
        end
        if not amount then
            local current = LockByKey(cfg.lock)
            local id = ResolveLock(current)
            local have = id and CountItem(id)
            Notify(string.format("Pakai: %scd <jumlah> [lock]. Lock sekarang: %s (punya %s)",
                prefix, current.name, have ~= nil and tostring(have) or "?"))
        else
            DropLock(amount, lock)
        end
        return true

    elseif command == "cdset" or command == "cdlock" then
        local lock = ParseLock(args[1])
        if not lock then
            Notify("Lock tidak dikenal. Pilih: wl, dl, bgl, small, big, huge")
        else
            cfg.lock = lock.key
            SaveConfig()
            local id = ResolveLock(lock)
            Notify(string.format("Lock /cd: %s (id %s)", lock.name, id and tostring(id) or "tidak ketemu"))
            for _, refresh in ipairs(ui.refreshers) do
                pcall(refresh)
            end
        end
        return true

    elseif command == "cdid" then
        local lock = ParseLock(args[1])
        local id = tonumber(args[2])
        if not lock or not id then
            Notify("Contoh: " .. prefix .. "cdid wl 242")
        else
            cfg.lockIds[lock.key] = id
            lockCache[lock.key] = nil
            SaveConfig()
            Notify(string.format("ID %s diset ke %d (%s)", lock.name, id, ItemName(id) or "?"))
        end
        return true

    elseif command == "ctp" or command == "clicktp" then
        SetClickTp(WantedState(args[1], cfg.clickTp))
        return true

    elseif command == "seeddrop" or command == "sdall" then
        if WantedState(args[1], SeedDrop.on) then
            SeedDrop.Start()
        else
            SeedDrop.Stop("Dimatikan")
        end
        for _, refresh in ipairs(ui.refreshers) do
            pcall(refresh)
        end
        return true

    elseif command == "seedblock" then
        local query = Trim(rest)
        if query:lower() == "clear" or query:lower() == "hapus" then
            SeedDrop.ClearBlock()
            Notify("Seed yang diblokir dikosongkan.")
        elseif query == "" then
            local list = SeedDrop.BlockList()
            if #list == 0 then
                Notify("Belum ada seed yang diblokir.")
            else
                local names = {}
                for _, id in ipairs(list) do
                    table.insert(names, tostring(ItemName(id) or id))
                end
                Notify("Seed diblokir: " .. table.concat(names, ", "))
            end
        else
            local db = GetItemDB()
            local id = tonumber(query)
            if not id and db then
                local want = query:lower()
                local partialId, partialLen = nil, math.huge
                for itemId, def in pairs(db) do
                    if type(itemId) == "number" and type(def) == "table" and def.kind == "seed"
                        and type(def.name) == "string" then
                        local lower = def.name:lower()
                        if lower == want then
                            id = itemId
                            break
                        end
                        if lower:find(want, 1, true) and #lower < partialLen then
                            partialId, partialLen = itemId, #lower
                        end
                    end
                end
                id = id or partialId
            end
            local def = id and db and db[id]
            if id and type(def) == "table" and def.kind == "seed" then
                local okAdd, added = SeedDrop.ToggleBlock(id)
                if okAdd then
                    Notify((added and "Diblokir: " or "Dibuka lagi: ") .. tostring(ItemName(id) or id))
                end
            else
                Notify("Seed tidak ditemukan: " .. query)
            end
        end
        for _, refresh in ipairs(ui.refreshers) do
            pcall(refresh)
        end
        return true

    elseif command == "noclip" or command == "nc" or command == "ghost" then
        if WantedState(args[1], Noclip.on) then
            Noclip.Start()
        else
            Noclip.Stop()
        end
        for _, refresh in ipairs(ui.refreshers) do
            pcall(refresh)
        end
        return true

    elseif command == "zoom" or command == "zo" then
        local value = tonumber(args[1])
        if value then
            cfg.zoomMin = math.clamp(value, 0.05, 0.6)
            cfg.zoomOn = true
            SaveConfig()
            Zoom.Start()
            Zoom.Apply()
            Notify("Zoom min: " .. cfg.zoomMin)
        elseif WantedState(args[1], Zoom.on) then
            cfg.zoomOn = true
            SaveConfig()
            Zoom.Start()
        else
            cfg.zoomOn = false
            SaveConfig()
            Zoom.Stop()
        end
        for _, refresh in ipairs(ui.refreshers) do
            pcall(refresh)
        end
        return true

    elseif command == "lp" or command == "longpunch" then
        local value = tonumber(args[1])
        if value then
            cfg.punchRange = math.clamp(value, 3, 40)
            cfg.punchOn = true
            SaveConfig()
            LongPunch.Start()
            Notify("Jarak punch: " .. cfg.punchRange .. " tile")
        elseif WantedState(args[1], LongPunch.on) then
            cfg.punchOn = true
            SaveConfig()
            LongPunch.Start()
        else
            cfg.punchOn = false
            SaveConfig()
            LongPunch.Stop()
        end
        for _, refresh in ipairs(ui.refreshers) do
            pcall(refresh)
        end
        return true

    elseif command == "gstatus" or command == "status" then
        cam = nil
        Notify(Diag())
        return true

    elseif command == "god" or command == "godmode" then
        if WantedState(args[1], godOn) then
            StartGod()
        else
            StopGod()
        end
        return true

    elseif command == "pinfo" or command == "pi" or command == "playerinfo" then
        if rest == "" then
            OpenWindow("profile")
        else
            local found = Info.Find(rest)
            if found then
                Info.Select(found)
                OpenWindow("profile")
                Notify(Info.PlayerSummary(found))
            else
                Notify("Pemain tidak ditemukan: " .. rest)
            end
        end
        return true

    elseif command == "fakename" or command == "fn" then
        local name = Trim(rest)
        if name == "" or name:lower() == "off" then
            cfg.idName, cfg.idHidden = "", false
        elseif name:lower() == "hidden" then
            cfg.idHidden, cfg.idOn = true, true
        else
            cfg.idName, cfg.idHidden, cfg.idOn = name, false, true
        end
        Identity.Apply()
        SaveConfig()
        Notify("Nama: " .. Identity.Preview())
        for _, refresh in ipairs(ui.refreshers) do
            pcall(refresh)
        end
        return true

    elseif command == "faketitle" or command == "ft" then
        local title = Trim(rest)
        if title:lower() == "off" then
            title = ""
        end
        cfg.idTitle = title
        if title ~= "" then
            cfg.idOn = true
        end
        Identity.Apply()
        SaveConfig()
        Notify("Title: " .. Identity.Preview())
        return true

    elseif command == "fakeid" then
        local want = WantedState(args[1], cfg.idOn)
        cfg.idOn = want
        Identity.Apply()
        SaveConfig()
        Notify("Identitas palsu " .. (want and "ON: " .. Identity.Preview() or "OFF"))
        return true

    elseif command == "titles" then
        OpenWindow("identity")
        local ids = {}
        for _, entry in ipairs(Identity.Titles(true)) do
            table.insert(ids, entry.id)
        end
        Notify("Jenis title (" .. #ids .. "): " .. table.concat(ids, ", "))
        return true

    elseif command == "log" or command == "updatelog" or command == "changelog" then
        OpenWindow("log")
        return true

    elseif command == "sinfo" or command == "serverinfo" or command == "si" then
        OpenWindow("profile")
        Notify(Info.ServerSummary())
        return true

    elseif command == "af" or command == "autofarm" then
        local want = WantedState(args[1], Farm.on)
        if want then
            Farm.Start()
        else
            Farm.Stop("Dimatikan")
        end
        for _, refresh in ipairs(ui.refreshers) do
            pcall(refresh)
        end
        return true

    elseif command == "df" or command == "dirtfarm" then
        local want = WantedState(args[1], Dirt.on)
        if want then
            Dirt.Start()
        else
            Dirt.Stop("Dimatikan")
        end
        for _, refresh in ipairs(ui.refreshers) do
            pcall(refresh)
        end
        return true

    elseif command == "afmag" or command == "magfarm" then
        cfg.farmMag = args[1]==nil and not cfg.farmMag or WantedState(args[1], cfg.farmMag)
        SaveConfig(); pcall(FarmMagResolve, FindWorld())
        Notify("Auto Farm Magplant: " .. (cfg.farmMag and "ON. " or "OFF. ") .. Farm.magStatus)
        for _, refresh in ipairs(ui.refreshers) do pcall(refresh) end
        return true
    elseif command == "afdelay" then
        local value = tonumber(args[1])
        if value then
            cfg.farmDelay = math.clamp(value, 0.01, 5)
            SaveConfig()
            Notify("Delay Auto Farm: " .. cfg.farmDelay .. " detik")
        else
            Notify("Pakai: " .. prefix .. "afdelay <detik> (hit minimal 0.22, place minimal 0.2)")
        end
        return true

    elseif command == "fastcollect" or command == "fc" then
        if WantedState(args[1], FastCollect.on) then
            FastCollect.Start()
        else
            FastCollect.Stop("Dimatikan")
        end
        for _, refresh in ipairs(ui.refreshers) do
            pcall(refresh)
        end
        return true

    elseif command == "fcgems" then
        cfg.fastSkipGems = WantedState(args[1], cfg.fastSkipGems)
        SaveConfig()
        Notify(cfg.fastSkipGems and "Fast Collect: gems TIDAK ikut diambil."
            or "Fast Collect: gems ikut diambil.")
        for _, refresh in ipairs(ui.refreshers) do
            pcall(refresh)
        end
        return true

    elseif command == "afgems" then
        cfg.farmSkipGems = WantedState(args[1], cfg.farmSkipGems)
        SaveConfig()
        Notify(cfg.farmSkipGems and "Auto Farm: gems TIDAK ikut diambil (hanya block/seed)."
            or "Auto Farm: gems ikut diambil seperti biasa.")
        for _, refresh in ipairs(ui.refreshers) do
            pcall(refresh)
        end
        return true

    elseif command == "set" or command == "setdrop" then
        local sub = args[1] and args[1]:lower() or ""
        if sub == "clear" or sub == "hapus" or sub == "off" then
            cfg.farmDropSpot = {}
            SaveConfig()
            Notify("Tile drop dihapus. Auto Drop akan drop di tempat.")
        else
            local x, y = GetTile()
            local worldName = CurrentWorldName()
            if not x or worldName == "" then
                Notify("Masuk world dulu, lalu berdiri di tile drop dan ketik " .. prefix .. "set")
            else
                cfg.farmDropSpot = { x = x, y = y, world = worldName }
                SaveConfig()
                Notify(string.format("Tile drop diset: %d, %d. Saat item max, Auto Farm jalan ke sini, drop, lalu kembali.", x, y))
            end
        end
        for _, refresh in ipairs(ui.refreshers) do
            pcall(refresh)
        end
        return true

    elseif command == "settake" or command == "settile" then
        local sub = args[1] and args[1]:lower() or ""
        if sub == "clear" or sub == "hapus" or sub == "off" then
            cfg.farmTakeSpot = {}
            SaveConfig()
            Notify("Tile ambil dihapus. Kalau item habis, Auto Farm berhenti.")
        else
            local x, y = GetTile()
            local worldName = CurrentWorldName()
            if not x or worldName == "" then
                Notify("Masuk world dulu, lalu berdiri di tile ambil dan ketik " .. prefix .. "settake")
            else
                cfg.farmTakeSpot = { x = x, y = y, world = worldName }
                SaveConfig()
                Notify(string.format("Tile ambil diset: %d, %d. Letakkan stok item farm di sekitar tile ini.", x, y))
            end
        end
        for _, refresh in ipairs(ui.refreshers) do
            pcall(refresh)
        end
        return true

    elseif command == "afbatch" then
        if args[1] == nil then
            cfg.farmBatch = not cfg.farmBatch
        else
            cfg.farmBatch = WantedState(args[1], cfg.farmBatch)
        end
        SaveConfig()
        Notify("Auto Farm mode: " .. (cfg.farmBatch and "serentak (semua tile sekaligus)" or "1-1 (satu per satu)"))
        for _, refresh in ipairs(ui.refreshers) do
            pcall(refresh)
        end
        return true

    elseif command == "afdrop" then
        if args[1] == nil then
            cfg.farmDropOn = not cfg.farmDropOn
        else
            cfg.farmDropOn = WantedState(args[1], cfg.farmDropOn)
        end
        SaveConfig()
        Notify("Auto Drop saat penuh: " .. (cfg.farmDropOn and "ON" or "OFF"))
        for _, refresh in ipairs(ui.refreshers) do
            pcall(refresh)
        end
        return true

    elseif command == "afdropid" then
        local id = tonumber(rest) or FindItemIdByName(rest)
        if id then
            cfg.farmDropId = id
            SaveConfig()
            Notify("Item Auto Drop: " .. (ItemName(id) or id))
        else
            Notify("Item tidak ditemukan: " .. tostring(rest))
        end
        return true

    elseif command == "afdropat" then
        local value = tonumber(args[1])
        if value then
            cfg.farmDropAt = math.clamp(math.floor(value), 1, 200)
            SaveConfig()
            Notify("Auto Drop saat jumlah >= " .. cfg.farmDropAt)
        else
            Notify("Pakai: " .. prefix .. "afdropat <1-200>")
        end
        return true

    elseif command == "td" or command == "tnd" then
        local want = WantedState(args[1], TD.on)
        if want then
            TD.Start()
        else
            TD.Stop("Dimatikan")
        end
        for _, refresh in ipairs(ui.refreshers) do
            pcall(refresh)
        end
        return true

    elseif command == "sett&d" or command == "settd" or command == "settnd" then
        local sub = args[1] and args[1]:lower() or ""
        if sub == "clear" or sub == "hapus" or sub == "off" then
            cfg.tdSpot = {}
            SaveConfig()
            Notify("Tile drop T&D dihapus.")
        else
            local x, y = GetTile()
            local worldName = CurrentWorldName()
            if not x or worldName == "" then
                Notify("Masuk world dulu, lalu berdiri di tile drop dan ketik " .. prefix .. "sett&d")
            else
                cfg.tdSpot = { x = x, y = y, world = worldName }
                SaveConfig()
                Notify(string.format("Tile drop T&D diset: %d, %d. Item yang sudah penuh di-drop di sini.", x, y))
            end
        end
        for _, refresh in ipairs(ui.refreshers) do
            pcall(refresh)
        end
        return true

    elseif command == "tdrender" or command == "tdr" then
        local det, reason = TD.Render()
        if not det then
            Notify("Render gagal: " .. tostring(reason))
        elseif #det.list == 0 then
            Notify("Render: tidak ada item di tanah.")
        else
            local parts = {}
            for index, entry in ipairs(det.list) do
                if index > 6 then
                    table.insert(parts, string.format("+%d jenis lagi", #det.list - 6))
                    break
                end
                table.insert(parts, string.format("%s x%d (%d tile)", entry.name, entry.amount, #entry.tileList))
            end
            Notify("Render: " .. table.concat(parts, ", ") .. ". Pilih di tab T&D atau " .. prefix .. "tditem <nama/id>")
        end
        for _, refresh in ipairs(ui.refreshers) do
            pcall(refresh)
        end
        return true

    elseif command == "tditem" then
        if rest:lower() == "clear" or rest:lower() == "hapus" then
            TD.Clear()
            Notify("Item T&D dikosongkan.")
        else
            local id = tonumber(rest) or (rest ~= "" and FindItemIdByName(rest)) or nil
            if id and id ~= 112 then
                local on = TD.Toggle(id)
                Notify((on and "T&D ditambah: " or "T&D dibuang: ") .. tostring(ItemName(id) or id))
            else
                Notify("Item tidak ditemukan: " .. tostring(rest))
            end
        end
        for _, refresh in ipairs(ui.refreshers) do
            pcall(refresh)
        end
        return true

    elseif command == "afid" then
        local query = rest
        local id = tonumber(query) or FindItemIdByName(query)
        if id then
            cfg.farmId = id
            SaveConfig()
            Notify("Block Auto Farm: " .. (ItemName(id) or id))
        else
            Notify("Item tidak ditemukan: " .. tostring(query))
        end
        return true

    elseif command == "boss" then
        if args[1] and args[1]:lower() == "clear" then
            Boss.log = {}
            Boss.lastResult = nil
            Notify("Catatan boss dibersihkan.")
        end
        OpenWindow("boss")
        return true

    elseif command == "vi" or command == "visual" then
        OpenWindow("visual")
        return true

    elseif command == "gt" or command == "growlocktools" then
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

print("[PeexHubs GrowLock] Membuat tombol launcher (PH)...")
BuildLauncher()
print("[PeexHubs GrowLock] Berhasil dimuat sepenuhnya. Ketik /gt atau tekan tombol PH di pinggir layar.")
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
    if cfg.noclip then
        pcall(Noclip.Start)
    end
    if cfg.god then
        pcall(StartGod)
    end
    if cfg.zoomOn then
        pcall(Zoom.Start)
    end
    if cfg.punchOn then
        pcall(LongPunch.Start)
    end
    if next(cfg.visual) ~= nil then
        pcall(Visual.Reapply)
    end
    if cfg.idOn then
        pcall(Identity.Apply)
    end
end)

if FindInventory() or InWorld(FindWorld()) then
    Notify("PeexHubs | GrowLock v0.34 aktif. Ketik " .. cfg.prefix .. "gt atau tekan tombol GT.")
else
    Notify("Aktif. Belum masuk world / inventory belum terbaca; ketik " .. cfg.prefix .. "gstatus untuk cek.")
end
