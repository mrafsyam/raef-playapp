import numpy as np, wave, sys, os
SR=44100
out=sys.argv[1]; os.makedirs(out,exist_ok=True)
def env(n,a=0.005,r=0.3):
    t=np.arange(n)/SR; e=np.minimum(1,t/a)*np.exp(-t/r); return e
def tone(f,d,r=0.25,harm=(1,0.3,0.1),vol=0.5):
    n=int(SR*d); t=np.arange(n)/SR
    s=sum(h*np.sin(2*np.pi*f*(i+1)*t) for i,h in enumerate(harm))
    return s*env(n,r=r)*vol
def mix(parts,total):
    buf=np.zeros(int(SR*total))
    for start,sig in parts:
        i=int(SR*start); buf[i:i+len(sig)]+=sig[:len(buf)-i]
    return buf
def save(name,buf):
    buf=buf/max(1e-9,np.max(np.abs(buf)))*0.8
    with wave.open(os.path.join(out,name),'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((buf*32767).astype('<i2').tobytes())
N=lambda m:440*2**((m-69)/12)
save('correct.wav',mix([(0,tone(N(72),.4,.2)),(.09,tone(N(76),.4,.2)),(.18,tone(N(79),.6,.3)),(.27,tone(N(84),.8,.4,(1,.2,.05)))],1.1))
save('wrong.wav',mix([(0,tone(N(64),.3,.12,(1,.5,.2),.4)),(.18,tone(N(60),.45,.18,(1,.5,.2),.4))],0.7))
save('tap.wav',mix([(0,tone(N(84),.12,.04,(1,.1)))],0.15))
# pop: quick pitch sweep
n=int(SR*.12); t=np.arange(n)/SR; f=900-5000*t; pop=np.sin(2*np.pi*np.cumsum(f)/SR)*env(n,.002,.03)
save('pop.wav',pop)
fan=[(0,72),(.12,76),(.24,79),(.36,84),(.6,79),(.72,84)]
save('win.wav',mix([(s,tone(N(m),.7,.3)) for s,m in fan]+[(.84,tone(N(88),1.2,.6))]+[(.84,tone(N(76),1.2,.6,(1,),.3))],2.2))
save('star.wav',mix([(i*.05,tone(N(88+i*2),.3,.1,(1,.05),.3)) for i in range(6)],0.7))
save('unlock.wav',mix([(0,tone(N(67),.5,.2)),(.15,tone(N(72),.5,.2)),(.3,tone(N(79),.9,.4))],1.4))
# background music: gentle music-box loop, pentatonic, 16 beats @ 100bpm x2
beat=0.6; mel=[72,76,79,76,74,77,81,79,72,76,79,84,83,79,76,74, 72,76,79,76,77,81,79,77,76,74,72,74,76,72,67,72]
bass=[48,48,53,53,48,48,55,55, 48,48,53,53,55,55,48,48]
parts=[(i*beat,tone(N(m),1.2,.5,(1,.15,.05),.35)) for i,m in enumerate(mel)]
parts+=[(i*beat*2,tone(N(m),1.6,.8,(1,.3),.25)) for i,m in enumerate(bass)]
total=len(mel)*beat
buf=mix(parts,total+2); tail=buf[int(SR*total):]; buf=buf[:int(SR*total)]; buf[:len(tail)]+=tail
save('music.wav',buf*0.6)
