import json,base64,os,numpy as np
from PIL import Image
import fast_simplification as fs
W=json.load(open('world.json'))

# ---------- boxes and files stand on the shelf, not just above it ----------
def settle(R):
    X=[]
    for p in R:
        if p['t']!='BoxGeometry':continue
        m=np.array(p['x'],float).reshape(4,4).T;q=p['q'];h=np.abs(m[:3,:3])@np.array([q['width'],q['height'],q['depth']])/2;X.append([p,m[:3,3],h])
    small=[a for a in X if a[0]['m']=='card' or abs(a[0]['q']['width']-.24)<.001 and abs(a[0]['q']['depth']-.04)<.001];n=0
    for a in sorted(small,key=lambda a:a[1][1]-a[2][1]):
        low=a[1][1]-a[2][1];top=max((b[1][1]+b[2][1] for b in X if b is not a and (np.abs(b[1]-a[1])<b[2]+a[2]-.004)[[0,2]].all() and b[1][1]+b[2][1]<=low+.001),default=None)
        if top is not None and .003<low-top<.09:a[0]['x'][13]-=low-top;a[1][1]-=low-top;n+=1
    print('settled',n,'of',len(small))
settle(W['REC']);json.dump(W,open('world_set.json','w'))

# ---------- the longer story: new steps, evidence, papers ----------
def after(dic,key,new,val):
    out={}
    for k,v in dic.items():
        out[k]=v
        if k==key:out[new]=val
    assert new in out;return out
