"""Load and Reserve dynamics, fitted and back-tested on the user's WHOOP history.

1. Load: heart-rate impulse (Banister TRIMP) from each workout's zone times,
   checked against WHOOP's per-workout strain to find the mapping.
2. Reserve: how tomorrow morning's level depends on this morning's level, the
   day's load and the night's sleep. Fitted with an expanding window (each
   prediction only uses earlier days) and compared with simple baselines.
"""
import sys
import numpy as np
import pandas as pd

D = sys.argv[1]
pd.set_option('display.width', 200)

# ---------------------------------------------------------------- 1. Load
w = pd.read_csv(f'{D}/workouts.csv')
z = np.array([w[f'HR Zone {i} %'].fillna(0) for i in range(1, 6)]).T / 100
dur = w['Duration (min)'].astype(float).values
below = np.clip(1 - z.sum(1), 0, 1)
# Fraction of heart-rate reserve at each zone's middle; below zone 1 ~ 0.40.
x = np.array([0.55, 0.65, 0.75, 0.85, 0.95])
banister = lambda f: f * 0.64 * np.exp(1.92 * f)  # Banister 1991, men
trimp = dur * ((z * banister(x)).sum(1) + below * banister(0.40))
strain = w['Activity Strain'].astype(float).values
ok = np.isfinite(strain) & (dur > 0)
best = None
for b in np.geomspace(1, 2000, 400):
    f = np.log1p(trimp[ok] / b)
    a = (f @ strain[ok]) / (f @ f)
    r2 = 1 - ((strain[ok] - a * f) ** 2).sum() / ((strain[ok] - strain[ok].mean()) ** 2).sum()
    if best is None or r2 > best[2]:
        best = (a, b, r2)
a, b, r2 = best
print(f'workouts: {ok.sum()}; strain ~ {a:.2f} * ln(1 + TRIMP/{b:.1f});  R^2 = {r2:.3f}')
res = strain[ok] - a * np.log1p(trimp[ok] / b)
by = pd.DataFrame({'act': w['Activity name'][ok], 'res': res}).groupby('act')['res'].agg(['mean', 'count'])
print('mean residual by activity (strain points; + = WHOOP rates it harder than heart rate alone):')
print(by[by['count'] >= 10].round(2).sort_values('mean').to_string())

# ------------------------------------------------------- 2. Reserve dynamics
c = pd.read_csv(f'{D}/physiological_cycles.csv')
c = c.rename(columns={'Cycle start time': 'start', 'Recovery score %': 'rec', 'Day Strain': 'strain',
                      'Asleep duration (min)': 'asleep', 'Sleep need (min)': 'need'})
c['start'] = pd.to_datetime(c['start'])
c = c.sort_values('start').reset_index(drop=True)
# Row i: morning level rec_i, then the day's strain_i; row i+1 holds the next
# night's sleep and the next morning's level.
d = pd.DataFrame({
    'start': c['start'],
    'r0': c['rec'], 'strain': c['strain'],
    'sleep_h': c['asleep'].shift(-1) / 60,
    'r1': c['rec'].shift(-1),
    'gap_h': (c['start'].shift(-1) - c['start']).dt.total_seconds() / 3600,
})
d = d.dropna()
d = d[(d['gap_h'] > 12) & (d['gap_h'] < 40)].reset_index(drop=True)  # consecutive days only
d['load'] = np.expm1(d['strain'] / a) * b  # strain back to heart-rate impulse
print(f'\nconsecutive day pairs: {len(d)}')

def design(df, kind):
    cols = {'r0': df['r0']}
    if kind in ('strain', 'full', 'full_load'):
        cols['strain'] = df['strain']
    if kind == 'full_load':
        cols.pop('strain')
        cols['load'] = df['load']
    if kind in ('sleep', 'full', 'full_load'):
        cols['sleep_h'] = df['sleep_h'].clip(3, 11)
    X = pd.DataFrame(cols)
    X.insert(0, 'one', 1.0)
    return X

def backtest(kind, start=200):
    errs, coefs = [], None
    for i in range(start, len(d)):
        tr = d.iloc[:i]
        X, y = design(tr, kind).values, tr['r1'].values
        beta, *_ = np.linalg.lstsq(X, y, rcond=None)
        p = design(d.iloc[i:i + 1], kind).values @ beta
        errs.append(float(np.clip(p, 0, 100)[0] - d['r1'].iloc[i]))
        coefs = beta
    e = np.array(errs)
    return np.abs(e).mean(), coefs, e

rows = []
y = d['r1'].values[200:]
persist = d['r0'].values[200:]
mean30 = d['r1'].shift(1).rolling(30, min_periods=10).mean().values[200:]
rows.append(('tomorrow = today', np.abs(persist - y).mean()))
rows.append(('tomorrow = last-30-day mean', np.nanmean(np.abs(mean30 - y))))
results = {}
for kind in ['r0', 'strain', 'sleep', 'full', 'full_load']:
    mae, beta, e = backtest(kind)
    results[kind] = (beta, e)
    rows.append((f'model: {kind}', mae))
print('\nForecast of next-morning level, error on days the model had not seen:')
for name, mae in rows:
    print(f'  {name:32s} MAE {mae:5.2f} points')
beta, e = results['full']
print('\nfull model (fitted on all days):')
X = design(d, 'full')
beta, *_ = np.linalg.lstsq(X.values, d['r1'].values, rcond=None)
for n, v in zip(X.columns, beta):
    print(f'  {n:8s} {v:8.3f}')
resid = d['r1'].values - X.values @ beta
print(f'  residual SD {resid.std():.1f};  80% of days within ±{np.quantile(np.abs(resid), 0.8):.1f}')
# Effect sizes in plain terms.
print(f'\n  one extra hour of sleep  -> {beta[3]:+.1f} points tomorrow')
print(f'  one more strain point    -> {beta[2]:+.1f} points tomorrow')
# Bootstrap the strain and sleep coefficients for their uncertainty.
rng = np.random.default_rng(1)
bs = []
for _ in range(500):
    idx = rng.integers(0, len(d), len(d))
    bb, *_ = np.linalg.lstsq(X.values[idx], d['r1'].values[idx], rcond=None)
    bs.append(bb)
bs = np.array(bs)
for k, n in [(2, 'strain'), (3, 'sleep_h')]:
    lo, hi = np.quantile(bs[:, k], [0.025, 0.975])
    print(f'  95% interval {n}: {lo:+.2f} .. {hi:+.2f}')
# Is the strain effect linear? Mean next-morning residual (without strain) by strain band.
Xs = design(d, 'sleep')
bs_, *_ = np.linalg.lstsq(Xs.values, d['r1'].values, rcond=None)
d['res_no_strain'] = d['r1'] - Xs.values @ bs_
d['band'] = pd.cut(d['strain'], [0, 6, 9, 12, 15, 18, 21])
print('\nnext-morning level vs the day\'s strain (after accounting for this morning and sleep):')
print(d.groupby('band', observed=True)['res_no_strain'].agg(['mean', 'count']).round(2).to_string())
