extends RefCounted
const Preview = preload("res://scripts/game_preview.gd")
## Per-recording creative direction. Every cue is assigned a deliberate
## sequence of terrain/lighting gestures. These are authored interpretations
## on the existing arrangement candidates, not verified transcriptions.
## [pitch radians, bank radians, light, scenery spread, scenery elevation]
const NOTES := {
	"q": [0.0,0.0,0.18,0.85,0.0], # quiet runway
	"p": [0.045,0.025,0.38,0.90,6.0], # piano pickup
	"a": [0.13,-0.075,0.63,1.10,18.0], # ascent
	"b": [0.08,0.13,0.72,1.02,8.0], # right sweep
	"c": [-0.035,-0.13,0.61,1.04,8.0], # left response
	"d": [-0.16,0.045,0.91,1.24,4.0], # dive / launch
	"e": [0.02,0.0,0.95,1.32,24.0], # expansive refrain
	"f": [0.18,0.06,0.96,1.30,32.0], # crest / flourish
	"g": [-0.06,0.10,0.57,0.98,4.0], # groove
	"h": [0.10,-0.11,0.78,1.12,14.0], # answering groove
	"i": [-0.08,-0.045,0.31,0.86,-8.0], # instrumental breathing
	"j": [0.0,0.08,0.46,1.05,0.0], # gentle sway
	"k": [-0.10,-0.14,0.82,1.20,12.0], # heavy accented bend
	"l": [0.12,0.0,0.55,1.02,38.0], # suspended rise
	"m": [0.0,0.0,0.75,1.42,28.0], # wide cinematic reveal
	"n": [-0.04,0.0,0.23,0.90,-12.0], # outro
	"r": [0.025,-0.025,0.35,0.90,0.0], # practice
	"s": [0.05,0.0,0.47,1.05,14.0], # restrained stage
	"t": [-0.09,0.12,0.88,1.15,12.0] # rhythmic attack
}
# A mini-score per cue, no repeated random phrase selection. The benchmark
# (15) deliberately moves from restrained piano to launch, orbit, solo,
# renewed drive, and a soft return. Other songs use equally dense scores
# with their own vocabulary, not a copy of the benchmark.
const SCORES := {
	6: ["qqspl","sllajl","laflem","ljchla","alcblm","lfaemf","lspnq"],
	7: ["qpjgs","jgbhcj","hcbghj","gbhceg","jghcb","cghbem","gbhceg","gjcbs","hbgcjh","qjgs","bcfhem","hbgcjh","jghcbm","jpnq"],
	8: ["qqqps","qplams","slfbam","afmefa","cgbhgc","dclbfm","afmefa","hcbgch","plafms","afmefm","bhemfa","spnq"],
	9: ["qpqj","pafchfm","chbgafc","afckhfm","lbfmchf","afchfme","hfbgacl","sjnq"],
	10: ["qjps","hlcjahl","cghafkc","jlcbhjm","hafcmef","gchbfha","afhckfm","ljchlja","hafcmef","dfcham","jpnq"],
	11: ["qsdg","dktgdf","dfkefd","kcgtdk","dfkefd","hgbtkg","dfkefm","dtkdfg","gnnq"],
	12: ["qqsjl","jslcl","ldkbtg","gcthkb","hebmfe","ktchdg","ilsjcl","hebmfe","bkdhcm","jliqsl","hebmfe","tkchdg","kdbhem","fmebdf","lsnq"],
	13: ["qpsa","plafla","lafblf","afmela","jhbala","lfaecl","afmela","lalefm","lsnq"],
	14: ["qpts","tkdgbt","btkcgt","tdmeft","kctgkb","gblhft","tdmeft","dtkefg","tdmefm","dgnq"],
	15: ["qqppap","plafas","ddtfdm","dfmefd","ljhclm","dftedf","tcktdg","dlfbme","pqhcbf","ddtfdm","dfmefm","pplinq","qpnq"],
	16: ["qtkct","tghkct","tdkftg","ktemft","ctkbgt","ktemft","jghcji","ktemft","qjst","tdkftg","ktemft","dtfmke","ktemft","cktgcb","dfmekt","gnnq"],
	17: ["qpsl","splaba","lalbfm","afmelb","pbgchp","lbfhcl","afmelb","jhlcbs","pghbcp","afmelb","dbtfka","afmelb","lpfhca","lafmbe","afmemf","gjbchs","lpnq"],
	18: ["qddkt","dtdkdf","dtfemd","ktdbtg","dtfemd","gtckdg","dtfemd","dktdfg","dtfemd","kdbtdg","iqpiq","pladtd","dtfemd","dftemf","dgnq"],
	19: ["qpphp","dtkfdt","ptkfpb","kdtkdf","phcbhp","ptkfpb","dtkdfm","phctfp","dtfemn"],
	20: ["qjgs","gbhcej","chgjbg","gbhcej","bhemfm","jpnq"],
	21: ["qjgs","gcbthg","tkgbet","hctkgh","tkgbet","dgbtkg","jghcbg","tkgbem","dfkbmg","gnnq"],
	22: ["qspj","hgbthg","abmefa","iqsjil","hblcga","abmefa","tdhbgc","cgtkhc","iqslji","abmefa","afmemf","jsnq"],
	23: ["qpts","tkctgt","tkgmet","kcbtkc","tkgmet","dtgkbt","plbtgm","kctgbt","dtkftg","tkgmet","kcthbg","dtkftg","tkgmem","dgnq"],
	24: ["qtdt","tccbt","cthbek","bghckg","cthbek","iqsjil","cthbek","dtktfd","cthbek","jghcbj","cthbek","kcthgb","cthbem","tdkctg","dftkdm","gnnq"],
	25: ["qqrr","rjprr","rprjrr","qrrjr","rprjrr","rjpsrr","rqnnq"],
	26: ["qjgs","gbhcej","chgbhc","hbfmch","gbhcej","bhemfm","jpnq"],
	27: ["qjsl","sjlaba","abmefa","jgbhcj","abmefa","bhemfm","lsnq"]
}
# Each song's environmental architecture changes at these three broad
# sections: [form, width, height]. No singer imagery or video in this pass.
const PORTALS := {
	6: ["orbital",110.0,92.0],7: ["ballroom",98.0,72.0],8: ["proscenium",106.0,95.0],
	9: ["diamond",108.0,86.0],10: ["spiral",112.0,84.0],11: ["flame",104.0,88.0],
	12: ["cloud",124.0,104.0],13: ["brass",100.0,94.0],14: ["stage",106.0,83.0],
	15: ["launch",112.0,112.0],16: ["voltage",108.0,96.0],17: ["crown",112.0,105.0],
	18: ["motorway",102.0,72.0],19: ["piano",98.0,74.0],20: ["disco",112.0,88.0],
	21: ["marquee",108.0,78.0],22: ["pulse",102.0,75.0],23: ["speaker",110.0,92.0],
	24: ["banners",105.0,83.0],25: ["jukebox",98.0,75.0],26: ["funk",105.0,86.0],
	27: ["parade",112.0,90.0]
}