ST=W['STEPS']
ST=after(ST,'c1_bell','c1_book',['R','Sign Officer Bennett out in the visitors’ book',1436])
ST=after(ST,'c1_ward','c1_prep',['A','Measure her and make the preliminary record',1443])
ST=after(ST,'c2_log','c2_slide',['L','Prepare a slide from the scar margin',1548])
ST=after(ST,'c2_back','c2_cold',['K','Close the open drawer in cold storage',1566])
ST=after(ST,'c3_pat','c3_staff',['O','Look up the three examiners in the office filing cabinet',1598])
ST=after(ST,'c3_ward','c4_exit',['C','Get out by the fire exit at the east end of the corridor',1653])
ST['c4_fuse'][2]=1655
ST=after(ST,'c4_draw','c4_locker',['H','Open Dr. Ward’s locker in the changing area',1673])
ST=after(ST,'c4_find','c5_last',['A','Examine her one last time',1725])
ST['c5_board'][2]=1728
ST=after(ST,'c5_board','c5_bell',['R','Answer the intake bell',1730])
W['STEPS']=ST
W['EV'].update({
 'book':['The visitors’ book','Dr. Ward has signed in every night this month. He has not signed out once.','Reception'],
 'rigor':['No stiffness, no settling','No rigor in the jaw or limbs and no lividity anywhere. Blood settles once a heart stops. Hers has not.','Preliminary record'],
 'drawer':['Drawer 9','Marked “not in use” since November 1958 and initialled by every examiner since. It is the only drawer with frost on it.','Cold storage'],
 'register':['Four examiners','Voss left in November 1961, Lindqvist in March 1974, Crane in October 1989. Each time she was on the table. My name is typed on the next line.','Staff office'],
 'letter':['Dr. Ward’s letter','He asked for me by name. He knew he would tell me to sign, and he wrote beforehand that I should not listen.','Changing area'],
 'strap':['Strap marks, with a buckle','Deep bands around both wrists, one with the print of a buckle. At the first examination they were faint lines.','The last examination'],
 'out':['She never signed out','The visitors’ book shows R. Alder in at 15:10 on 14 November 1958. The line for leaving is empty.','Reception'],
})
W['DOC'].update({
 'book':['Visitors’ book','VISITORS AND STAFF. SIGN IN. SIGN OUT.\n\n 1 Nov   E. Ward      in 19:52   out\n 2 Nov   E. Ward      in 19:50   out\n 3 Nov   E. Ward      in 19:55   out\n         (the same, every night)\n13 Nov   E. Ward      in 19:49   out\n14 Nov   E. Ward      in 19:47   out\n14 Nov   D. Mercer    in 23:31   out\n14 Nov   T. Bennett   in 23:48   out 23:58\n         delivering: one female, unidentified'],
 'drawers':['Drawer log, cold storage','COLD STORAGE. DRAWER LOG.\n\n 1   empty\n 2   24-109   awaiting release\n 3   empty\n 4   empty\n 5   24-112   coroner’s hold\n 6   empty\n 7   empty\n 8   24-115   awaiting family\n 9   NOT IN USE. DO NOT ASSIGN.   H.V.  Nov 1958\n     checked   A.L. 1961    L.C. 1974    E.W. 1989\n     checked   E.W.  14 Nov, 19:50\n10   empty\n11   24-116   E. Ward\n12   empty\n\nThe alarm sounds if a drawer stands open for ten minutes.'],
 'register':['Staff register','COUNTY MEDICAL EXAMINER. STAFF REGISTER.\n\nDr. H. Voss         appointed 1946\n    Left 4 November 1961. Ill health. No forwarding address.\n\nDr. A. Lindqvist    appointed 1961\n    Left 19 March 1974. Resigned by telephone.\n\nDr. L. Crane        appointed 1974\n    9 October 1989. Missing. Salary stopped 1990.\n\nDr. E. Ward         appointed 1989\n\n\nDr. D. Mercer       appointed 14 November\n    Requested by name, E. Ward. Night shifts only.'],
 'photo74':['Photograph, March 1974','COUNTY GENERAL. PATHOLOGY DEPARTMENT. MARCH 1974.\n\nLeft to right: Dr. A. Lindqvist, M. Oyelaran, J. Abara (porter), S. Whitlock (clerk).\n\nFour names. Five people.\n\nThe woman at the end of the row is not looking at the camera. She is looking at the table behind them. The first two fingers of her right hand are dark.'],
 'letter':['Letter in Dr. Ward’s locker','Daniel,\n\nIf you are reading this, the lights went at 3:33 and I am not where you left me.\n\nI asked for you by name. I read your paper on wounds made in life. You wrote that tissue cannot lie, only the person holding the pen. I have held the pen for thirty-five years.\n\nTonight I will tell you to sign what I signed. I know myself. Do not listen to me then. Listen to me now.\n\nThe desk key is on this ring. The tape is in the top drawer. The first file, 58-003, is behind the 1961 box in the evidence room. Read past page nine. I never could.\n\nThese were Lowell’s shoes. I could not throw them out.\n\nE. W.'],
 'book2':['Visitors’ book, an older page','VISITORS AND STAFF. SIGN IN. SIGN OUT.\n\n14 NOV 1958   R. Alder, records clerk\n              to see Dr. Voss\n              in 15:10      out\n\n              (sixty-six years of empty lines)\n\n14 Nov   D. Mercer    in 23:31   out'],
})
W['EXAM']['final']=dict(title='The last examination',sign='Sign final notes',ctx='Case 24-117. She is on the table again. Photograph each area and record it exactly as you did the first time.',sites={
 'eyes2':['Eyes','face_b','Her eyes are open. At the first examination you photographed them closed.',['Eyelids relaxed after death. Of no significance.','Eyes open, corneas clear and wet. Closed at the first examination. Not explained.','She is watching me.'],1],
 'wrists2':['Wrists','wrists_b','The faint lines are deep bands now. One carries the square print of a buckle.',['Bands around both wrists, the width of a strap, with a buckle print. Faint lines at the first examination. Photographed again.','Restrained and killed in 1958.','Unchanged since the first examination.'],0,'strap'],
 'hands2':['Right hand','hands','The ink on her first two fingers is wet. It comes away on your glove.',['Staining as before.','She has been writing.','Ink on the first and second fingers, now wet, transfers to the glove. Dry at the first examination. Swabbed.'],2],
 'temp2':['Temperature','temp','Fourth reading. The power has been off and the room has fallen to 9 °C.',['Thermometer faulty. Reading discarded.','31.0 °C, five hours after the first reading. Room at 9 °C. Not falling.','She is alive.'],1],
})
PRELIM=[
 dict(title='Length and weight',options=['About average height and build.','167 cm, 58 kg. Measured twice.','Slim, healthy young woman.'],right=2),
 dict(title='Stiffness',options=['Rigor has passed. Dead more than a day.','Rigor not begun. Dead under two hours.','No rigor in the jaw, arms or legs. Joints move freely.'],right=3),
 dict(title='Settling of blood',options=['No lividity on the back or limbs. Skin colour even.','Body was moved after death.','Not checked.'],right=1),
 dict(title='Clothing and property',options=['None. She was robbed.','Plain cotton gown, no label. No jewellery, no property.','Nothing of interest.'],right=2),
]
# things to look at, added with the new details: id, room, low corner, high corner
MORE=[('book','R',[-8.95,1.0,-3.56],[-8.48,1.2,-3.2]),('d6','K',[3.44,.88,-6.3],[4.7,1.6,-5.6]),('klog','K',[2.25,1.25,-1.46],[3.3,1.8,-1.36]),('stain','L',[.3,.9,4.1],[.98,1.28,4.45]),
 ('cabinet','O',[-13.3,.2,1.8],[-13.18,1.36,3.8]),('exit','C',[13.74,.1,-.7],[13.92,2.15,.7]),('lockerW','H',[13.24,.1,-5.74],[13.36,1.9,-5.27]),
 ('clockC','C',[.72,1.97,-1.22],[1.08,2.33,-1.1]),('clockR','R',[-12.68,2.02,-1.48],[-12.32,2.38,-1.34]),('clockO','O',[-13.94,2.07,4.42],[-13.8,2.43,4.78]),
 ('noticeC','C',[-7.53,1.22,-1.22],[-6.27,2.08,-1.12]),('calendar','R',[-13.92,1.52,-5.08],[-13.84,1.98,-4.72]),('elements','L',[-.55,1.47,7.84],[.95,2.43,7.92]),
 ('wetfloor','C',[12.28,0,-.9],[12.62,.62,-.55]),('cooler','R',[-13.8,.1,-1.96],[-13.44,1.48,-1.6]),('diploma','O',[-12.72,1.6,6.84],[-12.08,2.1,6.9]),('photo74','O',[-11.85,1.54,6.84],[-11.35,2.16,6.9]),
 ('whiteboard','A',[-.56,1.2,-1.47],[.96,2.1,-1.38])]
