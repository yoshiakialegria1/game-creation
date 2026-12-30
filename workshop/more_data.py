# The cellar, the 1958 Home, and everything that moves from one shift to the next. Read by data.py
import math, random
LOW = -3.0     # the cellar floor
PAST = -12.0   # the Home in 1958 is built far away and out of sight

def after(dic, key, new, val):
    out = {}
    for k, v in dic.items():
        out[k] = v
        if k == key: out[new] = val
    assert new in out; return out

# ---------- writing ----------
EV = {
 'ticket': ['Half a bus ticket', 'County Omnibus, Tallow Road to County General, 14 November 1958. The return half was never torn off. It was in the ash of the boiler, with the clasp of a handbag.', 'Boiler room'],
 'certs': ['Eleven certificates, typed twice', 'One set says influenza and is signed H. Voss. The second set gives the same eleven names and says arsenic poisoning. It was typed on the same machine, and nobody signed it.', 'Old archive'],
}
DOC = {
 'boilerlog': ['Boiler house day book', 'COUNTY GENERAL. BOILER HOUSE DAY BOOK.\n\n12 Nov 1958   lit 05:30   T. Pell\n13 Nov 1958   lit 05:30   T. Pell\n14 Nov 1958   lit 05:30   T. Pell\n14 Nov 1958   lit again 21:15   Dr. Voss\n      “Rubbish from the cold room. I will see to it\n       myself. Go home, Pell.”\n15 Nov 1958   not lit.\n      Archive shutter found down. The chain runs back\n      unless a man stands on it. Dr. Voss has the only\n      number for the safe.\n\n(in pencil, in another hand)\nHe changed the number every year and wrote it where\nnobody standing in that room could read it.\nThe camera can.      L.C.  Oct 1989'],
 'bus': ['Half a bus ticket', 'COUNTY OMNIBUS CO.\n\nRETURN            No. 04417\nTALLOW ROAD  to  COUNTY GENERAL\n\n14 NOV 1958       1s 4d\n\nNot valid after date of issue.\n\n(The outward half has been torn off along the line. The return half has not. One corner is burned away.)'],
 'state': ['A letter, stamped and never posted', 'To the Secretary, State Board of Health.\n\nSir,\n\nEleven residents of the Tallow Road Home have died since the 20th of October. Each certificate says influenza. I typed them.\n\nI enclose a chemist’s report on the Home’s well. I enclose a second set of certificates, giving what I believe to be the true cause. They are not signed, because the only man who may sign them will not.\n\nI have told the Medical Examiner that I am writing to you. He has asked me to bring the ledger to him on Friday at three, and to go through the files with him in the cold room where they are kept. I shall post this on my way there.\n\nI am, Sir, your obedient servant,\n\nRuth Alder\nRecords Clerk to the County\n\n(The envelope is addressed in the same small neat hand. The stamp has never been through a post office.)'],
 'chemist': ['Chemist’s report, 1958', 'HALE & DROVER, ANALYTICAL CHEMISTS\n\nTo Miss R. Alder, County Offices. Private.\n\nSample received 3 November: well water, one pint, Tallow Road.\n\nArsenic, 4.1 parts in the million.\n\nNot fit to drink, nor to cook with.\n\nAs you asked, we have told nobody but yourself.'],
}
# what the letter in the locker says about the cellar
LETTER_ADD = ('These were Lowell’s shoes.', 'The iron key is for the cellar, behind the generator. Voss kept the Home’s papers in the old archive down there, past the boiler he lit that evening. I went down once, in 1989. Take a light.\n\nThese were Lowell’s shoes.')
STEPS = [  # after c4_find
 ('c4b_boiler', ['U', 'Go down to the boiler room and search it', 1690]),
 ('c4b_shutter', ['U', 'Get past the steel shutter into the old archive', 1696]),
 ('c4b_safe', ['V', 'Open the records safe', 1702]),
 ('c4b_past', ['V', 'November 1958', 1708]),
 ('c4b_up', ['A', 'Go back up to the autopsy room', 1712]),
]
CH = {'c4b': ['Chapter 5', 'Under the Floor'], 'c5': ['Chapter 6', 'The Final Diagnosis']}
CH_ORDER = ['c1', 'c2', 'c3', 'c4', 'c4b', 'c5', 'c6']

