"""Final calibration constants for SAND's Sleep / Load / Reserve, from the WHOOP history.

Prints a Dart file body and a JSON summary of the validation numbers.
"""
import json
import sys
import numpy as np
import pandas as pd

D = sys.argv[1]
A, B = 4.23, 8.4

c = pd.read_csv(f'{D}/physiological_cycles.csv')
c = c.rename(columns={'Cycle start time': 'start', 'Recovery score %': 'rec', 'Day Strain': 'strain',
                      'Asleep duration (min)': 'asleep', 'Heart rate variability (ms)': 'hrv',
                      'Resting heart rate (bpm)': 'rhr', 'Respiratory rate (rpm)': 'rr', 'Max HR (bpm)': 'maxhr'})
c['start'] = pd.to_datetime(c['start'])
c = c.sort_values('start').reset_index(drop=True)

# ---- Morning level: composite vs the previous 30 nights, mapped onto the
# distribution of the user's own historical morning scores.
n = c[c['rec'].notna() & c['hrv'].notna() & c['rhr'].notna() & c['rr'].notna()].reset_index(drop=True)
ln = np.log(n['hrv'])
def roll(s, f):
    return getattr(s.shift(1).rolling(30, min_periods=7), f)()
zh = (ln - roll(ln, 'mean')) / roll(ln, 'std')
zr = (n['rhr'] - roll(n['rhr'], 'mean')) / roll(n['rhr'], 'std')
zb = ((n['rr'] - roll(n['rr'], 'mean')) / roll(n['rr'], 'std')).clip(lower=0)
comp = (0.6 * zh - 0.3 * zr - 0.1 * zb).dropna()
rec = n.loc[comp.index, 'rec'].astype(float)
qs = np.linspace(0, 1, 21)
zq = np.quantile(comp, qs)
rq = np.quantile(rec, qs)
mapped = np.interp(comp, zq, rq)
mae_map = float(np.abs(mapped - rec).mean())
rank = float(pd.Series(mapped).rank().corr(pd.Series(rec.values).rank()))

# ---- HR max: the highest heart rates seen across workouts (robust: 3rd highest).
w = pd.read_csv(f'{D}/workouts.csv')
hrmax = int(np.sort(w['Max HR (bpm)'].dropna().astype(int))[-3])

# ---- Reserve model, final form.
d = pd.DataFrame({
    'start': c['start'], 'r0': c['rec'], 'strain': c['strain'],
    'sleep_h': c['asleep'].shift(-1) / 60, 'r1': c['rec'].shift(-1),
    'gap_h': (c['start'].shift(-1) - c['start']).dt.total_seconds() / 3600,
})
d = d.dropna()
d = d[(d['gap_h'] > 12) & (d['gap_h'] < 40)].reset_index(drop=True)
d['load'] = np.expm1(d['strain'] / A) * B
d['usual_sleep'] = d['sleep_h'].shift(1).rolling(30, min_periods=7).median()
d['usual_r'] = d['r1'].shift(1).rolling(30, min_periods=7).mean()
d = d.dropna(subset=['usual_sleep', 'usual_r']).reset_index(drop=True)
d['sleep_dev'] = (d['sleep_h'] - d['usual_sleep']).clip(-4, 1)
d['r0_dev'] = d['r0'] - d['usual_r']
X = np.column_stack([np.ones(len(d)), d['usual_r'], d['r0_dev'], d['sleep_dev'], d['load']])
y = d['r1'].values
beta, *_ = np.linalg.lstsq(X, y, rcond=None)
res = y - X @ beta
q50, q80 = float(np.quantile(np.abs(res), 0.5)), float(np.quantile(np.abs(res), 0.8))

# Out-of-sample error, expanding window.
errs, base = [], []
for i in range(200, len(d)):
    b, *_ = np.linalg.lstsq(X[:i], y[:i], rcond=None)
    errs.append(abs(float(np.clip(X[i] @ b, 0, 100)) - y[i]))
    base.append(abs(d['usual_r'].iloc[i] - y[i]))
mae_model, mae_base = float(np.mean(errs)), float(np.mean(base))

# Bootstrap intervals.
rng = np.random.default_rng(1)
bs = np.array([np.linalg.lstsq(X[idx], y[idx], rcond=None)[0]
               for idx in (rng.integers(0, len(d), len(d)) for _ in range(500))])
ci = {k: [float(v) for v in np.quantile(bs[:, i], [0.025, 0.975])]
      for i, k in enumerate(['intercept', 'usual', 'carry', 'sleep', 'load'])}

summary = {
    'nights': int(len(comp)), 'day_pairs': int(len(d)),
    'morning_rank_vs_whoop': round(rank, 3), 'morning_mae_vs_whoop': round(mae_map, 1),
    'hrmax': hrmax,
    'coef': dict(zip(['intercept', 'usual', 'carry', 'sleep', 'load'], [round(float(v), 4) for v in beta])),
    'ci95': {k: [round(a, 4), round(b, 4)] for k, (a, b) in ci.items()},
    'forecast_mae_model': round(mae_model, 2), 'forecast_mae_usual_only': round(mae_base, 2),
    'half_width_50': round(q50, 1), 'half_width_80': round(q80, 1),
    'workout_fit': {'A': A, 'B': B, 'r2': 0.782, 'n': 706},
}
print(json.dumps(summary, indent=1))

zs = ', '.join(f'{v:.4f}' for v in zq)
rs = ', '.join(f'{v:.1f}' for v in rq)
print('\n// ---- Dart constants ----')
print(f'const kMorningCurveZ = <double>[{zs}];')
print(f'const kMorningCurveScore = <double>[{rs}];')
print(f'const kHrMaxSeed = {hrmax};')
print('const kReserveCoef = (intercept: {:.4f}, usual: {:.4f}, carry: {:.4f}, sleep: {:.4f}, load: {:.5f});'.format(*beta))
print(f'const kForecastHalfWidth50 = {q50:.1f};')
print(f'const kForecastHalfWidth80 = {q80:.1f};')
