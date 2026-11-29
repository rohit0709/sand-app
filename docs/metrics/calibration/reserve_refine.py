"""Refine the Reserve model: load shape, sleep relative to need, stability over time."""
import sys
import numpy as np
import pandas as pd

D = sys.argv[1]
A, B = 4.23, 8.4  # strain = A ln(1 + TRIMP/B), from the workout fit

c = pd.read_csv(f'{D}/physiological_cycles.csv')
c = c.rename(columns={'Cycle start time': 'start', 'Recovery score %': 'rec', 'Day Strain': 'strain',
                      'Asleep duration (min)': 'asleep', 'Sleep need (min)': 'need',
                      'Heart rate variability (ms)': 'hrv', 'Resting heart rate (bpm)': 'rhr'})
c['start'] = pd.to_datetime(c['start'])
c = c.sort_values('start').reset_index(drop=True)
d = pd.DataFrame({
    'start': c['start'], 'r0': c['rec'], 'strain': c['strain'],
    'sleep_h': c['asleep'].shift(-1) / 60, 'r1': c['rec'].shift(-1),
    'gap_h': (c['start'].shift(-1) - c['start']).dt.total_seconds() / 3600,
    # Load over the previous days, for carry-over of fatigue.
    'strain_prev': c['strain'].shift(1),
})
d = d.dropna(subset=['r0', 'strain', 'sleep_h', 'r1'])
d = d[(d['gap_h'] > 12) & (d['gap_h'] < 40)].reset_index(drop=True)
d['load'] = np.expm1(d['strain'] / A) * B
d['load_prev'] = np.expm1(d['strain_prev'].fillna(d['strain'].median()) / A) * B
# Personal usual sleep (median of the previous 30 nights), so sleep counts
# relative to what is normal for you rather than in absolute hours.
d['usual_sleep'] = d['sleep_h'].shift(1).rolling(30, min_periods=7).median()
d['usual_r'] = d['r1'].shift(1).rolling(30, min_periods=7).mean()
d = d.dropna(subset=['usual_sleep', 'usual_r']).reset_index(drop=True)
d['sleep_dev'] = (d['sleep_h'] - d['usual_sleep']).clip(-4, 3)
d['r0_dev'] = d['r0'] - d['usual_r']

def X(df, kind):
    cols = {'one': 1.0, 'usual_r': df['usual_r'], 'r0_dev': df['r0_dev'], 'sleep_dev': df['sleep_dev']}
    if kind == 'linear_load':
        cols['load'] = df['load']
    if kind == 'sqrt_load':
        cols['load'] = np.sqrt(df['load'])
    if kind == 'hinge':
        cols['load'] = np.maximum(0, df['load'] - 60)
    if kind == 'hinge+prev':
        cols['load'] = np.maximum(0, df['load'] - 60)
        cols['load_prev'] = np.maximum(0, df['load_prev'] - 60)
    if kind == 'hinge+sleepcap':
        cols['load'] = np.maximum(0, df['load'] - 60)
        cols['sleep_dev'] = df['sleep_dev'].clip(upper=1.0)
    return pd.DataFrame(cols, index=df.index)

def backtest(kind, start=200):
    errs = []
    for i in range(start, len(d)):
        tr = d.iloc[:i]
        beta, *_ = np.linalg.lstsq(X(tr, kind).values, tr['r1'].values, rcond=None)
        p = X(d.iloc[i:i + 1], kind).values @ beta
        errs.append(float(np.clip(p, 0, 100)[0] - d['r1'].iloc[i]))
    return np.abs(np.array(errs)).mean()

print(f'day pairs: {len(d)}')
base = np.abs(d['usual_r'].values[200:] - d['r1'].values[200:]).mean()
print(f'  usual level only            MAE {base:5.2f}')
for kind in ['linear_load', 'sqrt_load', 'hinge', 'hinge+prev', 'hinge+sleepcap']:
    print(f'  {kind:27s} MAE {backtest(kind):5.2f}')

# Where does the hinge sit? Scan thresholds by in-sample fit.
print('\nload threshold scan (residual SD):')
for t in [0, 20, 40, 60, 90, 120, 160]:
    Xt = X(d, 'linear_load').copy()
    Xt['load'] = np.maximum(0, d['load'] - t)
    beta, *_ = np.linalg.lstsq(Xt.values, d['r1'].values, rcond=None)
    r = d['r1'].values - Xt.values @ beta
    print(f'  threshold {t:4d}: SD {r.std():.3f}  cost per load unit {beta[-1]:.4f}')

# Stability: fit separately on the first and second half of the history.
print('\nstability, first half vs second half:')
for name, part in [('first', d.iloc[:len(d) // 2]), ('second', d.iloc[len(d) // 2:])]:
    Xp = X(part, 'hinge')
    beta, *_ = np.linalg.lstsq(Xp.values, part['r1'].values, rcond=None)
    print(f'  {name:6s} ({part["start"].iloc[0].date()}..{part["start"].iloc[-1].date()}): ' +
          ', '.join(f'{n} {v:+.3f}' for n, v in zip(Xp.columns, beta)))

Xh = X(d, 'hinge')
beta, *_ = np.linalg.lstsq(Xh.values, d['r1'].values, rcond=None)
print('\nfinal (all days): ' + ', '.join(f'{n} {v:+.4f}' for n, v in zip(Xh.columns, beta)))
r = d['r1'].values - Xh.values @ beta
print(f'residual SD {r.std():.1f}; 80% interval ±{np.quantile(np.abs(r), 0.8):.1f}')
# Cost of typical sessions under the final model, by strain of the day.
for s in [8, 10, 12, 14, 16, 18]:
    L = np.expm1(s / A) * B
    print(f'  day strain {s:2d} (load {L:6.0f}): cost {beta[-1] * max(0, L - 60):6.1f} points')
