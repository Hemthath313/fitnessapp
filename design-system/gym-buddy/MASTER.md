# Gym Buddy — Design System Master Specification

> Updated: Brand Blue + Graphite, dark-first, cards with icon badges. This file is the single source of truth (COLOR_THEME_UPDATE.md is retired).

Generated using `nextlevelbuilder/ui-ux-pro-max-skill` rules for **Fitness/Gym App (#35)**, **Sports/Fitness Typography (#49)**, **Flutter Stack Guidelines**, and **Native Mobile Pro-Rules**.

---

## 1. Visual Style & Direction
- **Primary Style:** Dark-first Graphite + Brand Blue accent, tappable cards with icon badges. Flat colours only: no gradients, glows or shadows in dark mode.
- **Default theme:** Dark (new installs). Light and System stay available in Settings.
- **Product Category:** Fitness / Gym Workout & Nutrition Companion (`Fitness/Gym App`)
- **Surface Language:** deep navy in dark, so page, cards and brand blue share one undertone: `#0A0E15` page, `#121824` card, `#1A2131` chip/input, `#1F2738` divider; cool greys `#A3ABBA` / `#8A93A6` for secondary text (≥ 4.5:1 everywhere). Muscle-building tone `#0E1E36`. Light: `#F5F6F8` page, `#FFFFFF` cards with a whisper shadow. Radii: `AppRadius.card = 22`, `tile = 16`, `hero = 24`, `button = 14`, `pill = 20`.

### Layout patterns (one rule users learn: big text = today, boxes = things you tap, lines = records)
| Pattern | Use on | What it looks like |
|---|---|---|
| **Bold hero** | Home, top of Progress, the live workout | One status line, one big Barlow Condensed title (32), one blue button, quiet metadata. No card box around it. |
| **Cards** | Things you tap: exercise library, "More ways to train", programmes | Tonal `surface` card, 16 to 22 radius, no border in dark. |
| **Flat list** | Records: History, set tables, Settings | Full-width rows with `divider` hairlines, no boxes. |

Rules: one solid blue button per screen; secondary actions are text or outlined buttons; less-used actions go in a ⋯ menu; 20 side gutter, 24 between sections; never show the same number twice; no locks or upsells inside summaries.

### Navigation (four tabs)
| Tab | Question it answers | Pattern |
|---|---|---|
| Today | What do I do now? | Bold hero + quick-action icon row + 2 tiles + one programmes row |
| Train | How do I train? | Rows (this week), grid (library), rows (programmes), chips (tools) |
| Progress | Am I improving? | Big numbers + one switch (Activity / Body / Strength) + rows |
| Me | Me and my settings | Header + stats + flat settings rows |

Food (`/food`) is one screen reached from Today.
Its top is two cards. Calories: a ring on the left (free users see the target and the ring splits it into protein, carbs and fat; Pro sees eaten against the target and "kcal left" in the middle), the macro grams and their share of the calories as a percentage on the right (no bars: a part-filled bar reads as "part eaten"), a goal tag (Gain weight / Lose weight / Keep weight), and a source line that names the programme ("From your 90-day muscle building challenge"). Macro colours: protein blue, carbs amber, fat green. Water: amount and goal, an 8-high bar, "x L to go today", then the +0.25 / +0.5 / +1 L buttons inside the same card.

### Type sizes in the new screens (compact)
Biggest text is 24: the Today workout name and the big Food numbers. Screen titles (TRAIN, PROGRESS, FOOD) 20; tile and stat numbers 20; card and row titles 13–14; subtitles and labels 12; quick-action labels 11. Main buttons 14 on 44–46 tall.

The same scale now applies on every inner screen. `AppText` (layout_manager.dart): page title 20, app bar title 18, section title 16, card title 14, body 13, secondary 12, caption 11. Headings never go above 20; only big numbers (weights, calories, streak) use 24, and only timers keep 32.

### Writing rules (whole app)
- Sentence case everywhere: "Start workout", "Workout history", not "Start Workout" or "WORKOUT HISTORY". Keep capitals only for names (Gym Buddy, Pro, Google Play), acronyms (AI, CSV, BMI) and day names.
- Exercise names, workout-day names and badge names stay as written: they are names.
- No gym jargon in UI text. Use plain words:

| Don't write | Write |
|---|---|
| 1RM, Est. 1RM | Estimated max |
| PR Vault, PRs | Personal bests |
| TDEE target | Daily calorie target |
| Hypertrophy | Muscle growth / muscle building |
| Progressive overload | Adding weight over time / weight progression |
| Deload week | Lighter week (you may add "(deload)" once to explain it) |
| RPE 6–7 / RPE 8 | Easy sets / stop with 1–2 reps left |
| Compound lifts | Big lifts |
| CNS, ATP-CP, EPOC | Leave out, say what it means for the user |

### Calm colour rule (inner screens)
Programme screens use their deep tone only for the header; every other accent is brand blue (`primaryText`). Decorative violet, pink and red are gone; badges use orange, amber, cyan, blue and metal tones. Colour is kept for meaning only: green done, orange calories and streak, cyan water, amber Pro, red delete.

---

## 2. Color Tokens (`lib/utils/managers/color_manager.dart`)

### Action colour: Brand Blue (matches the app icon)
| Token | Dark (main) | Light | Role |
|---|---|---|---|
| `primary` | `#2563EB` | `#2563EB` | The one action colour: main button, selected chip, progress, FAB |
| `onMint` (text on `primary`) | White (5.2:1) | White | Text and icons on blue fills |
| `primaryText` | `#60A5FA` (7:1 on cards) | `#1D4ED8` (6.7:1) | Links, "See all", selected tab, accent icons |
| `primarySoft` | `#14254D` | `#DBEAFE` | Behind icon badges, selected chips, the hero artwork |
| `primaryDark` (pressed) | `#1D4ED8` | `#1D4ED8` | Pressed state |

Constants: `brand`, `brandPressed`, `brandTextDark`, `brandTextLight`, `brandSoftDark`, `brandSoftLight`, `ink`. `primaryLight` is the light blue for the always-dark splash.

### Icon badges (`lib/presentation/widgets/icon_badge.dart`)
A coloured icon on a 16% tint of the same colour, used on quick actions, tiles, rows and cards. Brand blue for neutral items; the meaning colour for water, calories, done, Pro and delete. Circles for actions and rows, rounded squares for programmes.

### Meaning colours (unchanged; colour always means something)
| Meaning | Fill | Text dark / light |
|---|---|---|
| Calories, streak | `calorie / accent #F97316` | `#F97316` / `#C2410C` |
| Water | `water #0EA5E9` | `#38BDF8` / `#0369A1` |
| Done | `success #22C55E` | `#4ADE80` / `#047857` |
| Pro | `premium #F59E0B` (dark ink on it) | `#F59E0B` / `#92400E` |
| Error, delete | `error #EF4444` | `#F87171` / `#B91C1C` |

"Done" stays a quiet card with a small green tick, never a big green fill, so green never competes with the blue action colour.

### Surfaces & text
- Dark: `#111214` page, `#1B1C20` card, `#24262B` chip, `#2C2E35` raised, `#2D2F36` divider; text `#F8F9FA` / `#A1A6B0` / `#8B909B`.
- Light: `#F5F6F8` page, `#FFFFFF` card, `#F0F1F4` chip, `#E5E7EB` divider; text `#141518` / `#525660` / `#6B707B`.
- Programme cards have their own deep, flat tone so each programme is easy to recognise (white text about 15:1 on each; buttons stay Brand Blue):

| Programme | Tone |
|---|---|
| Complete Beginner (30 days) | Deep green `#17271F` |
| Weight loss (60 days) | Warm brown `#2E1F1A` |
| Muscle building (90 days) | Navy `#16243A` |
| Strength (12 weeks), challenges | Deep violet `#221D33` |

  The same tone is used everywhere that programme appears: the Programmes list, the Train shelf, the Today card while it runs. `heroToneColor(HeroImages.toneForPlan(id))` gives it.
  **Light mode:** cards use a soft tint of the tone with dark text instead (`ColorManager.softTone(deep)`: pale blue `#E4ECFA`, peach `#FBEBE3`, green `#E3F3EA`, lilac `#EDE9FA`), so they aren't heavy dark blocks on a white page. Photo headers on detail screens stay deep in both themes, with white status-bar icons.
- Status bar icons follow the theme app-wide (dark icons in light mode); screens with a dark photo header set white icons themselves.

### No gradients
`mintGradient`, `primaryGradient`, `gradientStart/End` and the hero tones remain as names for old callers, but every one is flat (both stops equal). Image scrims over video/photos are the only gradients kept (they keep text readable).

---

## 3. Typography & Type Scale (`lib/utils/managers/app_font.dart`)
- **Sports/Fitness Font Pairing (#49):**
  - Headings / Display (`displayLarge`, `displayMedium`, `headlineMedium`): `BarlowCondensed` (weights 600, 700 bundled under `assets/fonts/`).
  - Body / UI / Controls (`AppFonts.family`): `Barlow` (weights 400, 500, 600, 700 bundled under `assets/fonts/`).
- **Strict Type Scale (`AppType.scale` enforced by `test/type_scale_consistency_test.dart`):**
  - `11` (`micro`), `12` (`caption`), `13` (`small`), `14` (`body`), `16` (`bodyLarge`), `18` (`title`), `20` (`headline`), `24` (`display`), `32` (`numeral`)
  - Explicit exceptions: `40` (workout timer), `64` (celebration icon).

---

## 4. Mobile Layout, Touch & Accessibility Rules
- **8dp Spacing Rhythm:** Horizontal screen gutter `20.w`, card padding `14.w`–`16.w`, inter-card gaps `8.h` / `12.h`, section gaps `24.h`.
- **Touch Targets:** Minimum `48x48` on primary `ElevatedButton`s and `>= 44x44` on compact chips/icon triggers.
- **Resilient Wrapping:** Action bars (`ReminderOptInCard`) use `Wrap` to prevent clipping/overflow on `375px` viewports and scaled system fonts.
- **Vector Iconography:** Structural UI states (locks, streaks, trophies, bolts, nutrition, analytics) use crisp Material rounded vector icons (`Icons.*_rounded`) instead of emoji glyphs.
- **Color + Contrast Gates Verified:** `test/theme_consistency_test.dart`, `test/status_text_contrast_test.dart`, `test/workouts_tab_contrast_test.dart`, and `test/type_scale_consistency_test.dart`.

- **Today programme card photo:** on workout days the programme's athlete cut-out (`HeroImages.photoForPlan`) sits on the right with a soft blue glow (dark mode) and fades into the card on the left and bottom; status, title (2 lines), meta and week bar keep clear of it. Not shown on rest or finished days.
