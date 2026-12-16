# Gym Buddy — Design System Master Specification

Generated using `nextlevelbuilder/ui-ux-pro-max-skill` rules for **Fitness/Gym App (#35)**, **Sports/Fitness Typography (#49)**, **Flutter Stack Guidelines**, and **Native Mobile Pro-Rules**.

---

## 1. Visual Style & Direction
- **Primary Style:** Vibrant & Block-based + Cool Obsidian Slate Dark Mode / Crisp Light Canvas
- **Product Category:** Fitness / Gym Workout & Nutrition Companion (`Fitness/Gym App`)
- **Surface Language:** Flat `elevation: 0` Bento blocks with explicit `1px` `ColorManager.divider` hairline borders (`AppRadius.card = 22`, `AppRadius.tile = 16`, `AppRadius.hero = 24`, `AppRadius.button = 14`, `AppRadius.pill = 20`).

---

## 2. Color Tokens (`lib/utils/managers/color_manager.dart`)

### Brand & Semantic Accents
| Token | Hex | Role |
|---|---|---|
| `primary` | `#2563EB` | Electric Blue primary CTAs, active workout buttons, progress highlights (`>= 5.1:1` contrast with white `#FFFFFF`) |
| `primaryDark` | `#1D4ED8` | Primary gradient end & active pressed depth |
| `onMint` | `#FFFFFF` | Text/icons rendered on `primary` blue surfaces |
| `calorie` / `accent` | `#F97316` | Energy Coral-Orange for streaks, calorie progress bars, and quick-action badges |
| `water` / `info` | `#0EA5E9` | Hydration cyan-blue for water tracking rings and progress bars |
| `success` | `#10B981` | Completed workouts, goal targets met |
| `premium` / `ringAmber` | `#F4B03E` | Pro badge highlight (always paired with `inkOnLight = #18181B`) |
| `error` | `#EF4444` | Validation errors, destructive set removal |

### Light Mode Surfaces & Ink
- `lightBackground`: `#F4F7FB` (canvas)
- `lightSurface`: `#FFFFFF` (Bento cards & dock)
- `lightSurfaceDark`: `#EAF0F7` (nested inner chips)
- `lightSurfaceLight`: `#F8FAFC` (inputs & subtle headers)
- `lightDivider`: `#DCE4EF` (1px card/dock border)
- `lightTextPrimary`: `#0F172A` (>= 16:1 on card/background)
- `lightTextSecondary`: `#475569` (>= 7.0:1)
- `lightTextTertiary`: `#5B677A` (>= 5.0:1)
- `lightPrimaryText`: `#1D4ED8` (accessible blue text/links on light surface)

### Dark Mode Surfaces & Ink (Cool Obsidian Slate)
- `darkBackground`: `#0B1120` (canvas)
- `darkSurface`: `#151E32` (Bento cards & dock)
- `darkSurfaceDark`: `#101727` (input fields & inner panels)
- `darkSurfaceLight`: `#1E293B` (elevated chips/bars)
- `darkDivider`: `#293548` (1px card/dock border)
- `darkTextPrimary`: `#F8FAFC`
- `darkTextSecondary`: `#AAB6C8`
- `darkTextTertiary`: `#8C9AB0`
- `darkPrimaryText`: `#60A5FA` (accessible blue text/links on dark surface)

### Hero Gradients (`gradient_hero_card.dart`)
All hero card gradients maintain `>= 4.5:1` white text contrast:
- `HeroTone.teal` (Primary Hero): `#1D4ED8` -> `#1E3A8A`
- `HeroTone.coral` (Steel Slate): `#27364F` -> `#162033`
- `HeroTone.green` (Deep Emerald Teal): `#0F5C4D` -> `#0A3B32`
- `HeroTone.purple` (Deep Royal Indigo): `#3730A3` -> `#1E1B4B`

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
