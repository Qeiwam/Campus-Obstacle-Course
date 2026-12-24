extends Node

# Small original synthesized sounds. No downloaded audio or dependency.
var voices := {}
var muted := false
var track := 0
var players := []
const RATE = 22050

func _ready() -> void:
    if DisplayServer.get_name()=="headless":
        return
    for i in 6:
        var p := AudioStreamPlayer.new()
        add_child(p)
        players.append(p)
    voices.click = chord([740.0,988.0],.052,.09)
    voices.hover = chord([660.0],.043,.036)
    voices.collect = chord([523.25,659.25,783.99],.075,.115)
    voices.finish = chord([523.25,659.25,783.99,1046.5,987.77,1046.5],.158,.125)
    voices.notice = chord([987.77,739.99],.113,.09)
    voices.step = chord([99.0,76.0],.047,.099)
    voices.jump = chord([220.0,330.0],.068,.066)
    voices.miss = chord([349.23,293.66],.12,.066)

func chord(notes: Array, length: float, volume: float) -> AudioStreamWAV:
    var clip := AudioStreamWAV.new()
    clip.format = AudioStreamWAV.FORMAT_16_BITS
    clip.mix_rate = RATE
    var data := PackedByteArray()
    var ns := int(RATE*length)
    data.resize(notes.size()*ns*2)
    var pos := 0
    for hz in notes:
        for i in ns:
            var t := float(i)/RATE
            var phase: float = TAU * t * hz
            var raw := sin(phase)+.22*sin(phase*2.01)+.08*sin(phase*3)
            var envelope := minf(1.0,t*240.0)*pow(1.0-float(i)/ns,2.0)
            data.encode_s16(pos,int(raw * envelope * volume * 32767))
            pos+=2
    clip.data = data
    return clip

func play(key: String) -> void:
    if muted or not voices.has(key):
        return
    var p = players[track]
    p.stream = voices[key]
    p.play()
    track = (track+1)%players.size()