# ---------- rooms ----------
ROOMS = {
 'S': dict(name='Cellar stairs', x=[8.4, 9.6], z=[6.5, 11.6], l=[[9.0, 9.6]], k=.45, warm=1, south=True, ramp=[6.9, 11.38, 0, LOW], low=True),
 'U': dict(name='Boiler room', x=[6.5, 13.4], z=[11.6, 17.5], l=[[8.5, 14.6], [11.2, 13.3]], k=.6, warm=1, south=True, y=LOW, low=True),
 'V': dict(name='Old archive', x=[.6, 6.5], z=[11.6, 17.5], l=[[2.9, 14.5]], k=.55, warm=0, south=True, y=LOW, low=True),
 'T': dict(name='Tallow Road Home', x=[-58, -44], z=[30, 36.4], l=[[-55.5, 33.2], [-51, 33.2], [-46.5, 33.2]], k=.8, warm=1, south=True, y=PAST, past=True),
 'N': dict(name='The Home’s kitchen', x=[-44, -40], z=[30, 36.4], l=[[-42, 33.2]], k=.8, warm=1, south=True, y=PAST, past=True),
 'F': dict(name='The matron’s office', x=[-62, -58], z=[30, 34.5], l=[[-60, 32.3]], k=.7, warm=1, south=True, y=PAST, past=True),
}
DOORS = [
 dict(id='S', rA='G', rB='S', x=9.0, z=6.5, box=[8.45, 6.45, 9.55, 6.55], dir=-1, rot=0),
 dict(id='V', rA='U', rB='V', x=6.5, z=14.7, box=[6.45, 14.0, 6.55, 15.4], dir=1, rot=math.pi / 2, kind='lift'),
]
WALLS = [
 # the stairs
 [8.2, 6.6, 8.4, 11.5], [9.6, 6.6, 9.8, 11.5],
 # boiler room and archive
 [.4, 11.5, 8.4, 11.7], [9.6, 11.5, 13.6, 11.7], [13.4, 11.5, 13.6, 17.7], [.4, 17.5, 13.6, 17.7], [.4, 11.5, .6, 17.7], [6.4, 11.7, 6.6, 14.0], [6.4, 15.4, 6.6, 17.5],
 # the Home
 [-62.2, 29.8, -39.8, 30], [-58.2, 36.4, -39.8, 36.6], [-62.2, 34.5, -58, 34.7], [-62.2, 30, -62, 34.5], [-58.1, 30, -57.9, 32.4], [-58.1, 33.6, -57.9, 36.4], [-44.1, 30, -43.9, 32.4], [-44.1, 34.0, -43.9, 36.4], [-40, 30, -39.8, 36.4],
]
GWALL = [6.1, 6.4, 14, 6.6]      # the south wall of the generator room, which gets a doorway
GWALL2 = [[6.1, 6.4, 8.45, 6.6], [9.55, 6.4, 14, 6.6]]
# beds in the ward: x of the middle, and which wall the head is against
BEDS = [(-56.9, 'n'), (-54.7, 'n'), (-52.5, 'n'), (-50.3, 'n'), (-48.1, 'n'), (-45.9, 'n'), (-56.9, 's'), (-54.7, 's'), (-52.5, 's'), (-50.3, 's'), (-48.1, 's')]
VANE = 11   # the last bed, by the kitchen
def bed(i):
    x, side = BEDS[i - 1]
    return [x - .45, 30.05, x + .45, 32.05] if side == 'n' else [x - .45, 34.35, x + .45, 36.35]
