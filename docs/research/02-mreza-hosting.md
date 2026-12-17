# 02 – Mreža, hosting i dijeljenje build-a (2 igrača, Mac)

> Istraživanje za co-op PSX horror (Godot 4.7.x, GDScript, oba igrača na Apple Silicon Macu).
> Datum: 17. 12. 2026. Oznaka **[NEPOTVRĐENO]** znači da tvrdnju nisam mogao potvrditi iz službenog izvora i da je treba provjeriti prije oslanjanja na nju.

---

## 0. TL;DR – preporuka

| | Rješenje | Zašto |
|---|---|---|
| **PRIMARNO** | **Godot ENet listen-server + Tailscale** (besplatni Personal plan) | Nula koda za NAT, radi iza svakog kućnog routera, bez portova, bez servera, bez Steama. Kod igre je čisti standardni Godot (`ENetMultiplayerPeer`). |
| **REZERVA 1** | **Port forwarding UDP porta (npr. 7777) na routeru hosta** | Isti kod, samo se spaja na javnu IP. Radi ako host ima pristup routeru i nije iza CG-NAT-a. |
| **REZERVA 2 (kasnije)** | **GodotSteam (SteamMultiplayerPeer, app id 480)** ili **netfox.noray** | "Pravi" osjećaj (pozovi frenda preko Steama). Više postavljanja, ovisnost o addonu/GDExtensionu. Ostavlja se za fazu poliranja. |
| Ne preporučujem | WebRTC | Treba signalizacijski server (hosting) + STUN/TURN – suprotno cilju "bez servera". |
| Glas | **Discord poziv** (od 1. dana) → kasnije opcijski **TwoVoip** proximity chat | Ugrađeni voice je zabavan za horor, ali nije nužan za prvi prototip. |

Ključ: **kod igre ostaje isti za sve tri varijante** ako se mreža apstrahira u jedan autoload (`Net.gd`) koji samo bira koji `MultiplayerPeer` se postavlja. Sve ostalo (spawner, synchronizer, RPC) radi jednako.

---

## 1. Usporedba opcija

### 1.1 ENet listen-server + Tailscale (PRIMARNO)
- **Kako radi:** Tailscale stvara privatnu VPN mrežu ("tailnet") između dva Maca (WireGuard). Svaki Mac dobije stalnu IP `100.x.y.z`. Host pokrene server u igri (`ENetMultiplayerPeer.create_server(7777, 1)`), frend se spoji na `100.x.y.z:7777`. Tailscale sam rješava NAT traversal, a ako direktna veza ne uspije, ide preko njihovih DERP relay servera (sporije, ali radi).
- **Cijena:** besplatni Personal plan – do **6 korisnika** po tailnetu, user uređaji neograničeni, samo za nekomercijalnu upotrebu (izvor: Tailscale pricing/FAQ). Frend se može dodati kao korisnik ili se može "share-ati" samo hostov Mac s njegovim računom.
- **Prednosti:** nula mrežnog koda; radi kroz CG-NAT; enkriptirano; nema otvorenih portova na internetu; stalna IP adresa (može se zapisati u igru kao default).
- **Mane:** oba igrača moraju instalirati Tailscale i biti prijavljeni; ako ide preko DERP relaya, latencija može narasti (za co-op horor 2 igrača i dalje sasvim igrivo).
- **macOS firewall:** pri prvom pokretanju igre macOS može pitati "Dopustiti dolazne veze?" → **Allow** (na hostu).

### 1.2 ZeroTier (alternativa Tailscaleu)
- Isti princip (virtualni LAN). Besplatni plan postoji, ograničenje broja uređaja se mijenjalo kroz godine **[NEPOTVRĐENO – provjeriti zerotier.com/pricing]**. Zahtijeva ručno odobravanje uređaja u web konzoli. Tailscale je jednostavniji za početnika → ZeroTier samo ako Tailscale iz nekog razloga ne radi.

