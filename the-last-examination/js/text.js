'use strict';
// All fixed writing: evidence, documents, examination choices, report options.
const EV={
 seal:['Seal numbers do not match','The form says seal 0440912. The bag was closed with 0440921.','Intake'],
 time:['Sealed before she was found','Bag sealed 21:10. Body recovered 21:40.','Intake'],
 temp:['31.0 °C, and holding','Three readings over forty minutes, all identical. A body should drift toward the temperature of the room.','External examination'],
 scar:['A healed Y-shaped scar','It follows the line of an autopsy incision. It is pale, flat and years old.','External examination'],
 wrist:['Marks around both wrists','Faint, even bands with no bruise or abrasion. The width of a strap.','External examination'],
 ribs:['Rib cartilage cut, then healed','Every cartilage was divided where a pathologist would divide it. New bone has bridged the cuts.','Radiograph'],
 weights:['Organ weights','Heart 274 g, liver 1412 g, brain 1318 g.','Imaging and scale'],
 margin:['Vital reaction at the scar edge','Inflammatory cells crowd the old wound edge. Tissue only does that while blood is moving. She was alive when this cut was made.','Microscope'],
 hair:['Arsenic in the older hair','Raised in the section 4 to 9 cm from the root, absent in recent growth. It shows exposure months before, not a cause of death.','Laboratory'],
 custody:['An entry in my handwriting','The specimen log already had a line for 03:33 in my hand. It was not yet two.','Specimen log'],
 c61:['Case 61-014','Unidentified woman, 31.0 °C, healed Y-shaped scar. Certified as influenza. The night porter was dead by morning.','Evidence room'],
 c74:['Case 74-031','The same woman. Certified as drowning, with dry lungs. The assistant vanished during the shift.','Evidence room'],
 c89:['Case 89-007','The same woman. Certified undetermined, no further inquiry. Signed E. Ward. The examiner was never seen again.','Evidence room'],
 cctv:['The empty gurney','The intake recording shows Officer Bennett bringing in a flat sheet.','Security desk'],
 photo:['The photographs changed','Her eyes are open in a picture I took with them closed. In another there is a strap around her wrist.','Casebook'],
 tag:['The tag from drawer 9','“R. ALDER. 14 NOV 1958.” The string is old. The knot is wet.','Cold storage'],
 statement:['Dr. Ward’s 1989 statement','He signed a false finding because he was afraid, and Dr. Crane was gone by morning.','Staff office'],
 ledger:['The 1958 ledger','Ruth Alder’s record of eleven poisoned residents, and Dr. Voss’s account of examining her while she still bled.','Evidence room']};