SOLIDS = [
 # boiler room: boiler, coal bunker, bench, lockers, barrow
 [10.9, 13.3, 13.4, 16.1], [11.5, 16.4, 13.4, 17.5], [10.3, 11.7, 12.9, 12.35], [6.6, 11.9, 7.05, 13.5], [7.4, 16.5, 8.6, 17.2],
 # archive: two rows of shelving, wall shelves, safe, desk
 [1.7, 12.6, 2.1, 16.2], [3.7, 12.6, 4.1, 15.4], [.6, 11.9, .95, 17.3], [2.55, 17.0, 3.45, 17.5], [4.3, 11.7, 5.8, 12.4],
 # the Home: kitchen range and table, office desk and cabinet
 [-40.75, 30.3, -40, 35.6], [-42.7, 32.5, -41.7, 33.9], [-61.5, 30.25, -60.0, 31.05], [-58.6, 30.2, -58.1, 31.6],
] + [bed(i) for i in range(1, 12)]
CAMS = {'V': ['Old archive', [3.0, LOW + 2.3, 12.1], [3.0, LOW + 1.05, 17.0]]}

def box(x0, y0, z0, x1, y1, z1, base=0): return [x0, y0 + base, z0], [x1, y1 + base, z1]
HOTS = []
def hot(i, room, *b, base=0):
    a, c = box(*b, base=base); HOTS.append(dict(id=i, room=room, min=a, max=c))
hot('cellar', 'G', 8.45, 0, 6.28, 9.55, 2.1, 6.44)
hot('firebox', 'U', 10.78, .3, 14.35, 10.95, 1.0, 15.05, base=LOW)
hot('gauge', 'U', 10.78, 1.25, 14.45, 10.95, 1.75, 14.95, base=LOW)
hot('blog', 'U', 11.2, .88, 11.8, 11.75, 1.05, 12.25, base=LOW)
hot('poker', 'U', 9.3, .3, 17.3, 10.1, 1.7, 17.5, base=LOW)
hot('hideU', 'U', 11.4, 0, 16.5, 11.56, 1.0, 17.45, base=LOW)
hot('barrow', 'U', 7.4, 0, 16.5, 8.6, .8, 17.2, base=LOW)
hot('chain', 'U', 6.6, .5, 13.5, 6.78, 1.9, 13.95, base=LOW)
hot('shutter', 'U', 6.56, 0, 14.0, 6.72, 2.1, 15.4, base=LOW)
hot('lever', 'V', 6.22, .9, 15.5, 6.4, 1.6, 15.95, base=LOW)
hot('safe', 'V', 2.55, .25, 16.86, 3.45, 1.75, 17.02, base=LOW)
hot('shelves', 'V', 2.1, .2, 12.6, 2.22, 1.9, 16.2, base=LOW)
hot('hideV', 'V', 4.3, .05, 12.4, 5.8, .74, 12.55, base=LOW)
hot('typew', 'V', 4.75, .74, 11.8, 5.45, 1.05, 12.3, base=LOW)
# 1958
hot('vane', 'T', -48.75, .3, 34.3, -47.45, 1.2, 36.35, base=PAST)
for i in range(1, 11):
    b = bed(i); n = BEDS[i - 1][1] == 'n'
    hot('bed%d' % i, 'T', b[0], .3, b[3] - .25 if n else b[1], b[2], 1.1, b[3] + .08 if n else b[1] + .25, base=PAST)
hot('tap', 'N', -40.8, .8, 32.2, -40.55, 1.5, 33.2, base=PAST)
hot('mugs', 'N', -40.3, 1.3, 30.6, -40.05, 1.8, 31.9, base=PAST)
hot('notice58', 'N', -43.9, 1.2, 30.6, -43.8, 1.9, 31.6, base=PAST)
hot('desk58', 'F', -61.4, .7, 30.25, -60.1, 1.3, 31.1, base=PAST)
hot('phone58', 'F', -60.45, .74, 30.3, -60.05, 1.05, 30.75, base=PAST)
hot('book58', 'R', -8.95, 1.0, -3.56, -8.48, 1.2, -3.2)
hot('r58', 'C', -11.05, 0, -1.4, -9.95, 2.1, -1.2)
# the same places as things that are used in the present: new name, old name
COPY = [('pad58', 'npad'), ('led58', 'b58'), ('duct58', 'duct2'), ('clock58', 'clockC'), ('exit58', 'exit'), ('wgate', 'gate'), ('wlamp', 'lamp')]
# ---------- the family's own car, and what can be done beside it before the shift ----------
CAR2 = [19.0, -5.45, 23.5, -3.75]
hot('wcar', 'Y', 19.9, .3, -3.76, 22.7, 1.5, -3.6)
hot('wboot', 'Y', 18.3, .3, -5.3, 19.02, 2.0, -3.9)
hot('wdoor', 'Y', 14.0, 0, -.6, 14.16, 2.1, .6)
PLACES = dict(  # where things are, for the builder
 low=LOW, past=PAST, beds=BEDS, vane=VANE, car=CAR2,
)

