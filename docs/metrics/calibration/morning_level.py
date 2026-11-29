"""Morning refill (recovery) method: candidates tested on the user's WHOOP history.

Inputs per night are the same kinds SAND measures: HRV (RMSSD), resting HR,
breathing rate. Baselines use only earlier nights (no peeking).
"""
import sys
import numpy as np
import pandas as pd

D = sys.argv[1]
c = pd.read_csv(f'{D}/physiological_cycles.csv')
c = c.rename(columns={
    'Cycle start time': 'start', 'Recovery score %': 'rec', 'Heart rate variability (ms)': 'hrv',
    'Resting heart rate (bpm)': 'rhr', 'Respiratory rate (rpm)': 'rr', 'Day Strain': 'strain',
    'Asleep duration (min)': 'asleep', 'Sleep need (min)': 'need', 'Skin temp (celsius)': 'temp'})
c['start'] = pd.to_datetime(c['start'])
c = c.sort_values('start').reset_index(drop=True)
c = c[c['rec'].notna() & c['hrv'].notna() & c['rhr'].notna()].reset_index(drop=True)
c['date'] = (c['start'] + pd.Timedelta(hours=12)).dt.normalize()  # the morning's date
print('nights with recovery:', len(c), c['date'].min().date(), '->', c['date'].max().date())

j = pd.read_csv(f'{D}/journal_entries.csv')
j['date'] = (pd.to_datetime(j['Cycle start time']) + pd.Timedelta(hours=12)).dt.normalize()
def flag(q):
    s = j[j['Question text'] == q].set_index('date')['Answered yes']
    return s[~s.index.duplicated()].astype(str).str.lower().eq('true')
# Journal answers are about the day of the cycle; their effect shows next morning.
sick = flag('Feeling sick or ill?')
alcohol = flag('Have any alcoholic drinks?')
c['sick_today'] = c['date'].map(sick)
c['alcohol_prev'] = (c['date'] - pd.Timedelta(days=1)).map(alcohol)
c['strain_prev'] = c['strain'].shift(1)
c['asleep_h'] = c['asleep'] / 60

ln = np.log(c['hrv'])

def roll(s, n, f):
    return getattr(s.shift(1).rolling(n, min_periods=max(7, n // 3)), f)()

def score(kind, win=30):
    m_ln, sd_ln = roll(ln, win, 'mean'), roll(ln, win, 'std')
    m_r, sd_r = roll(c['rhr'], win, 'mean'), roll(c['rhr'], win, 'std')
    m_b, sd_b = roll(c['rr'], win, 'mean'), roll(c['rr'], win, 'std')
    z_h = (ln - m_ln) / sd_ln
    z_r = (c['rhr'] - m_r) / sd_r
    z_b = ((c['rr'] - m_b) / sd_b).clip(lower=0)  # breathing only counts when raised
    if kind == 'hrv':
        return z_h
    if kind == 'hrv7':  # Plews: 7-day rolling mean of lnRMSSD vs baseline
        return (ln.rolling(3, min_periods=1).mean() - m_ln) / sd_ln
    if kind == 'hrv+rhr':
        return 0.65 * z_h - 0.35 * z_r
    if kind == 'hrv+rhr+rr':
        return 0.6 * z_h - 0.3 * z_r - 0.1 * z_b
    raise ValueError(kind)

def effects(s):
    ok = s.notna()
    d = c[ok].copy()
    d['s'] = s[ok]
    out = {}
    out['spearman_vs_whoop'] = d['s'].rank().corr(d['rec'].rank())
    # Construct validity, in SD units of the score (Cohen's d style).
    sd = d['s'].std()
    def diff(mask):
        a, b = d.loc[mask == True, 's'], d.loc[mask == False, 's']
        return (a.mean() - b.mean()) / sd, int((mask == True).sum())
    out['sick_d'], out['n_sick'] = diff(d['sick_today'])
    out['alcohol_d'], out['n_alc'] = diff(d['alcohol_prev'])
    hi = d['strain_prev'] >= d['strain_prev'].quantile(0.8)
    out['hard_day_d'], _ = diff(hi.where(d['strain_prev'].notna()))
    short = d['asleep_h'] < d['asleep_h'].quantile(0.2)
    out['short_sleep_d'], _ = diff(short)
    # Day-to-day stability (lag-1 autocorrelation): too low = noisy.
    out['lag1'] = d['s'].autocorr(1)
    return out

rows = []
for kind in ['hrv', 'hrv7', 'hrv+rhr', 'hrv+rhr+rr']:
    for win in [14, 30, 60]:
        e = effects(score(kind, win))
        rows.append({'method': kind, 'baseline_days': win, **{k: round(v, 3) if isinstance(v, float) else v for k, v in e.items()}})
whoop = effects(c['rec'].astype(float))
rows.append({'method': 'WHOOP recovery', 'baseline_days': '-', **{k: round(v, 3) if isinstance(v, float) else v for k, v in whoop.items()}})
pd.set_option('display.width', 200)
print(pd.DataFrame(rows).to_string(index=False))
