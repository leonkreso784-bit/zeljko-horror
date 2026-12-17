# ŽELJKO — co-op horror (epizoda 1)

Željko je oteo vašeg mlađeg brata Damira i odveo ga u staru kuću iznad sela.
Vas dvojica kroz šumu idete po njega. Pronađite ključeve, oslobodite Damira u podrumu
i pobjegnite do ceste — dok vas Željko lovi.

Igra je 3D, co-op za 2 igrača preko interneta, za macOS (Intel i Apple Silicon).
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

## 2. Igranje zajedno preko interneta (Tailscale — besplatno, bez servera)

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

## 5. Lica Željka i Damira (tvoje fotografije)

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
Repo je javan. Fotografije stvarnih osoba (Željko, Damir) ne stavljajte u javni repo bez njihovog pristanka — za privatni build držite ih samo lokalno u `game/assets/faces/`.
