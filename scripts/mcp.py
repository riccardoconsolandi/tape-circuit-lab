"""Stdio MCP adapter for an external client. Uses only the credential the user enabled."""
from pathlib import Path
import os,sys
root=Path(__file__).resolve().parents[1]
state=Path(os.environ.get('TAPE_SESSION_ROOT', str(root))).expanduser()
# Never fall back to the editor session: access is controlled inside the app.
for name in ('TAPE_TOKEN','TAPE_PORT'):
    os.environ.pop(name,None)
os.environ['TAPE_EXTERNAL_FILE']=str(state/'.external-access')
os.chdir(root/'backend')
os.execv(sys.executable,[sys.executable,'-m','app.bridge'])
