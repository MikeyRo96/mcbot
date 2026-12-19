# Stabilizarea latenței Minecraft din România — cercetare și plan de test

Data cercetării: 3 decembrie 2026. Ținta declarată: `169.58.65.236:25565` (listener Velocity confirmat în audit). Scop: reducerea jitterului și a vârfurilor de latență pentru jucători din România, nu obținerea unei valori cosmetice de ping.

## Rezumat executiv

- **Modificări prezente pe VPS:** CUBIC este acum setat persistent pentru conexiunile TCP noi, iar `fq_codel` este pe `eth0`; DNS Cloudflare (`1.1.1.1`, `1.0.0.1`) este adăugat persistent alături de resolverele providerului. Resolverul VPS afectează lookup-urile inițiate de VPS, nu RTT-ul conexiunii Minecraft deja deschise.
- **Modificare tehnică făcută în această etapă:** workflow-ul read-only `advanced_live_tcp_audit` (commit `5185c11`) eșantionează timp de 30 s RTT/retransmisii pentru conexiunile TCP active către listenerul Velocity, fără a salva adresele jucătorilor. YAML și toate blocurile Python au fost validate; jobul GitHub a rulat cu succes.
- **Rezultatul testului live:** listener `25565`; zero socketuri de jucători detectate în cele 30 de eșantioane; zero RTT-uri și, prin urmare, nicio statistică sau concluzie despre pingul jucătorilor. Proba nu a fost flood, test de throughput sau captură de pachete. A rulat de pe VPS, în namespace-ul de rețea al Velocity; nu a măsurat traseul clientului din România.
- **Am schimbat BBR în CUBIC la cererea utilizatorului**, cu backup de config și workflow de rollback. Motivul este o relatare Reddit anecdotică despre chunk-uri lente cu BBR; nu avem benchmark independent și încă nu avem confirmarea jucătorului că spike-urile au dispărut.

## Ce merită făcut — în ordinea probabilității de a ajuta

| Prioritate | Intervenție / „life hack” | Unde acționează | Verdict / măsurare |
|---|---|---|---|
| 1 | Ethernet în loc de Wi-Fi; dacă e imposibil, 5 GHz/6 GHz, semnal bun, canal mai puțin aglomerat și test în același loc | PC-ul jucătorului și rețeaua locală | Testează ping simultan la gateway-ul routerului și la server. Dacă doar gateway-ul are jitter, problema e în Wi-Fi/LAN. |
| 2 | Oprește temporar uploadurile cloud, backupurile, update-urile Steam/Windows și transferurile din casă; compară apoi | Rețeaua casei | Foarte bun test de diagnostic. Dacă pingul explodează doar sub încărcare, testează bufferbloat. |
| 3 | SQM cu CAKE sau FQ-CoDel pe routerul WAN; pornește în jur de 90% din vitezele reale stabile și ajustează separat upload/download | Routerul jucătorului, la coada bottleneck-ului | Candidat principal pentru ping care crește când conexiunea e ocupată. OpenWrt avertizează că SQM consumă CPU și că hardware flow offloading poate ocoli SQM. Confirmă cu teste idle și sub upload/download. |
| 4 | MTR/traceroute repetat către IP-ul serverului, de pe conexiunea jucătorului, în perioade bune și rele | Ruta client → server | Arată schimbări și întârzieri de traseu; pierderea la un hop intermediar nu dovedește pierdere cap-la-cap, deoarece routerele pot limita ICMP. |
| 5 | Compară afișajul Minecraft `/ping`/Spark cu RTT TCP-ul socketului activ, MSPT/TPS și utilizarea CPU a proxy-ului/backend-ului | Server și client | Ajută să separi RTT-ul rețelei de tick lag, GC sau procesare Netty. Colectează în timpul simptomului, nu după. |
| 6 | Compară CUBIC cu baseline-ul BBR, cu același jucător, rută și activitate | VPS-ul, pentru traficul TCP emis de el | CUBIC este acum aplicat persistent, cu backup și rollback. Este un experiment, nu o soluție confirmată; schimbă transportul TCP emis de server, nu UDP și nu ruta clientului. |
| 7 | Scade `view-distance`/`simulation-distance` sau ajustează compression threshold numai dacă datele arată chunk burst, CPU sau bandă insuficientă | Paper/Purpur | Poate reduce volumul de chunk-uri și muncă server-side; nu scurtează ruta și nu reduce automat RTT-ul idle. Are tradeoff vizibil în gameplay/CPU/bandă. |
| 8 | Schimbă regiunea/providerul serverului dacă latența minimă cablată este mare și stabilă, ori dacă ruta are ocol/congestie constantă | Locația/datacenterul și peering-ul | Singura cale structurală de a reduce distanța/rutarea proastă. Compară întâi pingul din mai multe ISP-uri românești și verifică geolocația reală a VPS-ului; nu presupune țara după IP. |

