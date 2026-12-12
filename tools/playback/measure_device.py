#!/usr/bin/env python3
"""Read-only ADB capture during manual playback; never declares a test passed."""
import argparse,datetime,json,pathlib,re,subprocess,time

def main():
    p=argparse.ArgumentParser()
    p.add_argument('--serial',required=True);p.add_argument('--package',required=True)
    p.add_argument('--seconds',type=int,default=120);p.add_argument('--output',type=pathlib.Path,required=True)
    a=p.parse_args()
    if not re.fullmatch(r'[A-Za-z0-9_.]+',a.package) or not 1<=a.seconds<=10800: p.error('Invalid package/duration')
    def adb(*args):
        return subprocess.check_output(['adb','-s',a.serial,'shell',*args],text=True,timeout=15).strip()
    def prop(key):return adb('getprop',key)
    report={'captured_at':datetime.datetime.now(datetime.timezone.utc).isoformat(),
      'package':a.package,'device':{'model':prop('ro.product.model'),'soc':prop('ro.soc.model'),
       'android':prop('ro.build.version.release'),'sdk':prop('ro.build.version.sdk'),'emulator':prop('ro.kernel.qemu')=='1'},
      'meminfo':adb('cat','/proc/meminfo'),'samples':[],
      'result':'OBSERVATIONS_ONLY','first_frame_ms':None,
      'notes':'Perform the documented scenarios manually. Attach decoder/network/first-frame evidence separately.'}
    a.output.parent.mkdir(parents=True,exist_ok=True)
    start=time.monotonic()
    while True:
        raw=adb('dumpsys','meminfo',a.package)
        match=re.search(r'TOTAL PSS:\s*([\d,]+)',raw) or re.search(r'^\s*TOTAL\s+(\d+)',raw,re.M)
        report['samples'].append({'elapsed_s':round(time.monotonic()-start,2),
          'pss_kib':int(match.group(1).replace(',','')) if match else None,
          'process_present':bool(match),'raw_meminfo':raw})
        a.output.write_text(json.dumps(report,indent=2))
        if time.monotonic()-start>=a.seconds:break
        time.sleep(min(15,max(0,a.seconds-(time.monotonic()-start))))
    report['gfxinfo']=adb('dumpsys','gfxinfo',a.package)
    a.output.write_text(json.dumps(report,indent=2))
    print(f'Captured {len(report["samples"])} samples. Playback correctness and performance verdict remain manual.')

if __name__=='__main__':main()
