"""Prepare a verified GitHub-built TV update; --publish explicitly releases it.

Uses the operator's existing gh/keychain and enjogerere-ops SSH connection.
Never embeds a GitHub token in the APK or copies a signing/private SSH key.
"""
import argparse,hashlib,json,os,pathlib,re,shlex,subprocess,tempfile,zipfile
REPO='Tukei1/Improved_code'
SIGNER='2a8dcc6453514793bb5d7845faa966ee1ec11f3f7979b458b7c8a8d19875ef77'
PUBLIC='https://roman.enjogerere.com/tv-updates'
ROOT='/var/www/html/roman/admin/public/tv-updates'
def command(args):return subprocess.check_output(args,text=True)
def main():
 p=argparse.ArgumentParser(description=__doc__);p.add_argument('--run',required=True,type=int);p.add_argument('--notes',default='');p.add_argument('--publish',action='store_true');p.add_argument('--artifact-dir',type=pathlib.Path,help='Already downloaded artifact directory; all identity/signature/hash checks still run');p.add_argument('--server-apk',help='Verified cached artifact under /root/tv-; avoids uploading identical bytes again');a=p.parse_args()
 run=json.loads(command(['gh','run','view',str(a.run),'--repo',REPO,'--json','status,conclusion,headSha,workflowName']))
 if run['status']!='completed' or run['conclusion']!='success' or run['workflowName']!='Search UI verification and preview':raise SystemExit('A successful reviewed TV build is required')
 out=a.artifact_dir or pathlib.Path('work')/('tv-update-'+str(a.run));out.mkdir(parents=True,exist_ok=True)
 if a.artifact_dir is None:subprocess.run(['gh','run','download',str(a.run),'--repo',REPO,'--name','Enjogerere-TV-Preview','--dir',str(out)],check=True)
 if a.server_apk and (not a.server_apk.startswith('/root/tv-') or not a.server_apk.endswith('.apk')):raise SystemExit('Server artifact must be an APK in the private TV staging directory')
 apk=out/'Enjogerere-TV-Preview.apk';build=(out/'BUILD.txt').read_text()
 if 'Source: '+run['headSha'] not in build or 'Build mode: profile' not in build:raise SystemExit('Source/profile evidence mismatch')
 sdk=pathlib.Path(os.environ.get('ANDROID_HOME',str(pathlib.Path.home()/'Library/Android/sdk')))
 candidates=sorted((sdk/'build-tools').glob('*'),key=lambda x:tuple(int(v)if v.isdigit()else 0 for v in x.name.split('.')))
 if not candidates:raise SystemExit('Android build-tools required for independent verification')
 tools=candidates[-1];badging=command([str(tools/'aapt'),'dump','badging',str(apk)]);signature=command([str(tools/'apksigner'),'verify','--print-certs',str(apk)])
 if SIGNER not in signature:raise SystemExit('Signing certificate does not match the verified preview identity')
 package=re.search(r"package: name='([^']+)' versionCode='(\d+)' versionName='([^']+)'",badging)
 minimum=re.search(r"sdkVersion:'(\d+)'",badging)
 if not package or package[1]!='com.enjogerere.app.tvpreview' or int(package[2])<=1008 or not minimum:raise SystemExit('Package/version identity mismatch')
 with zipfile.ZipFile(apk)as z:
  for abi in ['armeabi-v7a','arm64-v8a']:
   if z.getinfo('lib/'+abi+'/libapp.so').file_size<1000000:raise SystemExit('Missing AOT library')
  if any(n.endswith('kernel_blob.bin')for n in z.namelist()):raise SystemExit('Debug APK not accepted')
 digest=hashlib.sha256(apk.read_bytes()).hexdigest()
 if (out/'SHA256SUMS.txt').read_text().split()[0]!=digest:raise SystemExit('Artifact checksum receipt mismatch')
 filename=package[2]+'-'+digest[:12]+'.apk'
 manifest={'schema_version':1,'channel':'tvpreview','package':package[1],'version_code':int(package[2]),'version_name':package[3],
  'bytes':apk.stat().st_size,'min_sdk':int(minimum[1]),'sha256':digest,'source_commit':run['headSha'],
  'github_run_url':'https://github.com/'+REPO+'/actions/runs/'+str(a.run),'apk_url':PUBLIC+'/tvpreview/'+filename,'notes':a.notes[:2000]}
 metadata=out/'tvpreview.json';metadata.write_text(json.dumps(manifest,indent=2)+'\n')
 print(json.dumps({'prepared':str(metadata),'manifest':manifest,'published':False},indent=2))
 if not a.publish:return
 stage='/root/tv-ota-stage-'+str(a.run)
 subprocess.run(['ssh','enjogerere-ops','mkdir -p '+shlex.quote(stage)],check=True)
 if not a.server_apk:subprocess.run(['scp',str(apk),'enjogerere-ops:'+stage+'/'+filename],check=True)
 subprocess.run(['scp',str(metadata),'enjogerere-ops:'+stage+'/tvpreview.json'],check=True)
 # Atomic feed replacement occurs only after the exact APK is in place. Prior
 # feeds are retained. Older artifacts remain usable for already-issued links.
 remote="""import pathlib,json,hashlib,shutil,os,datetime
stage=pathlib.Path(STAGE);root=pathlib.Path(ROOT);m=json.loads((stage/'tvpreview.json').read_text());apk=pathlib.Path(SERVER_APK) if SERVER_APK else stage/NAME
assert apk.stat().st_size==m['bytes'] and hashlib.sha256(apk.read_bytes()).hexdigest()==m['sha256']
feed=root/'tvpreview.json';old=json.loads(feed.read_text()) if feed.exists() else None
assert old is None or m['version_code']>old['version_code'],'Refuse downgrade or repeated release'
(root/'tvpreview').mkdir(parents=True,exist_ok=True)
if old:
 backup=pathlib.Path('/root/enjogerere-continuity/tv-update-feeds');backup.mkdir(parents=True,exist_ok=True)
 shutil.copyfile(feed,backup/(str(old['version_code'])+'.json'))
dst=root/'tvpreview'/NAME;tmp=dst.with_suffix('.part');shutil.copyfile(apk,tmp);os.chmod(tmp,0o644);os.replace(tmp,dst)
tmp=root/'tvpreview.json.new';shutil.copyfile(stage/'tvpreview.json',tmp);os.chmod(tmp,0o644);os.replace(tmp,feed)
print(json.dumps({'published':True,'version_code':m['version_code'],'source_commit':m['source_commit']}))
""".replace('STAGE',repr(stage)).replace('ROOT',repr(ROOT)).replace('NAME',repr(filename)).replace('SERVER_APK',repr(a.server_apk))
 subprocess.run(['ssh','enjogerere-ops','python3 -c '+shlex.quote(remote)],check=True)
if __name__=='__main__':main()