### 1.3 Port forwarding (REZERVA 1)
- Host na routeru proslijedi **UDP** port 7777 na lokalnu IP svog Maca (Godot high-level API koristi **samo UDP** – izvor: Godot docs). Frend se spaja na javnu IP hosta (npr. s `ifconfig.me`).
- **Problemi:** neki hrvatski operateri (posebno mobilni/4G/5G ruteri i dio optike) koriste **CG-NAT** – tada port forwarding ne radi uopće **[NEPOTVRĐENO za konkretnog operatera – provjeriti: ako WAN IP na routeru ≠ IP na ifconfig.me, onda je CG-NAT]**. Javna IP se zna mijenjati. Otvoren port na internetu.
- UPnP: Godot ima `UPNP` klasu koja može automatski otvoriti port (`upnp.discover()` + `add_port_mapping`). Dobro kao "pokušaj automatski", ali mnogi routeri imaju UPnP isključen.

### 1.4 GodotSteam P2P (REZERVA 2)
- **Što je:** GodotSteam = open-source Steamworks modul/GDExtension za Godot 4 (Windows/Linux/Mac). Od verzije **4.17** je `SteamMultiplayerPeer` spojen u glavni GodotSteam repozitorij (stari zasebni MultiplayerPeer repo je umirovljen). Asset Library ima "GodotSteam GDExtension 4.4+", listan kao **Mac universal** (dakle uključuje arm64).
- **App ID 480 (Spacewar):** Valveov testni app id – radi za razvoj bez plaćanja Steam Direct naknade. Treba `steam_appid.txt` s `480` kad se igra pokreće izvan Steama; datoteka se **ne** uključuje u pravi release. Na macOS-u `libsteam_api.dylib` (i `steam_appid.txt`) mora biti u `Contents/MacOS/` unutar `.app` bundlea, inače se igra ruši (izvor: godotsteam.com).
- **Radi li na macOS arm64?** Asset listing kaže "Mac universal" → **vjerojatno da** **[NEPOTVRĐENO da SteamMultiplayerPeer u GDExtension buildu radi na Apple Siliconu – testirati]**. Steam klijent na Macu radi nativno/kroz Rosettu, to nije problem.
- **Prednosti:** Steam relay (SDR) rješava NAT, invite preko Steam overlaya, lobby sustav.
- **Mane:** oba moraju imati Steam otvoren i biti prijavljeni; s app id 480 dijelite lobby prostor sa svim drugim devovima koji testiraju (filtrirati lobije po vlastitom ključu); GDExtension + ad-hoc signing traži entitlement **Disable Library Validation** (vidi §5); više pokretnih dijelova za početnika. Projekt `expressobits/steam-multiplayer-peer` je pauziran – koristiti službeni GodotSteam.

### 1.5 netfox.noray (NAT punch-through + relay)
- **noray** je mali orkestracijski server (foxssake), a **netfox.noray** addon za Godot 4 ga integrira: prvo pokušava **UDP NAT punch-through**, a ako ne uspije, ide preko noray **relaya** (signali `on_connect_nat` / `on_connect_relay`).
- Potreban je noray server negdje na internetu. Postoji javna testna instanca koju održavaju autori **[NEPOTVRĐENO – adresa i dostupnost; ne oslanjati se za "produkciju"]**. Self-hosting = treba VPS → suprotno cilju.
- Zgodno kao kasnija nadogradnja ("unesi kod sobe" bez VPN-a), ali za 2 frenda Tailscale je jednostavniji.

### 1.6 WebRTC (`WebRTCMultiplayerPeer`)
- Godot ga podržava, na desktopu treba **webrtc-native** GDExtension. Ali: za uspostavu veze treba **signalizacijski server** (WebSocket) + STUN, a za tvrde NAT-ove i **TURN** (relay). Sve to je hosting.
- **Zaključak:** ne za ovaj projekt.

### 1.7 Usporedna tablica

