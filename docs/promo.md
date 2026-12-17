# ŽELJKO — promo kit

Gotovi tekstovi za objave. Kopiraj, zalijepi, prilagodi po potrebi. Ništa od ovoga nije objavljeno.

## Linkovi

| Što | Link |
|---|---|
| Stranica za preuzimanje | https://leonkreso784-bit.github.io/zeljko-horror/ |
| Direktni download (Mac) | https://github.com/leonkreso784-bit/zeljko-horror/releases/latest/download/Zeljko-mac.zip |
| GitHub repo (izvorni kod) | https://github.com/leonkreso784-bit/zeljko-horror |
| Instalacija jednom naredbom | `curl -fsSL https://leonkreso784-bit.github.io/zeljko-horror/install.sh \| bash` |

**Najbolji screenshotovi za objave:** `media/06_hall.png` (naslovna), `media/09_zeljko.png`, `media/04_front.png`, `media/08_basement.png`, `media/02_forest.png`.
Na Redditu i Discordu slika/GIF/video uvijek prolazi bolje od samog teksta.

**Iskreno, uvijek:** igra je besplatna, napravljena brzo, ovo je prva epizoda, za sada samo macOS (browser verzija dolazi). Ne obećavaj ono što nije gotovo.

---

## 1. r/godot (engleski, developerski kut)

**Flair:** `selfpromo (games)` (provjeri trenutnu listu flairova prije objave)

**Naslov:**
> I made a free 4-player co-op VHS horror game in Godot 4 — procedural audio, CC0 assets, enemy AI that hears you run

**Tekst:**
```
Hey r/godot! I just released the first episode of ŽELJKO, a small free co-op horror game I built pretty quickly in Godot 4.7 (pure GDScript).

The setup: your little brother Damir has been kidnapped by Željko. You and up to 3 friends walk through a forest at night to a big old house, find keys (shed → front door, upstairs bedroom → basement cell), free Damir and run back to the road while Željko hunts you.

Some tech bits that might be interesting:

- Multiplayer: ENet high-level multiplayer, one player hosts (UDP 7777), others join by IP. Works over LAN or Tailscale. Up to 4 players, downed players can be revived by teammates.
- Enemy AI: sight cones + line-of-sight raycasts, hearing (sprinting is loud, crouching is quiet, flashlight makes you visible), NavigationAgent pathing, he opens doors and chases.
- VHS look: a single screen-space shader (scanlines, chroma bleed, noise, vignette) plus a REC / date overlay for the found-footage feel.
- Audio: every sound is synthesized in code at startup (raw samples → AudioStreamWAV) — footsteps, door creaks, drones, stingers. Zero audio files.
- Assets: all models and textures are CC0 from Poly Haven. Trees were optimized for performance.
- Headless tests: I run the game flow and a host+client multiplayer test with `godot --headless` to catch regressions.

It's rough around the edges and it's only episode 1, but it's free and the source is on GitHub. macOS build for now (universal), browser version coming.

Download: https://leonkreso784-bit.github.io/zeljko-horror/
Source: https://github.com/leonkreso784-bit/zeljko-horror

Happy to answer questions about the procedural audio or the networking — and I'd love feedback on what to improve.
```

---

## 2. r/IndieDev (engleski, kut igrača + malo dev priče)

**Naslov:**
> My free co-op horror game is out: walk into the woods with friends, find your kidnapped brother, don't get caught

**Tekst:**
```
ŽELJKO is a short, free first-person horror game for up to 4 players, shot like an old VHS tape.

Your younger brother Damir was taken by Željko. Follow the path through a night forest to a big house, find the keys, get to the basement cell — then the lights go out and you have to get Damir back to the road while Željko hunts you.

- Co-op for up to 4 (revive your friends when he catches them)
- An enemy that sees and hears you — sprinting is loud, crouching and killing your flashlight helps
- Found-footage VHS look, scripted jumpscares
- All sounds generated in code, CC0 assets from Poly Haven

It's a small first episode made quickly in Godot, so it's rough, but it's completely free. macOS now, browser version soon.

https://leonkreso784-bit.github.io/zeljko-horror/

Any feedback welcome — what scared you, what broke, what was boring.
```

---

## 3. r/HorrorGaming (engleski, čisto igrački kut)

**Naslov:**
> ŽELJKO — a free found-footage co-op horror game. Bring up to 3 friends. Don't run, he can hear you.