# ---------- what moves from one shift to the next ----------
def floor_spots(W, walls, solids, doors, rooms, taken, seed=7):
    """Places on the floor, close to a wall and clear of furniture and doorways, a few for each room."""
    rnd = random.Random(seed); out = {}
    def hit(x, z, r, boxes): return any(x > b[0] - r and x < b[2] + r and z > b[1] - r and z < b[3] + r for b in boxes)
    for k in rooms:
        R = W['rooms'][k]; found = []
        for _ in range(4000):
            side = rnd.randrange(4); t = rnd.random()
            x0, x1, z0, z1 = R['x'][0] + .32, R['x'][1] - .32, R['z'][0] + .32, R['z'][1] - .32
            x, z = [(x0 + t * (x1 - x0), z0), (x0 + t * (x1 - x0), z1), (x0, z0 + t * (z1 - z0)), (x1, z0 + t * (z1 - z0))][side]
            if hit(x, z, .22, walls) or hit(x, z, .3, solids): continue
            if any(abs(x - d['x']) < 1.5 and abs(z - d['z']) < 1.5 for d in doors): continue
            if any(math.hypot(x - a, z - b) < 1.3 for a, b in found + taken): continue
            # somewhere to stand within reach
            if not any(not hit(x + dx, z + dz, .3, walls + solids) for dx, dz in [(.7, 0), (-.7, 0), (0, .7), (0, -.7)]): continue
            found.append((round(x, 2), round(z, 2)))
            if len(found) >= 6: break
        out[k] = found
    return out

THROW_KINDS = ['bottle', 'tin', 'jar', 'bottle', 'tin', 'mug']
def surface(W, x, z, lo, hi):
    """The top of whatever piece of furniture is under this point, between two heights."""
    best = None
    for r in W['REC'] + W['dyn']:
        if r.get('t') != 'BoxGeometry': continue
        m, q = r['x'], r['q']
        if abs(m[0] - 1) > 1e-3 or abs(m[5] - 1) > 1e-3: continue      # only the ones that stand square
        if abs(x - m[12]) < q['width'] / 2 - .06 and abs(z - m[14]) < q['depth'] / 2 - .06:
            top = m[13] + q['height'] / 2
            if lo <= top <= hi and (best is None or top > best): best = top
    assert best is not None, (x, z)
    return round(best + .002, 3)
def movable(W, tagpos, walls, solids, doors):
    taken = [(t[1], t[3]) for t in tagpos]
    spots = floor_spots(W, walls, solids, doors, ['C', 'R', 'A', 'K', 'H', 'O', 'E', 'L', 'G'], taken)
    use = {k: list(v) for k, v in spots.items()}
    n = [0]
    def floor(room):
        assert use[room], room
        a, b = use[room].pop(0); n[0] += 1
        return [room, a, 0.0, b, round((n[0] * 1.7) % 6.28, 2)]
    # every name tag has a second place, in another room
    other = ['L', 'A', 'G', 'C', 'K', 'H', 'R', 'E', 'O', 'C', 'K']
    tags = []
    for i, (r, x, y, z, t) in enumerate(tagpos):
        f = floor(other[i]); f[2] = .004
        tags.append([[r, x, y, z, t], f])
    # three packs of batteries: one may be on the laboratory counter, the rest are on the floor
    batt = [[['L', -1.0, surface(W, -1.0, 7.6, .7, 1.2), 7.6, .4], floor('E'), floor('A')],
            [floor('K'), floor('H'), floor('O')],
            [floor('G'), floor('R'), floor('C')]]
    throw = []
    rooms = ['C', 'L', 'K', 'A', 'H', 'G', 'R', 'O', 'E', 'C', 'A', 'L']
    for i in range(6):
        throw.append([floor(rooms[i * 2]), floor(rooms[i * 2 + 1])])
    return tags, batt, throw