| Kriterij | Tailscale+ENet | Port fwd | GodotSteam | noray | WebRTC |
|---|---|---|---|---|---|
| Plaćeni server | ne | ne | ne | javni ili VPS | da (signaling/TURN) |
| Radi iza CG-NAT | **da** | ne | da | uglavnom (relay) | uz TURN |
| Mrežni kod u igri | minimalan | minimalan | srednji | srednji | velik |
| Postavljanje za igrače | instalirati Tailscale | router | Steam + addon | ništa | ništa |
| Težina za početnika | ★☆☆ | ★★☆ | ★★★ | ★★☆ | ★★★ |
| Latencija | direktno ili DERP relay | direktno | direktno ili SDR | direktno ili relay | direktno ili TURN |

---

## 2. Koraci postavljanja (PRIMARNO: Tailscale)

### Oba igrača (jednokratno)
1. Instalirati **Tailscale** za macOS (Mac App Store ili tailscale.com/download).
2. Pokrenuti → **Log in** (Google/Apple/GitHub račun).
3. Prijatelja povezati u isti tailnet: host u admin konzoli (login.tailscale.com → **Users → Invite users**) pošalje pozivnicu na frendov mail; ILI host na svom Macu u konzoli **Machines → Share** podijeli samo svoj Mac s frendom.
4. Provjera: u Terminalu `tailscale ip -4` (ili u ikoni u menu baru) – svaki vidi svoju `100.x.y.z`. Frend napravi `ping 100.x.y.z` hosta → mora odgovarati.
   (Napomena: `tailscale` CLI je dostupan iz aplikacije; ako ga nema u PATH-u, IP se vidi u izborniku Tailscale ikone.)

### Host (svaki put)
1. Tailscale uključen.
2. Pokrene igru → **Host**. (Pri prvom pokretanju: macOS pita za dolazne veze → **Allow**.)
3. Pošalje frendu svoju Tailscale IP (ili je igra zapamti/prikaže na ekranu).

### Gost (svaki put)
1. Tailscale uključen.
2. Pokrene igru → **Join** → upiše `100.x.y.z` (port 7777 default) → Connect.

### Rezerva 1: port forwarding
1. Host: System Settings → Network → Details → zapiši lokalnu IP (npr. `192.168.1.23`); u postavkama routera dodijeli joj statičku DHCP rezervaciju.
2. Router (najčešće `192.168.1.1`) → Port Forwarding / Virtual Server → **UDP 7777 → 192.168.1.23:7777**.
3. Host otvori `ifconfig.me` → javna IP → pošalje frendu. Frend je upiše u Join.
4. Ako ne radi: provjeriti CG-NAT (WAN IP u routeru ≠ ifconfig.me) → vratiti se na Tailscale.

---

## 3. Mrežna arhitektura u Godotu 4 (high-level multiplayer)

### 3.1 Osnovni model
- **Listen-server:** host je istovremeno server (peer ID **1**) i igrač. Gost dobije nasumični ID.
- **Server-autoritativno za svijet** (AI Željko, vrata, predmeti, Damir, stanje misije, pobjeda/poraz).
- **Klijent-autoritativno za vlastito kretanje igrača** (svaki igrač ima authority nad svojim `Player` nodeom) – za 2 prijatelja nema smisla anti-cheat, a kretanje je glatko bez predikcije. Server ipak radi sanity-check gdje je bitno (npr. udaljenost pri interakciji).
- Default RPC = `("authority", "call_remote", "reliable", 0)`. `any_peer` = klijent smije zvati (za zahtjeve/input). `call_local` = izvrši i lokalno (korisno jer je host ujedno igrač). `multiplayer.get_remote_sender_id()` = tko je poslao.

### 3.2 Struktura scene (prijedlog)
```
Main (Node)
├── Net (autoload: Net.gd – host/join/disconnect, odabir peera)
├── World (Node3D)  ← level (šuma / kuća), isti na oba klijenta
│   ├── Players (Node3D)
│   │   └── MultiplayerSpawner  (spawn_path=Players, auto-spawn: player.tscn)
│   ├── Enemies (Node3D)
│   │   └── MultiplayerSpawner  (zeljko.tscn – spawna ga samo server)
│   ├── Pickups (Node3D)
│   │   └── MultiplayerSpawner  (predmeti koji se dinamički stvaraju/uništavaju)
│   ├── Doors/… (statični, već u levelu – NE spawnaju se, imaju isti NodePath)
│   └── GameState (Node + MultiplayerSynchronizer) – faza misije, Damir pronađen, ključevi…
```
- **Važno:** statični objekti (vrata, ladice) koji postoje u `.tscn` levela imaju **isti NodePath** na oba klijenta pa im RPC-ovi rade bez spawnera. Spawner samo za ono što nastaje/nestaje u igri.
- Level se mijenja tako da server pozove RPC `load_level(path)` s `call_local`, ili se level stavi pod `MultiplayerSpawner` koji spawna level scenu.

