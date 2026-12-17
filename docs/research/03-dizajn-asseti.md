# 03 – Dizajn igre i asset pipeline

> Istraživanje za co-op PSX horor (Godot 4.7.2 + Blender 5.3, oba Maca na Apple Siliconu).
> Datum: 17. 12. 2026.
> Oznake: **[potvrđeno]** znači da je provjereno na službenoj stranici ili u repozitoriju tijekom istraživanja. **[nepotvrđeno]** znači da podatak dolazi iz forum posta, trećeg izvora ili iz općeg znanja, pa ga treba provjeriti prije nego što se na njega osloniš.
> Ovdje su opisani **principi**. Ne kopiramo nijednu postojeću igru, njezina imena, assete ni razine.

---

## 1. Što čini co-op chase horor strašnim i zabavnim

### 1.1 Pacing: napetost i olakšanje
- **Krivulja napetosti, ne zid napetosti.** Horor radi u ciklusima: *napetost raste → vrhunac (susret, bijeg) → olakšanje (sigurna soba, kratka šala između igrača) → ponovno raste*. Ako je stalno strašno, igrač otupi i odustane. Ako se nikad ne dogodi ništa, dosadi mu se. Izvor principa: [The Balancing Act of Tension in Horror Game Design](https://www.gamedeveloper.com/design/the-balancing-act-of-tension-in-horror-game-design) i sažetak GDC predavanja [Defining Horror as Tension](https://gamedev.net/news/4735-defining-horror-as-tension-silent-hill-f/).
- **"Direktor" napetosti.** Skripta na razini igre prati mjeru napetosti (`menace`), npr. koliko je Željko blizu igrača i koliko dugo, pa po potrebi **odmakne** progonitelja ili ga **pošalje bliže**. Dvoslojni pristup: *direktor zna gdje su igrači, ali progonitelju daje samo približna "područja za pretragu"*. Tako AI djeluje pametno, a ne vara očito. Izvor: [The Perfect Organism – AI of Alien: Isolation](https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation), [Dead Space Intensity Director](https://www.ea.com/technology/news/inside-dead-space-4-the-intensity-director).
- **Prijedlog strukture naše igre (3 čina, 30–60 min):**
  1. **Šuma (uvod, niska napetost):** auto se pokvari, igrači se snalaze, nalaze tragove Damira (tenisica, poruka, crtež). Nema progonitelja, samo zvukovi i silueta u daljini. Učimo kontrole i baterijsku svjetiljku.
  2. **Kuća (srednji dio, napetost raste):** istraživanje, zagonetke za dvojicu, Željko patrolira. Postoje sigurne zone (npr. podrum s generatorom) za predah.
  3. **Spašavanje i bijeg (vrhunac):** Damir je pronađen, Željko postaje agresivniji (brži i bolje čuje), trojica bježe do izlaza ili auta. Kratak završni prizor.
- **Tišina je alat.** Prije velikog trenutka maknemo glazbu i ambijent na 3–5 sekundi.

### 1.2 AI progonitelja (Željko): stanja
Preporuka je jednostavan **automat stanja** (state machine) u GDScriptu, a za kretanje služe `NavigationAgent3D` i `NavigationRegion3D`. **AI se izvršava samo na hostu** (vidi dokumente o mreži).

| Stanje | Ponašanje | Prijelaz |
|---|---|---|
| **Patrola** | Hoda između točaka (`Marker3D`), povremeno stane i "osluškuje" | čuje zvuk → Istraga; vidi igrača → Potjera |
| **Istraga** | Ide do zadnje poznate pozicije zvuka, pretražuje okolo (nasumične točke u radijusu) | ništa ne nađe 10–20 s → Patrola; vidi igrača → Potjera |
| **Potjera** | Trči prema igraču, ažurira zadnju viđenu poziciju | izgubi pogled X s → Gubljenje traga; uhvati → Hvatanje |
| **Gubljenje traga** | Ide do zadnje viđene točke, "njuška", provjerava 1–2 skrovišta u blizini | ništa → Istraga, zatim Patrola |
| **Hvatanje** | Animacija hvatanja, igrač "pada" (vidi 1.5) | → Patrola, nakon kratke pauze |

**Vid:**
- Stožac vida (npr. 90–110°, domet 15–20 m), plus **raycast** od očiju do glave i torza igrača da zid blokira pogled.
- **Mjerač otkrivanja** se ne puni odmah: puni se brže kad je igrač bliže i osvijetljen (upaljena svjetiljka), a sporije u mraku i kad čuči. Igrač tako ima pola sekunde do sekunde za reakciju, što je pošteno.
- Upaljena baterijska svjetiljka čini igrača vidljivim i s veće udaljenosti. To je odluka *rizik ↔ korist*.

**Sluh:**
- Svaka radnja emitira "zvučni događaj" s radijusom: hodanje 3 m, trčanje 10 m, pad predmeta 15 m, vrata koja škripe 8 m, **glasovni chat** (opcionalno, vidi 1.6).
- Funkcija npr. `NoiseBus.emit(position, radius)` (autoload) šalje signal, a Željko reagira ako je u radijusu.
- Bacanje predmeta (boca, kamen) za **odvlačenje pažnje** je jeftina i zabavna co-op mehanika.

**Skrivanje (ormari, pod krevetom):**
- `Area3D` skrovišta: igrač ulazi interakcijom, kamera prelazi u fiksni pogled kroz proreze ormara ili s poda.
- Pravilo poštenja: **ako Željko nije vidio igrača kako ulazi, ne zna da je unutra.** Ako je vidio, otvara baš to skrovište.
- Mehanika **zadržavanja daha** (drži tipku, ograničeno trajanje) kad je Željko blizu skrovišta. Pruža napetost bez nasilja.
- Ako netko predugo koristi isto skrovište, direktor Željku daje nagovještaj da "provjeri ormare". Tako se kampiranje ne isplati.

### 1.3 Zadaci koji traže suradnju
Cilj je da dvojica **moraju** razgovarati i podijeliti uloge:
- **Mamac i lopov:** jedan napravi buku na jednom kraju kuće, drugi u međuvremenu uzme ključ.
- **Generator i vrata:** jedan drži ručicu ili popravlja osigurač u podrumu, drugi prolazi kroz vrata koja su otvorena samo dok struja radi.
- **Podijeljena informacija:** šifra brave je napisana na papiru u jednoj sobi, a brava je u drugoj. Igrači je prenose glasom (ili kroz walkie-talkie predmet).
- **Podizanje:** dvojica zajedno pomaknu težak ormar ili podignu drugoga do prozora ili tavana.
- **Stražar:** jedan gleda kroz prozor ili kameru gdje je Željko, drugi pretražuje ladice.
- **Damir u finalu:** Damira treba osloboditi (npr. pronaći ključ od sobe ili lokota) i zatim voditi. Treći lik koji prati igrače mijenja dinamiku bijega. Prikaz neka bude bez nasilja: Damir je zaključan u sobi, uplašen, ali neozlijeđen.

### 1.4 Jumpscare pravila
1. **Rijetko:** najviše 1 pravi jumpscare na 10–15 minuta. Ostalo grade zvuk i nagovještaj.
2. **Zarađen:** jumpscare dolazi nakon gradnje napetosti, ne iz vedra neba.
3. **Lažni jumpscare** (mačka, prozor koji lupa) nekoliko puta, a pravi tek kad igrač spusti gard.
4. **Nikad dvaput isto mjesto** u istoj partiji. Skripte okidača se gase nakon prvog pokretanja.
5. **Ne kažnjavati jumpscareom.** Hvatanje je posljedica igranja. Jumpscare je začin, ne kazna.
6. **Co-op specifično:** jumpscare koji vidi samo jedan igrač, a drugi ga "ne vjeruje", odlično radi u paru (npr. silueta u prozoru vidljiva samo jednom klijentu).
7. Glasnoću jumpscare zvuka **ograniči**: napraviti iznenađenje, ne oštetiti sluh. Svi zvučni efekti idu kroz audio bus s limiterom.

### 1.5 Spašavanje palog suigrača
- Kad Željko uhvati igrača, igrač **ne umire odmah**. Postaje "onesviješten" ili zarobljen (npr. zaključan u podrumu ili sobi).
- Drugi igrač ima vremenski prozor (60–90 s) da ga oslobodi: dođe do njega i drži interakciju 3 s. To stvara herojske trenutke i dramu.
- Ako su obojica uhvaćeni, slijedi **Game over** i povratak na zadnji checkpoint (npr. ulaz u kuću, podrum).
- Kraj partije ne bi smio poništiti sve. Checkpointi po činovima su dovoljni.
- Prikaz hvatanja: **zatamnjenje ekrana, VHS smetnje, zvuk**. Bez grafičkog nasilja. U PSX stilu manje prikazivanja zapravo djeluje strašnije.

### 1.6 Zvuk kao mehanika
- **Prostorni zvuk** (`AudioStreamPlayer3D`) Željkovih koraka. Igrači moraju moći čuti s koje strane dolazi i koliko je blizu. To je glavni izvor napetosti.
- **Različite površine:** drvo škripi, tepih je tih, staklo na podu je glasno. Isto važi za Željka i za igrače.
- **Leitmotiv:** Željko ima prepoznatljiv zvuk (zviždukanje, pjevušenje, zveckanje ključeva), pa se zna da je blizu prije nego što se vidi.
- **Proximity voice chat** (glas se čuje samo u blizini suigrača, a Željko ga može "čuti") je jako zabavan, ali tehnički zahtjevniji. **Preporuka:** v1 bez toga (koristite Discord), a za v2 razmotriti Godot `AudioStreamMicrophone` ili addon. **[nepotvrđeno: zrelost Godot voice-chat addona nije provjerena]**
- Ambijent šume (vjetar, sove, grane) prelazi u ambijent kuće (zujanje struje, cijevi, sat).
- Glazba se uključuje samo u potjeri (dinamički slojevi): tiho → bubanj → puna potjera.

### 1.7 Specifično za našu priču
- Tragovi Damira u šumi i kući (tenisica, crteži, poruke "pomozite", ogrebotine na vratima) vode igrače i grade osobnu povezanost.
- Željko je strašan kroz **ponašanje i zvuk**, ne kroz krv. To je i ukusnije s obzirom na to da su likovi stvarne osobe.
- **Etika:** igra je privatna, samo za vas dvojicu. Željko (i Damir, odnosno njegovi roditelji, ako je maloljetan) trebaju znati za igru i pristati da im se lice koristi. Igru s njihovim licima nemojte objavljivati (itch.io, YouTube i sl.). Za javnu verziju napravite generička lica.

---

## 2. Besplatni asseti (CC0 i permisivne licence)

| Izvor | Što | Licenca | Status |
|---|---|---|---|
| [Poly Haven](https://polyhaven.com) ([licenca](https://polyhaven.com/license)) | HDRI nebo, PBR teksture (drvo, zid, tlo), 3D modeli (namještaj, drveće) | CC0, bez obaveze navođenja | **[potvrđeno]** |
| [ambientCG](https://ambientcg.com) ([licenca](https://docs.ambientcg.com/license)) | PBR teksture (tapete, beton, zemlja, kora drveta) | CC0 1.0, navođenje opcionalno | **[potvrđeno]** |
| [Kenney](https://kenney.nl/assets) ([support](https://kenney.nl/support)) | Low-poly modeli (namještaj, priroda), UI, **zvukovi**, prototip teksture | CC0 ("all game assets ... public domain licensed (CC0)") | **[potvrđeno]** |
| [Quaternius](https://quaternius.com) | Low-poly priroda, namještaj, likovi | CC0 | **[potvrđeno za pojedine packove]**: provjeri svaki pack |
| [Quaternius Universal Base Characters](https://quaternius.com/packs/universalbasecharacters.html) | Rigani humanoidni likovi (baza za Željka i igrače) | CC0 | **[potvrđeno prema pretrazi]** |
| [Quaternius Universal Animation Library](https://quaternius.itch.io/universal-animation-library) i [UAL 2](https://quaternius.com/packs/universalanimationlibrary2.html) | 120–130+ animacija (hod, trčanje, čučanj, puzanje, sjedenje...) na jednom rigu, kompatibilan s Godotom | CC0 (besplatna "Standard" verzija, Pro i Source se plaćaju) | **[potvrđeno prema pretrazi]**: **dobra CC0 alternativa Mixamu** |
| [Mixamo](https://www.mixamo.com) | Auto-rig + tisuće animacija | Adobe uvjeti, nije CC0 (vidi 2.1) | **[djelomično potvrđeno]** |
| [Freesound](https://freesound.org) | Zvučni efekti (koraci, škripa, vjetar, vrata) | CC0, CC BY ili CC BY-NC, **po zvuku** (vidi 2.2) | **[potvrđeno]** |
| [Retro Horror Item Kit (3Dexter)](https://3dexter.itch.io/retrohorrorkit) | PSX propovi: radio, nož, svjetiljka, lokot i ključ (3.122 tris, teksture 256–1024px) | CC0 1.0, "name your own price" | **[potvrđeno]** |
| [itch.io kolekcija "PSX horror"](https://itch.io/c/2806563/psx-horror), [PSX assets](https://itch.io/c/4146375/psx-assets) | Puno PSX horor packova | **Različito**: neki su CC0, neki "royalty free, bez redistribucije" | **[provjeriti svaki pack]** |
| [Low Poly 3D PSX Horror Game Asset Pack (Wildenza)](https://itch.io/games-like/2604998/low-poly-3d-psx-horror-game-asset-pack) | PSX horor modeli | "royalty free", **nije CC0** | **[nepotvrđeno]** |
| [OpenGameArt – CC0 Quaternius](https://opengameart.org/content/all-cc0-uploader-quaternius) | Mirror Quaternius assetsa | CC0 | **[potvrđeno prema pretrazi]** |
| [awesome-cc0 (GitHub lista)](https://www.github.com/madjin/awesome-cc0) | Popis CC0 izvora | n/a | info |

**Godot addoni za PSX izgled (kod, ne asseti):**
- [scolastico/psx_visuals_gd4](https://github.com/scolastico/psx_visuals_gd4) (MIT): vertex snap (jitter), affine warping, magla, dithering (post-process), auto-zamjena `StandardMaterial3D` PSX shaderom. Postavke su u *Project Settings → Globals → Shader Globals*. **[potvrđeno: README]**. Točna minimalna 4.x verzija nije navedena, pa kompatibilnost s 4.7 treba **testirati**. Na [Asset Libraryju](https://www.godotengine.org/asset-library/asset/4687) se zove "PS1 / PSX Visuals – GD4 Port".
- [MenacingMecha/godot-psx-style-demo](https://github.com/MenacingMecha/godot-psx-style-demo): shaderi za vertex snapping, affine mapping, ograničenu dubinu boje i dithering. **[djelomično potvrđeno]**
- [PSX Style Camera Shader (Asset Library)](https://www.godotengine.org/asset-library/asset/2695): magla, dithering, color limiter, šum na kameri. **[nepotvrđeno: licenca i 4.7]**
- [AnalogFeelings/godot-psx](https://github.com/AnalogFeelings/godot-psx): napomena o Gouraud shadingu u 4.x možda je zastarjela. **[nepotvrđeno]**
- VHS šum, scanlines i kromatska aberacija: najlakše kao vlastiti `canvas_item` shader na `ColorRect` preko cijelog ekrana. Primjeri su na [godotshaders.com](https://godotshaders.com) (licence po shaderu, većinom CC0 ili MIT). **[provjeriti po shaderu]**

### 2.1 Mixamo: uvjeti korištenja
- Besplatno uz **Adobe ID** (besplatan račun). Prema službenom FAQ-u, likovi i animacije su **royalty-free za osobne, komercijalne i neprofitne projekte, uključujući video igre**. **[potvrđeno sekundarno: sažetak pretrage službenog Adobe FAQ-a; izravno otvaranje [FAQ stranice](https://helpx.adobe.com/creative-cloud/faq/mixamo-faq.html) vratilo je 403]**
- **Ne smiješ redistribuirati sirove FBX datoteke** kao assete (npr. staviti ih javno na GitHub kao zasebne datoteke). U igri, ugrađene i izvezene, su u redu. **[nepotvrđeno: tumačenje korisnika foruma, [Adobe Community FAQ](https://community.adobe.com/questions-696/mixamo-faq-licensing-royalties-ownership-eula-and-tos-589400)]**
- Ne smiješ ih koristiti za treniranje ML modela. **[nepotvrđeno]**
- Uvjeti važe u trenutku korištenja i mogu se promijeniti. Prije korištenja pročitaj aktualne "Additional Terms".
- **Praktično za nas:** ako projekt držiš u **privatnom** Git repozitoriju, Mixamo je OK. Ako želiš izbjeći svaku sivu zonu, koristi **Quaternius UAL (CC0)**.

### 2.2 Freesound: licence
- **CC0:** radi što hoćeš, navođenje nije potrebno.
- **CC BY:** smiješ koristiti i komercijalno, ali **moraš navesti autora** (u igri: ekran "Zasluge" / `CREDITS.md`).
- **CC BY-NC:** navođenje + **zabranjena komercijalna upotreba**. Za privatnu igru je OK, ali ako ikad bude javna ili prodajna, te zvukove treba zamijeniti.
- Stari zvukovi mogu biti pod "Sampling+" licencom, pa tih izbjegavati.
- U pretrazi filtriraj **License: Creative Commons 0**. Za svaki skinuti zvuk zapiši URL, autora i licencu u `assets/audio/CREDITS.md`.
- Izvor: [Freesound FAQ](https://freesound.org/help/faq), [CC licence za zvuk](https://audiocommons.github.io/2019/01/04/cc-licenses.html). **[potvrđeno]**
- Dodatno: Kenney audio packovi (CC0) za UI i općenite efekte.

### 2.3 Prijedlog liste assetsa po lokaciji
- **Šuma:** drveće, grmlje i kamenje (Quaternius Nature / Kenney Nature Kit), tekstura tla (ambientCG), noćno nebo (Poly Haven HDRI, tamni) ili jednostavno crna pozadina s maglom. Auto: Kenney Car Kit (low-poly). **[provjeriti dostupnost]**
- **Kuća:** CSG blockout (vidi 3.4), tapete, drvo i pločice (ambientCG, smanjeno na 128px), namještaj (Kenney Furniture Kit, Quaternius), horor propovi (3Dexter).
- **Likovi:** Quaternius Universal Base Characters kao baza za igrače, Željka i Damira, plus Quaternius UAL ili Mixamo animacije.

---

## 3. Pipeline: od fotografije lica do PSX lika u Godotu

### 3.0 Priprema fotografija
1. Korisnik stavlja fotografije u `assets/reference/zeljko/` i `assets/reference/damir/`. Idealno: **ravno sprijeda** (neutralan izraz, ravnomjerno svjetlo, bez naočala ako je moguće), **profil** (90°) i opcionalno ¾ pogled. Bonus: slika cijelog tijela za boju odjeće.
2. U GIMP-u ili Pregledu (Preview):
   - izreži samo lice, **poravnaj oči horizontalno**
   - spremi kao `zeljko_front.png` / `zeljko_side.png`
   - **reference ne idu u Git** ako repozitorij nije privatan (`.gitignore` → `assets/reference/`)

### 3.1 Low-poly glava i tijelo (Blender 5.3)
**Opcija A, najbrže za početnika (preporučeno):**
1. Uvezi **Quaternius Universal Base Character** (`.glb`/`.fbx`) u Blender. Već je riggan i kompatibilan s UAL animacijama.
2. Po potrebi smanji broj poligona glave (*Decimate* modifier, ili ručno) da izgleda "PS1" (~300–800 tris za glavu, 1.500–3.000 za cijeli lik).

**Opcija B, vlastita glava:**
1. *Add → Image → Reference*: front foto u Front view (Numpad 1), side foto u Right view (Numpad 3).
2. Kreni od kocke s *Subdivision Surface* (level 1–2), *Apply*, pa oblikuj u Edit modu (*Proportional Editing* O) da se uklopi u reference. Koristi *Mirror* modifier po osi X.
3. Cilj je ~200–600 trokuta. Neka bude "kockasto", to je PSX šarm.

Tutorijali: [Blender Studio – Low Poly Character Creation](https://studio.blender.org/training/low-poly-character-creation/), [Wikibooks: Model a Low Poly Head](https://en.wikibooks.org/wiki/Blender_3D:_Noob_to_Pro/Model_a_Low_Poly_Head), [Sketchfab: Realistic Unshaded Low Poly Portrait](https://sketchfab.com/blogs/community/tutorial-creating-realistic-unshaded-low-poly-portrait).

### 3.2 Projekcija lica (UV "Project from View")
1. Edit mode na glavi, Front view (Numpad 1), **ortografski** pogled (Numpad 5).
2. Odaberi **prednje lice** (od ušiju naprijed) → `U` → **Project From View (Bounds)**.
3. U *UV Editoru* otvori `zeljko_front.png` i poravnaj UV otok tako da oči, nos i usta padnu na pravo mjesto (G/S/R u UV editoru).
4. Odaberi **bočne strane** → Right view (Numpad 3) → `U` → Project From View. Te UV-ove poravnaj na `zeljko_side.png`, ili ih jednostavno stavi na područje kože ili kose iste fotografije.
5. Stražnji dio glave i kosu mapiraj na komad boje kose.
6. **Spajanje u jednu teksturu:** najlakše je u *Texture Paint* modu s *Clone* kistom ili *Projection painting*, ili jednostavnom metodom: novi image 256×256, novi UV map → *Bake* (Cycles, Bake type *Diffuse*, samo *Color*) s materijala koji koristi front i side projekcije u jednu atlas teksturu. **[nepotvrđeno: točan redoslijed izbornika u Blenderu 5.3 može se razlikovati od starijih verzija]**
7. Opisi tehnike: [itch.io devlog: How to project a flat face texture onto a 3D head mesh](https://itch.io/devlog/1106516/how-to-project-a-flat-face-texture-onto-a-3d-head-mesh-in-blender.amp), [FaceBuilder (KeenTools) vodič](https://medium.com/@keentools/facebuilder-for-blender-guide-cbb10c717f7c). FaceBuilder automatski prilagodi glavu fotografijama, ali je **plaćeni addon (ima probni period)**. **[nepotvrđeno: trenutni cjenik]**

### 3.3 PSX obrada teksture
1. Izvezi teksturu lica i tijela kao PNG.
2. Smanji na **128×128 (lice) / 256×256 (cijeli lik)**: GIMP *Image → Scale Image*, interpolacija **None** ili Linear, po ukusu.
3. Opcionalno: *Image → Mode → Indexed* (32–64 boje) za PS1 paletu, malo šuma ili dither.
4. U Godotu: tekstura **Filter: Nearest**, *Mipmaps: off*. Na materijalu ili kroz PSX shader se to dobije automatski.
5. Jezivi trik: lagano razvuci oči ili usta, smanji saturaciju, malo tamniji ten. To radi "uncanny" efekt, a lice ostaje prepoznatljivo.

### 3.4 Rigging i animacije
**Put 1: Quaternius base + UAL (CC0, preporučeno):**
- Lik je već riggan na istom kosturu kao animacije. U Godotu se animacije uvezu kao **Animation Library** i dodaju na `AnimationPlayer`.

**Put 2: Mixamo:**
1. U Blenderu spoji glavu i tijelo u jedan mesh (ili roditelj), primijeni transformacije (*Ctrl+A → All Transforms*), izvezi **FBX**.
2. Na [mixamo.com](https://www.mixamo.com) → *Upload Character* → postavi markere (brada, zapešća, laktovi, koljena, prepone) → auto-rig.
3. Skini: prvu animaciju **With Skin** (T-pose ili Idle), a ostale (Walk, Run, Crouch Walk, Search/Look Around, Grab, Idle) **Without Skin**, FBX, 30 fps, *In Place* za lokomociju.
4. Opcija: u Blenderu spoji sve akcije u jedan `.blend` i izvezi **.glb** (glTF 2.0) s *Animation → NLA/Actions*.

**Uvoz u Godot 4.7:**
- Datoteke `.glb` (preporučeno) ili `.fbx` (Godot 4 ima ugrađeni FBX import preko ufbx) stavi u `res://assets/characters/zeljko/`.
- Dvoklik → *Advanced Import Settings* → Skeleton3D → **Retarget → Bone Map → novi `BoneMap` sa `SkeletonProfileHumanoid`**. Ovo omogućuje dijeljenje animacija između likova (Željko, igrači, Damir).
- Animacije uvezi kao **Animation Library** i dodaj ih na `AnimationPlayer` / `AnimationTree`.
- Paziti: Mixamo kosti imaju prefiks `mixamorig:`. Rest pose mora biti T-pose ili sličan, inače se ruke uvijaju.
- Dokumentacija: [Godot 4.7 – Retargeting 3D Skeletons](https://docs.godotengine.org/en/4.7/tutorials/assets_pipeline/retargeting_3d_skeletons.html) **[potvrđeno da postoji za 4.7]**. Addon [MixaBridge](https://www.godotengine.org/asset-library/asset/5096) automatizira Mixamo retargeting i izradu AnimationLibraryja (Godot 4.4+). **[nepotvrđeno: rad s 4.7]**. Forum: [Mixamo animation retarget](https://forum.godotengine.org/t/mixamo-animation-retarget/137067).

### 3.5 Blockout mape
**Kuća → CSG u Godotu (preporučeno za start):**
- `CSGCombiner3D` + `CSGBox3D` za zidove, podove i stropove. Rupe za vrata i prozore su `CSGBox3D` u *Subtraction* modu.
- Brzo iteriranje direktno u editoru, kolizija je ugrađena (`use_collision = true`).
- Kad je raspored gotov: CSG → *Bake Mesh Instance* / *Bake Collision Shape* (dostupno u Godotu 4.4+) **[nepotvrđeno: točan naziv opcije u 4.7]** radi performansi, ili izvoz u Blender za finalni model.
- Pravila dizajna kuće: **petlje** (dvoja vrata u sobu, dva stubišta), da potjera ne završi u slijepoj ulici. **Sigurna soba** u svakom činu. **Vidljive linije** (dugi hodnik u kojem vidiš Željka iz daljine). 2 kata + podrum.

**Šuma → Godot teren + MultiMesh:**
- Jednostavni `MeshInstance3D` (subdivided plane deformiran u Blenderu) kao tlo.
- Drveće postaviti s `MultiMeshInstance3D` (*Populate Surface*), jeftino za performanse.
- **Gusta magla** (`Environment → Fog`/`Volumetric Fog`, ili PSX distance fog) skriva rub mape i daje atmosferu. Klasični PS1 trik.
- Staza vodi do kuće (svjetlo u prozoru kao orijentir).
- Addon za teren, ako zatreba: Terrain3D (MIT). **[nepotvrđeno: kompatibilnost s 4.7]**

**Alternativa: GridMap:**
- `GridMap` + `MeshLibrary` od Kenney modularnih zidova. Brže za "tile" interijere, ali manje fleksibilno od CSG-a za nepravilne sobe.

**Blender blockout:**
- Za finalnu kuću: modeliraj sobe kao jednostavne kocke, pa *Export → glTF 2.0 (.glb)*. U Godotu u import postavkama postavi suffix `-col` / `-colonly` na objekte za automatsku koliziju.

### 3.6 Struktura foldera (prijedlog)
```
horror igra/
├─ assets/
│  ├─ reference/{zeljko,damir}/     # fotografije, ne commitati javno
│  ├─ characters/{zeljko,damir,player}/
│  ├─ props/   environment/   textures/
│  └─ audio/{sfx,ambient,music}/  + CREDITS.md
├─ blender/                         # .blend izvorni fajlovi
└─ docs/research/
```

### 3.7 Kontrolna lista za lik (Željko)
- [ ] Fotografije u `assets/reference/zeljko/`
- [ ] Bazni lik (Quaternius) uvezen u Blender
- [ ] Glava low-poly, UV projekcija front i side
- [ ] Tekstura 128–256px, Nearest filter
- [ ] Rig (Quaternius) ili Mixamo auto-rig
- [ ] Animacije: idle, walk, run, search, grab
- [ ] Izvoz `.glb` → Godot → BoneMap (Humanoid) → AnimationTree
- [ ] PSX shader primijenjen, test u magli i mraku
- [ ] Isto za Damira (animacije: idle uplašeno, sjedenje, hod)

---

## 4. Otvorena pitanja i rizici
- Kompatibilnost PSX addona i MixaBridgea s Godotom **4.7.2**: testirati u praznom projektu prije integracije.
- Mixamo uvjeti su se mijenjali, pa za dugoročnu sigurnost koristiti Quaternius UAL (CC0).
- Proximity voice chat: odgoditi za v2.
- Fotografije: kvaliteta presudno utječe na prepoznatljivost. Loše svjetlo daje mutno lice. Profil fotografija znatno pomaže.
- Pristanak Željka i Damira (i Damirovih roditelja) prije nego što se njihova lica koriste. Igru ne objavljivati javno.

## Izvori
- [The Balancing Act of Tension in Horror Game Design](https://www.gamedeveloper.com/design/the-balancing-act-of-tension-in-horror-game-design)
- [The Perfect Organism – AI of Alien: Isolation](https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation)
- [Dead Space – Intensity Director](https://www.ea.com/technology/news/inside-dead-space-4-the-intensity-director)
- [Defining Horror as Tension (GDC)](https://gamedev.net/news/4735-defining-horror-as-tension-silent-hill-f/)
- [Poly Haven licenca](https://polyhaven.com/license) · [ambientCG licenca](https://docs.ambientcg.com/license) · [Kenney support](https://kenney.nl/support)
- [Quaternius Universal Base Characters](https://quaternius.com/packs/universalbasecharacters.html) · [Quaternius UAL](https://quaternius.itch.io/universal-animation-library) · [UAL 2](https://quaternius.com/packs/universalanimationlibrary2.html)
- [Mixamo FAQ (Adobe)](https://helpx.adobe.com/creative-cloud/faq/mixamo-faq.html) · [Adobe Community Mixamo FAQ](https://community.adobe.com/questions-696/mixamo-faq-licensing-royalties-ownership-eula-and-tos-589400)
- [Freesound FAQ](https://freesound.org/help/faq) · [CC licence – Audio Commons](https://audiocommons.github.io/2019/01/04/cc-licenses.html)
- [3Dexter Retro Horror Item Kit](https://3dexter.itch.io/retrohorrorkit) · [itch.io PSX horror kolekcija](https://itch.io/c/2806563/psx-horror)
- [psx_visuals_gd4](https://github.com/scolastico/psx_visuals_gd4) · [godot-psx-style-demo](https://github.com/MenacingMecha/godot-psx-style-demo) · [godot-psx](https://github.com/AnalogFeelings/godot-psx) · [PSX Style Camera Shader](https://www.godotengine.org/asset-library/asset/2695)
- [Godot 4.7 Retargeting 3D Skeletons](https://docs.godotengine.org/en/4.7/tutorials/assets_pipeline/retargeting_3d_skeletons.html) · [MixaBridge](https://www.godotengine.org/asset-library/asset/5096)
- [itch.io devlog – face projection](https://itch.io/devlog/1106516/how-to-project-a-flat-face-texture-onto-a-3d-head-mesh-in-blender.amp) · [Blender Studio Low Poly Character](https://studio.blender.org/training/low-poly-character-creation/) · [FaceBuilder](https://medium.com/@keentools/facebuilder-for-blender-guide-cbb10c717f7c)
