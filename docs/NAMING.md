# A name for the pet on your wrist

**Recommendation: Tockiboo** (TOCK-ee-boo). Say “My Tockiboo just hatched.”
It sounds like a creature, evokes a clock and leaves room for every species.
The surprise in “boo” fits the random egg. Check confusion with Toki and
similar spellings before spending on a wordmark.

**2. Dialotl** (DYE-uh-lot-ul). Dial + axolotl gives a strong silhouette and
a memorable watch pun. Harder to spell by ear and suggests an aquatic starter
the game doesn't have.

**3. Pulsprout** (PULSE-sprout). Pulse + sprout describes growth through
activity. Strong fit for Sproutling, weaker for the other three families.
Test whether people insert an extra “e” and whether it sounds too clinical.

## First-pass screen, 2026-12-14

For each spelling: quoted Bing search, then US query with app/game/trademark,
[Apple US software search](https://itunes.apple.com/search?country=us&entity=software&term=Tockiboo)
(case, spaces and punctuation ignored for matching), [Verisign .com RDAP](https://rdap.verisign.com/com/v1/domain/tockiboo.com)
and direct [Instagram](https://www.instagram.com/tockiboo/) profile title.
Replace the example term with each row. **No exact Apple title match in any
returned set**. Counts are titles screened, not conflicts. “Weak” means no
on-name US result among returned snippets. “Unknown” means no usable US
results. Initial Bing hits were mostly irrelevant. Justia blocked all queries.
Neither outcome clears a trademark. RDAP 404 means no record observed, not a
purchase guarantee. Generic Instagram pages are unknown, not free.

| Candidate | Cue / risk | Web | US titles | .com | @exact on Instagram |
|---|---|---|---:|---|---|
| Tockiboo | Tock + peekaboo, Toki search noise | Weak | 13 | 404 | Unknown |
| Dialotl | Dial + axolotl, pronunciation | Unknown | 38 | 404 | Unknown |
| Pulsprout | Pulse + sprout, Pulso near result | Weak | 2 | 404 | Unknown |
| Tickinoko | Tick + kinoko (mushroom), fungus association | Weak | 9 | 404 | Unknown |
| Pulspip | Pulse + tiny seed, easy to mistype | Weak | 5 | 404 | Unknown |
| Bandibud | Band + buddy, sounds like earbuds | Unknown | 14 | 404 | Taken |
| Tockling | Tock + hatchling, TOCKLE and Tockle alarms nearby | Unknown | 2 | Registered | Taken |
| Wristkin | Wrist + family, clear but descriptive | Unknown | 32 | Registered | Unknown |
| Crowncub | Digital Crown + cub, watch link subtle | Weak | 12 | Registered | Taken |
| Beatamori | Heartbeat + affection, personal name overlap | Unknown | 25 | Registered | Taken |
| Strappu | Strap + playful ending, accessory ambiguity | Unknown | 0 | 404 | Taken |
| Tickletail | Tick + playful tail, existing social identity | Weak | 38 | Registered | Taken |

Before selection: ask English and Portuguese speakers to spell the top three
after hearing them. Check app reservations in App Store Connect, EUIPO/TMview,
INPI Portugal, USPTO and WIPO for similar sounds and spellings in software,
games and entertainment (9, 28, 41). Check TikTok, YouTube and Instagram
manually, including `play` + name. No names or accounts reserved.

## Applying the owner's choice

No rename yet. When restoring the Xcode project, include `Config/Brand.xcconfig`
in Debug and Release for iPhone, watch and widget. Remove target overrides.
Generated plists use `INFOPLIST_KEY_CFBundleDisplayName`. For existing plists
set `CFBundleDisplayName` to `$(PET_DISPLAY_NAME)`. Then edit only
`PET_DISPLAY_NAME` and verify all three built bundles and the widget gallery.
Keep persistence keys, bundle identifiers, App Group and StoreKit IDs stable.
Store listing, localizations, policy and marketing copy are separate.