const DOC={
 notice:['Night shift notice','NIGHT SHIFT, READ BEFORE 20:00\n\nIntake is by the reception shutter. Nobody signs for a body alone.\nThe generator was serviced in August. Spare main fuses are in the first-aid cabinet in the changing area, because somebody keeps moving them.\n\nEvidence room is card access. Dr. Ward holds the card.\n\nThe office telephone is an internal line only. If it rings, it is one of us.'],
 handbook:['Certifying a death: a short guide','CAUSE is the injury or disease that started the chain. A stab wound. Pneumonia. A poison.\n\nMECHANISM is what the body did because of it. Haemorrhage. An arrhythmia. It is never enough by itself.\n\nMANNER is the circumstance: natural, accident, suicide, homicide, undetermined.\n\nA finding made in life looks different from one made after death. Living tissue reacts to a cut. Dead tissue does not.\n\nIf the evidence is not there, write “undetermined”. It is an honest answer. It is only dishonest when you do know.'],
 mug:['Note under a mug','Elias,\nyou asked for every night shift in November again. HR would like a reason. I said you were dedicated.\nM.'],
 clipping:['Newspaper cutting, 1958','ELEVEN DEAD AT TALLOW ROAD HOME\n\nCounty blames winter influenza. Medical examiner Dr. Harlan Voss has signed the certificates and says no inquiry is needed.\n\nThe county, which owns the Home and its wells, thanked Dr. Voss for his prompt work.'],
 c61:['Case 61-014','RECEIVED  2 November 1961, Tallow Road\nFemale, twenties, 167 cm. Unidentified.\nHealed Y-shaped scar, chest. No injury.\nCore temp 31.0 °C. Repeated twice, 31.0 °C.\nHeart 274 g. Liver 1412 g. Brain 1318 g.\n\nCAUSE: influenza. MANNER: natural.\nSigned, Dr. H. Voss\n\nADDED 3 NOV: Night porter T. Pell found dead beside the table, 05:10. No injury, no cause. Drawer 9 found open and empty.'],
 c74:['Case 74-031','RECEIVED  18 March 1974, county reservoir\nFemale, twenties, 167 cm. Unidentified.\nHealed Y-shaped scar, chest. Lungs dry.\nCore temp 31.0 °C at every reading.\nHeart 274 g. Liver 1412 g. Brain 1318 g.\n\nCAUSE: drowning. MANNER: accident.\nSigned, Dr. A. Lindqvist\n\nADDED: Assistant M. Oyelaran did not finish the shift. Not traced. This note was in her coat:\n\n“It does not come to the light. It comes to sound. I stood still and it went past me.”'],
 c89:['Case 89-007','RECEIVED  9 October 1989, Tallow Road farmhouse\nFemale, twenties, 167 cm. Unidentified.\nHealed Y-shaped scar, chest.\nCore temp 31.0 °C at every reading.\nHeart 274 g. Liver 1412 g. Brain 1318 g.\n\nCAUSE: undetermined. No further inquiry.\nSigned for Dr. L. Crane by his assistant, E. Ward\n\nADDED: Dr. Crane last seen 03:33. Not traced.'],
 statement:['Tape, October 1989','My name is Elias Ward. I was the assistant.\n\nDr. Crane wanted to write down what we had seen. The scar, the weights, all of it. I said they would take our licences. He went to wash his hands and I signed the form for him. “Undetermined, no further inquiry.” I did know better. That is what made it a lie.\n\nAt 3:33 the lights went. When they came back there was one pair of shoes by the table.\n\nEvery file closes with something false, and somebody in the building pays for it. There is an earlier one. 58-003. I hid it behind the 1961 box. I have never read past page nine.\n\nIf she comes back while I am working here, I will be on shift. I owe Lowell that.'],
 ledger:['Ledger, case 58-003','RUTH ALDER, RECORDS CLERK. PRIVATE.\n\nEleven dead at the Tallow Road Home. Eleven certificates, all influenza. I sent well water to a chemist in the city. Arsenic. I drank it too when I visited.\nDr. Voss knew in September. The county pays his salary and owns the well.\nI told him I am taking this to the state on Monday.\n\n(The writing changes.)\n\n14 NOV 1958. R.A. shut in cold room by me, afternoon. Found on floor at night, 31 degrees. I could feel no pulse. I needed a certificate before anyone asked.\nStraps applied to steady the table.\nExamination begun 03:33.\nThe subject bled.\nI understood what that meant. I did not stop.\nSigned out as: unidentified. Influenza.\n\nH. Voss']};

