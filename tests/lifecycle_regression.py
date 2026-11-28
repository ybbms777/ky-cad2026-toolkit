"""Execute real updater control flow in isolated fixtures.
Only network acquisition, user input and system installation are replaced.
File operations, hash checks, failure counters and process exit codes stay real.
"""
from pathlib import Path
import subprocess, tempfile, json, hashlib, sys, os
# GitHub Actions 的 Windows runner 上 stdout 默认是 cp1252，而 fixture 输出里有中文，
# 直接 print 会 UnicodeEncodeError（踩过）。统一成 UTF-8。
try: sys.stdout.reconfigure(encoding='utf-8', errors='replace')
except Exception: pass

# GitHub Actions 的默认 shell 是 PowerShell 7，它会把自己（PS7）的模块目录写进 PSModulePath。
# 子进程 Windows PowerShell 5.1 继承后，会先命中 PS7 版的 Microsoft.PowerShell.Utility，
# 加载不了 —— Get-FileHash 这类 cmdlet 直接「不是可识别的命令」，更新流程全挂
# （CI 上只有 update-success 报错、三个否定用例"假通过"，就是这么来的）。
# 给子进程一个 5.1 自己的模块路径，和真实用户机器一致。
_UP = os.environ.get('USERPROFILE', '')
_PF = os.environ.get('ProgramFiles', r'C:\Program Files')
_WIN = os.environ.get('SystemRoot', r'C:\Windows')
PS_ENV = dict(os.environ)
PS_ENV['PSModulePath'] = ';'.join([
    os.path.join(_UP, 'Documents', 'WindowsPowerShell', 'Modules'),
    os.path.join(_PF, 'WindowsPowerShell', 'Modules'),
    os.path.join(_WIN, 'system32', 'WindowsPowerShell', 'v1.0', 'Modules'),
])
R=Path(__file__).resolve().parents[1]
base=Path(tempfile.gettempdir())
base.mkdir(parents=True,exist_ok=True)
S=Path(tempfile.mkdtemp(prefix='zwkit-lifecycle-',dir=base))
PS='powershell.exe'
def quote(s): return "'"+str(s).replace("'","''")+"'"
def writeps(p,t): p.write_bytes(b'\xef\xbb\xbf'+t.encode('utf-8'))
def run(p):
    return subprocess.run([PS,'-NoProfile','-ExecutionPolicy','Bypass','-File',str(p)],capture_output=True,timeout=45,env=PS_ENV)
# AST-based substitution changes only dependency seams, not production flow.
rewrite='''param([string]$Source,[string]$Output,[string]$Config)
$cfg=Get-Content -LiteralPath $Config -Raw -Encoding UTF8 | ConvertFrom-Json
$tokens=$null; $errors=$null
$text=[IO.File]::ReadAllText($Source)
$ast=[Management.Automation.Language.Parser]::ParseInput($text,[ref]$tokens,[ref]$errors)
if($errors.Count){throw ($errors|Out-String)}
$edits=@()
foreach($p in $cfg.functions.PSObject.Properties){
 $name=$p.Name
 $node=$ast.Find({param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq $name},$true)
 if(-not $node){throw ('Missing function '+$name)}
 $edits+=@{start=$node.Extent.StartOffset;end=$node.Extent.EndOffset;text=$p.Value}
}
foreach($p in $cfg.assignments.PSObject.Properties){
 $name=$p.Name
 $node=$ast.Find({param($n) $n -is [Management.Automation.Language.AssignmentStatementAst] -and $n.Left.Extent.Text -eq $name},$true)
 if(-not $node){throw ('Missing assignment '+$name)}
 $edits+=@{start=$node.Extent.StartOffset;end=$node.Extent.EndOffset;text=$p.Value}
}
foreach($e in ($edits|Sort-Object {[int]$_.start} -Descending)){$text=$text.Substring(0,$e.start)+$e.text+$text.Substring($e.end)}
[IO.File]::WriteAllText($Output,$text,[Text.UTF8Encoding]::new($true))
'''
writeps(S/'rewrite.ps1',rewrite)
def fixture_script(source,output,functions,assignments):
    cfg=output.with_suffix('.json'); cfg.write_text(json.dumps({'functions':functions,'assignments':assignments},ensure_ascii=False),encoding='utf-8')
    z=subprocess.run([PS,'-NoProfile','-ExecutionPolicy','Bypass','-File',str(S/'rewrite.ps1'),'-Source',str(source),'-Output',str(output),'-Config',str(cfg)],capture_output=True,timeout=20,env=PS_ENV)
    if z.returncode: raise RuntimeError(z.stderr.decode('utf-8',errors='replace'))
