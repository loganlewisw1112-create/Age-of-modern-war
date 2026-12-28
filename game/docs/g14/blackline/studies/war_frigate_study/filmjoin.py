# py -3.13 -I filmjoin.py <launch home land drop>   joins the shots of the named films (out/film/*.mp4) into out/64_launch.mp4 and so on, plus a 720p copy, with a short fade at both ends, makes the posters and the scene buttons of film.html
import subprocess,os,sys
F={'launch':('64_launch','a',[('a_open','Doors open'),('b_aisle','Down the strip'),('c_floor','Floor slides out'),('d_lift','Engines and lift-off'),('e_wave','The wave'),('f_heavy','Anvil and Juggernaut'),('g_away','Away, doors shut')],'e_wave',7.2),
   'home':('65_homecoming','b',[('a_return','Coming back'),('b_land','Landing'),('c_stow','Into the hangar'),('d_floors','Floors go in'),('e_shut','Doors shut')],'b_land',3.2),
   'land':('66_touchdown','c',[('a_descend','Coming down'),('b_touch','Touchdown'),('c_ramp','Great ramp'),('d_inside','From inside'),('e_column','Rolling out'),('f_wide','The column')],'e_column',9.6),
   'drop':('67_belly_drop','d',[('a_belly','Belly opens'),('b_bay','Inside the bay'),('c_arms','Arms let go'),('d_fall','The drop'),('e_away','Down to the planet'),('f_shut','Belly shuts')],'d_fall',6.6)}
run=lambda *a:subprocess.run(a,check=True,capture_output=True,text=True).stdout
dur=lambda f:float(run('ffprobe','-v','error','-show_entries','format=duration','-of','csv=p=0',f))
H=open('film.html',encoding='utf8').read()
for s,(o,k,shots,ps,pt) in F.items():
    if s not in sys.argv[1:]: continue
    L=[f'out/film/{s}_{n}.mp4' for n,_ in shots]; D=[dur(f) for f in L]; hold=1.0 if s=='home' else 0; T=sum(D)+hold; open(f'out/film/{s}.txt','w').write(''.join(f"file '{s}_{n}.mp4'\n" for n,_ in shots))
    run('ffmpeg','-v','error','-y','-f','concat','-safe','0','-i',f'out/film/{s}.txt','-vf',f'tpad=stop_mode=clone:stop_duration={hold},fade=in:0:d=0.6,fade=out:st={T-0.9:.2f}:d=0.9','-c:v','libx264','-crf','19','-preset','medium','-pix_fmt','yuv420p','-movflags','+faststart',f'out/{o}.mp4')
    run('ffmpeg','-v','error','-y','-ss',str(pt),'-i',f'out/film/{s}_{ps}.mp4','-frames:v','1','-q:v','3',f'out/{o}.jpg')
    B='';t=0
    for (n,l),d in zip(shots,D): B+=f'<button data-s="{t+0.05:.2f}">{l}</button>'; t+=d
    run('ffmpeg','-v','error','-y','-i',f'out/{o}.mp4','-vf','scale=1280:-2:flags=lanczos','-c:v','libx264','-crf','21','-preset','medium','-pix_fmt','yuv420p','-movflags','+faststart',f'out/{o}_720p.mp4'); H=H.replace(f'@{k.upper()}@',B); print(o,'%.1f s'%T,os.path.getsize(f'out/{o}.mp4')//1000000,'MB')
open('film.html','w',encoding='utf8').write(H)