W['hots']+=[dict(id=a,room=b,min=c,max=e) for a,b,c,e in MORE]

# ---------- the bigger game: outside, hiding places, name tags, the epilogue ----------
import math
W['rooms']['Y']=dict(name='Staff car park',x=[14.05,27],z=[-6,6.5],l=[],k=1,warm=0,south=False)
W['doors'].append(dict(id='X',rA='C',rB='Y',x=13.95,z=0,box=[13.9,-.55,14.0,.55],dir=-1,rot=math.pi/2))
ew=[i for i,w in enumerate(W['walls']) if abs(w[0]-13.9)<1e-6 and abs(w[1]+1.2)<1e-6 and abs(w[3]-1.3)<1e-6];assert len(ew)==1
W['walls'][ew[0]]=[13.9,-1.2,14.1,-.55,None]
W['walls']+=[[13.9,.55,14.1,1.3,None],[14.0,-6.2,27.2,-6.0,None],[14.0,6.5,27.2,6.7,None],[27.0,-6.2,27.2,6.7,None]]
CAR=[17.85,1.7,22.55,3.55]   # Bennett's car: x0, z0, x1, z1
YSOL=[CAR,[17.05,-2.75,17.35,-2.45],[14.2,3.6,15.5,5.4],[24.3,-5.9,25.5,-5.0]]   # car, lamp post, skip, bench
ST=after(ST,'c5_rep','c6_out',['C','Leave by the fire exit at the east end of the corridor',1838])
ST=after(ST,'c6_out','c6_yard',['Y','Speak to Officer Bennett',1840])
ST=after(ST,'c6_yard','c6_gate',['Y','Walk out through the gate',1843])
W['STEPS']=ST
W['CH']['c6']=['Epilogue','Morning']
NAMES=[('Clara Whitby',75,'20 Oct','The first. She thought it was the fish.'),('Walter Fenn',77,'23 Oct','Railway signalman, forty years. Never late.'),('Agnes Marlow',81,'26 Oct','Kept the bees at the end of the garden.'),
 ('Thomas Brill',69,'28 Oct','Had the wireless on at six, every evening.'),('Edith Carrow',84,'30 Oct','Taught half this county to read.'),('Samuel Okoro',73,'1 Nov','Ship’s cook. Sang in the kitchen.'),
 ('Lillian Stroud',79,'3 Nov','Wrote to her sister every Friday.'),('Arthur Peake',86,'4 Nov','Carved the birds on the hall shelf.'),('Mabel Dunmore',72,'6 Nov','Kept everybody’s birthday in a book.'),
 ('Josiah Tull',88,'8 Nov','Would not touch the water. Drank the tea.'),('Hester Vane',90,'9 Nov','The oldest. Asked me to stay, and I had filing.')]
