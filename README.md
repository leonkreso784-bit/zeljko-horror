<div align="center">

# 📼 ŽELJKO

**Besplatni co-op horor u prvom licu. Do 4 igrača. Noćna šuma, stara kuća i netko tko vas lovi.**

*A free co-op found-footage horror game. Bring your friends. Find Damir. Don't look back.*

[![Preuzmi besplatno](https://img.shields.io/badge/PREUZMI_BESPLATNO-macOS-b30000?style=for-the-badge&logo=apple&logoColor=white)](https://leonkreso784-bit.github.io/zeljko-horror/)

### ⬇️ [**leonkreso784-bit.github.io/zeljko-horror**](https://leonkreso784-bit.github.io/zeljko-horror/)

macOS (Intel + Apple Silicon) · browser verzija uskoro · Godot 4.7 · epizoda 1

![Hodnik](media/06_hall.png)

</div>

Željko je oteo vašeg mlađeg brata Damira. Kroz noćnu šumu dolazite do velike kuće,
tražite ključeve (šupa → ulazna vrata, spavaća soba na katu → ćelija u podrumu),
oslobađate Damira i bježite natrag do ceste. A Željko vas vidi, čuje, otvara vrata
i lovi — pa pazite jedni na druge i dižite pale suigrače.

- 👥 **Co-op do 4 igrača** — oživljavanje suigrača, zajednički bijeg
- 👁️ **Željko AI** — vid, sluh, otvara vrata, lovi
- 📼 **VHS / found-footage izgled** — REC overlay, šum, datum na snimci
- 🔊 **Proceduralno generirani zvukovi** i skriptirani jumpscareovi
- 🌲 **CC0 modeli i teksture** s [Poly Havena](https://polyhaven.com)

| | |
|---|---|
| ![Kuća](media/04_front.png) | ![Željko](media/09_zeljko.png) |
| ![Podrum](media/08_basement.png) | ![Šuma](media/02_forest.png) |

Brza instalacija (Terminal):
```
curl -fsSL https://leonkreso784-bit.github.io/zeljko-horror/install.sh | bash
```

---

# ŽELJKO — co-op horror (epizoda 1)

Željko je oteo vašeg mlađeg brata Damira i odveo ga u staru kuću iznad sela.
Vas dvojica kroz šumu idete po njega. Pronađite ključeve, oslobodite Damira u podrumu
i pobjegnite do ceste — dok vas Željko lovi.

Igra je 3D, co-op za do 4 igrača preko interneta — u pregledniku ili kao macOS aplikacija (Intel i Apple Silicon).
Napravljena u Godotu 4.7 (GDScript), sa CC0 modelima i teksturama s Poly Havena.

---

## 1. Skidanje i pokretanje (za oba igrača)

**Stranica za preuzimanje:** https://leonkreso784-bit.github.io/zeljko-horror/

Najlakše — u Terminalu:
```
curl -fsSL https://leonkreso784-bit.github.io/zeljko-horror/install.sh | bash
```

Ili ručno:

1. Skini `Zeljko-mac.zip` s **Releases**: https://github.com/leonkreso784-bit/zeljko-horror/releases/latest
2. Dvoklik na zip → dobiješ `Zeljko.app`. Premjesti ga u **Applications** (nije obavezno).
3. **Prvo pokretanje** — Mac blokira aplikacije koje nisu iz App Storea:
   - **Desni klik** na `Zeljko.app` → **Open** → u prozoru opet **Open**.
   - Ako i dalje piše da je "oštećena" ili "ne može se otvoriti", otvori **Terminal** i upiši:
     ```
     xattr -dr com.apple.quarantine ~/Downloads/Zeljko.app
     ```
     (promijeni putanju ako si app stavio negdje drugdje), pa je pokreni normalno.
   - Alternativa: **System Settings → Privacy & Security** → dolje "Zeljko was blocked" → **Open Anyway**.
4. Kad igra prvi put hosta, Mac pita smije li primati mrežne veze → **Allow**.

## 2. Igranje zajedno

**Najlakše — IGRAJ ONLINE:** svi (do 4) otvore igru u pregledniku → https://leonkreso784-bit.github.io/zeljko-horror/play/ ili u Mac aplikaciji, i kliknu **IGRAJ ONLINE**. Svi završe u istoj igri na zajedničkom serveru. Ako je server "spavao", prvo spajanje traje do minute.

### Alternativa: lokalni host (Tailscale / isti WiFi)

Jedan igrač je **host** (pokreće igru), drugi se **spaja** na njega.
Da bi se vidjeli preko interneta, obojica instalirajte **Tailscale** (privatna mreža, kao da ste u istom WiFi-ju):

1. Obojica: skinite Tailscale s https://tailscale.com/download (ili App Store) i ulogirajte se.
2. Host: pozove frenda u svoju mrežu — u Tailscale adminu **Share** / **Invite** (ili se oba ulogirajte istim računom).
3. Host: u Tailscale izborniku (gore u traci) kopira svoju IP adresu — počinje s **100.**
4. Host: u igri klikne **HOSTAJ IGRU**.
5. Gost: u igri upiše hostov `100.x.x.x` IP i klikne **PRIDRUŽI SE**.

Isti WiFi? Ne treba Tailscale — gost upiše hostov lokalni IP (piše ga dolje u izborniku igre, npr. `192.168.1.23`).
Test sam sa sobom: pokreni igru dvaput, u jednoj HOSTAJ, u drugoj PRIDRUŽI SE s `127.0.0.1`.

Port igre: **7777 (UDP)**.

## 3. Kontrole

| Tipka | Radnja |
|---|---|
| W A S D | hodanje |
| SHIFT | trčanje (troši izdržljivost — Željko čuje trčanje!) |
| CTRL | čučanje (tiše, teže te vidi) |
| F | svjetiljka (baterija se troši — skupljaj baterije) |
| E | interakcija (držati za otključavanje / odvezivanje / podizanje prijatelja) |
| ESC | izbornik / zatvori bilješku |

## 4. Kako se igra

- **Šuma** — pratite stazu, čitajte bilješke na drveću (priča). Nešto vas promatra.
- **Imanje** — kuća je zaključana. Ključ je negdje na imanju.
- **Kuća** — prizemlje, kat, podrum. Damir je u podrumu, ali ćelija je zaključana.
- **Bijeg** — kad oslobodite Damira, svjetla se gase. Trčite stazom natrag do ceste, s Damirom.
- Ako Željko uhvati jednog, drugi ga može **podići** (držati E kraj njega). Ako padnete obojica — ispočetka.
- Skrivanje: ugasi svjetiljku, čučni, prekini mu liniju pogleda.

## 5. Vlastita lica likova (modding)

Igra trenutno koristi privremena, generirana lica. Za prava lica:

1. Izreži fotografiju lica **ravno sprijeda**, kvadratno (npr. 512×512), lice da popuni sliku.
2. Spremi kao `game/assets/faces/zeljko.png` i `game/assets/faces/damir.png`.
3. Napravi novi build (vidi dolje) — lice se automatski koristi na 3D liku, na posteru "NESTAO" i u jumpscareu.

Pravi 3D model (npr. iz Blendera ili generiran iz fotografije): spremi kao
`game/assets/characters/zeljko.glb` / `damir.glb` (s animacijama `Idle`, `Walk`, `Run`, `Sit`) — igra ga koristi umjesto proceduralnog lika.

## 6. Razvoj

- Otvori `game/project.godot` u **Godot 4.7**.
- Build za Mac: `cd game && godot --headless --export-release "macOS" ../build/Zeljko-mac.zip`
- Testovi bez grafike:
  - tok igre: `godot --headless res://scenes/world.tscn -- --gametest`
  - multiplayer: `godot --headless -- --host --mptest` i u drugom terminalu `godot --headless -- --join 127.0.0.1 --mptest`
  - screenshotovi: `SHOT_DIR=/neki/folder godot res://scenes/world.tscn -- --shot`

Struktura:
```
game/
  scenes/      main.tscn (izbornik), world.tscn (igra), player.tscn
  scripts/     net.gd (mreža), world.gd (mapa, priča, jumpscareovi, HUD), player.gd,
               zeljko.gd (AI), damir.gd, humanoid.gd (likovi), sfx.gd (zvukovi), faces.gd
  shaders/     vhs.gdshader
  assets/      polyhaven/ (CC0 modeli i teksture), trees/ (optimizirana stabla), faces/
docs/research/ istraživanje (Godot stack, mreža, dizajn)
```

## Licence

Modeli i teksture: [Poly Haven](https://polyhaven.com) — CC0. Zvukovi su generirani u kodu.
Slike lica u `game/assets/faces/` se ne šalju u repo (.gitignore) — ostaju samo u tvom lokalnom buildu.
