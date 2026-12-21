#!/bin/sh
# Pitched copies of a sound effect up the pentatonic scale (2, 4, 7, 9, 12 semitones), as
# Sound.play(step:) expects them: sfx_<name>_p<n>.caf, mono 16-bit 44.1 kHz.
# AVAudioPlayer.rate only changes the speed, so the copies are rendered here.
# usage: tools/pitch_sfx.sh sfx_water_splash [more names]
A="$(dirname "$0")/../PandaFalls/Resources/Audio"
for n in "$@"; do
  for st in 2 4 7 9 12; do
    r=$(python3 -c "print(round(44100 * 2 ** ($st / 12)))")
    ffmpeg -v error -y -i "$A/$n.caf" -af "asetrate=$r,aresample=44100" -ac 1 -c:a pcm_s16le "$A/${n}_p$st.caf"
  done
done
