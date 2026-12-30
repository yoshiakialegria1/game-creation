# the Mercers: who they are, what they can do, and how each of them says things. Read by data.py
ROLES=dict(
 father=dict(name='Daniel',full='Daniel Mercer',label='Father',age=46,job='Pathologist',body='Daniel',color=[122,176,196],eye=1.66,walk=1,run=1,ear=1,drain=.6,pull=1.0,
  power='Strong',ability='Bang on the wall',short='Bang',cool=35,
  does=['Strong: the first time he is caught he tears himself free.','Frees the others twice as fast, and his torch lasts longer.','Q: bangs on the wall. She comes to the noise, and leaves everybody else alone.']),
 daughter=dict(name='Nell',full='Nell Mercer',label='Daughter',age=19,job='Medical student',body='Nell',color=[222,176,84],eye=1.54,walk=1,run=1,ear=.62,drain=1,pull=2.2,
  power='Sharp ears',ability='Listen',short='Listen',cool=26,
  does=['Light on her feet: she can only be heard from close by.','Q: holds her breath and listens. For seven seconds she knows where everything is, even through walls.']),
 son=dict(name='Theo',full='Theo Mercer',label='Son',age=16,job='School runner',body='Theo',color=[142,198,128],eye=1.57,walk=1.14,run=1.26,ear=1,drain=1,pull=2.2,
  power='Fast runner',ability='Sprint',short='Sprint',cool=16,
  does=['Fast runner: a quarter faster than the others, all the time.','Small enough to crawl through the air duct.','Q: sprints for four seconds. Nothing in the building can keep up.']),
)
ROLE_ORDER=['father','daughter','son']
CALLS=['Come here.','She is close. Do not move.','Hide.','I found something.','Follow me.','I need help.']
# the same moment, said by somebody else. Keys are the words in Story.luau
N={
 'Just the book, Doctor, and I am gone.':'Just the book, miss, and I am gone.',
 'You the new one? Mercer? I have a female, twenties, no name. Sorry about the hour.':'You are young for a Mercer. The daughter? Then you can sign as well as anybody. I have a female, twenties, no name. Sorry about the hour.',
 'That was a joke, Doctor.':'That was a joke, miss.',
 'Mercer. Two discrepancies before midnight. You read the form, at least.':'A Mercer. Not the one I asked for, but it is the name she asks for. Two discrepancies before midnight. You read the form, at least.',
 'That is my voice.':'That is Dad’s voice.',
 '“You are the examiner of record,” says your voice. The line goes dead.':'“You are the examiner of record,” says your father’s voice. The line goes dead.',
 '“It was my own voice, reading notes I have not written yet.”':'“It was Dad’s voice, reading notes he has not written yet.”',
 'Someone cut every rib, the way we do. Then it healed.':'Someone cut every rib, the way they do it here. Then it healed.',
 'And somebody has typed my name under his. “Requested by name.”':'And somebody has typed Dad’s name under his. “Requested by name.”',
 'Write the same thing, Daniel. Close it and go home. It will take someone, but it will not be you.':'Write the same thing, Nell. Close it and go home. It will take someone, but it will not be a Mercer.',
 'No. I thought not. That is why I put you on this shift, God forgive me.':'No. Nor would your father. That is why I asked for him, God forgive me.',
 'Doctor. You look as if you have been up all night.':'Miss Mercer. You look as if you have been up all night.',
 'Go home, Doctor. I will wait for the ambulance.':'Go home, miss. I will wait for the ambulance.',
 'Grey, unshaven, and smiling a little. I did not know I was.':'White as the sheets, and smiling a little. I did not know I was.',
 'Table 2 was out of use this evening. Now it says 24-118, and the initials beside it are mine.':'Table 2 was out of use this evening. Now it says 24-118, and the initials beside it are Dad’s.',
 'He knew what he would say to me tonight. He wrote this first.':'It is written to Dad. He knew what he would say tonight, and he wrote this first.',
 'A ring of keys. And an envelope with my name on it.':'A ring of keys. And an envelope with Dad’s name on it.',
 'Tired already, and it is not yet midnight.':'Dad’s spare gown comes down to my shoes. It is not yet midnight.',
 'Alarmed, and it is four degrees outside. I have a shift to finish.':'Alarmed, and the river is over the road. There is a shift to finish.',
}
T_={
 'Just the book, Doctor, and I am gone.':'Just the book, son, and I am gone.',
 'You the new one? Mercer? I have a female, twenties, no name. Sorry about the hour.':'They have a schoolboy on the night shift now? Mercer, is it? Well, you can hold a pen. I have a female, twenties, no name. Sorry about the hour.',
 'That was a joke, Doctor.':'That was a joke, son.',
 'Mercer. Two discrepancies before midnight. You read the form, at least.':'How old are you? No, do not tell me. You are a Mercer, and the form only asks for a name. Two discrepancies before midnight. You read it, at least.',
 'No rigor in any joint. No lividity. The form says she was recovered at 21:40.':'She is not stiff at all. And there is no colour where the blood should settle. Nell made me learn that one. The form says she was recovered at 21:40.',
 'That is my voice.':'That is Dad. That is Dad’s voice.',
 '“You are the examiner of record,” says your voice. The line goes dead.':'“You are the examiner of record,” says your father’s voice. The line goes dead.',
 '“It was my own voice, reading notes I have not written yet.”':'“It was my dad’s voice, reading notes he has not written yet.”',
 'Blue for the nuclei, pink for everything else. Four minutes to dry.':'Blue first, then pink. Nell drew it for me on a napkin once. Four minutes to dry.',
 'White cells, packed along the cut. That only happens while the heart is beating.':'White cells, all along the cut. It says on the chart that only happens while the heart is beating.',
 'Someone cut every rib, the way we do. Then it healed.':'Someone cut through every rib. And then it healed.',
 'And somebody has typed my name under his. “Requested by name.”':'And that is Dad’s name, typed under his. “Requested by name.”',
 'Write the same thing, Daniel. Close it and go home. It will take someone, but it will not be you.':'Write the same thing, Theo. Close it and go home. It will take someone, but it will not be a Mercer.',
 'No. I thought not. That is why I put you on this shift, God forgive me.':'No. Nor would your father. That is why I asked for him, God forgive me.',
 'Doctor. You look as if you have been up all night.':'Son. You look as if you have been up all night.',
 'Go home, Doctor. I will wait for the ambulance.':'Go home, son. I will wait for the ambulance.',
 'Grey, unshaven, and smiling a little. I did not know I was.':'I look about forty. And I am smiling a little. I did not know I was.',
 'Table 2 was out of use this evening. Now it says 24-118, and the initials beside it are mine.':'Table 2 was out of use this evening. Now it says 24-118, and the initials beside it are Dad’s.',
 'He knew what he would say to me tonight. He wrote this first.':'This is to Dad. He knew what he would say tonight, and he wrote this first.',
 'A ring of keys. And an envelope with my name on it.':'A ring of keys. And an envelope with Dad’s name on it.',
 'Tired already, and it is not yet midnight.':'The gown is too long and the gloves are too big. It is not yet midnight.',
 'The sign has faded on one side. The puddle is fresh. The mop is dry.':'The puddle is fresh and the mop is dry. I am not running on that. Not yet.',
 'Alarmed, and it is four degrees outside. I have a shift to finish.':'Alarmed, and the river is over the road. There is a shift to finish.',
 'Bennett!':'Hey! Officer Bennett!',
}
# when more than one of the family is in the building
G_={
 'Nobody signs for a body alone. There is nobody else to sign.':'We are all in here. So who is ringing?',
 'That is the internal line. There are only two of us in the building.':'That is the internal line. There is nobody left in the building to ring it.',
}
VOICE=dict(daughter=N,son=T_,group=G_)
INTRO=dict(
 daughter=['The river is over the road, and Dad is on the wrong side of it.','I have signed his name in the book. One night. I only have to do what is on the list.'],
 son=['The river took the road out behind me. Dad is on the wrong side of it.','He said: sign my name, do what Dr. Ward tells you, and touch nothing. So that is the plan.'])
