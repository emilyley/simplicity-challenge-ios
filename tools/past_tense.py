"""Story-card "done" line until the team writes one (sheet col Y): the task title in past
tense, first person ("Edit your jeans" -> "Edited my jeans"). Emily, Dec 9: the shared card
is always past tense, never the to-do wording."""
import re
IRREG={"make":"made","take":"took","go":"went","write":"wrote","do":"did","teach":"taught","sweep":"swept","bring":"brought","put":"put","set":"set","reset":"reset","have":"had","choose":"chose","get":"got","break":"broke","rethink":"rethought","leave":"left","shred":"shredded","give":"gave","sit":"sat","read":"read","lay":"laid","wake":"woke","build":"built","light":"lit","say":"said","drink":"drank","quiet":"quieted","opt":"opted","plan":"planned","swap":"swapped","prep":"prepped","drop":"dropped","stop":"stopped","shop":"shopped","flip":"flipped","plant":"planted","text":"texted","film":"filmed","list":"listed","label":"labeled","visit":"visited","edit":"edited","un-junk":"un-junked","pare":"pared","try":"tried","simplify":"simplified","spruce":"spruced","tidy":"tidied","empty":"emptied","declutter":"decluttered","unsubscribe":"unsubscribed","back":"backed","post":"posted","test":"tested","count":"counted","ask":"asked","block":"blocked","fill":"filled","pull":"pulled","call":"called","look":"looked","thank":"thanked","pack":"packed","walk":"walked","check":"checked","clean":"cleaned","clear":"cleared","stock":"stocked","wash":"washed","gather":"gathered","purge":"purged","review":"reviewed","start":"started","wipe":"wiped","pick":"picked","tackle":"tackled","attack":"attacked","rest":"rested","turn":"turned","add":"added","sharpen":"sharpened","address":"addressed","polish":"polished","finish":"finished","open":"opened","group":"grouped","watch":"watched","play":"played","toss":"tossed","save":"saved","celebrate":"celebrated","measure":"measured","interview":"interviewed","invite":"invited","dedicate":"dedicated","protect":"protected","un-decorate":"un-decorated","decorate":"decorated","donate":"donated","organize":"organized","create":"created","schedule":"scheduled","restock":"restocked","dust":"dusted","download":"downloaded","share":"shared","update":"updated","delete":"deleted","charge":"charged","cleanse":"cleansed","recycle":"recycled","replace":"replaced","rotate":"rotated","fold":"folded","fix":"fixed","toss":"tossed"}
SWAP=[(r"\byou're\b","I'm"),(r"\byou\b(?=\s+(?:love|don't|care|can|need|use|want)\b)","I"),(r"\byou\b(?=[.!]?$)","me"),(r"\byourself\b","myself"),(r"\byours\b","mine"),(r"\byour\b","my"),(r"\bYour\b","My")]
OVERRIDE={"Break down and recycle your shipping boxes.":"Broke down and recycled my shipping boxes.","Routines":"Set up my routines","Windows, lights and surfaces":"Cleaned windows, lights and surfaces"}
def past(title):
    t=title.strip()
    if t in OVERRIDE: return OVERRIDE[t]
    m=re.match(r"([A-Za-z\-]+)(.*)",t,re.S)
    if not m: return None
    w,rest=m.group(1),m.group(2)
    p=IRREG.get(w.lower())
    if not p: return None
    # "Sharpen or replace", "Wash and fold": the second verb too.
    m2=re.match(r"(\s+(?:or|and|&)\s+)([A-Za-z\-]+)(.*)",rest,re.S)
    if m2 and IRREG.get(m2.group(2).lower()):
        rest=m2.group(1)+IRREG[m2.group(2).lower()]+m2.group(3)
    out=p[0].upper()+p[1:]+rest
    for a,b in SWAP: out=re.sub(a,b,out)
    return out