results=[]
def check(name,ok,detail):
    results.append({'name':name,'passed':bool(ok),'detail':detail})
    print(('PASS ' if ok else 'FAIL ')+name+' '+str(detail))
for mode in ['success','locked-target','locked-backup','corrupt-target']:
    d=S/mode; d.mkdir(); target=d/'sample.lsp'; target.write_bytes(b'old bytes')
    (d/'install.log').write_bytes(b'KEEP_LOG')
    (d/'version.json').write_text(json.dumps({'version':'fixture-old'}),encoding='utf-8')
    expected=b'new bytes'; h=hashlib.sha256(expected).hexdigest()
    manifest=json.dumps({'version':'fixture-new','date':'2099-01-01 00:00','files':{'sample.lsp':h,'install.log':hashlib.sha256(b'remote log').hexdigest()}},ensure_ascii=False)
    (d/'remote.json').write_text(manifest,encoding='utf-8')
    (d/'payload').write_bytes(expected if mode!='corrupt-target' else b'wrong bytes')
    backup=d/'backup'; backup.mkdir(); lockpath=target
    if mode=='locked-backup':
        lockpath=backup/'sample.lsp'; lockpath.write_bytes(b'backup locked')
    fixture_script(R/'update.ps1',d/'update.ps1',{
      'Get-ManifestText':"function Get-ManifestText { return [IO.File]::ReadAllText("+quote(d/'remote.json')+") }",
      'Get-RemoteVerified':"function Get-RemoteVerified([string]$rel,[string]$want,[string]$outFile,[int]$rounds=3) { Copy-Item -LiteralPath "+quote(d/'payload')+" -Destination $outFile -Force -ErrorAction Stop; return $true }"
    },{'$root':'$root = '+quote(d),'$backupDir':'$backupDir = '+quote(backup)})
    wrapper=''
    if mode.startswith('locked'):
        wrapper='$lock=[IO.File]::Open('+quote(lockpath)+',[IO.FileMode]::Open,[IO.FileAccess]::ReadWrite,[IO.FileShare]::None)\n'
    wrapper+='& '+quote(d/'update.ps1')+'\nexit $LASTEXITCODE\n'
    writeps(d/'runner.ps1',wrapper)
    z=run(d/'runner.ps1'); (d/'stdout.txt').write_bytes(z.stdout); (d/'stderr.txt').write_bytes(z.stderr)
    version=json.loads((d/'version.json').read_text(encoding='utf-8-sig'))['version']
    if mode=='success': ok=z.returncode==0 and target.read_bytes()==expected and version=='fixture-new' and (backup/'sample.lsp').read_bytes()==b'old bytes'
    else: ok=z.returncode!=0 and version=='fixture-old'
    if mode=='locked-backup': ok=ok and target.read_bytes()==b'old bytes'
    if not ok:
        print('---- fixture stdout ['+mode+'] ----')
        print(z.stdout.decode('utf-8',errors='replace')[-1200:])
        print('---- fixture stderr ['+mode+'] ----')
        print(z.stderr.decode('utf-8',errors='replace')[-1200:])
    check('update-'+mode,ok,{'exit':z.returncode,'version':version})
    check('local-log-kept-'+mode,(d/'install.log').read_bytes()==b'KEEP_LOG',{})
(S/'results.json').write_text(json.dumps(results,ensure_ascii=False,indent=2),encoding='utf-8')
print('RESULT_DIRECTORY',S)
print('TOTAL',len(results),'FAILED',sum(not x['passed'] for x in results))
sys.exit(0 if all(x['passed'] for x in results) else 1)