# where the eleven tags lie: room, x, y of the surface, z, turn
TAGPOS=[('H',12.2,.477,-3.75,.5),('K',6.5,.337,-2.1,2.1),('O',-13.55,1.357,3.1,.3),('E',-3.4,1.162,3.75,1.2),('L',5.6,.004,3.62,2.6),('G',9.75,1.047,4.6,.9),
 ('A',-1.35,.362,-6.3,1.8),('R',-12.75,.004,-7.05,.4),('C',13.5,.004,1.0,2.4),('O',-11.6,.512,6.1,1.1),('A',-6.75,.924,-8.05,2.9)]
assert len(NAMES)==len(TAGPOS)==11
W['DOC']['roll']=['The eleven, in Ruth Alder’s hand','TALLOW ROAD HOME. THE ELEVEN.\n(a clerk’s small neat hand, on the back of a blank certificate)\n\n'+'\n'.join('%s, %d.  %s 1958\n    %s'%(a,b,c,d) for a,b,c,d in NAMES)+'\n\nEvery certificate says influenza. I typed them myself.\nI can type them again, with the right word on each.\n\nR. A.']
MORE2=[('hideH','H',[13.24,.1,-3.34],[13.36,1.9,-2.86]),('hideG','K',[5.95,.05,-2.43],[7.85,.62,-1.77]),('hideO','O',[-12.0,.05,4.85],[-11.2,.7,5.58]),
 ('mirror','H',[8.85,1.25,-5.93],[10.35,2.05,-5.86]),('window','R',[-9.5,1.15,-7.44],[-8.3,2.05,-7.36]),
 ('car','Y',[19.4,.3,1.45],[21.5,1.6,1.72]),('bennettY','Y',[19.6,.6,-.1],[20.3,2,.6]),('gate','Y',[26.55,0,-1.7],[26.95,2.2,1.7]),('lamp','Y',[17.0,0,-2.8],[17.4,2.2,-2.4]),('wardK','K',[2.55,.6,-5.05],[3.25,2,-4.35])]
