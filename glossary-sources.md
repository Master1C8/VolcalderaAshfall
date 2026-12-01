# Volcaldera Ashfall Demo glossary sources and review

Scope is the English standard-localization source for the three-chapter Steam demo, game version `2026-11-6-1`, app `5333400`, build `26499342`. The owner selected standard localization and approved neutral wording for the anonymous lawn, party and television voices. The unreleased full game is outside this evidence.

## Source binding

- The English source glossary has 100 entries. Target terms are stored in the separate localized glossary.
- Raw glossary SHA-256 is `786dd587688e42f36bbc77033ee41821ac7d98238a22b5a3949a1fd148e73543`.
- Parsed canonical source fingerprint is `24de884008d160828813aad64296098bbe844761532fd0e11adfcc574ef0a8d3`.
- Compact reference SHA-256 is `7448188ee54b3f48a3ba3019e43eb228798230a222f1ce1a84678cea5801e12a`.
- Fixed `o200k_base` measurement with js-tiktoken 1.0.21 is 3,213 compact-reference tokens and 6,032 raw JSON tokens. The first 26-entry batch measured 993 compact tokens, and the immediately preceding 99-entry draft measured 3,187. The compact reference stays below 5,000.
- Historical extraction manifest SHA-256 is `e37de06789a1ef8944aadfe8757044624d97824644b61fc1cb8f47c97a18c6e2`. Historical story index SHA-256 is `35f6752f03be9452db3b9391c55773a13e33eb1c6ed0d5d7f253b99bed9ea69f`. The Ren’Py originals are authoritative for whether a quoted string is prose or an ATL command.

## Speaker and terminology decisions

- James is the fixed player character and narrator. Ashley, Vanette, Polly, Quandale and Gerome have masked speaker occurrences. Preserve the mask in dialogue before the source establishes who is speaking. The `extend` tag continues the prior speaker and has no independent identity.
- Use the owner-approved `???` label and neutral wording for the unresolved voices below. Party entries identify scene groups and imply no speaker count or identity continuity between groups. Tom and Gerome use masculine agreement based on the script’s pronouns. The glossary makes no further claim about either character’s gender.
- Keep Cathy’s rejected nickname Kitty distinct from the common noun for Rigel. Keep the misnaming Jonny distinct from James and the improvised nickname Quandale distinct from an unknown real name. Preserve each speaker’s register in derogatory and joking wording.
- Keep the VU expansion and false start, the recurring rock-bottom metaphor, the title-to-literal-bite link, and the staged contrast between poem and hymn. Skin Row’s resemblance to Skid Row is an editorial reading. Human therian is Polly’s own label in the scene.
- Treat `{#Mobile}` and other Ren’Py tags as controls. Interface labels can share wording across screen variants. Match sign and packaging variants to the relevant dialogue spelling.

### Every masked occurrence

| Chapter | Identity or scene entry | Lines |
|---|---|---|
| 1 | `va-unknown-lawn-voice` | 734 |
| 1 | `va-quandale` | 885 |
| 1 | `va-unknown-party-upstairs` | 1165, 1169 |
| 1 | `va-unknown-party-arrival` | 1194, 1196 |
| 1 | `va-unknown-party-dance` | 1407, 1409, 1411 |
| 1 | `va-unknown-party-refill` | 1519 |
| 1 | `va-unknown-party-kitchen` | 1540, 1552, 1558 |
| 1 | `va-unknown-party-emergency` | 1665, 1682 |
| 2 | `va-vanette` | 271, 289, 302, 311, 384, 395 |
| 2 | `va-polly` | 895, 961, 963, 965 |
| 2 | `va-gerome` | 2323, 2325, 2341, 2347 |
| 2 | `va-unknown-trailer-narrator` | 4567, 4569, 4583, 4585 |

## Asset locators