### 3.3 Igrač (`player.tscn`)
- `MultiplayerSpawner` na serveru, u `multiplayer.peer_connected` server doda `Player` s `name = str(peer_id)`.
- U `_enter_tree()`: `set_multiplayer_authority(name.to_int())` – svaki igrač kontrolira sebe.
- U `_ready()`: ako `!is_multiplayer_authority()` → isključi kameru, input, audio listener.
- `MultiplayerSynchronizer` (root_path = Player), replicira:
  - `position`, `rotation.y`, `Head:rotation.x` → **Replicate: Always** (ili `On Change`), interval ~0.05 s, `unreliable` po defaultu za always-props.
  - `crouching`, `sprinting`, animacijsko stanje → **On Change**.
  - Visibility: default svima.
- Udaljeni igrač se interpolira (lerp prema primljenoj poziciji) da ne trza.

### 3.4 AI neprijatelj Željko (server-autoritativan)
- Spawna ga **samo server** (preko spawnera ili postoji u levelu s authority 1 – default).
- `NavigationAgent3D`, state machine (patrola → sumnja → lov → potraga → povratak), percepcija (vid: raycast/kut, sluh: zvučni događaji) – sve se izvršava **samo** `if multiplayer.is_server()`.
- Klijent dobiva preko `MultiplayerSynchronizer`: `position`, `rotation.y`, `state` (enum, On Change), `target_peer_id`. Animacije se biraju lokalno iz `state` + brzine.
- Događaji (krik, uhvatio igrača, otvorio vrata) → server šalje `@rpc("authority","call_local","reliable") func on_caught(peer_id)`.
- Zvukovi koje proizvode igrači (trčanje, pad predmeta) → klijent javlja serveru `@rpc("any_peer","reliable") func report_noise(pos, loudness)` da Željko "čuje".

### 3.5 Interakcije – vrata, predmeti
Obrazac **"zahtjev → server odluči → svima stanje"**:
```gdscript
# Door.gd (statični čvor u levelu, authority = server)
@export var is_open := false   # u MultiplayerSynchronizer, On Change

func interact():                # zove lokalni igrač
    request_toggle.rpc_id(1)

@rpc("any_peer", "call_local", "reliable")
func request_toggle():
    if not multiplayer.is_server(): return
    var sender := multiplayer.get_remote_sender_id()
    # (opcionalno) provjeri udaljenost igrača 'sender' do vrata, zaključanost, ključ
    is_open = !is_open          # synchronizer ga pošalje gostu
    _apply_state()
```
- Na klijentu `is_open` setter / `synchronized` signal pokreće animaciju.
- **Predmeti (pickup):** klijent `request_pickup.rpc_id(1, item_path)` → server provjeri da još postoji → doda u inventar igrača (stanje inventara u `GameState` ili na igraču sinkronizirano) → `queue_free()` predmeta (spawner ga makne i kod gosta).
- **Kasni ulazak (late join):** synchronizer pošalje trenutno stanje kad se gost spoji – zato stanje držati u **varijablama** sinkroniziranim preko synchronizera, a ne samo u jednokratnim RPC-ovima.

### 3.6 Svjetiljka
- Varijabla `flashlight_on: bool` na igraču, u njegovom `MultiplayerSynchronizer` (On Change). Igrač je authority nad sobom → toggla lokalno, sync odnese drugome.
- Smjer svjetla slijedi `Head:rotation.x` koji se ionako replicira.
- Baterija (ako postoji): drži je authority igrač, sync On Change; ili server ako je dio gameplay pravila.
- Željko "vidi" svjetlo: server ima pristup `flashlight_on` od oba igrača (sync ide i serveru) → povećati domet detekcije.

