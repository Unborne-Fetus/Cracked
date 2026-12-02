extends RefCounted
const Preview = preload("res://scripts/game_preview.gd")
## Hand-authored dramatic arc for every level. Each row defines the first
## cue index of act II and III, three act names, three slope biases,
## three environmental scales, and a unique sky treatment.
## Cue indices use the existing master arrangement candidates.
const ACTS := {
	6: [2,5,["Launch","Orbit","Starlight return"],[0.035,0.09,-0.035],[0.65,1.0,1.22],1],
	7: [3,10,["Ballroom entrance","Dance floor duet","Final bow"],[-0.015,0.025,-0.035],[0.75,1.08,1.30],2],
	8: [3,9,["Curtain rise","Center stage","Encore"],[0.025,0.065,-0.025],[0.40,1.05,1.44],3],
	9: [2,5,["The magician arrives","Impossible illusions","Grand reveal"],[0.0,0.04,-0.015],[0.62,1.15,1.40],4],
	10: [3,8,["Enchantment","Mirror labyrinth","Final spell"],[0.015,-0.02,0.035],[0.78,1.18,1.35],5],
	11: [2,6,["Embers","Burning canyon","Blaze"],[-0.045,-0.075,0.02],[0.55,1.15,1.45],6],
	12: [2,8,["Clouds gathering","Downpour","Eye of the storm"],[-0.02,-0.035,-0.015],[0.55,1.18,1.40],7],
	13: [2,6,["First light","Brass ascent","Sunlit summit"],[0.06,0.10,0.035],[0.65,1.07,1.36],8],
	14: [3,7,["Soundcheck","Main stage","Encore"],[-0.025,0.035,-0.065],[0.70,1.13,1.48],9],
	15: [2,9,["Piano runway","Rocket launch","Final orbit"],[0.015,-0.10,-0.045],[0.48,1.14,1.50],10],
	16: [2,10,["Voltage building","Electric circuit","High voltage"],[0.01,-0.045,0.065],[0.62,1.15,1.45],11],
	17: [4,13,["Royal gates","Hall of the crown","Royal finale"],[0.035,0.015,-0.045],[0.70,1.14,1.41],12],
	18: [2,11,["Ignition","Redline","Restart and sprint"],[-0.045,-0.09,-0.12],[0.68,1.15,1.50],13],
	19: [2,6,["Piano hall","Fireball dance","Burning finale"],[0.0,0.045,-0.055],[0.70,1.13,1.39],14],
	20: [2,4,["Disco entrance","Dance floor","Final dance"],[0.0,0.035,-0.02],[0.73,1.20,1.46],15],
	21: [3,7,["Marquee district","Jackpot strip","Showtime finale"],[0.0,-0.015,-0.025],[0.72,1.12,1.42],16],
	22: [3,9,["Pulse check","Running rhythm","Keep moving"],[0.025,0.02,-0.02],[0.65,1.05,1.37],17],
	23: [3,8,["Amplifiers on","Speaker walls","Feedback finale"],[-0.015,0.055,-0.055],[0.67,1.17,1.48],18],
	24: [4,10,["Opening call","Response arena","Final response"],[-0.025,0.025,-0.055],[0.73,1.10,1.38],19],
	25: [2,5,["Jukebox warmup","Classic cruise","Last dance"],[0.0,0.012,-0.008],[0.75,1.0,1.14],20],
	26: [2,5,["Groove entrance","Funk avenue","Spotlight finale"],[0.0,0.04,-0.025],[0.71,1.17,1.39],21],
	27: [2,5,["Parade entrance","Formation plaza","Celebration"],[0.025,0.045,-0.02],[0.70,1.16,1.51],22]
}
static func state(mode: int, cues: Array, time: float, duration: float) -> Dictionary:
	if not ACTS.has(mode) or cues.is_empty() or time < float(cues[0]["time"]):
		return {"act":0,"name":"","bias":0.0,"scale":0.65,"effect":0,"blend":0.0,"peak":0.0}
	var data: Array = ACTS[mode]
	var a := float(cues[mini(int(data[0]),cues.size()-1)]["time"])
	var b := float(cues[mini(int(data[1]),cues.size()-1)]["time"])
	var act := 2 if time>=b else (1 if time>=a else 0)
	var start := b if act==2 else (a if act==1 else float(cues[0]["time"]))
	var finish := duration if act==2 else (b if act==1 else a)
	var u := clampf((time-start)/maxf(0.01,finish-start),0.0,1.0)
	var blend := smoothstep(0.0,2.0,maxf(0.0,time-start))
	var prior := maxi(0,act-1)
	var bias := lerpf(float(data[3][prior]),float(data[3][act]),blend)
	var scale := lerpf(float(data[4][prior]),float(data[4][act]),blend)*Preview.factor(mode,"scenery")
	return {"act":act,"name":str(data[2][act]),"bias":bias,"scale":scale,"effect":int(data[5]),"blend":blend,"peak":sin(PI*u)}