Asset paths are relative to the Steam demo root. Codes followed by line numbers refer to the shipped source script. DEV is Cavemanon’s game description, used for the corroborated premise and character descriptors. [Developer’s game page](https://cavemanon.itch.io/volcaldera-ashfall)

| Code | Asset | SHA-256 |
|---|---|---|
| C1 | `game/script/1-Rock-Bottom.rpy` | `0e79446c3de188b906fda84ef2e87bd56da149845f8d50957242a98fde33a662` |
| C2 | `game/script/2-New-Life.rpy` | `c8754bde6442f967ff83164ce51592b05eab6426fe5445cb70224acac98dfb93` |
| C3 | `game/script/3-New-Job-and-New-Bite.rpy` | `e704df322ec42dde10d956c25252959cc3ac128d88187fbe734a4b8d551a1b6b` |
| CHAR | `game/00src/definitions/characters.rpy` | `941b92456f16a9cefd09845f1bc9049b225d0414597594716dedb64c9c202b1b` |
| OPT | `game/options.rpy` | `2783b23634e0ba3be016714b2f0e2ac17af5cc552776fb3ea10fd7c405b69776` |
| SCR | `game/screens.rpy` | `39e74785bca1cb1ab15d9d1bc261e892670fcf429e12174f7a2f34898396f703` |
| LANG | `game/00src/translation.rpy` | `9188068b98299968a57bda1d78c6ec4d1743cda03e94959086ca1ed66400c7fb` |
| TITLE | `game/images/ashfall_title_card.png` | `b88f59162d1a2ce90ff16bfd9cc277d4d0944420d1323de81ec7983429734efa` |
| FIN | `game/images/BGs/WindSurfSchool_text.png` | `cdefe054b124a184008bb290ea8b298ead68a6fd0b1f09aa214c83eac49f1a40` |
| FLORIST | `game/images/characters/other/florist/florist_b_neutral.png` | `8b36d19b4e279721cd62e151deb030875ccf4df78e4d985bbe287fa8b1c85449` |
| FLORIST-L | `game/images/characters/other/florist/florist_b_neutral_left.png` | `91a50ac9704744b1b733762c09670c272c7892c6267a58bcf8a1a0871e954bce` |
| BEARD | `game/images/characters/melvin/melvin_a_splayed_box_text.png` | `9ce1c4330e85e8d1e2a1053960260ef7f6bf1f65da1f2f4c0786f74896d16de5` |
| GREETING | `game/gui/button/slot_hover_foreground_greeting1.png` | `cfc2950454162fdf1b42a007b68e0f9ff624a96afa176f8ac654bc2d29571adb` |
| POSTCARD | `game/gui/button/slot_idle_background_postcard.png` | `224e30ee048bd7490091e282eebc5b89c3fde6e38719957f27c9a393a45858cd` |

## Entry evidence

| ID | Source term | Locators |
|---|---|---|
| `va-james` | James | C1:210, 901, 2475; C2:318–325, 977–986; C3:554; DEV |
| `va-ashley` | Ashley | C1:1207–1223, 2052–2109; C2:3830–3854, 4044; C3:2909, 2947, 3379; DEV |
| `va-vanette` | Vanette | C1:2692–2723; C2:271–318, 1039, 2018; C3:548–581; DEV |
| `va-coral` | Coral | C2:429–431, 582–600, 1719, 3410–3444; DEV |
| `va-polly` | Polly | C2:895–986, 1945–2045, 2150; DEV |
| `va-melvin` | Melvin | C1:2310, 2415–2447, 2507–2540, 2692–2723; C2:10–16; C3:548–581 |
| `va-cathy` | Cathy | C1:247–278; C3:4247–4273 |
| `va-quandale` | Quandale | C1:885–910, 1791–1806 |
| `va-gerome` | Gerome | C2:2323–2372, 2387, 2427, 2469–2482 |
| `va-stonecastle` | Stonecastle | C3:915–927, 1016, 1123, 1339 |
| `va-store-owner` | Store Owner | C2:2567–2640; C3:756–786, 917–927; CHAR |
| `va-unknown-lawn-voice` | ??? | C1:719–744 |
| `va-unknown-party-upstairs` | ??? | C1:1153–1173 |
| `va-unknown-party-arrival` | ??? | C1:1183–1209 |
| `va-unknown-party-dance` | ??? | C1:1397–1411 |
| `va-unknown-party-refill` | ??? | C1:1503–1523 |
| `va-unknown-party-kitchen` | ??? | C1:1538–1558 |
| `va-unknown-party-emergency` | ??? | C1:1665–1690 |
| `va-unknown-trailer-narrator` | ??? | C2:4546–4585 |
| `va-rigel` | Rigel | C2:1778–1817, 2208–2220 |
| `va-ms-hubbard` | Ms. Hubbard | C3:2286–2288 |
| `va-tom` | Tom | C3:2305–2308, 4378–4392 |
| `va-ash` | Ash | C3:1876, 2909, 2947, 3379 |
| `va-vanny` | Vanny | C2:1039; C3:581 |
| `va-kitty` | Kitty | C1:263–266; C2:1778 |
| `va-jonny` | Jonny | C3:756, 927 |
| `va-lovebug` | lovebug | C2:1968, 2010 |
| `va-volcaldera-ashfall` | Volcaldera Ashfall | TITLE; OPT:15–40; DEV |
| `va-rock-bottom` | Rock Bottom | C1:2, 3050–3056; C3:4390; DEV |
| `va-new-life` | New Life | C2:3 |
| `va-new-job-and-new-bite` | New Job and New Bite | C3:2, 2771, 4136–4138 |
| `va-volcaldera-bluffs` | Volcaldera Bluffs | C1:969–971, 2684–2688; C2:98–108, 135, 1221; C3:702 |
| `va-manu-ahi` | Manu Ahi | C1:2684–2692; C2:108–135; DEV |
| `va-skin-row` | Skin Row | C2:98–108 |
| `va-sundown-shores` | Sundown Shores | C2:225–231 |
| `va-volcaldera-university` | Volcaldera University | C1:959–971 |
| `va-vu` | VU | C1:959–971 |
| `va-fins-windsurf-school` | Fin’s windsurf school | C2:3410–3444; FIN |
| `va-happy-flowers` | Happy Flowers | FLORIST; FLORIST-L; C2:2567–2614 |
| `va-la-kings` | La King’s | C3:845, 878–917 |
| `va-welcome-to-manu-ahi` | Welcome to Manu Ahi | C2:122 |
| `va-welcome-to-volcaldera` | Welcome to Volcaldera! | SCR:976–997 |
| `va-welcome-to-paradise` | WELCOME TO PARADISE! | GREETING |
| `va-postcard` | POSTCARD | POSTCARD |
| `va-dino` | dino | C1:1091, 1227, 2723–2734; C2:26, 152–198, 4127–4154 |
| `va-dinosaur` | dinosaur | C2:152, 986, 1389, 1793 |
| `va-saurian` | saurian | C1:984, 1219; C2:152 |
| `va-human` | human | C2:102–108, 961–986; C3:554–570, 1532–1556 |
| `va-lizard` | lizard | C1:1105; C2:192–198, 1755 |
| `va-carnotaurus` | Carnotaurus | C1:2692–2723 |
| `va-raptor` | raptor | DEV |
| `va-gecko` | gecko | DEV |
| `va-shark-girl` | shark girl | C2:582–600 |
| `va-mixed-race` | mixed race | C1:2692–2723, 2884–2901; C3:548–574 |
| `va-dino-fear` | dino fear | C1:2734; C2:977–986; C3:3284–3304 |
| `va-beard-box` | beard-box | C1:2802–2834; BEARD |
| `va-narcan` | Narcan | C1:1791–1804, 1857, 1923 |
| `va-tylenol` | Tylenol | C3:3115–3140 |
| `va-first-aid-kit` | first aid kit | C3:2824–2888, 2973 |
| `va-spam` | spam | C3:349–361, 3556 |
| `va-prosthetic` | prosthetic | C2:2370–2372, 2427, 2469–2482 |
| `va-ashleys-letter` | letter | C3:2282–2338, 4378–4388 |
| `va-ashleys-hymn` | hymn | C3:4394–4426, 4631 |
| `va-otohime` | The Otohime and her Many Lovers | C2:2154–2171 |
| `va-uniform` | uniform | C2:4659–4694 |
| `va-jammies` | jammies | C2:4694 |
| `va-aloha` | Aloha | C2:429–431 |
| `va-shitty-takeout-scale` | Shitty Takeout Scale | C2:1197–1212 |
| `va-chad` | Chad | C1:2507–2516 |
| `va-wahmen` | wahmen | C1:2503–2509 |
| `va-kanyesaurus` | Kanyesaurus | C1:2525–2540 |
| `va-wageslave` | wageslave | C1:2608 |
| `va-womanstench` | Womanstench | C2:369 |
| `va-cold-turkey` | cold turkey | C2:4277; C3:605, 3389, 4175–4177 |
| `va-weed` | weed | C2:369, 582, 735, 1793; C3:3886 |
| `va-hotbox` | hotbox | C3:3886 |
| `va-malt-liquor` | malt liquors | C1:33–39 |
| `va-oc` | ocs | C2:965, 1997 |
| `va-rp` | RP | C2:1997 |
| `va-canon` | canon | C2:1997 |
| `va-human-therian` | human therian | C3:1532–1574; DEV |
| `va-comms` | comms | C2:1990–1995 |
| `va-commission-sheets` | commission sheets | C2:1990–1995 |
| `va-animation-memes` | animation memes | C2:1979–1986 |
| `va-infodumping` | infodumping | C2:2045–2113 |
| `va-chapter-select` | Chapter Select | SCR:602, 713–716, 1414, 2628 |
| `va-history` | History | SCR:588, 1643, 2612 |
| `va-auto-forward-time` | Auto-Forward Time | SCR:1496–1508, 2829–2841 |
| `va-after-choices` | After Choices | SCR:1408, 2794 |
| `va-end-replay` | End Replay | SCR:596, 2620 |
| `va-choose-your-language` | Choose Your Language | LANG:39–53 |
| `va-show-mod-screenshots` | Show Mod Screenshots | SCR:1426–1428, 2806–2808 |
| `va-sriracha-tuna` | sriracha tuna | C2:429–435 |
| `va-seven-eleven` | 7/11 | C2:2387–2389 |
| `va-gatorade` | gatorade | C2:2387–2391 |
| `va-home-depot` | Home Depot | C3:1123–1154 |
| `va-looney-tunes` | looney tunes | C1:2520–2536 |
| `va-full-ride` | full-ride | C1:2455–2473 |
| `va-er` | ER | C3:3006 |
| `va-rehab` | rehab | C3:3389, 4136–4177 |

## Editorial and structural checks

- First author review covered the complete draft in source order. The fidelity read checked names, cast evidence, branch-sensitive context and the location of signs and UI strings. The English read removed unsupported attributions and excess explanatory wording. The coverage closure reopened the character/alias groups, the cold turkey and rehab senses and related dialogue, plus additional cultural references found during the review.
- Second author review read the complete corrected set by category. Its separate English read checked agreement, label case, idiom, intended misspellings and register. Concept rechecks caught Polly’s human therian label and reopened the human, gecko, Polly and fandom dependencies. The final recheck covered those entries and their cited uses, as well as the revised Ashley, dino, Otohime, rehab and wageslave wording. Both passes were self-reviews by Codex using gpt-6.2-sol.
- The repository canonical-source parser passed for all 100 ordered IDs. Local checks verified the exact asset and index hashes, source-locator bounds, all 33 occurrences of the shared unknown tag, coverage of every named speaker tag and unique stable IDs. The structural test did not substitute for the editorial reads.
