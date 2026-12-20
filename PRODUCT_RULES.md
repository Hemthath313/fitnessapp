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

- **System / Light / Dark** in Settings > Preferences. The app is designed
  dark-first: new installs (and anyone who never picked a theme) start in
  **Dark**. People who picked a theme, or flipped the old Dark mode switch,
  keep that choice.
- Colour: **Brand Blue `#2563EB`** (the app icon's blue) is the one action
  colour, with white text on it. Accent text is `#60A5FA` on dark and
  `#1D4ED8` on light. No gradients. Full tokens:
  `design-system/gym-buddy/MASTER.md`.

- Water is stored and displayed in **liters** (`waterADay`, quick add 0.2 / 0.5 /
  1.0). Convert before comparing with millilitre values.

## Ads (free users only; Pro never sees ads)

- **Banners** sit between content in an "Ad" card (Today, Train, Progress ›
  Body, the Activity history feed, session detail) or anchored with a gap at the bottom of a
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
- Every "no plan yet" card and "Re-plan" (Home workout hero) open it.
  Don't add new plan buttons elsewhere; add options here.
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

## Train tab

- One scroll, no sub-tabs. "TRAIN", then **This week**: today's workout
  first in a soft blue frame (the only solid Start on the screen; "Today ·
  N exercises"), then the other training days in week order. Done days get a
  tick and "Done", skipped days a grey "Missed", later days only a chevron
  (tap to preview; Start lives in the preview). On a rest day the framed
  row says "Rest day today · Next: Thu · Push" with "Train anyway". Change
  plan, Edit plan and Reset plan all live in the week's ⋯ menu.
- Under the plan: two quiet buttons (Empty workout, Log past workout); the
  exercise library as a 4 × 2 grid; programmes and the six-pack challenge
  as a sideways shelf of picture cards (a running programme shows "Day X of
  Y" and a progress bar), then Workout splits with its PRO tag; "Tools and
  guides" chips (Plate calculator, Estimated max, Pain relief, Exercise of
  the week).
- Diet is not on Train: food lives on the Food screen.

## Navigation: four tabs

- **Today** · **Train** · **Progress** · **Me**. History is not a tab: it is
  Progress › Activity. Food is one screen (`FoodScreen`, `/food`) reached from
  Today (Meal and Water quick actions, the water and calorie tiles).
- The streak chip in the Today header opens Progress › Activity.

## Today

- Answers one question: what do I do now? Top to bottom: the workout hero
  (status line with Re-plan and a ⋯ menu, big workout name, one action
  button, the week as day dots), quick actions, water and calorie tiles,
  the banner ad (free users), then one row to programmes (in Train).
- Quick actions are one row of 4 round icons, not cards: Water, Meal,
  Weight, Past workout. Starting a workout is the hero's job.
- Water and calorie tiles show one number each with its target, said once
  (no "left", no "% of goal", no goal chips). Free users see their calorie
  target only (no lock, no "eaten" number).
- Plate calculator, estimated max, personal bests and "Reset plan" live in
  the hero's ⋯ menu, never as extra cards or icons on Today.
- No Pro crown in the header and no floating Pro banner anywhere. Pro lives
  in Me › Gym Buddy Pro and on locked features.

## Progress

- One switch at the top: **Activity** (streak, workouts and hours this
  month, calendar, history rows with a search icon; export in ⋯), **Body**
  (weight and measurements) and **Strength** (personal bests, estimated
  max, insights, muscle balance).
- Activity opens with the "your week" review on Sunday and Monday, then the
  three numbers, then the last workout with a Repeat button, then history.
- Body shows only the get-started card until something is logged; no empty
  chart or empty measurement rows.
- Strength is one scrolling page, never a second row of tabs: top 5 lifts
  (best set and estimated max), one progress chart with an exercise picker,
  up to 3 "What to do next" insights, then Muscle balance. "See all" opens
  the full strength page with its tabs; the "?" explains gym words.

## Me

- Profile header, stats, the next badge, then settings as flat rows in
  sentence case. "Delete account" sits in Account (no "Danger Zone").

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

## Wording
All UI text is sentence case and plain English. Exercise, workout-day and badge names are names and stay as written. Gym jargon (1RM, PR Vault, TDEE, hypertrophy, deload, RPE, CNS) is not shown to users; see the writing rules table in `design-system/gym-buddy/MASTER.md`.


## Live workout screen
- One exercise at a time. Only the current exercise is open with its sets; done exercises fold into a ticked row ("4 sets · 88 lb × 6", tap Edit to reopen) and the rest wait as short rows with their target. The next one is tagged "Up next".
- Ticking the last set of an exercise folds it and opens the next one automatically, scrolling it into view. Tapping any row opens that exercise instead.
- If the same workout was logged earlier today, a note says so at the top. When that earlier session was unfinished, its done exercises start ticked so the user carries on with the rest; finishing still saves only the new sets.
- Guide and Swap are icon buttons; the open card uses 14 titles and 12 helper text.

## Plan builder and splits

- Plans come from hand-written day templates (`lib/data/plan_templates.dart`),
  never from list order or name keywords: 3 days full body A/B/C, 4 days
  upper/lower A/B, 5 days bro split, 6 days push/pull/legs A/B with
  different A and B days. Every week covers chest, back, shoulders (presses
  and raises), legs with a hinge and hamstrings, calves, arms and core. No
  behind-the-neck pressing. Each slot has a gym exercise and a home swap;
  the home hinge is the Dumbbell Romanian deadlift (also the programme home
  swap for both deadlifts).
- The goal sets the reps: Strength main lifts 5 × 5, Muscle 4 × 6-10, Fat
  loss 3 × 10-15 plus a real cardio finisher (bike at the gym, jumping jacks
  or burpees at home), General 3 × 8-12. Beginners do a set less on big
  lifts, advanced a set more on the main lift.
- The Workout splits pages show every day's real exercises (Gym / Home
  switch) and "Use this split" opens the builder with that day count.

## Done means done

- A finished plan day stays ticked after the app restarts and on other
  devices: the marks are rebuilt from finished workout sessions and a small
  list on the phone (last two weeks). Today, Train and the "Missed" tags all
  read the same marks.

## Notifications

- Alarms the user sets (workout-day reminders, gym alarm, water) always fire.
- The app's own nudges are limited to two a day; when a day is full the most
  useful wins (programme day > streak at risk > check-in = mid-week >
  milestone = streak).
- Programme users get a weekly check-in reminder (6 pm on the last day of
  the plan week) and a heads-up the evening before a milestone.
- Thursday 6:30 pm mid-week nudge ("2 of 4 workouts done, 2 to go") only
  while the week's target isn't met.

## Logging a workout

- Live workouts: one exercise open at a time (see Live workout screen).
- Log past workout: "Which workout was it?" lists this week's plan days that
  aren't done yet plus "Something else". A plan day fills in its exercises
  (planned sets and reps, last weights); untick what was skipped, fix any
  numbers, Save. It is saved as that day, so the day ticks off everywhere.
- "Something else": quick picks show your recent exercises first, then
  popular lifts, all by their real names. Category is set automatically
  (cardio or strength); notes sit behind "Add a note".
- Missed plan days offer "I already did this" (Train preview, and "Already
  did it" on Today's missed line): it opens the pre-filled log dated that day.
- Programme days that are due offer "I already did this" under Start: one
  confirm marks the day done (start the workout instead to save weights).
- Workouts logged together are titled by what was trained ("Chest and back"),
  never "Logged workout". Save errors are plain: "Couldn't save. Check your
  connection and try again."

## Sharing a workout
- The reward screen after a workout has a **Share** button next to Done. It opens a preview of a 4:5 picture (workout name, time, sets, volume, first new personal best, streak, Gym Buddy logo) and shares it with the phone's share sheet, with a one-line caption (Play Store link on Android).
- The picture always uses the dark brand look, whatever the app theme, so shared posts look the same.
- Code: `lib/presentation/custom_workouts/widgets/workout_share.dart`.

## Home-screen widget (Android)
- Shows today only: status (Today / Rest day / Done today ✓), the workout name, its size or the next workout, and the streak.
- The Today card pushes the values (`HomeWidgetSync.pushAfterFrame`, sent only when they change). Programme days use the programme's day; a weekly plan uses today's plan day; no plan says "No plan yet".
- Values carry the date they were written for; the next day the widget shows "Open Gym Buddy" until the app updates it, so a stale "Done today" never shows. It refreshes every 30 minutes.
- Tapping the widget opens the app on the Today tab.

## Today tab: "Your progress"
- One small card under water and calories (under the ad for free users), above the programmes row: last workout (name + "Today" / "Yesterday" / "3 days ago"), latest personal best, weight change over 30 days (or latest weight).
- Real data only. Hidden until the first workout; each fact hides when it has no data. Tap opens the Progress tab.
- It never repeats the week progress, water or calories already shown above it.

## Plan builder: goals, reps and cardio
- Goals: General fitness, Muscle build, Strength, Fat loss. ("Full body" is only the 3-day split's name, never a goal.)
- Each saved plan exercise keeps the plan's reps as written (`WorkoutModel.reps`: "8-12", "5", "10 min"). The live workout target uses that range ("× 5" for strength, "× 12-15" for fat loss). Plans saved before this have no reps text and keep the old defaults (6-8 big lifts, 8-12 others) until saved again.
- Timed cardio (the fat-loss finisher, "10 min") shows as minutes with − / + and one done tick: no weight, reps, target or add set. Older plans that saved it as 1 set of a cardio exercise are treated the same way.

## New user details (profile setup)
- One question per screen, 7 steps: name → gender → age (wheel) → height (ruler + growing figure, cm / ft) → weight (ruler, kg / lb) → goal → activity, then "Building your plan" (~1.5 s) and the plan-ready screen.
- Gender and goal move on by themselves after a tap; every step has Continue, a back arrow and "N of 7".
- Saves exactly the old fields and values (Male/Female, LOSE/MAINTAIN/GAIN, LOW…VERY HIGH, cm, kg). Code: `lib/presentation/auth/pages/profile_setup_flow.dart`. The old one-page form (`add_data_page.dart`) is no longer used.
- TEMP debug hook: `lib/config/debug_flags.dart` + the "DEBUG TEST HOOK" block in `auth_page.dart` show the flow once after signing in (dry run, nothing saved). Remove both after testing.

## Food: one place to log
- **Food screen = log.** Calories card → **Meals today** → water → guide rows. "Meals today" lists today's plan meals (the programme's day, or the goal plan: bulking / cutting / maintenance) with one tick each, then **Other food** (logged by hand) with **Add food**. Every tick and entry updates the calories card.
- Ticks are the same data as before: goal-plan ticks in `users/{uid}/mealRecords/{date}` (`GoalMealPlanStore`), programme meals as food-log entries titled "Transformation <meal>" (unticking removes that entry). Programme meals are not listed again under Other food.
- **Nutrition hub and the meal plan screens = guide.** Goal, full plan (read, swap, add a custom meal), estimator, tips, food library. No ticks there: a note links to Food. The programme nutrition screen shows "Tick it off in Food" for today's meals.
- `Routes.mealsTodayRoute` opens the Food screen, so every "Meals today" / "Meal" button lands in the one place.
- Pro-only as before: free users see the calories target, water and one "Track your meals" row (opens Pro).
