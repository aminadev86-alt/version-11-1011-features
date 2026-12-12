#!/usr/bin/env python3
"""Generate synthetic media fixtures; never transcodes the production catalogue."""
import argparse, json, pathlib, subprocess

def run(args):
    subprocess.run(['ffmpeg','-hide_banner','-loglevel','error','-y',*args],check=True)

def main():
    parser=argparse.ArgumentParser(); parser.add_argument('output',type=pathlib.Path)
    args=parser.parse_args(); out=args.output.resolve(); out.mkdir(parents=True,exist_ok=True)
    (out/'captions.srt').write_text('1\n00:00:00,000 --> 00:00:01,500\nEnjogerere synthetic subtitle\n',encoding='utf-8')
    (out/'captions.vtt').write_text('WEBVTT\n\n00:00.000 --> 00:01.500\nEnjogerere synthetic subtitle\n',encoding='utf-8')
    (out/'captions.ass').write_text('''[Script Info]
ScriptType: v4.00+
PlayResX: 640
PlayResY: 360
[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: Default,Arial,24,&H00FFFFFF,&H000000FF,&H00000000,&H00000000,0,0,0,0,100,100,0,0,1,2,0,2,10,10,10,1
[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
Dialogue: 0,0:00:00.00,0:00:01.50,Default,,0,0,0,,Enjogerere ASS fixture
''',encoding='utf-8')
    inputs=['-f','lavfi','-i','testsrc2=size=640x360:rate=24','-f','lavfi','-i','sine=frequency=440:sample_rate=48000','-t','2']
    run([*inputs,'-c:v','libx264','-threads','2','-preset','ultrafast','-pix_fmt','yuv420p','-g','24','-c:a','aac','-movflags','+faststart',str(out/'h264-aac.mp4')])
    run(['-i',str(out/'h264-aac.mp4'),'-i',str(out/'captions.srt'),'-i',str(out/'captions.ass'),'-map','0:v','-map','0:a','-map','0:a','-map','1','-map','2','-c:v','copy','-c:a:0','libmp3lame','-c:a:1','aac','-c:s:0','srt','-c:s:1','ass','-metadata:s:a:0','language=lug','-metadata:s:a:1','language=eng',str(out/'multi-audio-subtitles.mkv')])
    run([*inputs,'-vf','crop=640:266','-c:v','libx265','-preset','ultrafast','-x265-params','pools=1:frame-threads=1:log-level=error','-pix_fmt','yuv420p10le','-c:a','ac3',str(out/'hevc10-ac3-wide.mkv')])
    run(['-i',str(out/'h264-aac.mp4'),'-c:v','copy','-c:a','eac3',str(out/'h264-eac3.mkv')])
    run(['-i',str(out/'h264-aac.mp4'),'-vf','setsar=4/3','-c:v','libx264','-threads','2','-preset','ultrafast','-c:a','copy',str(out/'anamorphic.mp4')])
    for label,width,height,rate in [('low',320,180,'250k'),('high',640,360,'650k')]:
        run(['-i',str(out/'h264-aac.mp4'),'-vf',f'scale={width}:{height}','-c:v','libx264','-threads','2','-preset','ultrafast','-b:v',rate,'-g','24','-sc_threshold','0','-c:a','aac','-hls_time','1','-hls_list_size','0','-hls_segment_filename',str(out/f'{label}-%03d.ts'),str(out/f'{label}.m3u8')])
    (out/'master.m3u8').write_text('#EXTM3U\n#EXT-X-STREAM-INF:BANDWIDTH=350000,RESOLUTION=320x180\nlow.m3u8\n#EXT-X-STREAM-INF:BANDWIDTH=800000,RESOLUTION=640x360\nhigh.m3u8\n')
    (out/'truncated.mp4').write_bytes((out/'h264-aac.mp4').read_bytes()[:256])
    streams=[]
    for p in sorted(out.iterdir()):
        if p.suffix not in ('.mp4','.mkv') or p.name=='truncated.mp4': continue
        info=json.loads(subprocess.check_output(['ffprobe','-v','error','-show_streams','-of','json',str(p)]))
        streams.append({'file':p.name,'streams':[{k:s.get(k) for k in ('codec_name','codec_type','width','height','sample_aspect_ratio')} for s in info['streams']]})
    (out/'probe-results.json').write_text(json.dumps(streams,indent=2))
    print(json.dumps({'verified_files':len(streams),'output':str(out)}))

if __name__=='__main__': main()
