# Spec: skin temperature (v1)

Status: built 2026-10-18 for straps that measure it (`packages/metrics/lib/src/skin_temp.dart`). Shown only when data exists.

## Which straps
- **WHOOP 5.0:** reports skin temperature in °C in its history records (OpenStrap protocol `gen5_records.dart`, with −50 °C as "unavailable").
- **WHOOP 4.0: none usable.** The record field named "skin temp" is not a temperature: across 1,047,400 real records it moves 5–10 counts a second, which skin cannot. Two slow candidates exist in the record but are undecoded (OpenStrap protocol notes). SAND keeps every raw packet, so they can be decoded later.

## Method
1. **The night's value:** the median of readings from 30 minutes after sleep onset to waking (the sensor needs time to settle against the skin), plausible range 25–42 °C, at least 2 hours of readings.
2. **Against your normal:** the night minus the median of up to 30 earlier nights (from 7). The change is what matters; the absolute value depends on fit and room temperature.
3. **Possible illness:** `skinTempSeries` (SAND's own since 2026-10-21: robust z against up to 21 nights ending the night before last; flagged after 2 consecutive nights at z ≥ 2; prior-art/skin-temp.md). Basis: Smarr et al. 2020 (Sci Rep 10:21640), a rise against the personal baseline before symptoms.

## Not
- Not a fever thermometer. Skin temperature is not core temperature.
