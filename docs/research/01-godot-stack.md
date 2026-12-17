# 01: Godot stack (addoni, templatei i frameworki)

> **Projekt:** co-op PSX/VHS horor za 2 igrača (Mac, Apple Silicon), Godot **4.7.2** (provjereno: `godot --version` → `4.7.2.stable.official.ed1daf0bf`), GDScript.
> **Datum istraživanja:** 17. 12. 2026.
> **Metoda:** podaci su povučeni izravno iz GitHub API-ja (`gh api`), Codeberg API-ja i Godot Asset Library API-ja (`godotengine.org/asset-library/api`). Zvjezdice i datumi vrijede za dan istraživanja.
> **Oznake:** **[NEPOTVRĐENO]** znači da tvrdnja dolazi iz općeg znanja ili s web stranice čiji sadržaj nisam mogao pouzdano pročitati. Prije oslanjanja na nju treba je provjeriti.

---

## 0. TL;DR: preporučeni stack na jednoj stranici

| Kategorija | PREPORUKA | Alternativa |
|---|---|---|
| Multiplayer (sinkronizacija) | **Ugrađeni Godot High-Level Multiplayer** (ENet + `MultiplayerSpawner`/`MultiplayerSynchronizer` + RPC) | netfox (foxssake/netfox) |
| Spajanje preko interneta (besplatno) | **Tailscale** (virtualni LAN) + direktni ENet IP | GodotSteam (`SteamMultiplayerPeer`, Steam lobby) ili netfox.noray |
| Kostur / co-op template | **ViMayer/Godot-Steam-Local-Multiplayer-Lobby-Template** (projekt je već na 4.7) | TheDahoom/FPS-Multiplayer-Template |
| First-person kontroler | **Jeh3no/Godot-Advanced-State-Machine-First-Person-Controller** | Quality First Person Controller v2 (Colormatic) |
| "Immersive" komponente (vrata, ladice, bilješke, ključevi) | **COGITO** (Codeberg) kao **izvor komponenti za kopiranje**, ne kao baza | vlastite komponente |
| PSX shaderi (vertex jitter, affine, fog, dither) | **Zorochase/ultimate-retro-shader-collection** | scolastico/psx_visuals_gd4 |
| VHS/CRT post-process | **godotshaders.com: "VHS and CRT monitor effect"** (CC0) | "Analog Horror VHS (tracking, chroma, grain)" ili nofacer/godot-crt |
| AI neprijatelja (Željko) | **LimboAI** (behavior tree + HSM) | Beehave |
| Navigacija | **Ugrađeni NavigationServer3D** (`NavigationRegion3D` + `NavigationAgent3D`) | (nema smislene alternative) |
| State machine (igrač, tijek igre) | **Godot State Charts** (derkork) | LimboHSM (dio LimboAI) |
| Teren šume | **Terrain3D** | low-poly teren modeliran u Blenderu |
| Raspored drveća i grmlja | **ProtonScatter** | Spatial Gardener |
| Inventar | **Mini-inventar po uzoru na COGITO** (5–10 predmeta, sinkroniziran RPC-om) | expressobits/inventory-system |
| Dijalog i titlovi | **Dialogue Manager** (nathanhoad, v4.x za Godot 4.7) | Dialogic 2 (još alpha) |
| Audio (koraci, okluzija, glazba) | **Godot Material Footsteps** + **DanikakesGames/spatial_audio_player_3d** | GigaAudio / Steam Audio (nexus-resonance) + SoundManager |
| Izbornici (main/pause/options) | **Maaack's Game Template (plugin)** | izbornici iz COGITO-a |

**Ključna arhitektonska odluka:** COGITO je najbogatiji gotov first-person "immersive" template, ali je **isključivo singleplayer**. Naknadno pretvaranje u co-op je teško za početnika. Zato je baza **mali multiplayer kostur** (ViMayer template ili čisti ugrađeni multiplayer), a iz COGITO-a (MIT licenca) kopiramo pojedine komponente (vrata, bilješke, ključ, svjetiljka) i prilagođavamo ih za mrežu.

---

## 1. Važne napomene za Godot 4.7 i Mac

