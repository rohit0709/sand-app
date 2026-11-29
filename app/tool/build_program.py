"""Converts a training-plan workbook (the "BJJ S&C" layout: Month sheets with
week rows, dated day rows and exercise rows) into a SAND program spec
(docs/areas/program-builder.md, "Importing a program").

    python3 tool/build_program.py <plan.xlsx> <out.json>

The spec keeps every week's prescription as written, the target cue, the
coach tip and the plan's own rules. Your converted plans stay out of git
(app/assets/programs/*.json).
"""
import json
import re
import sys
from datetime import date, datetime

import openpyxl

# Library ids for the plan's names (free-exercise-db), checked against the
# bundled library; anything else becomes your own exercise.
LIBRARY = {
    'deadlift': 'Barbell_Deadlift',
    'back squat': 'Barbell_Squat',
    'bench press': 'Barbell_Bench_Press_-_Medium_Grip',
    'incline bench press': 'Barbell_Incline_Bench_Press_-_Medium_Grip',
    'weighted pull-up': 'Weighted_Pull_Ups',
    'barbell row': 'Bent_Over_Barbell_Row',
    'weighted dip': 'Dips_-_Chest_Version',
    'hang power clean': 'Hang_Clean',
    'hip thrust': 'Barbell_Hip_Thrust',
    'hanging leg raise': 'Hanging_Leg_Raise',
    'lat pulldown': 'Wide-Grip_Lat_Pulldown',
    'one-arm dumbbell row': 'One-Arm_Dumbbell_Row',
    'hammer curl': 'Hammer_Curls',
    'pallof press': 'Pallof_Press',
    'dead bug': 'Dead_Bug',
    'bulgarian split squat': 'Split_Squat_with_Dumbbells',
    'hamstring curl': 'Lying_Leg_Curls',
    'calf raise': 'Standing_Calf_Raises',
    'ab wheel rollout': 'Ab_Roller',
    'side plank': 'Side_Bridge',
    'seated db shoulder press': 'Seated_Dumbbell_Press',
    'lateral raise': 'Side_Lateral_Raise',
    'overhead triceps extension': 'Triceps_Overhead_Extension_with_Rope',
    'box jump': 'Front_Box_Jump',
    'band external rotation': 'External_Rotation_with_Band',
}

# Exercises not in the library: added as yours, with their muscles.
CUSTOM = {
    'nordic hamstring curl': (['hamstrings'], ['glutes']),
    'copenhagen plank': (['adductors'], ['abdominals']),
    'hollow body hold': (['abdominals'], []),
    'broad jump': (['quadriceps', 'glutes'], ['hamstrings', 'calves']),
    'trap bar jump': (['quadriceps', 'glutes'], ['hamstrings', 'calves']),
    'wall handstand hold': (['shoulders'], ['triceps', 'abdominals']),
    'hspu (your ladder level)': (['shoulders', 'triceps'], ['traps']),
    'spanish squat hold': (['quadriceps'], []),
    'terminal knee extension': (['quadriceps'], []),
    'tibialis raise': (['calves'], []),
    'prone y-t-w raise': (['shoulders', 'traps'], ['middle back']),
    'hip airplane': (['glutes'], ['adductors', 'abductors']),
    'bird dog': (['lower back'], ['abdominals', 'glutes']),
}

REST = {'Main': 150, 'Main (BW)': 150, 'Power': 150, 'Accessory': 75, 'Core': 50}


def slug(s):
    return 'mine_' + re.sub(r'[^a-z0-9]+', '_', s.lower()).strip('_')


def target(rx, cue, kind_type):
    """'4 x 5', '3 x 8-10/side', '4 x 20-30 s', '30-40 min', '5 km' -> target."""
    rx = (rx or '').strip()
    cue = (cue or '').strip()
    t = {'cue': cue} if cue else {}
    m = re.search(r'RPE\s*([\d.]+)', cue)
    if m:
        t['rpe'] = float(m.group(1))
    per = re.search(r'/\s*(side|leg)|\beach\b', rx)
    if per:
        t['per'] = per.group(1) or 'each'
    m = re.match(r'(\d+)\s*x\s*(\d+)(?:\s*-\s*(\d+))?\s*(s\b)?', rx)
    if m:
        sets, lo, hi, secs = int(m.group(1)), int(m.group(2)), m.group(3), m.group(4)
        t.update({'kind': 'sets', 'sets': sets})
        if secs:
            t['seconds'] = lo
            if hi:
                t['secondsHigh'] = int(hi)
        else:
            t['reps'] = lo
            if hi:
                t['repsHigh'] = int(hi)
        if kind_type in REST:
            t['restSeconds'] = REST[kind_type]
        return t
    m = re.match(r'(\d+)(?:\s*-\s*(\d+))?\s*min', rx)
    if m:
        t.update({'kind': 'time', 'seconds': int(m.group(1)) * 60})
        if m.group(2):
            t['secondsHigh'] = int(m.group(2)) * 60
        return t
    m = re.match(r'([\d.]+)\s*km', rx)
    if m:
        t.update({'kind': 'distance', 'meters': float(m.group(1)) * 1000})
        return t
    t['kind'] = 'done'
    if rx:
        t['cue'] = (rx + (', ' + cue if cue else '')).strip(', ')
    return t


