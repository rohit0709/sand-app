"""Load check (2026-10-21): daily Load against WHOOP day strain.

Usage:
  python3 day_strain.py <whoop export folder> [<owner hr.csv> <owner sqlite> [<other hr.csv> <other sqlite> <sex> <age>]]

1. WHOOP side (export only): each cycle's day strain and each workout's strain
   turned back into heart-rate impulse with the per-workout mapping
   strain = 4.23 ln(1 + impulse / 8.4) (load_and_reserve.py). Day minus workouts
   = the background WHOOP counts outside workouts.
2. SAND side (optional): per-second heart rate (ts,hr CSV from dump_hr.dart)
   and the database's sleep_nights. Each awake day's impulse under several ways
   of counting the background, split into activity (5-min mean >= 30 % of
   reserve held >= 10 min) and the rest, and shown on WHOOP's strain scale.
Prints aggregates only.
"""
import json
import sqlite3
import sys

import numpy as np
import pandas as pd

A, B = 4.23, 8.4
to_imp = lambda s: B * np.expm1(np.asarray(s, float) / A)
to_strain = lambda i: A * np.log1p(np.asarray(i, float) / B)
COEF = {'male': (0.64, 1.92), 'female': (0.86, 1.67)}  # Banister 1991


def banister(x, sex='male'):
    k, b = COEF[sex]
    return x * k * np.exp(b * x) / 60


def whoop(D):
    c = pd.read_csv(f'{D}/physiological_cycles.csv').dropna(subset=['Day Strain'])
    w = pd.read_csv(f'{D}/workouts.csv')
    w['imp'] = to_imp(w['Activity Strain'])
    g = w.groupby('Cycle start time').agg(wimp=('imp', 'sum'), n=('imp', 'size'), ws=('Activity Strain', 'max'))
    c = c.join(g, on='Cycle start time')
    c[['wimp', 'n']] = c[['wimp', 'n']].fillna(0)
    c['dimp'] = to_imp(c['Day Strain'])
    c['bg'] = c['dimp'] - c['wimp']
    c['awake_h'] = ((pd.to_datetime(c['Cycle end time']) - pd.to_datetime(c['Cycle start time'])).dt.total_seconds() / 3600
                    - c['In bed duration (min)'] / 60)
    q = lambda s: ' / '.join(f'{v:.1f}' for v in s.quantile([.1, .25, .5, .75, .9]))
    rest, wk = c[c.n == 0], c[c.n > 0]
    ok = rest['awake_h'].between(8, 22)
    print(f'WHOOP cycles {len(c)}: {len(rest)} without a workout, {len(wk)} with')
    print(f'  day strain, no workout  (10/25/50/75/90 %): {q(rest["Day Strain"])}')
    print(f'  day strain, workout day                   : {q(wk["Day Strain"])}')
    print(f'  impulse per awake hour, no workout        : {q(rest["dimp"][ok] / rest["awake_h"][ok])}')
    print(f'  impulse, no-workout day                   : {q(rest["dimp"])}')
    print(f'  workout days: share of the day\'s impulse outside workouts: median {(wk.bg / wk.dimp).clip(0, 1).median():.2f}, '
          f'pooled {wk.bg.clip(0).sum() / wk.dimp.sum():.2f}')
    # Which quiet days: whole fit period vs recent, fully worn (scored, strain > 1) vs every cycle.
    c['start'] = pd.to_datetime(c['Cycle start time'])
    worn = c['Recovery score %'].notna() & (c['Day Strain'] > 1)
    last = c.sort_values('start').tail(30)
    for label, sel in [('no workout, all cycles', c.n == 0), ('no workout, fully worn', (c.n == 0) & worn),
                       ('no workout, worn, 2026', (c.n == 0) & worn & (c.start >= '2026-01-01')),
                       ('no workout, worn, last 180 d', (c.n == 0) & worn & (c.start >= c.start.max() - pd.Timedelta(days=180))),
                       ('last 30 cycles, all', c.index.isin(last.index))]:
        s = c[sel]['Day Strain']
        print(f'  {label:30s} n={len(s):3d} median {s.median():4.1f} ({s.quantile(.25):.1f}-{s.quantile(.75):.1f}) '
              f'= impulse {to_imp(s.median()):5.1f} = {to_imp(s.median()) * 0.04765:.1f} points')
    print(f'  last 30 cycles: {(~worn[last.index]).sum()} not scored or strain <= 1, {(last.n > 0).sum()} with a workout, '
          f'{(last.start.max() - last.start.min()).days} days')
    one = wk[(wk.n == 1) & wk.ws.between(7, 9.5)]
    print(f'  days with one workout of strain 7-9.5 (n={len(one)}): day strain {q(one["Day Strain"])}')
    return rest