1. **Asset Library → Asset Store.** Za Godot 4.7+ neki autori upućuju na novi **Godot Asset Store** (`https://store.godotengine.org/`). Zorochase README doslovno kaže: *"Godot Asset Library (4.6 and below) or the Godot Asset Store (4.7 and up)"*. COGITO je također u Storeu (`https://store.godotengine.org/asset/philip-drobar/cogito/`, HTTP 200). Stari AssetLib API i dalje radi. Ako se addon ne vidi u editoru, skini ga ručno s GitHuba/Codeberga i stavi u `addons/`.
2. **GDExtension na macOS-u.** LimboAI, Terrain3D, GodotSteam i expressobits/inventory-system su native (C++) biblioteke. **[NEPOTVRĐENO, opće iskustvo]:** macOS Gatekeeper ponekad blokira nepotpisane `.dylib`/`.framework` datoteke. Rješenje je `xattr -dr com.apple.quarantine <putanja do addona>`. Isto vrijedi i za izvezenu igru koju šalješ frendu (desni klik → Open, ili `xattr`).
3. **Verzije GDExtensiona moraju odgovarati Godotu.** Primjer: LimboAI **1.9.x zahtijeva Godot 4.8**, a za 4.7 treba **1.8.x**. Ne nadograđivati naslijepo.
4. **Sve na Apple Silicon:** Godot editor i GDExtension buildovi za macOS su "universal" (provjereno za LimboAI 1.8.1: `...editor.macos.universal.zip`). Terrain3D 1.1.0 eksplicitno navodi podršku za macOS.

---

## 2. Multiplayer

### 2.1 Sinkronizacija stanja: PREPORUKA **ugrađeni High-Level Multiplayer**

- **URL:** https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html
- **Licenca:** MIT (dio Godota)
- **Godot verzija:** ugrađeno u 4.x
- **Zašto:** co-op horor za 2 igrača ne treba rollback ni anti-cheat. Host je autoritet (listen-server), a `MultiplayerSpawner` i `MultiplayerSynchronizer` pokrivaju 90 % potreba bez dodatnog addona. Najviše tutoriala postoji baš za ovo, što je ključno za početnika.
- **Model:** host pokreće AI Željka, vrata i zagonetke (server-authoritative). Svaki igrač ima autoritet nad svojim kretanjem (`set_multiplayer_authority(peer_id)`). Interakcije idu kao RPC prema hostu.
- **Rizici:** ručno treba paziti na authority provjere (`is_multiplayer_authority()`) u kontroleru, interakcijama i UI-ju. To je najčešći izvor bugova.

### 2.2 Alternativa: **netfox**

- **URL:** https://github.com/foxssake/netfox (Asset Library ID 2375, plus `netfox.extras` 2377 i `netfox.noray` 2376)
- **Licenca:** MIT · **Zvjezdice:** 1161 · **Zadnji push:** 2026-12-11 · **Zadnji release:** v1.49.12 (2026-11-23)
- **Godot verzija:** AssetLib navodi 4.1+. README upozorava: *"Forest Brawl and the other examples are written against Godot 4.1. They may or may not work when opened with any other version."*
- **Zašto bi se uzeo:** rollback, predikcija inputa, interpolacija i gotov primjer `examples/multiplayer-fps` (provjereno da postoji u repou). Vrlo aktivno održavan.
- **Zašto nije preporuka:** rollback arhitektura je kompleksna i namijenjena kompetitivnim igrama. Za 2 prijatelja u co-opu to je nepotreban teret za početnika. **Korisno je samo `netfox.noray`** (vidi 2.3).

### 2.3 Spajanje preko interneta, besplatno (NAT problem)

Listen-server na kućnom routeru obično ne radi "iz kutije" zbog NAT-a. Opcije:

| Opcija | Cijena | Složenost | Napomena |
|---|---|---|---|
| **PREPORUKA: Tailscale** (https://tailscale.com/pricing) | Personal plan besplatan (stranica: *"Access nearly all of Tailscale's offerings and products for free, indefinitely"*) | Vrlo niska: nula koda. Obojica instaliraju Tailscale, a gost se spaja na hostov Tailscale IP (100.x.x.x) | Igra koristi obični ENet. Za dvojicu frendova je najjednostavnije i najpouzdanije. |
| **Alternativa A: GodotSteam** | Besplatno. Za privatno testiranje koristi se Steamov test App ID 480 (Spacewar). **[NEPOTVRĐENO za dugoročnu uporabu]** | Srednja | Steam lobby, pozivnice prijateljima, NAT probijanje preko Steama. GodotSteam GDExtension uključuje `MultiplayerPeer` (provjereno na godotsteam.com). Oba igrača moraju imati pokrenut Steam. |
| **Alternativa B: netfox.noray** | Javna instanca `tomfol.io:8890` je besplatna | Srednja | README: *"not recommended for shipping games. The instance has configured limits, and no uptime guarantees are made."* Može se i self-hostati (Docker), ali to traži server. |
| Port forwarding na routeru | Besplatno | Ovisi o routeru | Fallback ako ništa drugo ne radi. |

**GodotSteam detalji:**
- **URL:** https://codeberg.org/godotsteam/godotsteam (GitHub repo `GodotSteam/GodotSteam` je **arhiviran**, a razvoj se preselio na Codeberg). Web: http://godotsteam.com/
- **Asset Library:** "GodotSteam GDExtension 4.4+" (ID 2445), v4.24, ažurirano 2026-11-10, MIT
- **GitHub zvjezdice (arhiva):** 3781 · Codeberg: 170
- **Rizici:** GDExtension mora odgovarati verziji Godota. Steam mora biti otvoren. App ID 480 je dijeljeni testni ID.

### 2.4 Co-op kostur / template

**PREPORUKA: ViMayer/Godot-Steam-Local-Multiplayer-Lobby-Template**
- **URL:** https://github.com/ViMayer/Godot-Steam-Local-Multiplayer-Lobby-Template
- **Licenca:** MIT · **Zvjezdice:** 31 · **Zadnji push:** 2026-06-18
- **Godot verzija:** `project.godot` sadrži `config/features=PackedStringArray("4.7", "Forward Plus")`, dakle već je na 4.7.
- **Zašto:** Host/Join preko Steama **ili** lokalne mreže, lobby UI i first-person prikaz drugog igrača (screenshotovi u README-u). Lokalni način + Tailscale = besplatno co-op preko interneta bez Steama.
- **Rizici:** mali projekt (malo zvjezdica, jedan autor). Treba ga tretirati kao **kostur za čitanje i kopiranje**, a ne kao framework koji će se održavati.

**Alternativa: TheDahoom/FPS-Multiplayer-Template**
- **URL:** https://github.com/TheDahoom/FPS-Multiplayer-Template
- **Licenca:** MIT · **Zvjezdice:** 74 · **Zadnji push:** 2026-04-28
- **Zašto:** cijela FPS multiplayer baza s mapom i assetima, a ima ga i u Asset Libraryju.
- **Rizici:** orijentiran na pucačinu (oružja, PvP), pa puno toga treba izbaciti. Kompatibilnost s 4.7 nisam provjerio **[NEPOTVRĐENO]**.

**Pregledano i odbačeno:** GD-Sync (AssetLib 2347, BSD-2) je usluga s vlastitim serverima. **[NEPOTVRĐENO]**: vjerojatno ima ograničenja ili plaćene razine, a to je protiv zahtjeva "bez plaćenog servera". Talo (AssetLib 2936) je backend servis i ne treba nam. "CoopSync" (AssetLib 5534) je alat za **zajedničko uređivanje u editoru**, a ne za igru.

---

## 3. First-person kontroler

### PREPORUKA: **Jeh3no/Godot-Advanced-State-Machine-First-Person-Controller**
- **URL:** https://github.com/Jeh3no/Godot-Advanced-State-Machine-First-Person-Controller (AssetLib 3475, "Advanced First Person Controller" v3.6)
- **Licenca:** MIT · **Zvjezdice:** 241 · **Zadnji push:** 2026-11-02
- **Godot verzija:** README: *"Godot 4.4 - 4.7: Fully supported."*
- **Zašto:** čist kod sa state machineom (hodanje, trčanje, čučanje, skok) i eksplicitno podržava 4.7. Isti autor ima i jednostavniju verziju (AssetLib 3890, `Jeh3no/Godot-Simple-State-Machine-First-Person-Controller`) ako je Advanced prekompliciran.
- **Rizici:** nije pisan za multiplayer. Treba dodati `if not is_multiplayer_authority(): return` u input/physics, kameru uključiti samo za lokalnog igrača i dodati `MultiplayerSynchronizer` za poziciju i rotaciju.

### Alternativa: **Quality First Person Controller v2** (Colormatic Studios)
- **URL:** https://git.colormatic.org/ColormaticStudios/quality-godot-first-person (AssetLib 2418, v2.6.6). Stari GitHub repo `ColormaticStudios/quality-godot-first-person-controller` više ne postoji (404).
- **Licenca:** MIT · **Godot verzija:** AssetLib navodi **4.7** · **Ažurirano:** 2026-08-11 (AssetLib), repo 2026-09-30
- **Zašto:** jedan skript, jednostavan, popularan među početnicima.
- **Rizici:** repo je na vlastitom Gitea serveru (1 zvjezdica tamo, što ne odražava stvarnu popularnost), pa je manja vidljivost issuea.

### Izvor "immersive" komponenti: **COGITO**
- **URL:** https://codeberg.org/Phazorknight/Cogito (preseljeno s GitHuba, gdje `Phazorknight/Cogito` vraća 404). Asset Store: https://store.godotengine.org/asset/philip-drobar/cogito/
- **Licenca:** MIT (provjereno u `LICENSE`) · **Codeberg zvjezdice:** 78 · **Zadnja aktivnost:** 2026-12-17 · **Zadnji release:** 1.2.0 (2026-10-10)
- **Godot verzija:** README badge "Godot 4.6.3 stable", `project.godot` features "4.6". Rad na 4.7 je vjerojatan, ali **[NEPOTVRĐENO]**.
- **Što nudi (iz README-a):** FP kontroler (state-chart), interakcije (vrata, ladice, bilješke, keypad, nošenje predmeta), grid inventar, NPC na `NavigationAgent` s detekcijom igrača (line-of-sight + "simulated hearing"), quest sustav, save/load, izbornici, gamepad, lokalizacija. Radi s Dialogicom i Dialogue Managerom. Ovisi o `godot_state_charts` i `input_helper`.
- **Zašto ga ne uzimamo kao bazu:** nema multiplayera, a cijela arhitektura (HUD, inventar, save, player attributes) pretpostavlja jednog lokalnog igrača.
- **Kako ga koristiti:** otvoriti demo, proučiti komponente (`addons/cogito/Components/Interactions/...`), kopirati vrata, bilješke, ključ i NPC detekciju te ih prilagoditi za RPC prema hostu. Licenca to dopušta uz zadržavanje MIT obavijesti.

---

## 4. PSX / retro vizual

### 4.1 PSX shaderi: PREPORUKA **Zorochase/ultimate-retro-shader-collection**
- **URL:** https://github.com/Zorochase/ultimate-retro-shader-collection (itch: https://zorochase.itch.io/ultimate-retro-shader-collection-for-godot, Asset Store za 4.7+: https://store.godotengine.org/asset/zorochase/ultimate-retro-shader-collection/)
- **Licenca:** MIT · **Zvjezdice:** 349 · **Zadnji push:** 2026-08-30 · **Release:** 1.5 (2026-08-30)
- **Godot verzija:** README badge **"Godot 4.2 – 4.7"**
- **Što pokriva:** vertex snapping (jitter), affine texture mapping, per-vertex texture LOD i fog po udaljenosti, dithering i fade shaderi (screen-reading).
- **Zašto:** jedini kolekcijski paket koji eksplicitno podržava 4.7 i aktivno se održava.
- **Rizici:** shaderi se postavljaju po materijalu. Lice Željka i Damira (fotografija kao tekstura) treba testirati s affine mapiranjem jer jaka affine distorzija može "razvući" lice. Za lica koristiti manji affine/jitter.

### 4.2 Alternativa: **scolastico/psx_visuals_gd4** (AssetLib 4687, "PS1 / PSX Visuals - GD4 Port")
- **URL:** https://github.com/scolastico/psx_visuals_gd4 · **Licenca:** MIT · **Zvjezdice:** 17 · **Push:** 2026-04-13
- **Zašto:** globalni shader uniformi (jedan klizač za cijelu igru), autoload za dithering i plan "uber shadera" koji kopira StandardMaterial3D + PSX efekte.
- **Rizici:** autori su usred spajanja sa snotbane/psx_visuals (AssetLib 4557, Unlicense), pa se API može mijenjati. Malo korisnika.

**Pregledano i odbačeno:**
- MenacingMecha/godot-psx-style-demo (747 zvjezdica, MIT): odličan za učenje, ali zadnji push je **2023-09**.
- GarrettGunnell/Godot-PSX (199 zvjezdica): **nema licence** u repou, ne koristiti.
- AnalogFeelings/godot-psx i marmitoTH/godot-psx-shaders su **arhivirani**.
- "PSX Look Free" / "PSX Horror UI Free" / "PSX Halloween Props Free" (AssetLib 5493/5560/5559) su **CC-BY-4.0**, pa traže navođenje autora. Mogu poslužiti za UI i rekvizite ako se navedu u creditsima.

### 4.3 VHS / CRT post-process: PREPORUKA **"VHS and CRT monitor effect"** (godotshaders.com)
- **URL:** https://godotshaders.com/shader/vhs-and-crt-monitor-effect/ (postoji i varijanta https://godotshaders.com/shader/vhs-and-crt-monitor-effect-2/)
- **Licenca:** stranica navodi **CC0** · **Objavljeno:** 2021-02-26, oznaka "Godot 4.1"
- **Zašto:** canvas_item shader na `ColorRect` preko cijelog ekrana (u `CanvasLayer`). Jedna datoteka, nula ovisnosti, lako se dodaje i isključuje u opcijama.
- **Rizici:** jednokratna objava bez održavanja. Kompatibilnost s 4.7 nisam testirao **[NEPOTVRĐENO]**, ali canvas_item shaderi su stabilni kroz 4.x.

### 4.4 Alternative za VHS/CRT
- **"Analog Horror VHS (tracking, chroma, grain)"**: https://godotshaders.com/shader/analog-horror-vhs-tracking-chroma-grain/. Stranica navodi MIT, objavljeno 2026-10-24. Najbliže "analog horror" estetici.
- **nofacer/godot-crt** (AssetLib 4219 "CRT", v1.0.1): https://github.com/nofacer/godot-crt. MIT, 20 zvjezdica, Godot 4.4+, zadnji push 2025-08. Gotov plugin s `CRT` nodeom (baziran na "Realistic CRT shader" s godotshaders).
- **cyanideoneup/Godot-Hi-8-Demo**: https://github.com/cyanideoneup/Godot-Hi-8-Demo. MIT, Hi8/8mm "kamkorder" izgled (push 2024-03).
- Za dithering bez PSX paketa: Donitzo/godot-color-dither (CC0, Godot 4, push 2024-06).

> Licence s godotshaders.com su očitane automatski sa stranice. Prije uključivanja **ručno provjeriti** oznaku licence na svakoj stranici shadera.

---

## 5. AI neprijatelja i navigacija

### 5.1 AI (Željko): PREPORUKA **LimboAI**
- **URL:** https://github.com/limbonaut/limboai · Docs: https://limboai.readthedocs.io/en/stable/
- **Licenca:** MIT · **Zvjezdice:** 3200 · **Zadnji push:** 2026-12-14
- **Verzije (iz README tablice):** `1.9.x` → Godot 4.8+, **`1.8.x` → Godot 4.6+ (build za 4.7)**. **Koristiti v1.8.1** (release 2026-08-20, sadrži `gdextension-4.6.zip` i buildove za `godot-4.7.2 ... macos.universal`). AssetLib: "LimboAI (Godot 4.6+)", ID 4852.
- **Zašto:** behavior tree **i** hijerarhijski state machine u jednom. Ima vizualni editor stabla, debugger u stvarnom vremenu i demo projekt. Željko se lijepo modelira kao BT: Patrola → Čuje zvuk → Istraži → Vidi igrača → Potjera → Izgubio trag → Pretraži područje → Patrola. Zadatci se pišu u GDScriptu.
- **Rizici:** GDExtension (vidi Gatekeeper napomenu u odjeljku 1). Verzija mora odgovarati Godotu. AI se izvršava **samo na hostu**, a klijent dobiva poziciju i animaciju preko `MultiplayerSynchronizer`a.

### 5.2 Alternativa: **Beehave**
- **URL:** https://github.com/bitbrain/beehave (AssetLib 1349, v2.9.2)
- **Licenca:** MIT · **Zvjezdice:** 3351 · **Zadnji push:** 2026-09-20 · **Zadnji release:** v2.9.3 (2026-08-18)
- **Zašto:** čisti GDScript, bez native binarnih datoteka, dakle nema problema s macOS-om ni verzijama.
- **Rizik:** README tablica kompatibilnosti navodi za **Godot 4.5+ verziju Beehave 2.10+**, a zadnji objavljeni release je 2.9.3. Kompatibilnost s 4.7 treba provjeriti (moguće da treba `main` grana) **[NEPOTVRĐENO]**.

### 5.3 Navigacija: **ugrađeni NavigationServer3D**
- **URL:** https://docs.godotengine.org/en/stable/tutorials/navigation/navigation_introduction_3d.html **[URL po uzoru na službenu strukturu dokumentacije, nije otvoren]**
- `NavigationRegion3D` (bake navmesha za kuću i šumu) + `NavigationAgent3D` na Željku. Za vrata koja se otvaraju koristiti `NavigationLink3D` ili zasebne regije **[NEPOTVRĐENO za specifičnu primjenu]**.
- Nije potreban addon. Terrain3D ima vlastitu podršku za bake navmesha **[NEPOTVRĐENO, provjeriti u Terrain3D docs]**.

---

## 6. State machine (igrač, tijek igre, vrata, zagonetke)

### PREPORUKA: **Godot State Charts** (derkork)
- **URL:** https://github.com/derkork/godot-statecharts (AssetLib 1778, v0.22.5)
- **Licenca:** MIT · **Zvjezdice:** 1641 · **Zadnji push:** 2026-06-26 · **Release:** v0.22.5 (2026-06-26)
- **Zašto:** čisti GDScript, vizualno se slaže od nodova, ima ugrađeni debugger. Koristi ga i COGITO (pa se njegove komponente lakše prenose). Idealan za "faze priče": Auto se pokvario → Šuma → Kuća → Pronađen Damir → Bijeg.
- **Rizici:** pre-1.0 verzija (0.22), ali dugo stabilna. U multiplayeru stanje priče drži host i šalje ga RPC-om.

### Alternativa: **LimboHSM** (dio LimboAI)
- Ako se LimboAI već koristi za Željka, njegov HSM može pokriti i tijek igre. Tada je jedan addon manje.

---

## 7. Šuma i teren

### 7.1 Teren: PREPORUKA **Terrain3D**
- **URL:** https://github.com/TokisanGames/Terrain3D · Docs: https://terrain3d.readthedocs.io/
- **Licenca:** MIT · **Zvjezdice:** 5362 · **Zadnji push:** 2026-12-14 · **Release:** v1.1.0-stable (2026-10-30)
- **Godot verzija:** release bilješke: *"Supports Godot 4.5-4.8+"* i *"Supports Windows, Linux, macOS"*. AssetLib ID 5572.
- **Zašto:** kiparenje i bojanje terena u editoru, rupe, instancer za travu i grmlje, jako dobre performanse. Najpopularniji teren addon za Godot.
- **Rizici:** GDExtension (macOS Gatekeeper). Ima **vlastiti shader**, pa PSX vertex jitter i affine neće automatski raditi na terenu. Terrain3D podržava override shadera, ali PSX efekt treba ručno ubaciti **[NEPOTVRĐENO koliko je to jednostavno]**. Za PSX izgled možda je dovoljna niža rezolucija tekstura + fog + dither post-process.

### 7.2 Alternativa: **low-poly teren iz Blendera**
- Jedan `MeshInstance3D` (izvoz `.glb`). Svi PSX shaderi rade izravno, a izgled je autentičniji PS1 stilu. Za malu šumu do kuće (linearni put) potpuno dovoljno. Nedostatak: sporije iteriranje (izmjena u Blenderu → ponovni izvoz).

### 7.3 Drveće i grmlje: PREPORUKA **ProtonScatter**
- **URL:** https://github.com/HungryProton/scatter (zrcalo s Codeberga: https://codeberg.org/hungryproton/proton_scatter) · AssetLib ID 1866 ("ProtonScatter", ažurirano 2026-01-02)
- **Licenca:** MIT · **Zvjezdice:** 3056 · **Zadnji push:** 2026-09-27
- **Zašto:** proceduralno raspoređivanje bilo koje scene (drveće, panjevi, kamenje, grane) unutar oblika (path/box). Može izbjegavati putove. Generirano se može "zapeći".
- **Rizici:** zadnji **GitHub release** je 4.0 iz 2023-10, iako se repo i AssetLib ažuriraju. Uzeti verziju s AssetLib/Store-a. Kod velike gustoće paziti na performanse (koristiti MultiMesh način).

### 7.4 Alternativa: **Spatial Gardener**
- **URL:** https://github.com/dreadpon/godot_spatial_gardener (AssetLib 2037, v1.4.1)
- **Licenca:** MIT · **Zvjezdice:** 1328 · **Zadnji push:** **2025-03-05** (manje aktivan)
- **Zašto:** "kistom" se slika vegetacija po bilo kojoj površini, s LOD-om. Pisan u GDScriptu.
- **Rizici:** nema aktivnosti gotovo 2 godine. AssetLib navodi Godot 4.4, a 4.7 nije potvrđen.

---

## 8. Interakcije i inventar

### PREPORUKA: **vlastiti mini-inventar i interakcije po uzoru na COGITO**
- Horor igra treba malo predmeta: svjetiljka, ključ(evi), Damirova tenisica, bilješke/crteži, možda alat (kliješta za lokot). Mrežno sinkroniziran inventar od 5–10 predmeta je ~100 linija GDScripta (`Resource` za predmet + `Array` po igraču + RPC prema hostu).
- Interakcije: `RayCast3D` iz kamere + komponenta `Interactable` (signal `interacted(by_peer_id)`). Logika vrata, ladica i bilježaka može se prepisati iz COGITO-a (MIT).
- **Zašto ne gotov addon:** većina inventar addona je pisana za singleplayer ili je preteška za ovu potrebu.

### Alternativa: **expressobits/inventory-system**
- **URL:** https://github.com/expressobits/inventory-system (AssetLib 1650)
- **Licenca:** MIT · **Zvjezdice:** 747 · **Zadnji push:** 2026-02-20 · **Zadnji release:** addon-2.13.0 (2026-03-21)
- **Zašto:** README: *"Multiplayer compatible (Including example)"*. Ima odvojenu logiku i UI, a predmeti su resursi. Jedini ozbiljni inventar sustav s eksplicitnom multiplayer podrškom.
- **Rizici:** `main` grana je **C++ GDExtension**, a `bin/macos` u repou sadrži samo `.gitkeep`. Treba provjeriti sadrži li AssetLib paket macOS binarne datoteke **[NEPOTVRĐENO]**. AssetLib navodi Godot 4.4, a 4.7 nije potvrđen.

**Pregledano:** peter-kish/**GLoot** (1002 zvjezdice, MIT, AssetLib 1368 v3.0.1, push 2026-07) je dobar i čisti GDScript, ali nema multiplayer podršku i usmjeren je na RPG/grid inventare, što je previše za ovu igru.

---

## 9. Dijalog i titlovi

### PREPORUKA: **Dialogue Manager** (nathanhoad)
- **URL:** https://github.com/nathanhoad/godot_dialogue_manager
- **Licenca:** MIT · **Zvjezdice:** 4049 · **Zadnji push:** 2026-12-16
- **Godot verzija:** release **"v4.2.0 for Godot 4.7"** (2026-10-30) i "v4.1.0 for Godot 4.7" (2026-09-04). AssetLib još nudi "Dialogue Manager 3" (ID 3654) za 4.4. **Za 4.7 uzeti v4.x s GitHub releasea.**
- **Zašto:** dijalog se piše kao običan tekst (skripta poput scenarija), uz uvjete i varijable. Savršeno za kratke replike tijekom hodanja kroz šumu ("Je li ovo Damirova tenisica?"), bilješke i titlove. Brz za početnika, a radi i s COGITO-om.
- **Titlovi:** isti balloon/label sustav služi kao titlovi. Za titlove sinkronizirane sa zvukom može se koristiti `Rubonnek/subtitles-importer` (MIT, push 2026-07) **[nije dublje provjereno]**.
- **Rizici:** dijalog je lokalan. U co-opu host treba RPC-om pokrenuti isti dijalog kod oba igrača.

### Alternativa: **Dialogic 2**
- **URL:** https://github.com/dialogic-godot/dialogic
- **Licenca:** MIT · **Zvjezdice:** 6241 · **Zadnji push:** 2026-11-19 · **Release:** 2.0-alpha-20 (2026-07-21)
- **Godot verzija:** README: *"Dialogic 2 requires at least Godot 4.5."*
- **Zašto:** vizualni editor (timeline), likovi s portretima. Najpopularniji.
- **Rizici:** još uvijek **alpha**. README: *"code may change at any Dialogic Release"*. Usmjeren na vizualne novele i RPG portrete, što je više nego što FP horor treba.

---

## 10. Audio

| Namjena | Preporuka | Alternativa |
|---|---|---|
| Koraci po materijalu (trava, drvo, beton) | **COOKIE-POLICE/godot-material-footsteps**: https://github.com/COOKIE-POLICE/godot-material-footsteps · MIT · 65 zvjezdica · push 2026-06-05 · AssetLib 4122 (v2.5.0, Godot 4.0+) | Footstep sustav iz COGITO-a |
| 3D prostorni zvuk, okluzija kroz zidove, reverb sobe | **DanikakesGames/spatial_audio_player_3d**: https://github.com/DanikakesGames/spatial_audio_player_3d · MIT · 51 zvjezdica · push **2026-12-15** · README: "room reverb, wall occlusion by material" | **Stuyk/GigaAudio-Godot** (MIT, 95 zvjezdica, "Godot 4.3+", push 2025-02) ili **claudehohl/SpatialAudio3D** (MIT, 103 zvjezdice, push 2026-12-01) |
| Fizikalno točan zvuk (Steam Audio) | ne za MVP | **undomick/godot-nexus-resonance** (MIT, 93 zvjezdice, push 2026-12-06, Godot 4.6, ima macOS upute). Napomena: stariji stechyo/godot-steam-audio je **arhiviran**. |
| Glazba i UI zvukovi (globalni player) | **nathanhoad/godot_sound_manager**: https://github.com/nathanhoad/godot_sound_manager · MIT · 844 zvjezdice · push 2026-03-29 | ugrađeni `AudioStreamPlayer` + autoload. Napomena: hugemenace/resonate je **arhiviran**. |

**Napomena:** većinu horor zvuka (disanje, Željkovi koraci, škripa vrata, "stinger" na potjeri) rade ugrađeni `AudioStreamPlayer3D` + Audio busovi (Reverb, LowPass kad igrač čuči u ormaru). Addoni su dodatak, a ne nužnost.

---

## 11. Izbornici i "ljuska" igre

### PREPORUKA: **Maaack's Game Template (plugin)**
- **URL:** https://github.com/Maaack/Godot-Game-Template (AssetLib 2709, v1.8.1, ima i "Minimal" varijantu 4658)
- **Licenca:** MIT · **Zvjezdice:** 1789 · **Zadnji push:** 2026-12-10 · AssetLib: Godot 4.4+
- **Zašto:** main menu, options (grafika, zvuk, kontrole), pause, credits i loading screen. Štedi dane rada. Host/Join gumbi se dodaju u main menu.
- **Rizici:** pause menu u multiplayeru ne smije pauzirati `SceneTree` (inače se igra zamrzne kod oba igrača). To treba prilagoditi.

### Alternativa: izbornici iz COGITO-a (EasyMenus).

---

## 12. Što NE koristiti (provjereno)

| Projekt | Razlog |
|---|---|
| GodotSteam na GitHubu | Arhiviran, koristiti Codeberg |
| stechyo/godot-steam-audio | Arhiviran |
| hugemenace/resonate | Arhiviran |
| AnalogFeelings/godot-psx, marmitoTH/godot-psx-shaders | Arhivirani (drugi je za Godot 3) |
| GarrettGunnell/Godot-PSX | Nema licence |
| MenacingMecha/godot-psx-style-demo | Neaktivan od 2023. (samo za učenje) |
| COGITO kao baza za co-op | Singleplayer arhitektura |
| netfox rollback kao jezgra | Prekompleksno za 2-igrački co-op |
| LimboAI 1.9.x | Zahtijeva Godot 4.8 |

---

## 13. Predložena struktura `addons/` (redoslijed instalacije)

1. `godot_state_charts`: GDScript, nema rizika
2. `dialogue_manager` (v4.x za 4.7)
3. Ultimate Retro Shader Collection (shaderi u `res://shaders/psx/`) + VHS shader (`res://shaders/post/vhs.gdshader`)
4. FP kontroler (Jeh3no), prilagođen za multiplayer authority
5. `limboai` (v1.8.1 GDExtension): odmah testirati otvaranje na **oba** Maca
6. `terrain3d` (v1.1.0) + `proton_scatter`: tek kad je prototip kuće gotov
7. Audio addoni (footsteps, spatial audio, sound manager)
8. Maaack's Game Template: na kraju, kao "ljuska"
9. (Opcionalno) GodotSteam: tek ako Tailscale + ENet ne zadovoljava

**Pravilo:** nakon svakog GDExtension addona napraviti git commit i provjeriti da se projekt otvara i na frendovom Macu.

---

## 14. Popis neprovjerenih stavki (za sljedeći korak)

- Rade li Jeh3no kontroler, TheDahoom template, Beehave 2.9.x, Spatial Gardener i expressobits/inventory-system bez izmjena na **4.7.2**? (Testirati otvaranjem projekta.)
- Ima li expressobits/inventory-system macOS binarne datoteke u AssetLib paketu?
- Koliko je teško ubaciti PSX vertex snapping u Terrain3D shader override?
- Uvjeti korištenja Steam App ID 480 za privatnu igru i stvarna ograničenja GD-Synca.
- Licence shadera s godotshaders.com (ručno potvrditi na stranici).
- Točan URL stranice o 3D navigaciji u službenoj dokumentaciji.
- Je li macOS Gatekeeper stvarno problem s ovim GDExtension buildovima (testirati).