### 3.7 Kanali i pouzdanost
- Kretanje/pozicije: `unreliable` (synchronizer to radi sam).
- Događaji koji se ne smiju izgubiti (vrata, pickup, uhvaćen, cutscene): `reliable`.
- Glas (ako ugrađen): `unreliable_ordered`, zaseban kanal (npr. kanal 2) da ne blokira ostalo.

### 3.8 Disconnect
- `multiplayer.peer_disconnected` (server): makni Player tog peera, Željko gubi metu.
- `multiplayer.server_disconnected` (gost): vrati na glavni meni s porukom "Host je izašao".
- Pauza u co-opu: nema prave pauze (igra teče), samo meni.

### 3.9 Korisni addoni (za "brzo")
- **netfox** (foxssake) – timing, interpolacija, rollback; vjerojatno **overkill** za 2-igrača co-op bez PvP-a. Ugrađeni `MultiplayerSynchronizer` + lerp je dovoljan. Uzeti samo ako kretanje trza.
- **netfox.noray** – vidi §1.5.
- **GodotSteam** – vidi §1.4.

---

## 4. Glasovni chat

| Opcija | Za | Protiv |
|---|---|---|
| **Discord poziv (preporuka za start)** | 0 posla, kvalitetan, besplatno | nije "u igri", nema proximity efekta |
| **TwoVoip** (GDExtension, Opus kodek + opcijski RNNoise, ~1 kb/s; asset library navodi verziju za Godot 4.6) | pravi proximity chat (Željko čuje kad pričate!, glas iz 3D pozicije igrača) – super za horor | GDExtension → ad-hoc signing + "Disable Library Validation"; podrška za 4.7 **[NEPOTVRĐENO]**; prijavljen problem "čujem sam sebe" nakon 4.4→4.5 (forum) |
| Čisti GDScript (`AudioEffectCapture` + `AudioStreamGenerator`, bez kompresije) | bez dodatnih biblioteka | velik promet (nekompresirani PCM), više koda |
| Steam Voice (GodotSteam) | ugrađeno u Steam | samo uz Steam varijantu |

**Plan:** Faza 1–3 → Discord. Faza poliranja → probati TwoVoip proximity chat (glas kao `AudioStreamPlayer3D` na glavi drugog igrača; server dobiva "noise" od glasnog govora → Željko čuje). macOS traži dozvolu za mikrofon: u export postavkama uključiti **Audio Input** entitlement i postaviti **Microphone Usage Description** (inače mikrofon tiho ne radi).

---

## 5. Export za macOS i dijeljenje build-a frendu

### 5.1 Export postavke (Project → Export → macOS)
1. Instalirati export templates za točnu verziju Godota (Editor → Manage Export Templates → Download).
2. Preset **macOS**:
   - **Binary Format → Architecture:** `universal` (default; radi i na Intel i Apple Silicon) – ili `arm64` za manji build jer su oba Apple Silicon.
   - **Application → Bundle Identifier:** npr. `hr.leon.zeljkohorror` (mora biti postavljen).
   - **Codesign → Codesign:** `Built-in (ad-hoc only)`.
   - **Notarization:** `Disabled` (za notarizaciju treba plaćeni Apple Developer račun, 99 USD/god – ne treba nam).
   - **Codesign → Entitlements:** ako koristimo GDExtension addone (GodotSteam, TwoVoip) → uključiti **Disable Library Validation**. Za glas → **Audio Input**. (Mreža: za ne-sandboxane appove nisu potrebni network entitlementi **[NEPOTVRĐENO za 4.7 – ako veza ne radi, provjeriti App Sandbox je isključen]**.)
   - **Privacy → Microphone Usage Description:** npr. "Za glasovni chat s prijateljem."
3. Export kao **.zip** (najsigurnije – zadržava izvršne dozvole) ili `.dmg` (samo pri exportu s Maca).

