"""Builds app/assets/data/exercises.json from free-exercise-db (public domain,
github.com/yuhonas/free-exercise-db, dist/exercises.json).

Adds a movement pattern and training qualities by rule (docs/areas/
exercise-library.md, "our own taxonomy"); both are marked rule-assigned so a
reviewed value can replace them later. Images are not bundled.

    python3 -I tool/build_exercises.py <path to exercises.json>
"""
import json
import re
import sys

PATTERNS = [
    ('vertical pull', r'pull-?up|chin-?up|pulldown|pull down'),
    ('horizontal pull', r'\brow\b|rows\b|face pull|inverted row'),
    ('vertical push', r'overhead|shoulder press|military|push press|arnold|handstand|jerk'),
    ('horizontal push', r'bench press|push-?up|chest press|floor press|\bdips?\b|pushup'),
    ('hinge', r'deadlift|good morning|romanian|\brdl\b|hip thrust|glute bridge|swing|hyperextension|back extension|pull through'),
    ('lunge', r'lunge|split squat|step-?up|bulgarian'),
    ('squat', r'squat|leg press|hack|goblet|wall sit|sissy'),
    ('carry', r'carry|farmer|suitcase|yoke|walk'),
    ('rotation', r'twist|woodchop|wood chop|rotation|russian|landmine'),
    ('olympic', r'clean|snatch'),
    ('core', r'crunch|plank|sit-?up|leg raise|knee raise|ab roller|rollout|hollow|v-?up|flutter|dead bug|mountain'),
]


def pattern(e):
    name = e['name'].lower()
    if e.get('category') == 'stretching':
        return 'mobility'
    if e.get('category') == 'plyometrics':
        return 'jump and throw'
    for p, rx in PATTERNS:
        if re.search(rx, name):
            return p
    if e.get('mechanic') == 'isolation':
        return 'isolation'
    return 'other'


def qualities(e):
    c = e.get('category')
    q = {
        'strength': ['strength', 'hypertrophy'],
        'powerlifting': ['strength'],
        'olympic weightlifting': ['power'],
        'plyometrics': ['power'],
        'strongman': ['strength', 'conditioning'],
        'stretching': ['mobility'],
        'cardio': ['conditioning'],
    }.get(c, [])
    if e.get('mechanic') == 'isolation' and 'hypertrophy' not in q and c == 'strength':
        q.append('hypertrophy')
    return q


def main(src):
    data = json.load(open(src))
    out = []
    for e in data:
        out.append({
            'id': e['id'],
            'name': e['name'],
            'primary': e.get('primaryMuscles') or [],
            'secondary': e.get('secondaryMuscles') or [],
            'equipment': e.get('equipment') or 'none',
            'category': e.get('category'),
            'level': e.get('level'),
            'mechanic': e.get('mechanic'),
            'force': e.get('force'),
            'pattern': pattern(e),
            'qualities': qualities(e),
            'assigned': 'rule',
            'instructions': e.get('instructions') or [],
        })
    out.sort(key=lambda x: x['name'].lower())
    json.dump({'source': 'free-exercise-db (public domain, github.com/yuhonas/free-exercise-db)',
               'exercises': out}, open('assets/data/exercises.json', 'w'), separators=(',', ':'))
    from collections import Counter
    print(len(out), Counter(x['pattern'] for x in out).most_common())


if __name__ == '__main__':
    main(sys.argv[1])