# said between them as each chapter begins. Only those who are there speak
BANTER=dict(
 c1=[['father','The river is over the road, so nobody is driving home before morning. Gowns on, and touch nothing I have not pointed at.'],['daughter','I have done two years of anatomy. I can hold a pen.'],['son','I have done no years of anything. I will hold the torch.']],
 c1x=[['daughter','Dad is on the wrong side of the river. We sign his name, we do what is on his list, and we go home.'],['son','That is not a plan, Nell. That is forgery.']],
 c2=[['son','It was ringing before I got anywhere near it.'],['daughter','It was a recording. It has to have been a recording.'],['father','Nobody answers that telephone again without me.']],
 c3=[['daughter','Somebody keeps opening that drawer.'],['son','I counted the doors in the corridor. One of them has moved.'],['father','Stay where I can see you, the pair of you.']],
 c4=[['father','Walk, do not run. If you hear her, stand still.'],['daughter','The file says she comes to sound. So, quietly.'],['son','And if she gets hold of somebody, we pull. Nobody gets left.']],
 c4b=[['son','Nobody said that there was a cellar.'],['daughter','Nobody ever says. That is how you know that there is one.'],['father','Mind the last step. And keep your voices down.']],
 c5=[['father','All here? Say something. Good.'],['daughter','The lights are steady. I do not like that they are steady.'],['son','I am never coming to work with you again.']],
 c6=[['daughter','I want a bath, and then I want to change my course.'],['son','I want breakfast. Then I want to never talk about this. Then I want to tell everybody.'],['father','Look at it. Morning.']],
)
DOCS=dict(
 crane=['Note under a false bottom','L. CRANE. 8 OCTOBER 1989.\n\nIf you have found this, then somebody once showed you the trick with the tray, and you are one of mine.\n\nI have timed her. She walks at 03:33, and she stops when somebody writes down what she tells them. Voss wrote influenza. Lindqvist wrote drowning. She let neither of them keep what they took.\n\nShe does not want the examiner. I was wrong about that, and I have been wrong for fifteen years.\n\nShe wants the page.\n\nGive her the page.'],
 pressed=['Pencil rubbing from a blank notepad','(white letters, where the pencil did not catch)\n\n14 NOVEMBER 1958\nTo the trustees, Tallow Road Home\n\n... the clerk, Miss Alder, has made a list of her own and will not be talked out of it ...\n\n... the wells must not be mentioned ...\n\n... I can sign for twelve as easily as for eleven. I shall want the straps ...\n\nH. Voss\n\n(under it, small and neat, in another hand)\n\nHe presses hard when he lies.'],
 ductpage=['Page folded small, from the air duct','I am writing this small.\n\nI can hear them in the next room. He has asked for the big table. I have put the ledger behind the boxes, where Mr. Pell will see it, if he looks.\n\nA grown man cannot get in here. I barely can.\n\nIf you are small enough to be reading this then you are somebody’s child, and I am sorry about the dark.\n\nGo towards the light. There is always a lamp on in the office.\n\nRuth Alder\n14 November 1958'],
)
FINDS=dict(father='crane',daughter='pressed',son='ductpage')