def activity_mask(ts, x):
    m = pd.Series(x, index=pd.to_datetime(ts, unit='s')).rolling('5min').mean().values >= 0.30
    act = np.zeros(len(x), bool)
    idx = np.where(m)[0]
    if len(idx) == 0:
        return act
    start = prev = idx[0]
    for j in list(idx[1:]) + [None]:
        if j is None or ts[j] - ts[prev] > 300:
            if ts[prev] - ts[start] >= 600:
                act[start:prev + 1] = True
            if j is None:
                break
            start = j
        prev = j
    return act


def sand_days(csv, db):
    hr = pd.read_csv(csv).dropna(subset=['hr'])
    hr = hr[hr.hr > 0]
    n = pd.read_sql('select onset, wake, payload from sleep_nights order by onset', sqlite3.connect(db))
    for i, r in n.iterrows():
        end = n.onset.iloc[i + 1] if i + 1 < len(n) else hr.ts.max()
        s = hr[(hr.ts >= r.wake) & (hr.ts < end)]
        if len(s) >= 4 * 3600:
            p = json.loads(r.payload)
            yield r.wake, p.get('rhr') or p.get('restingHr'), s.ts.values, s.hr.values.astype(float), p.get('sleepHrMean')


def sand(label, csv, db, sex='male', hrmax=202.0):
    print(f'\n{label}: sex {sex}, max {hrmax:.0f}')
    for wake, rhr, ts, hr, sleep_mean in sand_days(csv, db):
        h = len(ts) / 3600
        x = np.clip((hr - rhr) / (hrmax - rhr), 0, 1)
        xs = np.clip((hr - sleep_mean) / (hrmax - sleep_mean), 0, 1)
        act = activity_mask(ts, np.clip((hr - rhr) / (202 - rhr), 0, 1))  # same split for every variant
        rows = {'all seconds (v1)': banister(x, sex), 'floor 0.30': banister(x, sex) * (x >= .30),
                'floor 0.35': banister(x, sex) * (x >= .35), 'floor 0.40': banister(x, sex) * (x >= .40),
                'sleep mean, all': banister(xs, sex), 'sleep mean, 0.30 (v2)': banister(xs, sex) * (xs >= .30)}
        day = pd.to_datetime(wake + 19800, unit='s').date()
        print(f'  {day}: awake {h:.1f} h, resting {rhr:.0f} (sleep mean {sleep_mean:.0f}), mean {hr.mean():.0f} bpm, '
              f'activity {act.sum() / 60:.0f} min')
        for k, v in rows.items():
            print(f'    {k:22s} {v.sum() * 0.04765:5.1f} points, strain {to_strain(v.sum()):4.1f}; '
                  f'activity {v[act].sum() * 0.04765:4.1f}, rest of day {v[~act].sum() * 0.04765:4.1f}')

if __name__ == '__main__':
    whoop(sys.argv[1])
    a = sys.argv[2:]
    if len(a) >= 2:
        sand('Owner', a[0], a[1])
    if len(a) >= 6:
        sex, age = a[4], float(a[5])
        sand('Other, as v1 scored her', a[2], a[3], 'male', 202)
        sand('Other, own sex, Tanaka max', a[2], a[3], sex, 208 - 0.7 * age)
