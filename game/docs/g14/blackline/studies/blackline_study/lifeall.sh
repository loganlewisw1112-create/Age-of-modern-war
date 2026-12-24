# bash lifeall.sh : renders every view the Lifeline sheets use, then builds the sheets
go(){ python -I lifestill.py "$@" | grep -E "^OK|FAIL|ERR" | grep -vc "^OK" ; }
S=5.5:130:110:.5:.6; L=9.4:140:120:.5:.5
go closed:0:13:130:110:.45:.62 closed:1:26:130:110:.45:.62 closed:180:13:130:100:.45:.55 closed:0.0:$S closed:45.0:$S closed:90.0:$S closed:135.0:$S closed:180.0:$S closed:225.0:$S &
go closed:270.0:$S closed:315.0:$S size:0:10:220:160:.4:.6 work:180:13:180:150:.4:.45 winch:180:11:180:130:.3:.45 climb:0:12:130:110:.45:.62 climb:1:24:130:110:.45:.62 gun:0:12:130:110:.45:.62 lost:180:11:130:100:.5:.55 &
go cut_left:180:15:120:100:.5:.5 cut_left:181:24:120:100:.5:.5 cut_right:270:13:130:110:.5:.55 load1:180:$L load2:180:$L load3:180:$L load4:180:$L load5:180:$L load6:180:$L both:225:13:140:150:.5:.45 low:181:20:130:110:.5:.5 &
go step:180:24:120:100:.5:.5 on:180:14:140:130:.5:.45 off:180:14:140:130:.5:.45 guard:180:12:150:130:.5:.5 ride:180:14:140:120:.5:.5 ride:200:24:130:130:.5:.5 ride:225:24:130:130:.5:.5 pods:0:9.5:130:110:.45:.62 pods:1:26:130:110:.45:.62 podhalf:1:26:130:110:.45:.62 pods:90:10:130:110:.5:.6 &
wait; python -I lifesheet.py | grep -v BIG