### 5.2 Kako frend pokreće (Gatekeeper)
Na Apple Siliconu **potpuno nepotpisan kod se nikad ne smije pokrenuti** – zato je **ad-hoc potpis obavezan** (Godot ga radi sam s "Built-in (ad-hoc only)"). Ad-hoc potpisana app i dalje nije notarizirana, pa je Gatekeeper blokira kad je skinuta s interneta (quarantine atribut).

Frend ima dvije opcije:

**A) Bez Terminala (službeni Appleov put):**
1. Raspakirati zip, prebaciti `.app` u Applications (ili bilo gdje).
2. Dvoklik → poruka "Apple ne može provjeriti…" → **Done** (ne Move to Bin!).
3. **System Settings → Privacy & Security** → dolje "…was blocked" → **Open Anyway** (gumb je dostupan otprilike sat vremena nakon pokušaja) → potvrditi lozinkom/Touch ID.
4. Od tada se otvara normalno.

**B) Terminal (brže, kad se šalje puno buildova):**
```bash
xattr -dr com.apple.quarantine "/Applications/ZeljkoHorror.app"
```
- Skida quarantine atribut samo s **te** aplikacije. NIKAD ne pokretati nad cijelim `/Applications` niti isključivati Gatekeeper globalno (`spctl --master-disable`) – smanjuje sigurnost cijelog Maca.
- Ako se pojavi "app is damaged": znači da potpis ne valja (npr. build kopiran preko Windowsa ili zip koji je izgubio dozvole) → ponovno ad-hoc potpisati:
```bash
codesign --force --deep --sign - "/Applications/ZeljkoHorror.app"
```
  (`--deep` je zastarjela preporuka za distribuciju, ali za privatni ad-hoc build je OK.)

### 5.3 Kako slati build
- **GitHub Releases** (preporuka): tag `v0.1.0` → upload `ZeljkoHorror-macos.zip` kao asset. Frend uvijek skida "Latest".
  - **Paziti:** repo s fotografijama stvarnih ljudi treba biti **PRIVATE**, a frend dodan kao collaborator. Releasi privatnog repoa su vidljivi samo članovima.
- Alternativa: AirDrop (ako su skupa – AirDrop također dodaje quarantine, ali Open Anyway radi), Google Drive/iCloud link.
- **Obojica moraju imati istu verziju** – u igru staviti `const VERSION := "0.1.0"` i u auth/handshake usporediti; ako se ne poklapa, odbiti vezu s porukom "Ažuriraj igru". (Godot `SceneMultiplayer` ima `auth_callback` / `send_auth` / `complete_auth` za to.)

---

## 6. Verzioniranje preko GitHuba

### 6.1 Postavljanje
1. `brew install git gh git-lfs` → `gh auth login`.
2. U korijenu projekta `.gitignore` za Godot 4:
   ```gitignore
   .godot/
   /android/
   *.tmp
   export/
   build/
   *.zip
   *.dmg
   .DS_Store
   ```
   (`.import` datoteke uz assete u Godotu 4 **se commitaju**; `.godot/` folder se **ne** commita.)
3. `.gitattributes` + **Git LFS** za velike binarne assete:
   ```gitattributes
   * text=auto eol=lf
   *.png filter=lfs diff=lfs merge=lfs -text
   *.jpg filter=lfs diff=lfs merge=lfs -text
   *.wav filter=lfs diff=lfs merge=lfs -text
   *.ogg filter=lfs diff=lfs merge=lfs -text
   *.glb filter=lfs diff=lfs merge=lfs -text
   *.blend filter=lfs diff=lfs merge=lfs -text
   ```
   GitHub besplatni LFS ima ograničenu kvotu prostora/prometa **[NEPOTVRĐENO točan iznos – provjeriti GitHub docs "About storage and bandwidth usage"]**; za malu PSX igru (niske rezolucije tekstura) to je dovoljno.
4. `git init && git lfs install && git add . && git commit -m "Početni projekt"`
5. `gh repo create zeljko-horror --private --source=. --push`
6. Frend: GitHub → Settings → Collaborators → dodati frenda (ako i on radi na projektu).