// [tab, art, prompt, [options], right, evidence]
const EXAM={external:{title:'External examination',sign:'Sign external notes',ctx:'Case 24-117. Photograph each area, then choose the wording for the record. You can change any entry until you sign.',sites:{
 face:['Face','face','The torch shows a wet, clear cornea. Recovered hours ago, by the form.',['Corneas clear, no clouding. Unexpected for the stated interval.','Eyes normal. Recently deceased, within the hour.','Subject appears to be asleep.'],0],
 hands:['Hands','hands','Nails short and even. Ink sits in the creases of the first two fingers.',['No defensive injuries, so no struggle took place.','No injury seen. Dark staining, first and second fingers. Sampled.','Subject worked as a clerk.'],1],
 wrists:['Wrists','wrists','Two faint lines run around the wrist, parallel, about four centimetres apart.',['Restrained before death.','Nothing to record.','Faint parallel marks around both wrists. No bruise or abrasion. Origin undetermined.'],2,'wrist'],
 scar:['Upper chest','scar','Pale lines run from each shoulder and meet at the breastbone, then continue under the sheet.',['Healed, Y-shaped linear scar. Pattern resembles an autopsy incision. Appears old.','Scar from open-heart surgery.','Fresh post-mortem incision.'],0,'scar'],
 feet:['Feet','feet','She was found in a field cellar. The soles are clean and uncallused.',['Body was washed by another person.','Soles clean, skin intact. No soil. Inconsistent with the recovery site.','No findings.'],1],
 temp:['Temperature','temp','Third reading in forty minutes. The room is at 16 °C.',['31.0 °C. Death occurred about four hours ago.','Thermometer faulty. Reading discarded.','31.0 °C on three readings, not falling. Instrument to be checked. Time of death not estimated.'],2,'temp']}},
 internal:{title:'Imaging and internal findings',sign:'Sign internal notes',ctx:'Dr. Ward has done the scan and weighed the organs. You compare what the films show with the external notes.',sites:{
 ribs:['Ribs','ribs','A dark line crosses each rib cartilage. Bright new bone has grown around it.',['Multiple rib fractures from a fall.','Cartilages divided in a regular line, with healing around each cut.','Normal chest wall.'],1,'ribs'],
 lungs:['Lungs','lungs','Both lung fields are dark and even to the edges.',['Fields clear. No fluid or consolidation seen on this film.','Drowning excluded, infection excluded, poisoning excluded.','Early pneumonia.'],0],
 heart:['Heart','heart','Normal size. The coronary vessels fill to their ends.',['Death was not cardiac.','Structurally normal on imaging. A rhythm disturbance cannot be excluded.','Enlarged heart.'],1],
 weights:['Weights','weights','You copy the figures from the board. Within normal range, every one.',['Weights within normal range. Recorded for comparison.','Weights prove good health.','Not relevant. Omitted.'],0,'weights']}}};

const LABS=[['Alcohol and common drugs','None detected.','c','Consistent with everything else. A blank screen rules out only what was screened for.'],
 ['Potassium, femoral blood','4.1 mmol/L. A living adult runs 3.5 to 5.0. It climbs steeply within hours of death.','x','A contradiction. That is the blood of someone alive.'],
 ['Arsenic, hair by segment','Raised 4 to 9 cm from the root. None in recent growth.','l','A limitation. It shows past exposure. It does not say what killed her.'],
 ['DNA database','Full profile obtained. No match.','l','A limitation. No match means nobody like her is on file, nothing more.'],
 ['Collection date, read from label','14 NOV 1958. You wrote these labels tonight.','x','A contradiction. Your label, your pen, somebody else’s date.']];
const TAGS={c:'Consistent',l:'Limitation',x:'Contradiction'};

const PATTERN=[['Healed Y-shaped scar',1],['Certified by the same examiner',0],['31.0 °C at every reading',1],['Organ weights identical to the gram',1],['Received in November',0],['Someone on shift dead or missing by morning',1],['Recovered from water',0]];

const BOARD=[['The medical question: what shows she was alive when she was cut?',['margin','ledger'],'Living tissue reacts. Hers did. The wound that made that scar was made in life.','That is strange, but it does not show she was alive under the knife.'],
 ['The historical question: what ties the closed files to one woman?',['weights','c61','c74','c89'],'Three files, three causes, one set of organs to the gram. It is the same woman, and every certificate is different.','That happened tonight. You need something that reaches back through the files.'],
 ['The last question: why does she keep coming back?',['ledger','statement'],'Every file about her closes with a lie, and somebody nearby is taken with it. She is waiting for one that does not.','That tells you something is wrong here. It does not tell you why.']];

const REPORT={id:['Identity',['Unidentified female','Ruth Alder, records clerk','Jane Doe, name withheld at family request']],
 cause:['Cause of death',['Undetermined','Influenza','Arsenic poisoning','Incised wounds of the torso, inflicted in life']],
 mech:['Mechanism of death',['Not established','Respiratory failure','Cardiac arrhythmia','Haemorrhage']],
 manner:['Manner of death',['Undetermined','Natural','Accident','Homicide']],
 attach:['Unexplained evidence and archived cases',['Withhold. Submit the form alone','Attach everything']]};