MORE2+=[('tag%d'%(i+1),r,[x-.17,y-.03,z-.17],[x+.17,y+.2,z+.17]) for i,(r,x,y,z,t) in enumerate(TAGPOS)]
W['hots']+=[dict(id=a,room=b,min=c,max=e) for a,b,c,e in MORE2]
ENDS=[dict(key='truth.full',title='The Truth',how='Her name, the wound and the manner, with the ledger to prove them.',hint='Name her, name what was done to her, and attach the proof.'),
 dict(key='truth.spoiled',title='The Truth, without the slide',how='The same page, after the specimens spoiled in the dark.',hint='The same report, after the refrigeration was left off for too long.'),
 dict(key='truth.open',title='The Truth, left open',how='You wrote “undetermined” honestly, and attached everything.',hint='Write only what you can prove, and attach everything.'),
 dict(key='official',title='The Official Report',how='You withheld the evidence and signed the form alone.',hint='Sign a report that leaves everything out.'),
 dict(key='final.unproven',title='The Final Examination: unproven',how='The right words, with nothing behind them.',hint='Write the whole truth without the oldest file.'),
 dict(key='final.false',title='The Final Examination: a false finding',how='You signed a cause the evidence did not support.',hint='Sign a cause that the evidence does not support.'),
 dict(key='final.hand',title='The Final Examination: her hand',how='You put down the pen.',hint='There is a second button beside the signature.')]
# ---------- the family ----------
from family_text import *
W['DOC'].update(DOCS)
DUCTS=[('duct1','L',-2.9,2.6,math.pi/2),('duct2','E',-7.0,1.42,0),('duct3','O',-8.1,2.6,-math.pi/2)]   # id, room, x, z, facing
CASE=[-5.55,.922,-8.12];PAD=[-3.44,1.162,3.5]
MORE3=[(i,r,[x-.12,.08,z-.34],[x+.12,.72,z+.34]) if abs(t)>1 else (i,r,[x-.34,.08,z-.12],[x+.34,.72,z+.12]) for i,r,x,z,t in DUCTS]
MORE3+=[('icase','A',[CASE[0]-.26,CASE[1]-.05,CASE[2]-.2],[CASE[0]+.26,CASE[1]+.22,CASE[2]+.2]),('npad','E',[PAD[0]-.18,PAD[1]-.05,PAD[2]-.16],[PAD[0]+.18,PAD[1]+.12,PAD[2]+.16])]
FAMILY=dict(photo=[12.2,.475,-4.14],book=[12.2,.475,-5.02],bag=[12.2,0,-3.08])
MORE3+=[('fphoto','H',[12.06,.46,-4.26],[12.34,.56,-4.02]),('fbook','H',[12.0,.46,-5.24],[12.4,.72,-4.8]),('fbag','H',[11.98,0,-3.3],[12.42,.5,-2.86])]
W['hots']+=[dict(id=a,room=b,min=c,max=e) for a,b,c,e in MORE3]
# ---------- words that Roblox does not allow, not even in passing: self-harm, alcohol, tobacco, drugs ----------
def swap(old,new):
    hits=[d for d in W['DOC'].values() if old in d[1]];assert len(hits)==1 and hits[0][1].count(old)==1,old;hits[0][1]=hits[0][1].replace(old,new)
