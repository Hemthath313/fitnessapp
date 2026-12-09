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

## One calorie / macro target everywhere

- All screens read targets from `NutritionTargets`
  (`lib/presentation/diet_nutrition/nutrition_targets.dart`).
- The goal adjustment (deficit / surplus) is applied once. The profile's stored
  `bmr` field already includes it: never treat it as maintenance and never add
  another surplus or deficit on top.

## Units

- Water is stored and displayed in **liters** (`waterADay`, quick add 0.2 / 0.5 /
  1.0). Convert before comparing with millilitre values.

## Ads (free users only; Pro never sees ads)

- **Banners** sit between content in an "Ad" card (Home, Progress, History feed,
  session detail) or anchored with a gap: never directly next to the bottom
  nav, a text field, a button or the keyboard.
- **Interstitial**: only after a finished workout, when the user taps Done on
  the summary, at most once every 3 workouts. Never mid-workout.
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
| AI strength tips (only shown when AI is set up) | 1 extra tip (1 free a day) | 3 ads a day |

- Never offer rewarded ads for meal logging/tracking (see the meal rule above).