# what came in from the car, and what each of them thinks of it
THINGS=dict(
 fphoto=dict(label='Look at the photograph',
  father='The three of us at the county finals. Theo has the medal, and Nell is pretending not to be proud. It lives behind the sun visor. I do not know why I brought it in.',
  daughter='Dad keeps this behind the sun visor: the three of us at the county finals. I am pretending not to be proud. I am not very good at it.',
  son='That is the county finals. I am holding the medal as if it might go off. Dad keeps this in the car? He never said.'),
 fbook=dict(label='Look at the textbook',
  father='Nell’s anatomy textbook. She has written in the margins in three colours. Half of it is corrections, and she is right.',
  daughter='My anatomy textbook, and tea that went cold at the bridge. Chapter nine is the hand. I thought I knew the hand.',
  son='Nell’s textbook. It weighs more than I do. She has drawn a small skeleton waving on the first page.'),
 fbag=dict(label='Look at the school bag',
  father='Theo’s school bag. Spikes, a wet towel, and the homework he told me was finished.',
  daughter='Theo’s bag. It smells like the inside of a trainer. He ties his spikes to the strap now, so that he cannot lose them again.',
  son='My bag. Spikes, a wet towel, and the homework I told Dad was finished.'))
# said out loud when she takes hold of one of them, and by the one who pulls them free
REACT=dict(
 held=dict(father='She has me. Do not come one at a time.',daughter='She has my wrist! Somebody!',son='Get her off me! Get her off!'),
 freed=dict(father='I have you. Up. Walk.',daughter='Got you. Breathe. We are going.',son='Come on, come on. I have got you.'))
WHISPER=['Somebody close behind you says your name. Nobody is there.','“Mercer.” Very close, and very quiet.','Somebody is humming, two rooms away. It stops when you listen.']