### 6.2 Fotografije stvarnih osoba
- `assets/reference/zeljko`, `assets/reference/damir` – originalne fotografije **ne commitati** u repo (dodati `assets/reference/` u `.gitignore`), commitati samo obrađenu low-res PSX teksturu lica. Tako originalne slike ne završe na GitHubu ni slučajno javno.
- Repo **uvijek privatan**; build ne objavljivati javno (itch.io, YouTube…) bez pristanka osoba čija su lica u igri.

### 6.3 Rad u dvoje
- Grane: `main` (uvijek se pokreće) + `feature/xyz`. Pull Request → merge.
- `.tscn` konflikti su bolni → dogovor "jedna osoba po sceni u isto vrijeme", razbiti level u više manjih scena (šuma, kuća-prizemlje, kuća-kat, podrum).
- Tag za svaki build koji se šalje: `git tag v0.2.0 && git push --tags` → GitHub Release s zipom.
- (Kasnije opcijski) GitHub Actions s `godot-ci` za automatski export – macOS export na Linux runneru ne može ad-hoc potpisati bez `rcodesign` **[NEPOTVRĐENO za 4.7]** → za sada exportati ručno na Macu.

---

## 7. Plan implementacije mreže (redoslijed)
1. `Net.gd` autoload: `host(port)`, `join(ip, port)`, `leave()`, signali; ENet peer, `max_clients = 1`.
2. Lokalni test: pokrenuti 2 instance iz editora (Debug → Customize Run Instances → 2) na `127.0.0.1`.
3. Player spawner + synchronizer + authority → dva igrača hodaju.
4. Vrata + pickup obrazac (§3.5) + `GameState` synchronizer.
5. Željko AI samo na serveru + sync stanja.
6. Svjetiljka sync.
7. Test preko **Tailscalea** između dva Maca.
8. Version handshake, disconnect ekrani.
9. Export ad-hoc → GitHub Release → frend Open Anyway.
10. (Poliranje) TwoVoip proximity chat; (opcijski) GodotSteam lobby.

---

## 8. Otvorena pitanja / za testirati
- [ ] Radi li GodotSteam GDExtension `SteamMultiplayerPeer` na Godot 4.7 + Apple Silicon (universal dylib).
- [ ] TwoVoip build za Godot 4.7 i macOS arm64.
- [ ] Je li host iza CG-NAT-a (bitno samo za rezervu s port forwardingom).
- [ ] Latencija preko Tailscalea: direktno ili DERP relay (`tailscale ping 100.x.y.z` pokazuje "via DERP" ili direktno).
- [ ] Ponašanje Gatekeepera na frendovoj verziji macOS-a (Sequoia/Tahoe) – postupak "Open Anyway" se kroz verzije mijenjao.

---

## Izvori
- Godot docs – High-level multiplayer: https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html
- Godot docs – Exporting for macOS: https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_macos.html
- Tailscale pricing / FAQ: https://tailscale.com/pricing , https://tailscale.com/docs/reference/faq/pricing , https://tailscale.com/blog/pricing-v4
- GodotSteam: https://github.com/GodotSteam/GodotSteam , https://godotsteam.com/howto/multiplayer_peer/ , https://godotengine.org/asset-library/asset/2445
- expressobits steam-multiplayer-peer (pauziran): https://github.com/expressobits/steam-multiplayer-peer
- netfox / noray: https://github.com/foxssake/netfox , https://foxssake.github.io/netfox/netfox.noray/guides/noray
- TwoVoip: https://github.com/goatchurchprime/two-voip-godot-4 ; forum problem: https://forum.godotengine.org/t/player-can-hear-themselves-in-online-proximity-chat-game-after-4-4-to-4-5-move/129933
- Apple – Open a Mac app from an unknown developer: https://support.apple.com/guide/mac-help/open-a-mac-app-from-an-unidentified-developer-mh40616/mac
- Eclectic Light – pokretanje nenotariziranog koda: https://eclecticlight.co/2026/08/11/how-can-you-run-code-that-hasnt-been-notarised/
