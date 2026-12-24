"""Read-only local toolchain report and real simulator smoke test."""
from importlib import import_module
from importlib.metadata import version
import os
from pathlib import Path
import platform
import shutil
import subprocess
import sys

print(platform.platform(), platform.machine(), sys.executable, sys.version.split()[0])
for package in ('fastapi','annotated_doc','starlette','uvicorn','pydantic','httpx','mcp',
                'websockets','numpy','scipy','sympy','soundfile','pytest'):
    module=import_module(package)
    print(package,getattr(module,'__version__',version(package)))
for name in ('ngspice','flutter','dart','git','xcodebuild'):
    print(name,shutil.which(name))
root = Path(__file__).resolve().parents[1]
sys.path.insert(0,str(root/'backend'))
from app.demos import demo
from app.spice import simulate
print(subprocess.check_output(['ngspice','-v'],text=True).splitlines()[1])
result=simulate(demo('divider'),'op')
v=result['rows'][0][1+result['nodes'].index('out')]
if abs(v-1)>1e-8:
    raise SystemExit('Divider outside tolerance')
print('Voltage divider',v,'V',result['sha256'])