**Tekst:**
```
REC ● 00:00:01

Your little brother Damir is gone. Željko took him to the old house past the forest.

ŽELJKO is a free first-person co-op horror game (1–4 players) with a VHS found-footage look. Walk the forest path at night, get into the house, find the keys, free Damir from the basement — and then get everyone back to the road alive.

Željko sees you, hears you, opens doors. If he catches a friend, you can pick them up. If he catches everyone, you start over.

Short first episode, made by a tiny indie dev, totally free. macOS right now, browser version coming soon.

https://leonkreso784-bit.github.io/zeljko-horror/

Play it with the lights off and tell me where you screamed.
```

---

## 4. Hrvatska / Balkan publika (Facebook grupe, Discord serveri)

```
📼 ŽELJKO — besplatni co-op horor, napravljen kod nas

Napravio sam malu horor igru u Godotu i besplatna je za skinuti.

Željko je oteo vašeg mlađeg brata Damira. S do 3 frenda idete noću kroz šumu do stare kuće, tražite ključeve (šupa, kat, podrum), oslobađate Damira i bježite do ceste — a Željko vas cijelo vrijeme lovi. Vidi vas, čuje vas kad trčite i otvara vrata. Ako uhvati frenda, možete ga podići.

🎥 VHS izgled kao stara kaseta iz '97.
👥 Co-op do 4 igrača
🔊 Svi zvukovi generirani u kodu
🇭🇷 Cijela igra na hrvatskom

Iskreno: ovo je prva epizoda i rađena je brzo, pa nije savršena — ali je besplatna i fora je s ekipom. Za sada samo Mac, verzija za browser dolazi uskoro.

⬇️ https://leonkreso784-bit.github.io/zeljko-horror/

Javite gdje ste se najviše usrali od straha 😅 i što da popravim.
```

*Napomena: u Facebook grupama prvo pročitaj pravila — mnoge zabranjuju reklamu ili traže odobrenje admina. Ako nisi siguran, pitaj admina porukom.*

---

## 5. TikTok / Reels / Shorts — scenarij za 30 sekundi

**Format:** okomito 9:16, 1080×1920. Snimaj igru u 16:9 pa izreži sredinu ili stavi gameplay u sredinu s tekstom gore i dolje.
**Zvuk:** originalni zvuk igre (procedural audio je dio šarma). Bez glazbe dok ne krene potjera.
**Titlovi:** uvijek uključeni, velikim slovima, kratko.

| Vrijeme | Kadar | Tekst na ekranu | Zvuk |
|---|---|---|---|
| 0–2 s | Crno → VHS **REC ● 00:00:00** overlay se pali, datum PROS 17 1997 | "Ova snimka je pronađena u šumi." / *"This tape was found in the woods."* | VHS šum, klik kamere |
| 2–6 s | Šuma, svjetiljka, staza (02_forest). Kamera polako ide naprijed; na sekundu se iza stabla vidi silueta | "Tražimo brata." | Vjetar, koraci po lišću |
| 6–9 s | Kuća se pojavi iz mraka, upaljeno svjetlo na katu (04_front) | "Bio je ovdje." | Tišina, dron |
| 9–12 s | Hodnik u kući (06_hall), polagano naprijed | — | Škripa poda |
| 12–14 s | **Vrata se zalupe** iza igrača (brzi okret kamere) | — | Glasni udarac |
| 14–18 s | Podrum, žarulja, Damir u ćeliji (08_basement) | "Damire?!" | Disanje |
| 18–21 s | Natpis **"OKRENI SE"** na ekranu → igrač se okrene → **jumpscare** (Željko lice, 09_zeljko) | "okreni se" | Stinger, glitch |
| 21–27 s | **Potjera**: trčanje kroz šumu, Željko iza, frend pada, drugi ga diže | "Ne trči. Čuje te." | Teški koraci, srce |
| 27–30 s | VHS cut na crno, logo **ŽELJKO**, "BESPLATNO · co-op do 4 igrača" | "Link u biu" / *"Free — link in bio"* | Gašenje kasete |

**Opis objave (HR):**
`Igrao sam ovo s ekipom i nitko nije spavao 😶 #horor #horrorgame #indiegame #coop #godot #vhs #foundfootage #gaming`

**Opis objave (EN):**
`Free co-op horror game, up to 4 friends. Don't turn around. #horrorgame #indiegame #coop #godot #vhs #foundfootage #scary #gamedev`

**Savjeti:** prve 2 sekunde odlučuju — ako REC intro ne drži pažnju, kreni odmah s jumpscareom pa "kako je počelo…". Napravi 3–4 varijante (samo jumpscare, samo potjera, reakcija frendova uživo) i objavi ih kroz nekoliko dana.

---

## 6. itch.io — opis stranice + tagovi

**Naslov:** ŽELJKO
**Kratki opis (tagline):** Free co-op found-footage horror. Find Damir. Don't look back.
**Žanr:** Horror · **Cijena:** besplatno (opcionalno "name your own price", minimum 0)
**Platforme:** macOS (browser uskoro)

