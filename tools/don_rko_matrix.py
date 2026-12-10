"""Rendered Don RKO release matrix; each of seven recipients has 24 cases."""
from pathlib import Path
import argparse,json,os,subprocess
from release_v06_runner import run_process
p=argparse.ArgumentParser();p.add_argument('--engine',required=True);p.add_argument('--project',type=Path,required=True);p.add_argument('--output',type=Path,required=True);p.add_argument('--pack',type=Path);args=p.parse_args()
args.output.mkdir(parents=True,exist_ok=True);results=[]
sha=subprocess.check_output(['git','-C',str(args.project.parent),'rev-parse','HEAD'],text=True).strip()
for recipient in ['teknium','doge_man','ggb','turbofit','don_piedro','witcheer','mephisto']:
 sink=args.output/recipient;sink.mkdir(exist_ok=True);env=os.environ.copy();env.update(REVIEW_OUT=sink.resolve().as_posix(),RECIPIENT=recipient)
 for key in ['APPDATA','LOCALAPPDATA']:
  env[key]=str((sink/key).resolve());Path(env[key]).mkdir(exist_ok=True)
 command=[args.engine,'--position','-10000,-10000','--rendering-method','gl_compatibility','--fixed-fps','60','--path',str(sink.resolve() if args.pack else args.project.resolve())]
 if args.pack:command+=['--main-pack',str(args.pack.resolve())]
 command+=['--script',str((args.project/'tests/test_don_rko_matrix.gd').resolve())]
 row={'recipient':recipient,**run_process(command,sink/'engine.log',420,'MATRIX_COMPLETE '+recipient+' rows=24',env)}
 data=json.loads((sink/(recipient+'.json')).read_text()) if (sink/(recipient+'.json')).exists() else []
 row.update(cases=len(data),near_hits=sum(x['spacing']=='ordinary' and x['damage']==8 for x in data),far_misses=sum(x['spacing']=='far' and x['damage']==0 for x in data),interruptions=sum(x['spacing']=='interrupt' and x['interrupted'] and x['damage']==0 for x in data),clean=sum(x['released'] and x['hulls']==0 and x['visible'] and all(x['controls_end']) for x in data))
 row['passed']=row['passed'] and row['cases']==24 and row['near_hits']==8 and row['far_misses']==8 and row['interruptions']==8 and row['clean']==24
 results.append(row);(args.output/'results.json').write_text(json.dumps({'source_commit':sha,'pack':str(args.pack) if args.pack else None,'results':results},indent=2));print(row,flush=True)
assert len(results)==7 and all(x['passed'] for x in results),results