static func sample(mode: int, index: int, u: float) -> Vector4:
	var score: Array = Preview.track(mode,"director",SCORES.get(mode,[]))
	if index<0 or index>=score.size():
		return Vector4(0.0,0.0,0.0,1.0)
	var phrase := str(score[index])
	var pos := clampf(u,0.0,1.0)*float(phrase.length()-1)
	var i := mini(int(pos),phrase.length()-2)
	var a: Array = NOTES[phrase.substr(i,1)]
	var b: Array = NOTES[phrase.substr(i+1,1)]
	var weight := smoothstep(0.0,1.0,pos-float(i))
	# Zero at cue boundaries for continuous pitch and bank.
	var seam := smoothstep(0.0,0.08,u)*(1.0-smoothstep(0.92,1.0,u))
	return Vector4(clampf(lerpf(float(a[0]),float(b[0]),weight)*seam*Preview.factor(mode,"grade"),-0.23,0.23),clampf(lerpf(float(a[1]),float(b[1]),weight)*seam*Preview.factor(mode,"bank"),-0.18,0.18),clampf(lerpf(float(a[2]),float(b[2]),weight)*Preview.factor(mode,"light"),0.0,1.0),clampf(lerpf(float(a[3]),float(b[3]),weight)*Preview.factor(mode,"scenery"),0.6,1.55))

static func from_phase(mode: int, phase: Dictionary) -> Vector4:
	if phase.is_empty() or str(phase["cue"].get("timing_source",""))=="custom":
		return Vector4(0.0,0.0,0.0,1.0)
	return sample(mode,int(phase.get("index",-1)),float(phase.get("u",0.0)))