### Pașii următorului test util

1. Un jucător se conectează la `169.58.65.236:25565` și reproduce problema. În intervalul respectiv se rulează workflow-ul `Inspect Velocity Network` cu `advanced_live_tcp_audit=true`.
2. De pe PC-ul jucătorului, în PowerShell, în timp ce e conectat: `ping -n 120 169.58.65.236` și `tracert -d 169.58.65.236`. Notează ora, ISP, Ethernet/Wi-Fi, pingul Minecraft și dacă altcineva folosea intens conexiunea. Nu trimite capturi cu IP-ul public propriu dacă nu dorești să-l dezvălui.
3. Repetă o rundă când nimeni nu folosește masiv internetul și una în timp ce un alt dispozitiv face un upload/download controlat. Oprește sarcina imediat după probă; nu face test de volum în timpul jocului normal.
4. Dacă se vede o creștere sub sarcină, ajustează SQM pe routerul de acasă. Dacă idle-ul e deja mare/jittery, păstrează rezultatele MTR pentru ISP/provider și nu „repara” cu DNS.
5. CUBIC este acum persistent pe VPS. Reconectează același jucător și compară pingul afișat/spike-urile cu notițele de dinainte; pentru verdict solid, repetă în ore/condiții comparabile. Dacă nu ajută sau se înrăutățește, rulează workflow-ul `Inspect Velocity Network` cu `rollback_cubic=true` pentru revenire la BBR.

## Cercetare și triajul surselor

### A. Dovezi/documentație cu încredere mai mare