def session_key(weekday, kind_type, day_title):
    """Which planned session a row belongs to."""
    if weekday <= 4:
        pm = day_title.split('PM', 1)[1] if 'PM' in day_title else day_title
        pm = pm.split('·')[0].strip(' ·').capitalize()
        return ('lift', weekday, pm)
    if weekday == 5:
        return ('bjj', 5, 'Hard rolls') if kind_type == 'BJJ' else ('swim', 5, 'Easy swim, zone 2')
    if weekday == 6:
        if kind_type in ('Cardio', 'Test'):
            return ('run', 6, 'Zone 2 or 5 km test')
        return ('mobility', 6, 'HSPU + mobility (home)')
    return ('mobility', 7, 'Recovery + rehab')


def main(src, out):
    wb = openpyxl.load_workbook(src, data_only=True)
    start = None
    sessions = {}  # key -> {'items': {title: {...}}}
    order = []
    for ws in [w for w in wb.worksheets if w.title.startswith('Month')]:
        week = None
        day_title = ''
        for row in ws.iter_rows(values_only=True):
            first = row[0]
            if not isinstance(first, str) or not first.strip():
                continue
            m = re.match(r'WEEK (\d+)', first)
            if m:
                week = int(m.group(1))
                continue
            typ = row[18] if len(row) > 18 else None
            when = row[20] if len(row) > 20 else None
            if re.match(r'(MON|TUE|WED|THU|FRI|SAT|SUN) \d', first):
                day_title = first
                if isinstance(when, datetime) and (start is None or when.date() < start):
                    start = when.date()
                continue
            if week is None or not isinstance(when, datetime) or not typ:
                continue
            weekday = when.isoweekday()
            sport, wd, name = session_key(weekday, typ, day_title)
            key = (sport, wd, name)
            if key not in sessions:
                sessions[key] = {'items': {}}
                order.append(key)
            title = re.sub(r'\s*\(baseline\)', '', first.strip())
            items = sessions[key]['items']
            if title not in items:
                low = title.lower()
                items[title] = {
                    'title': title,
                    'type': typ,
                    'exerciseId': LIBRARY.get(low) or (slug(title) if low in CUSTOM else None),
                    'tip': '',
                    'byWeek': [None] * 12,
                }
            it = items[title]
            tip = (row[16] or '').strip() if len(row) > 16 and row[16] else ''
            if tip and (not it['tip'] or len(tip) < len(it['tip'])):
                # Keep the plain tip; week-1 baseline wording is longer.
                it['tip'] = tip
            it['byWeek'][week - 1] = target(row[1] if isinstance(row[1], str) else '', row[2] if isinstance(row[2], str) else '', typ)

    # The plan's own rules (Start Here), as program notes.
    notes = []
    sh = wb['Start Here']
    keep = False
    for row in sh.iter_rows(values_only=True):
        cells = [str(c).strip() for c in row if c not in (None, '')]
        if not cells:
            continue
        head = cells[0]
        if head in ('SESSION RULES', 'PROGRESSION (4-WEEK WAVE, REPEATS EACH MONTH)', 'READINESS + RECOVERY',
                    'HSPU LADDER (Saturdays)', 'MOBILITY + NECK', 'SUNDAY: RECOVERY + REHAB'):
            notes.append('\n' + head.capitalize())
            keep = True
            continue
        if head.isupper() and len(cells) == 1:
            keep = False
        if keep and not head.startswith('WEEK') and not head.startswith('LEVEL'):
            notes.append(' · '.join(cells) if len(cells) > 1 else head)

    sport_names = {'lift': 'lift', 'bjj': 'bjj', 'swim': 'swim', 'run': 'run', 'mobility': 'mobility'}
    sc = {
        'name': 'BJJ S&C',
        'goal': 'Strength, power, engine, durability',
        'weeks': 12,
        'startDay': start.isoformat(),
        'notes': '\n'.join(notes).strip(),
        'sessions': [],
    }
    classes = {
        'name': 'BJJ classes',
        'goal': '5 a week',
        'weeks': None,
        'startDay': start.isoformat(),
        'fixed': True,
        'notes': '',
        'sessions': [{
            'name': 'Drilling + positionals', 'sport': 'bjj',
            'schedule': {'kind': 'weekdays', 'days': [1, 2, 3, 4], 'at': '07:00'},
            'items': [],
        }],
    }
    for key in order:
        sport, wd, name = key
        items = list(sessions[key]['items'].values())
        s = {
            'name': name,
            'sport': sport_names[sport],
            'schedule': {'kind': 'weekdays', 'days': [wd], **({'at': '07:00'} if sport == 'swim' else {})},
            'items': items,
        }
        (classes if sport == 'bjj' else sc)['sessions'].append(s)
    sc['sessions'].append({
        'name': 'Daily mobility + neck', 'sport': 'mobility',
        'schedule': {'kind': 'everyNDays', 'n': 1},
        'items': [{
            'title': 'Mobility routine, neck included', 'type': 'Mobility', 'exerciseId': None,
            'tip': 'Ideally before BJJ. Neck: circles, chin tucks, light resisted flexion, extension and side bends, 2 x 15 each way.',
            'byWeek': [{'kind': 'time', 'seconds': 600, 'secondsHigh': 900}] * 12,
        }],
    })
    custom = [{'id': slug(n), 'name': n.title() if n.islower() else n, 'primary': p, 'secondary': s}
              for n, (p, s) in CUSTOM.items()]
    spec = {'format': 'sand-program-1', 'source': src.split('/')[-1], 'programs': [sc, classes], 'customExercises': custom}
    json.dump(spec, open(out, 'w'), indent=1)
    for p in spec['programs']:
        print(p['name'], p['startDay'], len(p['sessions']), 'sessions')
        for s in p['sessions']:
            print('  ', s['name'], s['sport'], s['schedule'], len(s['items']), 'items')


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
