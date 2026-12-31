"""Measure the active factory RC example through the public MCP stdio interface."""
import asyncio, json, math, os, sys
from pathlib import Path
from mcp import ClientSession, StdioServerParameters
from mcp.client.stdio import stdio_client

async def check(client):
    async def call(op,**payload):
        result=await client.call_tool('circuit',{'operation':op,'payload':payload,'detail':'full'})
        if result.isError:
            raise RuntimeError(result.content[0].text)
        response=json.loads(result.content[0].text)
        if response['status']!=200:
            raise RuntimeError(response)
        return response['data']
    state=await call('state')
    parts=state['circuit']['parts']
    if [(p['id'],p['a'],p['b'],p['value']) for p in parts]!=[
        ('V1','vin','0',1),('R1','vin','out',10000),('C1','out','0',1e-7)]:
        raise RuntimeError('Select RC example with R1 = 10000 first. Nothing changed.')
    rev=state['revision']
    for r in (10000,20000):
        if r==20000:
            rev=(await call('value',revision=rev,id='R1',value=r))['revision']
        rows=(await call('simulate',revision=rev,mode='ac',probe='out'))['rows']
        (x,y,p),(u,v,q)=next((a,b) for a,b in zip(rows,rows[1:]) if a[1]>=math.sqrt(.5)>=b[1])
        k=(math.sqrt(.5)-y)/(v-y)
        f=x+k*(u-x)
        phase=p+k*(q-p)
        print(f'REV {rev}  R1={r} ohm  fc={f:.6f} Hz  phase={phase:.6f} deg',flush=True)
        if abs(f*2*math.pi*r*1e-7-1)>3e-5 or abs(phase+45)>.001:
            raise RuntimeError('Outside reference tolerance')
    print('PASS. R1 remains at 20000 ohm. Run AC again in Flutter.')

async def main():
    root=Path(os.environ.get('TAPE_SESSION_ROOT', '.')).expanduser()
    env={k:os.environ[k] for k in ('PATH', 'HOME', 'PYTHONPATH', 'PYTHONHOME', 'PYTHONNOUSERSITE',
            'PYTHONDONTWRITEBYTECODE', 'TAPE_SESSION_ROOT') if k in os.environ}
    params=StdioServerParameters(command=sys.executable,args=['scripts/mcp.py'],env=env)
    if not (root/'.external-access').exists():
        session=root/'.session'
        lines=session.read_text().split() if session.exists() else []
        if len(lines)!=2:
            raise SystemExit('Start TAPE Circuit Lab and turn on external access (edit) first.')
        # A headless session belongs to the operator who started it.
        params=StdioServerParameters(command=sys.executable,args=['-m','app.bridge'],
            cwd=str(Path(__file__).resolve().parents[1]/'backend'),
            env=dict(env,TAPE_PORT=lines[0],TAPE_TOKEN=lines[1]))
    async with stdio_client(params) as streams:
        async with ClientSession(*streams) as client:
            await client.initialize()
            await check(client)
if __name__=='__main__': asyncio.run(main())