- [OpenWrt SQM — documentație oficială](https://openwrt.org/docs/guide-user/network/traffic-shaping/sqm): SQM țintește bufferbloat la router; recomandă măsurarea vitezei/latency înainte și după, CAKE/FQ-CoDel și un start la circa 90% din throughputul măsurat. Menționează limitările CPU și incompatibilitatea hardware flow offloading. **Relevant în principal la routerul clientului din România, nu automat la VPS.**
- [Bufferbloat.net CoDel/FQ-CoDel](https://www.bufferbloat.net/projects/codel/wiki/) și [RFC 8290](https://www.rfc-editor.org/rfc/rfc8290): bază tehnică pentru managementul cozilor; confirmă că fq_codel este un mecanism standard, nu un „gaming tweak” misterios.
- [PaperMC: tuning Velocity](https://docs.papermc.io/velocity/tuning/): folosește natives pe Linux x86_64/aarch64, resurse JVM adecvate și recomandările proiectului pentru proxy. Nu promite scăderea RTT-ului de rețea.
- [PaperMC: configurația Velocity](https://docs.papermc.io/velocity/configuration/): pragul de compresie implicit este 256 B; documentează TCP Fast Open și opțiunile proxy. TCP Fast Open privește în principal inițierea conexiunilor și nu scade în mod normal pingul după conectare.
- [YouHaveTrouble/minecraft-optimization](https://github.com/YouHaveTrouble/minecraft-optimization): ghid comunitar activ cu explicația setării `network-compression-threshold` (256 ca punct de pornire) și compromis CPU/bandă; view/simulation distance afectează chunk-urile și munca serverului, nu distanța geografică.
- [MTR, implementarea upstream](https://github.com/traviscross/mtr): unește ping și traceroute și avertizează că pierderea la routerele intermediare poate fi doar rate limiting ICMP.
- [IRTT](https://github.com/heistp/irtt): măsoară RTT, jitter, pierdere și out-of-order via UDP; necesită un server IRTT la ambele capete și nu trebuie confundat cu măsurarea unei conexiuni Minecraft TCP.
- [Flent](https://github.com/tohojo/flent): util pentru teste bufferbloat combinate, dar generează trafic și trebuie rulat controlat, nu în timpul producției fără acord.

### B. Reddit / rețele sociale — utile ca indicii, nu ca probă

- [Reddit r/admincraft: „Don't use bbr congestion control…”](https://www.reddit.com/r/admincraft/comments/1e10m6f/dont_use_bbr_congestion_control_for_your/): un administrator spune că BBR i-a încetinit încărcarea chunk-urilor peste WAN și că revenirea la CUBIC a ajutat. Autorul însuși spune că nu a făcut analiza Wireshark. **Anecdotă cu mecanism plauzibil, dar slabă ca dovadă; candidat pentru A/B, nu bază suficientă pentru rollback automat.**
- [Reddit r/admincraft: spike-uri de ping](https://www.reddit.com/r/admincraft/comments/1dgt7ia/ping_spikes_on_server/): recomandările din thread discută Spark, TPS, hardware și faptul că problema poate fi pe conexiunea jucătorului; comentariile sunt experiențe personale, nu benchmark controlat.
- [Reddit r/admincraft: testare capacitate de rețea](https://www.reddit.com/r/admincraft/comments/1p9c9ux/how_do_you_actually_test_a_minecraft_servers/): participanții subliniază limitele simulării fără jucători reali și necesitatea testării rutei/player experience; opinii comunitare.
- [YouTube — clip TCP Optimizer / „network adapter latency”](https://m.youtube.com/watch?pp=0gcJCccJAYcqIYzv&v=rfIqPHPuOUs): folosește sfaturi de tip dezactivare opțiuni adaptor și software de tuning. **Nu e probă că registry tweaks reduc RTT; nu recomand aplicarea în masă.** Un video demonstrativ CAKE/SQM poate ilustra configurația, dar măsurarea înainte/după pe conexiunea proprie contează mai mult decât creatorul.
- Nu am găsit în această căutare o bază verificabilă suficientă pentru trucurile de pe TikTok/X; nu le ridic la nivel de recomandări doar pentru că sunt virale.

### C. Hype / risc ridicat / nu aplica fără măsurare

- **„Schimbă DNS la 1.1.1.1 și scade pingul de joc”** — fals pentru conexiunea deja deschisă; DNS rezolvă nume la început. Poate ajuta doar lookup-uri lente, unele servicii bazate pe DNS/CDN sau conectarea inițială.
- **„Gaming VPN scade pingul garantat”** — marketing. VPN-ul poate evita un peering prost într-un caz particular, dar de regulă adaugă hopuri/overhead. Singurul verdict acceptabil este A/B în aceeași perioadă și aceeași sesiune; renunță dacă mediană/coadă/jitter se înrăutățesc.
- **Scripturi one-click de sysctl, registry, `netsh`, debloat, dezactivare TSO/GSO/GRO, interrupt moderation la zero, bufferuri enorme sau backlog arbitrar** — risc de efecte adverse, multe sfaturi sunt copiate între router, client și server fără a distinge rolul. Nu dezactiva offloads ori mitigări de securitate ca „optimizare gaming”.
- **DSCP EF / prioritizare „gaming”** — nu obligă ISP-urile și routerele intermediare să prioritizeze; unele rețele rescriu sau ignoră DSCP. Poate fi util numai într-o rețea administrată cap-coadă.
- **TCP Fast Open, keepalive, TCP_NODELAY ca leac pentru ping** — pot schimba handshake/buffering în implementări anume; nu schimbă distanța/ruta și nu justifică modificări de proxy fără măsurare și testare compatibilitate.
- **„Mai mult RAM”, Aikar flags universale sau schimbări mari de view-distance = ping mai mic** — pot ajuta tick/GC/chunk load când profilul arată acele probleme; nu vindecă un RTT de traseu. Orice ajustare a distanțelor schimbă gameplay-ul și trebuie aprobată/testată.
- **Flent/iperf/Netperf cu saturare, pachete UDP la debit mare, stress/flood test** — nu le rula către IP-uri fără autorizare/ferestre și limite. Pentru test bufferbloat-ul jucătorului folosește testul pe propria conexiune și oprește traficul imediat după.

## Surse GitHub identificate, dar nu recomandate ca remedii automate

- [nettune](https://github.com/jtsang4/nettune): proiect de diagnostic/tuning BBR/FQ/SQM; profilurile sale sunt ipoteze de test, nu valori magice.
- [bufferbloat-lab](https://github.com/filip-lebiecki/bufferbloat-lab): laborator reproducibil CAKE și teste; util pentru învățare, nu instrucțiune să aplici un rate fix pe VPS.
- [NetLanes](https://github.com/Niix-Dan/NetLanes): proiect experimental multi-lane TCP pentru modpack-uri. Nu e un plugin transparent de client/server existent în configurația de față și chiar documentația proiectului semnalează probleme de compatibilitate cu proxy; **nu instala pe producție**.
- [Minekube Connect](https://github.com/minekube/connect): serviciu edge/tunnel de proxying. Poate schimba traseul numai dacă se adoptă arhitectura/serviciul și endpoint-ul potrivit; produsul nu e o setare locală și nu există rezultat măsurat pentru ruta acestui server. Nu migra fără test comparativ și verificare de compatibilitate.
- [PaperMC/Paper](https://github.com/PaperMC/Paper) și [spark](https://github.com/lucko/spark): upstream matur pentru server și profilare. Folosește Spark pentru diagnosticul CPU/tick/Netty când simptomele apar; profilarea nu este optimizare automată și nu dovedește cauza pingului de rețea.

## Ce nu este încă demonstrat

Nu avem o probă cu un jucător din România conectat în intervalul auditului, test MTR client-side, test bufferbloat al routerului de acasă, măsurătoare în mai multe ISP-uri românești sau A/B BBR/CUBIC. Nu se poate concluziona din testul de 10 secunde fără drops că traseul extern e curat. Nici nu se poate promite „cel mai stabil net din România” din schimbări pe un singur VPS: rezultatul depinde de ISP-ul și routerul fiecărui jucător, peering, congestie și locația serverului.

## Extindere: Windows, trucuri sociale, moduri și hosting românesc

Această completare extinde eșantionul de surse; **nu înseamnă că fiecare proiect a fost auditat linie cu linie sau că există un inventar complet al internetului**. „Tot ce există pe internet” nu poate fi verificat exhaustiv și permanent; listez ce am găsit prin căutări focalizate, separând proiectele/standardele de afirmațiile de marketing.

### Windows și tool-uri de „gaming optimization”

- Microsoft documentează că setările optime depind de NIC, driver, workload și hardware. Îndrumarea server-side este să păstrezi offload-urile statice activate în mod normal, să folosești RSS când traficul/multi-core-ul justifică, și să tratezi dezactivarea interrupt moderation ca un compromis CPU ↔ latență. Microsoft precizează că asemenea reglaje ale driverului au efecte locale foarte mici (de obicei microsecunde), nu reduc timpul de propagare printr-o rută Internet de zeci de milisecunde. Referințe: [Windows Server: tuning NIC](https://learn.microsoft.com/en-us/windows-server/networking/technologies/network-subsystem/net-sub-performance-tuning-nics), [Windows drivers: interrupt moderation](https://learn.microsoft.com/en-us/windows-hardware/drivers/network/interrupt-moderation), [Windows TCP/IP troubleshooting](https://learn.microsoft.com/en-us/troubleshoot/windows-server/networking/overview-of-tcpip-performance).
- În mod normal, nu dezactiva autotuning-ul TCP Windows și nu seta valori TCP fixe preluate de pe social media. Documentația Microsoft descrie `normal` drept nivelul implicit care se adaptează pentru throughput și linkuri cu RTT mare. Un buffer fix prea mic poate limita throughputul; un tweak global se aplică și altor aplicații. Aceste setări au sens numai dacă testele identifică o limitare de receive-window, nu ca fix universal de ping.
- [Warden](https://github.com/wardenpc/warden) se descrie ca optimizer cu modificări reversibile și măsurători; [Laggy](https://github.com/aimeurheythem/laggy) pretinde monitorizare live și revert; [ZeroLatency](https://github.com/ceferrari/ZeroLatency) și [windows-network-optimizer](https://github.com/Rezurmas/windows-network-optimizer) oferă profile/tweak-uri. **Nu am rulat/auditat codul acestor unelte și nu le recomand pentru instalare automată.** Chiar și backup/rollback nu dovedește că tweak-ul ajută jocul tău.
- Microsoft permite/decrie schimbarea interrupt moderation în anumite workload-uri de latență mică, dar tot o prezintă ca tradeoff. Nu dezactivez global coalescing/offloads pe NIC-ul unui PC sau VPS fără hardware concret și un test controlat; poate crește CPU și reduce throughput.

### Ce arată social media și câtă încredere merită

- Pe X apar tutoriale cu `TCPNoDelay`, `TcpAckFrequency`, `TcpWindowSize`, `NetworkThrottlingIndex` și promisiuni de „5–15 ms”. Exemple: [postare cu registry + CS2](https://x.com/OhLasFar/status/1766631952197492867), [postare despre BBR pe Windows](https://x.com/takigames_tw/status/1762814439936647610), [recomandare TCP Optimizer fără benchmark controlat](https://x.com/masashi68/status/1541263742960148481). O postare chiar remarcă faptul că multe jocuri folosesc UDP, ceea ce face irelevante tweak-urile TCP pentru acele jocuri. Minecraft Java folosește TCP, dar valorile registry sunt globale/legacy și nu demonstrează îmbunătățire a rutei sau a jitterului.
- TikTok search returnează tutoriale de DNS Jumper, „0 ping”, TCP Optimizer și VPN plătit/gratuit pentru Fortnite/Brawl Stars. Exemple agregate: [căutare TikTok „DNS ping 2026”](https://www.tiktok.com/discover/%D0%BA%D0%B0%D0%BA-%D1%83%D0%B1%D1%80%D0%B0%D1%82%D1%8C-%D0%BF%D0%B8%D0%BD%D0%B3-%D1%81-%D0%BF%D0%BE%D0%BC%D0%BE%D1%89%D1%8C%D1%8E-%D0%B4%D0%BD%D1%81-2026), [TCP Optimizer tips](https://www.tiktok.com/discover/tpc-optimizer-settings). Sunt clipuri și afirmații de creatori, nu teste pentru Minecraft-ul acesta; promisiunea „ping 0/5 ms” la un server aflat la distanță este fizic imposibilă ca RTT real. Nu urma comenzi de reset complet Winsock/IP, schimbări DNS ori executabile doar pentru că au multe vizualizări.
- YouTube include atât materiale rezonabile despre [SQM/CAKE](https://www.youtube.com/watch?v=vxDO0flKcI0), cât și tutoriale de registry pentru [TCPAckFrequency/TCPNoDelay](https://www.youtube.com/watch?v=Deqi1MsEUIk). Calitatea subiectului diferă: CAKE/SQM are mecanism clar și test de bufferbloat; clipul nu dovedește că aceleași valori se potrivesc fiecărui router. Registry guide nu arată un A/B reproductibil pentru utilizatorul nostru. **Social media: dovezi slabe, de folosit doar pentru a genera ipoteze de test.**
- Căutarea țintită pe Reddit România nu a identificat un thread tehnic relevant cu probe pentru Digi/Orange/Vodafone către acest host; rezultatele găsite au fost în mare parte nerelevante. Nu inventez o opinie românească pe baza unui thread străin.

### GitHub: proiecte specifice clientului/serverului

| Proiect | Ce face conform proiectului | Potrivire pentru setup-ul actual | Decizie |
|---|---|---|---|
| [astei/krypton](https://github.com/astei/krypton) | Optimizări de networking/packet handling pentru Fabric, cu suport/versionare în releases | Serverul actual este proxy Velocity + Paper; Krypton Fabric nu este plugin Paper și nu se instalează în stack-ul existent | Nu instala. Ar necesita schimbare de platformă/compatibilitate; posibilă evaluare doar pe un Fabric test server separat. |
| [TheUsefulLists/UsefulMods](https://github.com/TheUsefulLists/UsefulMods) | Index de moduri precum Krypton, Lithium, C2ME și tool-uri de performanță | Util pentru descoperire, nu benchmark și nu dovadă că un mod e relevant pentru Paper | Folosește ca index, verifică upstream/version support. |
| [duckgun13476/BandwidthOptimizer](https://github.com/duckgun13476/BandwidthOptimizer) | Mod client+server pentru reducerea traficului modpack, cu batching/compression/cache | Cere client și server cu versiuni/loaders compatibile; riscă incompatibilitate cu proxy/plugin/custom payload; nu reduce geografic RTT | Nu aplica pe producție Java vanilla/Paper fără modpack și staging A/B. |
| [NetLanes](https://github.com/Niix-Dan/NetLanes) | Experimentează cu mai multe canale TCP pentru modpack-uri | Schimbare de protocol/client și integrare proxy; nu este plugin transparent | Experimental, exclus din producție. |
| [Pulse-Paper](https://github.com/Pulse-MC/Pulse-Paper) | Fork experimental cu batching/flush changes | Modifică comportamentul serverului; rapoartele cu reducere PPS sunt revendicările autorului în condiții de stres, nu ping măsurat pentru acest server | Nu înlocuim Paper/Purpur pe baza unui demo Reddit; necesită build, staging, compatibilitate plugin/anticheat și test real. |
| [Minekube Connect](https://github.com/minekube/connect) | Edge/tunnel/proxying Minecraft | Ar putea schimba rutarea dacă există PoP potrivit, dar adaugă un serviciu/hop și nu există probă că punctul de acces pentru România e mai bun | Testează endpoint separat și compară RTT/jitter; nu migra automat și nu presupune că „edge” înseamnă mai aproape. |
| [Warden](https://github.com/wardenpc/warden), [ZeroLatency](https://github.com/ceferrari/ZeroLatency), [Rezurmas optimizer](https://github.com/Rezurmas/windows-network-optimizer) | Setări/benchmark-uri Windows | Acționează doar asupra PC-ului care rulează unealta, nu asupra tuturor jucătorilor sau VPS-ului | Un singur tweak o dată, backup real și test local; n-am executat niciunul. |

### Locația și peering-ul — optimizare structurală pentru jucătorii din România

- [RoNIX/ANISP](https://www.ronix.ro/en/about/) și [ANISP](https://www.anisp.ro/en/ronix-2/) descriu schimbul local de trafic între rețele și rolul peering-ului românesc. Relevanța practică: pentru majoritatea jucătorilor din România, un server/VPS cu rută bună și peering cu ISP-urile lor poate fi mai important decât reglajele TCP din VM.
- Aceste pagini **nu demonstrează** că IP-ul actual este sau nu în România, că providerul actual este conectat la RoNIX, ori că un VPS anume va obține o anumită latență. Nu deduc țara după prefixul IP și nu repet numerele comerciale de „sub-5 ms” drept măsurători pentru acest server.
- Verificarea decisivă înainte de mutarea hostingului: cere providerului ASN, locația reală, test IP/looking glass și upstream/peering; măsoară din clientul tău și, ideal, din 2–3 ISP-uri românești la ore diferite. Compară către IP-ul actual și către un test-IP din București cu același PC/ISP. Dacă ruta actuală e în afara României sau ocolește inutil, mutarea la un host cu conectivitate românească poate fi mai eficientă decât toate tweak-urile de kernel la un loc. Mutarea e decizie cu cost/downtime și nu se execută fără compararea rezultatelor/backup.

### Concluzie de încredere pentru „hacks”

1. **High confidence / aplicabil condiționat:** SQM/CAKE pe routerul de acasă când testul idle-vs-load confirmă bufferbloat; Ethernet și controlul uploadurilor ca probe; MTR de la client; VPS cu rută/peering demonstrat bun pentru România; Spark când există tick/Netty simptomatic.
2. **Experiment reversibil doar cu A/B:** BBR vs CUBIC (server-side TCP), alte profile QoS, VPN de gaming pentru o rută ISP anume, prag de compresie/distances dacă transferul chunk-urilor ori resursele serverului sunt bottleneck.
3. **Low confidence / hype:** DNS ca reducere a pingului după connect, „0 ping”, valori universale pentru registry/NIC, dezactivare autotuning/offloads, „gaming mode” care doar marchează DSCP, VPN garantat, executarea tuturor optimizatoarelor dintr-un click.
4. **În această sesiune nu am modificat PC-ul/routerul jucătorului, nu am instalat moduri/plugins noi și nu am schimbat ruta/datacenterul.** Acestea nu sunt accesibile doar din controlul VPS, iar instalarea unui mod pe Paper/Velocity poate schimba jocul ori poate întrerupe conectivitatea.

## Cazul concret: conexiunea Digi România → Contabo (audit 3 decembrie 2026)

Utilizatorul a furnizat IP-ul public al clientului; prefixul care îl cuprinde este listat de sursele de rutare ca DIGI ROMANIA / AS8708 ([IPregistry](https://ipregistry.co/AS8708), [IPAPI ASN record](https://ipapi.is/asn/8708.html)). IP-ul serverului este anunțat de Contabo / AS51167 conform datelor furnizate și lookup-urilor de rețea; bazele de geolocație nu concordă: unele îl plasează în Lauterbourg, Franța, iar DB-IP îl etichetează Londra. PTR-ul Contabo și informațiile hosterului indică o infrastructură europeană, dar geolocația IP nu este dovadă a rack-ului sau a traseului BGP efectiv. Prin urmare, nu prezentăm orașul ca fapt stabilit.

A fost rulat un audit read-only pe VPS, în namespace-ul hostului, pe durata de 10 secunde (workflow run `50466926581`; verificare din GitHub Actions). În fereastra respectivă:

- `eth0`: aprox. RX 6.4 kB/s (61 pachete/s), TX 23.4 kB/s (68 pachete/s); fără erori/drop-uri noi la interfață.
- Kernel TCP: +0 `ListenDrops`, +0 `ListenOverflows`, +0 `SyncookiesSent`, +0 request-queue/backlog drops; +2 `TcpRetransSegs` și +4 resetări outbound.
- Softnet: 0 drop-uri; CPU steal 0 în mostrele `vmstat`.
- `fq_codel` arăta 39 drop-uri cumulative din aproximativ 36.2 milioane pachete transmise de la instalarea qdisc-ului; contorul nu spune când s-au întâmplat. Asta nu indică singur un flood și rata cumulativă este foarte mică.

**Verdict strict:** acest sample nu arată flood sau saturare a VPS-ului. Nu demonstrează că nu a existat un flood înainte/după, iar un flood volumetric filtrat upstream de Contabo poate să nu apară drept drop la interfața VM. Nu avem încă loguri de intrare cu surse/ratelimit de edge, o serie de măsurători în timpul spike-ului sau client-side route trace. Deci „exact cauza” celor 100+ ms nu poate fi stabilită din acest audit. `39–40 ms` poate fi o bază plauzibilă pentru o conexiune România–host european; spike-urile necesită măsurarea simultană către gateway-ul Digi și server în timp ce problema se întâmplă.

## Experiment CUBIC pentru jitter Minecraft

Am schimbat implicit controlul congestiei TCP al VPS-ului din BBR în CUBIC, persistent prin `/etc/sysctl.d/zzzz-mcbot-tcpcc.conf`. Schimbarea este numai pentru TCP și pentru conexiunile noi; jucătorii trebuie să se reconecteze. Qdisc-ul observat pe `eth0` rămâne `fq_codel`. Setarea anterioară BBR și fișierul anterior, dacă exista, sunt păstrate în backupul din `/var/lib/pterodactyl/backups/mcbot-tcpcc-cubic-*`; workflow-ul `Inspect Velocity Network`, input `rollback_cubic=true`, restaurează BBR și configurația anterioară.

Motivul testului este o relatare anecdotică pe r/admincraft: un administrator a raportat încărcare lentă a chunk-urilor sub BBR pe conexiuni cu latență și îmbunătățire după CUBIC ([postul Reddit](https://www.reddit.com/r/admincraft/comments/1e10m6f/dont-use-bbr-congestion-control-for-your/)). Nu este benchmark controlat și nu dovedește că BBR produce ping spikes pentru acest VPS. Un PR GitHub despre `TCP_NODELAY` privea un relay Rust/ViaProxy, nu Velocity/Paper, deci nu am copiat modificări din el ([PR #68](https://github.com/MITS-CN/Minecraft-Tunnel-Local/pull/68)).

După aplicare, auditul read-only a confirmat `cubic`, `fq_codel` pe `eth0`, zero erori/drop-uri de interfață, zero retransmisii noi și CPU steal 0 în fereastra măsurată; traficul de intrare/ieșire a fost redus în acele 10 secunde. Acestea sunt mostre de VPS, nu RTT-ul jucătorului. Auditul live Velocity nu a găsit niciun socket de jucător în cele 30 de secunde, deci efectul asupra pingului afișat în joc nu a fost încă verificat. Reconnectează-te și compară pingul/spike-urile; dacă nu ajută sau jocul se înrăutățește, rulează rollback-ul descris mai sus. CUBIC nu poate remedia o rută DIGI–Contabo aglomerată sau bufferbloat la routerul clientului.

## TAB ping-spoof display (applied at user request)

The official TAB plugin documents a `ping-spoof` option that replaces the ping value shown in the player list for everyone with a configured value; its documentation explicitly says this hides the true ping ([TAB Ping Spoof guide](https://github.com/NEZNAMY/TAB/wiki/Feature-guide:-Ping-Spoof)). A GitHub client mod called PingSpoof instead intercepts keep-alive replies to add delay; its README says it cannot lower the display below real RTT ([PingSpoof](https://github.com/0softwaredevelopment0/PingSpoof)). Therefore the server-side TAB feature is the closest match for a display-only “0 ms” request; neither approach makes the connection local or reduces travel time.

Applied `ping-spoof.enabled: true` and `ping-spoof.value: 0` to the existing TAB v6.2.1 configuration on Lobby, Survival, and OneBlock. Backups are in `/var/lib/pterodactyl/backups/tab-ping-spoof-20261219-102119`; rollback is the `Inspect Velocity Network` workflow input `rollback_tab_ping_spoof=true`. Those three backends were restarted and subsequently verified running with TAB enabled and Paper startup complete. The setting changes only TAB's player-list ping display: it does not change real TCP RTT, packets, `/ping` measurements, server processing, or the server-list ping. Velocity has no TAB plugin; BoxPvP has no TAB plugin and its container was `exited` in the verification snapshot, so those surfaces were not changed.

## Kernel-level TCP queue experiment: `tcp_notsent_lowat`

At the user's request for a native VPS optimization, changed the global TCP unsent-write-queue threshold from `4294967295` (effectively unlimited) to `131072` bytes (128 KiB), via `/etc/sysctl.d/zzzz-mcbot-tcp-lowat.conf`. No server restart was performed. The setting limits unsent application data for TCP sockets that do not override `TCP_NOTSENT_LOWAT` themselves; it can improve freshness under queued/chunk-burst traffic, but can increase wakeups/context switches or constrain throughput. This is an experiment, not a measured fix for the player's RTT.

Source triage: the upstream Linux `TCP_NOTSENT_LOWAT` change explains the socket/sysctl behavior and trade-off ([Linux commit](https://github.com/torvalds/linux/commit/c9bee3b7fdecb0c1d070c7b54113b3bdfb9a3d36)); GrapheneOS recommends 128 KiB as a reasonable latency-sensitive default and warns that 16 KiB is more likely to hurt throughput or raise CPU ([server traffic shaping](https://grapheneos.org/articles/server-traffic-shaping)); Cloudflare discusses using it to constrain queued data for interactive/multiplexed TCP workloads ([HTTP/2 prioritization](https://blog.cloudflare.com/http-2-prioritization-with-nginx/)). This isn't Minecraft-specific evidence. The Reddit reports found for Minecraft lag emphasize route loss, packet loss, and burst/chunk bandwidth rather than a universal kernel switch ([example diagnosis](https://www.reddit.com/r/admincraft/comments/5yk64f/severe_delay_on_dedicated_minecraft_server/)).

Backup: `/var/lib/pterodactyl/backups/mcbot-tcp-lowat-20261219-103306`. To restore the exact prior value/config, run `Inspect Velocity Network` with `rollback_tcp_lowat=true`. Before/after live player RTT has not yet been captured; if throughput/chunk loading worsens, roll back rather than layering more guessed sysctls. `fq_codel` was already active on `eth0`, so it was not replaced. `tcp_notsent_lowat` does not affect UDP voice traffic.

## Reversible TCP PMTU black-hole fallback

Applied `net.ipv4.tcp_mtu_probing=1` in `/etc/sysctl.d/zzzz-mcbot-tcp-mtu-probe.conf` (prior runtime value 0). Linux mode 1 enables packetization-layer MTU probing only after the stack suspects an ICMP/PMTU black hole; it does not force a smaller MTU on normal paths ([upstream kernel documentation](https://github.com/torvalds/linux/blob/v5.18/Documentation/networking/ip-sysctl.rst)). This is a resilience fallback, not an expected idle-ping reduction. No server restart was performed. Backup: `/var/lib/pterodactyl/backups/mcbot-tcp-mtu-probe-20261219-103919`; rollback workflow input `rollback_tcp_mtu_probe=true` restores the previous config/value.
