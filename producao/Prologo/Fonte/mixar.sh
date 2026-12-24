#!/usr/bin/env bash
# Som direto CC0. Somente cortes, filtros, panorâmica e mixagem das gravações.
set -euo pipefail
cd -- "$(dirname -- "$0")"
tmp="$1"
ffmpeg -hide_banner -loglevel error -y -i "$tmp/imagem.mp4" \
 -i Sons/mar.mp3 -i Sons/tv.mp3 -i Sons/noite.mp3 -i Sons/cadeira.mp3 -i Sons/prato.mp3 \
 -filter_complex '
[1:a]atrim=5:25,asetpts=PTS-STARTPTS,highpass=f=75,lowpass=f=5000,volume=13dB,afade=in:d=1,afade=out:st=15.6:d=4.35[ondas];
[2:a]atrim=0:23,asetpts=PTS-STARTPTS,lowpass=f=4500,volume=-31dB,afade=in:d=0.08,afade=out:st=16:d=6[tv];
[2:a]atrim=6:6.58,asetpts=PTS-STARTPTS,volume=-17dB,afade=in:d=0.09,afade=out:st=0.2:d=0.36,adelay=15736:all=1[corte];
[3:a]atrim=0:84,asetpts=PTS-STARTPTS,highpass=f=100,volume=5dB,afade=in:d=4.3,afade=out:st=81.5:d=2.4,adelay=15000:all=1[noite];
[4:a]atrim=0:1.6,asetpts=PTS-STARTPTS,volume=-10dB,adelay=27450:all=1[assento];
[5:a]atrim=2:44,asetpts=PTS-STARTPTS,lowpass=f=9200,volume=-9dB,pan=stereo|c0=0.9*c0|c1=0.63*c0,afade=in:d=0.3,afade=out:st=40:d=1.9,adelay=27950:all=1[prato];
[5:a]atrim=12:44,asetpts=PTS-STARTPTS,asetrate=42336,aresample=48000,lowpass=f=6200,volume=-12dB,pan=stereo|c0=0.64*c0|c1=c0,afade=in:d=1.2,afade=out:st=30.5:d=2,adelay=64500:all=1[talher];
[ondas][tv][corte][noite][assento][prato][talher]amix=inputs=7:duration=longest:normalize=0,loudnorm=I=-25:LRA=12:TP=-3,aresample=48000,atrim=duration=99[mix]' \
 -map 0:v:0 -map '[mix]' -c:v copy -c:a aac -b:a 160k -ac 2 -movflags +faststart "$tmp/Prologo.mp4"
cp "$tmp/Prologo.mp4" ../Prologo.mp4
u=../../UnityPrototype/Assets
mkdir -p "$u/StreamingAssets" "$u/Prologo"
ffmpeg -v error -y -i ../Prologo.mp4 -map 0:a -c:a libvorbis -q:a 5 "$u/Prologo/Ambiente.ogg"
ffmpeg -v error -y -i ../Prologo.mp4 -t 27.833333 -an -c:v libvpx -crf 9 -b:v 5800k -g 48 -threads 7 -deadline good -cpu-used 3 -pix_fmt yuv420p "$u/StreamingAssets/Plantao.webm"