swap('natural, accident, suicide, homicide, undetermined','natural, accident, homicide, undetermined')
assert W['LABS'][0][0]=='Alcohol and common drugs';W['LABS'][0][0]='Medicines, femoral blood'
# ---------- the cellar, 1958, and what moves from one shift to the next ----------
import more_data as MD
W['rooms'].update(MD.ROOMS);W['doors']+=MD.DOORS
gw=[i for i,w in enumerate(W['walls']) if all(abs(a-b)<1e-6 for a,b in zip(w[:4],MD.GWALL))];assert len(gw)==1,gw
W['walls'][gw[0]]=MD.GWALL2[0]+[None];W['walls']+=[MD.GWALL2[1]+[None]]+[w+[None] for w in MD.WALLS]
W['hots']+=MD.HOTS;_h={h['id']:h for h in W['hots']};W['hots']+=[dict(id=a,room=_h[b]['room'],min=list(_h[b]['min']),max=list(_h[b]['max'])) for a,b in MD.COPY];W['EV'].update(MD.EV);W['DOC'].update(MD.DOC)
a,b=MD.LETTER_ADD;assert W['DOC']['letter'][1].count(a)==1;W['DOC']['letter'][1]=W['DOC']['letter'][1].replace(a,b)
prev='c4_find'
for k,v in MD.STEPS:ST=after(ST,prev,k,v);prev=k
W['STEPS']=ST;W['CH'].update(MD.CH);W['cams'].update(MD.CAMS)
TAGS2,BATT,THROW=MD.movable(W,TAGPOS,[w[:4] for w in W['walls']],W['solids']+YSOL,W['doors'])
def around(s,h=.2):return [s[1]-.17,s[2]-.03,s[3]-.17],[s[1]+.17,s[2]+h,s[3]+.17]
for n,(name,sets) in enumerate([('batt',BATT),('throw',THROW)]):
    for i,alts in enumerate(sets):
        lo,hi=around(alts[0],.24);W['hots'].append(dict(id='%s%d'%(name,i+1),room=alts[0][0],min=lo,max=hi))
MOVES=dict(tags=TAGS2,batt=BATT,throw=THROW,kinds=MD.THROW_KINDS)
assert len(W['hots'])<250 and len({h['id'] for h in W['hots']})==len(W['hots'])
json.dump(dict(tags=TAGPOS,car=CAR,ducts=DUCTS,case=CASE,pad=PAD,family=FAMILY,below=MD.PLACES,moves=MOVES,solids=MD.SOLIDS),open('outside.json','w'))
def lua(v):
    if v is None:return 'nil'
    if isinstance(v,bool):return 'true' if v else 'false'
    if isinstance(v,(int,float)):return repr(round(v,4)) if isinstance(v,float) else str(v)
    if isinstance(v,str):return '"'+v.replace('\\','\\\\').replace('"','\\"').replace('\n','\\n')+'"'
    if isinstance(v,list):return '{'+','.join(lua(x) for x in v)+'}'
    return '{'+','.join('['+lua(k)+']='+lua(x) for k,x in v.items())+'}'
order=lambda d:list(d.keys())
def mod(n,d,c):open('../the-last-examination-roblox/source/'+n+'.luau','w').write('-- '+c+'\nreturn {\n'+''.join('\t'+k+' = '+lua(v)+',\n' for k,v in d.items())+'}\n')
T={k:W[k] for k in('EV','DOC','LABS','TAGS','PATTERN','BOARD','STEPS','CH','PWR','END','EXAM')}
# lists that Luau counts from 1
T['LABS']=[dict(name=a,value=b,tag=c,note=d) for a,b,c,d in W['LABS']]
T['PATTERN']=[dict(text=a,shared=bool(b)) for a,b in W['PATTERN']]
T['BOARD']=[dict(q=a,right=b,yes=c,no=d) for a,b,c,d in W['BOARD']]
T['EXAM']={k:dict(title=v['title'],sign=v['sign'],ctx=v['ctx'],order=order(v['sites']),sites={i:dict(name=s[0],art=s[1],prompt=s[2],options=s[3],right=s[4]+1,ev=s[5] if len(s)>5 else None) for i,s in v['sites'].items()}) for k,v in W['EXAM'].items()}
T['REPORT']=[dict(key=k,title=v[0],options=v[1]) for k,v in W['REPORT'].items()]
T['PLACES']={i:True for v in W['EXAM'].values() for i in v['sites']};T.update(ROLES=ROLES,ROLE_ORDER=ROLE_ORDER,CALLS=CALLS,VOICE=VOICE,INTRO=INTRO,BANTER=BANTER,FINDS=FINDS,THINGS=THINGS,REACT=REACT,WHISPER=WHISPER);T['PRELIM']=PRELIM;T['NAMES']=[dict(name=a,age=b,date=c) for a,b,c,d in NAMES];T['ENDS']=ENDS
T['STEPS']={k:dict(room=v[0],text=v[1],min=v[2]) for k,v in W['STEPS'].items()};T['STEP_ORDER']=order(W['STEPS']);T['PWR_ORDER']=order(W['PWR']);T['CH_ORDER']=MD.CH_ORDER
def fix(o):return {k:fix(v) for k,v in o.items() if v is not None} if isinstance(o,dict) else [fix(x) for x in o] if isinstance(o,list) else o
mod('Text',fix(T),'All the writing: evidence, documents, examination choices, endings.')
doors={d['id']:{k:d[k] for k in('id','rA','rB','x','z','box','dir','rot','kind') if k in d} for d in W['doors']}
# small things on the floor that details.luau adds
EXTRA=[[12.98,-1.1,13.4,-.75],[-13.8,-1.96,-13.44,-1.6],[-7.86,-2.03,-7.5,-1.67],[-7.08,-5.03,-6.72,-4.67],[-3.6,4.85,-3.1,5.35],[10.57,-5.86,10.93,-5.5],[13.25,-2.2,13.75,-1.7],[-13.25,5.15,-12.95,5.45],[-8.58,6.32,-8.22,6.68],[-3.7,5.9,-3.15,6.4],[5.42,6.42,5.78,6.78],[13.4,5.6,13.8,6.3]]
rooms={k:{a:b for a,b in v.items() if b is not None} for k,v in W['rooms'].items()}
for h in W['hots']:
    if h['id']=='bennett':h['min']=[-10.7,.6,-5.85];h['max']=[-9.95,2,-5.15]