**Opis:**
```
REC ● PROS 17 1997

Your younger brother Damir has been kidnapped by Željko and taken to the big old house past the forest.
You and up to three friends follow the path through the woods at night. Find the keys. Get inside. Find the cell in the basement.

Then get everyone back to the road.

FEATURES
• Co-op for 1–4 players (host + join by IP, works over LAN or Tailscale)
• Željko sees and hears you — sprinting is loud, crouching and turning off your flashlight helps
• He opens doors. He chases. If he catches a friend, revive them.
• VHS / found-footage visuals and scripted jumpscares
• All sound effects generated procedurally in code
• CC0 models and textures from Poly Haven
• Fully in Croatian (English coming later)

This is episode 1 — a short, free game made quickly in Godot 4. It's rough around the edges; feedback is very welcome.

Source code: https://github.com/leonkreso784-bit/zeljko-horror
```

**Tagovi (itch dopušta do 10):**
`horror`, `co-op`, `multiplayer`, `first-person`, `found-footage`, `vhs`, `psx`, `godot`, `short`, `atmospheric`

**Ostalo:** postavi 06_hall kao cover (630×500 izrez), dodaj svih 5 screenshotova i GIF potjere. Uključi "Community → Comments".

---

## 7. Discord najava (kratko)

```
📼 **ŽELJKO — epizoda 1 je vani!** (besplatno)

Co-op horor za do 4 igrača. Noć, šuma, stara kuća, oteti brat i Željko koji vas lovi.
Mac verzija sad, browser uskoro.

⬇️ https://leonkreso784-bit.github.io/zeljko-horror/

Igrajte s ugašenim svjetlom i javite gdje ste se prepali 👀
```

*Engleska verzija:*
```
📼 **ŽELJKO — Episode 1 is out!** (free)
Co-op horror for up to 4 players. Night forest, old house, a kidnapped brother and Željko hunting you.
macOS now, browser soon → https://leonkreso784-bit.github.io/zeljko-horror/
```

---

## 8. Checklista: gdje i kada objaviti

### Redoslijed (ne sve isti dan)
- [ ] **Dan 1:** r/godot (utorak–četvrtak, ~15:00–17:00 po našem vremenu = jutro u SAD-u)
- [ ] **Dan 1:** Discord najava (vlastiti server, Godot Discord u kanalu za showcase ako postoji)
- [ ] **Dan 2:** hrvatske Facebook grupe / Discord serveri (navečer, 19:00–22:00)
- [ ] **Dan 2–3:** prvi TikTok/Reels/Shorts (navečer 18:00–22:00; horor najbolje radi kasno)
- [ ] **Dan 3:** r/IndieDev (vikend ujutro po SAD vremenu, tj. subota/nedjelja ~15:00 kod nas)
- [ ] **Dan 4–5:** r/HorrorGaming (petak navečer — ljudi traže što igrati za vikend)
- [ ] **Kad bude spremno:** itch.io stranica (posebno kad izađe browser verzija — to je velika stvar za itch)
- [ ] Kasnije: r/playmygame, r/WebGames (tek kad browser verzija radi), r/CoopGaming

### Pravila i savjeti
- **Pročitaj pravila svakog subreddita prije objave.** r/godot traži flair (npr. *selfpromo*) i preferira objave s pričom o razvoju; r/HorrorGaming i r/IndieDev imaju pravila o samopromociji — neke traže omjer sadržaja i reklame.
- **Ne spamaj:** ne objavljuj isti tekst u 10 subreddita isti dan (Reddit to vidi kao spam i može te shadowbannati). Razmak od barem dan, i tekst prilagođen svakoj zajednici.
- **Ne crosspostaj iste minute** i ne koristi više računa.
- **Uvijek dodaj sliku, GIF ili video** — tekstualne objave igara gotovo nitko ne klikne.
- **Odgovaraj na komentare prva 2–3 sata** — to najviše diže objavu. Zahvali na kritici, ne svađaj se.
- **Budi iskren:** "besplatno, rađeno brzo, prva epizoda" — ljudi to cijene više od hypea.
- **Bilježi feedback** (bugovi, što je strašno, što je dosadno) i napiši kasnije objavu "update na temelju vaših komentara" — to je legitiman razlog za drugu objavu.
- **Mac upozorenje:** u komentarima budi spreman objasniti "desni klik → Open" / `xattr` zaobilaženje Gatekeepera (vidi README).
- Godot zajednica voli tehničke detalje — pripremi kratki GIF VHS shadera ili isječak koda za proceduralni zvuk ako netko pita.
- Ne objavljuj ništa što sugerira da su likovi stvarne osobe — Željko i Damir su izmišljeni likovi.
