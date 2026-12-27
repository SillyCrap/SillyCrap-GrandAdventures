#!/usr/bin/env python3
"""Record fixed child responses; never process actual player speech via TTS."""
import json,re,sys
from pathlib import Path
import record
HERE=Path(__file__).resolve().parent
GAME=HERE.parent.parent
SOURCE=GAME/"scripts/story/child_conversation_lines.gd"
OUT=GAME/"assets/voices/child_chat"
BOOK=OUT/"recorded.json"
def main():
 cfg=json.loads((HERE/"voices.json").read_text())
 profiles=json.loads((HERE/"child_chat_voices.json").read_text())
 original=json.loads((HERE/"opening_voices.json").read_text())
 assert profiles["daughter"]==original["daughter"],"Owner-approved Bella must remain unchanged"
 assert profiles["son"]["voice"]!=cfg["narrator"]["voice"],"Son cannot use father's voice"
 table=SOURCE.read_text().split("const LINES := {",1)[1].split("\n}",1)[0]
 rows={}
 for line in table.splitlines():
  if not line.strip():continue
  m=re.fullmatch(r'\s*"(\w+)":\s*(".*")\s*,?',line)
  assert m,line
  rows[m.group(1)]=json.loads(m.group(2))
 book=json.loads(BOOK.read_text()) if BOOK.exists() else {}
 count=0
 record.OUT,record.BOOK=OUT,BOOK
 for role,profile in profiles.items():
  v={**cfg,"narrator":profile}
  batch={role+"_"+k:t for k,t in rows.items() if book.get(role+"_"+k)!=record.mark(t,v) or not (OUT/(role+"_"+k+".ogg")).exists()}
  count+=len(batch)
  if batch and "--check" not in sys.argv:record.record(batch,v)
 print(len(rows)*2,"child response lines,",count,"pending")
 return 1 if count and "--check" in sys.argv else 0
if __name__=="__main__":sys.exit(main())
