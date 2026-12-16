# Product rules

Rules about what the app does that are decided by the product owner and must not
be changed by accident. Update this file when a rule changes.

## Meal logging and tracking is Pro-only

- Only Pro (premium) users can **log meals** and **track meals** (tick plan meals
  off, add custom meals, manual "Add Meal", the calorie/macro progress that
  results from them).
- Free users can still see informational content: the Nutrition Hub, the
  calorie/macro estimator, the Food Library and their calorie target.
- Enforced in the UI by `ProFeatureGate`
  (`lib/presentation/diet_nutrition/widgets/pro_feature_gate.dart`), which wraps
  the Bulking / Cutting / Maintain plan screens and the manual Add Meal page.
  Any new screen that logs or tracks meals must be wrapped in it too.
- The Nutrition Hub locks the meal-plan card for free users (`_handlePlanTap`).
  The "Today's Food Log" card is hidden from free users entirely (no locked
  teaser), so it never nudges them toward Pro.
- Today's calories on Home = plan meals ticked off + meals logged by hand
  (`ConsumptionProvider.consumedCalories`). Both are Pro-only to create.
- Water tracking is NOT Pro-only.
- **One place for food:** "Meals today" (`MealsTodayScreen`, `/mealsToday`)
  shows today's total vs target, today's meal plan (the programme's day plan
  if one is active, otherwise the goal plan) and today's food log with the
  single "Log a meal" form. Every Pro meal button opens it; free users go to
  the Nutrition Hub instead.

## One calorie / macro target everywhere

- All screens read targets from `NutritionTargets`
  (`lib/presentation/diet_nutrition/nutrition_targets.dart`).
- The goal adjustment (deficit / surplus) is applied once. The profile's stored
  `bmr` field already includes it: never treat it as maintenance and never add
  another surplus or deficit on top.

## Units

- One setting, shown as **kg · cm / lb · ft** (never the words "Metric" /
  "Imperial", which people don't recognise), in Settings > Preferences and on
  the onboarding form. It covers lifts, body weight, height and body
  measurements. Values are always **stored** in kg and cm; `Units`
  (`lib/utils/units.dart`) converts only for display and typing. lb · ft
  height is typed as feet and inches (e.g. 5'9).
- First launch picks it from the phone's region: lb · ft in the US (also
  Liberia, Myanmar), kg · cm everywhere else. This default is not saved, so
  the user's own pick always wins.

## Theme

- **System / Light / Dark** in Settings > Preferences. New installs use
  System (follows the phone, including automatic night mode). People who
  had flipped the old Dark mode switch keep that choice.

- Water is stored and displayed in **liters** (`waterADay`, quick add 0.2 / 0.5 /
  1.0). Convert before comparing with millilitre values.

## Ads (free users only; Pro never sees ads)

- **Banners** sit between content in an "Ad" card (Home, Workouts, Progress,
  History feed, session detail) or anchored with a gap at the bottom of a
  browsing screen (exercise lists, Cardio, Pain relief): never directly next
  to the bottom nav, a text field, a button or the keyboard.
- **Interstitials** only at natural breaks, never mid-workout, never when the
  user taps something and never over an exercise or video. Any two are at
  least 10 minutes apart.
  - After a workout: when the user taps Done on the summary, at most once
    every 3 workouts.
  - After browsing: when the user goes back from an exercise list after
    opening 4+ exercises (counted across lists), at most 2 a day.
- **Rewarded ads are always opt-in** and only reward a fully watched video.
  The offer is hidden where no ad can play (no unit ID / no consent).
  Max 6 rewarded ads per day across all placements (`RewardedUnlocks`).

| Placement | Reward | Limit |
| --- | --- | --- |
| Home streak card | +1 streak freeze | once a week, 2 a month |
| Six-pack Day 4+ | that day, today only | only the day that is open |
| History CSV export | 1 export | not when there are no logs |
| Muscle breakdown chart | view for 24 hours | once per pass |
| Workout finish screen | no banners or ad breaks for 24 hours | while no pass runs |
| Workout Splits + Plan Builder | Pro plans for 24 hours | once a week |

- Never offer rewarded ads for meal logging/tracking (see the meal rule above).

## One place to pick a workout plan

- "Choose your plan" (`ChoosePlanScreen`, `/choosePlan`) lists every way to
  get a plan: the free 3-day starter plan, Build your own (Plan Builder),
  a proven split (Workout Splits) and a guided programme.
- Every "no plan yet" card, "Re-plan" and the Home "Workout plans" quick
  action open it. Don't add new plan buttons elsewhere; add options here.
- Starting the free plan over an existing plan asks first and replaces it
  (`activateFreeStarterPlan(replaceExisting: true)`), so old and new days never mix.

## Pro status is never trusted from the app

- Android: Pro comes only from Google Play purchases.
- `firestore.rules` stops the app (any client) from writing `isPremium`,
  `isLifetime`, `premiumExpiresAt` or `expiresAt` on `users/{uid}`; only
  server-side purchase verification may set them. The app's own "record for
  other devices" write is best-effort and never fails a purchase.
- Don't sell Pro on iOS until a server verifies App Store purchases and
  writes these fields.

## Workouts tab

- One scroll, no hidden sub-tabs: Start workout, this week's plan, the
  exercise library, then "More ways to train" (Workout splits, 30-day
  six-pack challenge, Exercise of the week, Pain relief & mobility, Diet &
  nutrition). The old "Explore" sub-tab is gone; anything that was only
  reachable there must stay on this tab.

## Home challenges shelf

- The shelf is the three goal programmes: Beginner 30-day, Weight loss
  60-day and Muscle building 90-day, the recommended one first (a strength
  goal leads with the Strength plan). While a programme is running it is left
  out of the shelf (the hero card shows it) and the others are shown as plain
  cards, not as "recommended".
- The 30-day Six-Pack challenge is on the shelf only while it is in progress
  (first card, "Continue Day N"). Before that and after it is finished it is
  reached from Workouts > More ways to train.
- Exercise of the week is not on Home; it is on Workouts > More ways to train.
- Other screens that use the carousel keep the full set by default.

## Beginner-friendly language and guidance

- Write for someone on their first day. Avoid gym shorthand on screen; when a
  term is needed, say it in plain words first. The words people may not know
  are explained in one place, `lib/presentation/widgets/gym_glossary.dart`,
  reachable from the first-workout card and the Strength screen's help icon.
- Names users see: "Main lift" / "Extra" (not compound / accessory),
  "Personal bests" (not PR Vault), "Estimated max" (not 1RM), "LAST" (the
  previous set) in the set table. The weight column heading follows the units
  setting (KG or LB).
- First workout: a one-time card explains the 3 steps (type weight and reps,
  tap the tick, how to pick a starting weight). It stays until dismissed.
- Tapping a set number opens a picker (Normal / Warm-up / Drop / To failure)
  with a plain explanation. Warm-up sets are not counted in totals or personal
  bests, so the change must never happen by accident.
- Activity level at sign-up and in Profile shows a description under each
  choice. The stored values (LOW, LIGHT, MODERATE, HIGH, VERY HIGH) must not
  change: they drive the calorie calculation.
- "Add exercise" in a workout shows body-part chips and lists beginner-level
  exercises first, with each exercise's level.
- Touch targets in the set table: the - / + buttons are 22 x 28 inside a
  28 x 44 tap area; inputs are 36 tall.
