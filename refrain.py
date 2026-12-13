"""Export refrain F as five 20 ms TIA phases per 100 ms tick."""
from pathlib import Path

def pack(hz, volume):
    return (volume << 5) | min(31, round(5200/hz)-1) if volume else 0

# Onsets in centiseconds. Keep the two phrases distinct, resolve noisy
# consonants to rests, and anchor the long vowels to the underlying pitches.
score = [
 (0,370),(14,466),(24,370),(49,0),(54,277),(71,0),(79,277),(92,311),
 (104,349),(116,0),(129,311),(136,277),(143,0),(151,233),(168,0),
 (182,233),(226,277),(238,233),(249,185),(272,0),(277,208),(302,0),
 (368,349),(385,370),(396,277),(408,0),(419,247),(454,0),(461,277),
 (475,311),(487,277),(496,0),(507,208),(540,0),(549,208),(598,277),
 (621,247),(635,0),(644,247),(652,233),(660,247),(668,233),(684,0),
 (690,233),(702,208),(715,0),(735,370),(750,0),(760,370),(786,0),
 (790,277),(819,0),(834,311),(841,277),(861,0),(870,311),(884,233),
 (902,0),(925,233),(968,277),(982,208),(992,185),(1017,0),(1029,208),
 (1051,0),(1104,349),(1120,311),(1131,0),(1140,247),(1151,0),
 (1160,247),(1175,0),(1180,247),(1199,0),(1204,349),(1217,0),
 (1224,311),(1234,0),(1240,311),(1248,277),(1256,0),(1268,208),
 (1335,277),(1348,233),(1360,0),(1380,208),(1390,185)]
def sung(i):
    start,hz = next(pair for pair in reversed(score) if pair[0]<=2*i)
    return pack(hz, 6 if 2*i-start<5 else 4) if hz else 0

with Path("build/refrain.inc").open("w") as out:
    for phase in range(5):
        print(f"Vocal{phase}",file=out)
        for block in range(0,700,70):
            print("    byte "+",".join(str(sung(i+phase)) for i in range(block,block+70,5)),file=out)