mod('Layout',dict(SCALE=3,ROOMS=rooms,ROOM_ORDER=order(W['rooms']),DOORS=doors,WALLS=[w[:4] for w in W['walls']],SOLIDS=W['solids']+EXTRA+YSOL+MD.SOLIDS+[MD.CAR2],CAR=len(W['solids']+EXTRA)+1,MOVES=MOVES,LOW=MD.LOW,PAST=MD.PAST,GURNEY=W['gurBox']+1,HOTS={h['id']:h for h in W['hots']},CAMS={k:dict(name=v[0],pos=v[1],at=v[2]) for k,v in W['cams'].items()},HAND=W['handPos']),'Floor plan, colliders and things you can use, in metres. SCALE is studs per metre.')
for n in 'face face_b hands wrists wrists_b scar feet temp ribs lungs heart weights slide'.split():
    if not os.path.exists('art_'+n+'.png'):continue # already in source; node extract.js makes new ones
    i=Image.open('art_'+n+'.png').convert('RGB').resize((256,176),Image.LANCZOS).quantize(128,dither=Image.Dither.FLOYDSTEINBERG if n!='weights' else 0);p=i.getpalette()[:384];p+=[0]*(384-len(p))
    b=base64.b64encode(bytes(p)+i.tobytes()).decode();assert len(b)<199000;open('../the-last-examination-roblox/source/img_'+n+'.luau','w').write('-- 256 x 176 picture: 128 colours, then one byte per pixel, base64\nreturn "'+b+'"\n')
def sheet(k,st,n):
    P=np.array(W[k]);nx=130//st[0]+1;nz=72//st[1]+1;t=[]
    for j in range(nz-1):
        for i in range(nx-1):a=j*nx+i;t+=[[a,a+nx,a+1],[a+1,a+nx,a+nx+1]]
    a,b=fs.simplify(P.astype('f4'),np.array(t,'i4'),target_count=n,agg=3);return [[round(float(x),4) for x in a[q].ravel()]+[.66,.69,.69] for q in b]
json.dump(sheet('body',(5,4),420),open('low_Body.json','w'));json.dump(sheet('flat',(13,8),110),open('low_Flat.json','w'))
print({k:len(json.load(open('low_'+k+'.json'))) for k in('Body','Flat','Hand')})
