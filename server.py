"""Local stdio MCP server. Each request targets exactly one Pixelorama process."""
import json, os, re, sys, time, uuid
from pathlib import Path

ROOT = Path(os.environ['APPDATA']) / os.getenv('PIXELORAMA_PROFILE','pixelorama') / 'pixelorama_mcp'
def integer(lo=0, hi=8191):
    return dict(type='integer', minimum=lo, maximum=hi)
def obj(props, required=()):
    return dict(type='object', properties=props, required=list(required), additionalProperties=False)

name = dict(type='string', minLength=1, maxLength=80, pattern=r'^[^\x00-\x1f]+$')
project = dict(type='string', pattern=r'^[0-9]+--?[0-9]+$')
pos = dict(x=integer(), y=integer())
cel = dict(frame=integer(), layer=integer())
rect = obj(dict(**pos, w=integer(1), h=integer(1),
                color=dict(type='string', pattern=r'^#?[a-fA-F0-9]{6}([a-fA-F0-9]{2})?$')), ['x','y','color'])
TOOLS = {}
def tool(key, desc, props, required=()):
    if key not in ('status','new'):
        props = dict(project=project, **props)
        required = ['project',*required]
    else:
        props['pid'] = integer(1,2**32-1)
    TOOLS[key] = dict(name='pixelorama_'+key, description=desc, inputSchema=obj(props,required))

tool('status','Inspect active project. All indices are zero-based. Use returned project ID for edits. Pass pid if multiple instances.',{})
tool('new','Create and activate a separate transparent project, default 8 FPS. Max 4 MP.',
     dict(name=name,width=integer(1,4096),height=integer(1,4096),fps=integer(1,120)),['name','width','height'])
tool('add_frame','Append and select one timeline frame using editor defaults.',{})
tool('add_layer','Append and select a pixel layer.',dict(name=name),['name'])
tool('select','Select a timeline cel.',cel,['frame','layer'])
tool('draw','Paint a batch in one undo step. Top-left origin. Each rectangle defaults to 1x1. Use RRGGBB or RRGGBBAA, 00000000 erases. Frame/layer default to current.',
     dict(**cel,rects=dict(type='array',items=rect,minItems=1,maxItems=10000)),['rects'])
tool('read_pixel','Read one raw pixel as RRGGBBAA. Defaults to current cel.',dict(**cel,**pos),['x','y'])
tool('preview','Return merged PNG for a frame, defaults to current.',dict(frame=integer()))
tool('export','Export visible layers as transparent PNG sequence and row-major sheet in a fresh local directory. Returns timing and paths.',dict(columns=integer(1,256)))

def validate(v,s):
    kind=s['type']
    if type(v) != {'integer':int,'string':str,'object':dict,'array':list}[kind]:
        raise ValueError('Expected '+kind)
    if kind=='object':
        if set(s['required'])-v.keys() or v.keys()-s['properties'].keys():
            raise ValueError('Missing or unexpected field')
        for k,item in v.items():
            validate(item,s['properties'][k])
    elif kind=='array':
        if not s['minItems']<=len(v)<=s['maxItems']:
            raise ValueError('Invalid batch length')
        for item in v:
            validate(item,s['items'])
    elif kind=='integer' and not s['minimum']<=v<=s['maximum']:
        raise ValueError('Integer out of range')
    elif kind=='string' and (len(v)>s.get('maxLength',80) or not re.fullmatch(s['pattern'],v)):
        raise ValueError('Invalid string or color')

def invoke(key,args):
    validate(args,TOOLS[key]['inputSchema'])
    pid=str(args.get('pid','')) or args.get('project','').split('-')[0]
    live=[]
    for marker in ROOT.glob('*/alive'):
        try:
            if marker.parent.name.isdigit() and time.time()-marker.stat().st_mtime<5:
                live.append(marker.parent.name)
        except FileNotFoundError:
            pass
    if not pid and len(live)==1:
        pid=live[0]
    if pid not in live:
        raise RuntimeError('Choose a running Pixelorama PID: '+str(live) if live else 'Open Pixelorama with PixeloramaMCP enabled')
    ticket=uuid.uuid4().hex
    path=ROOT/pid/(ticket+'.req')
    out=path.with_suffix('.req.out')
    tmp=path.with_suffix('.part')
    try:
        tmp.write_text(json.dumps(dict(tool=key,args=args,expires=time.time()+6),ensure_ascii=False),encoding='utf8')
        path.touch(exist_ok=False)
        deadline=time.monotonic()+(45 if key=='export' else 10)
        while time.monotonic()<deadline:
            if out.with_suffix('.done').exists():
                result=json.loads(out.read_text(encoding='utf8'))
                if not isinstance(result,dict) or 'error' in result:
                    raise RuntimeError((result or {}).get('error','Extension failed'))
                if key=='export':
                    folder=ROOT/'exports'/ticket
                    if not (folder/'sheet.png').is_file() or len(list(folder.glob('frame_*.png')))!=result['frames']:
                        raise RuntimeError('Incomplete export')
                    (folder/'animation.json').write_text(json.dumps(result,ensure_ascii=False,indent=2),encoding='utf8')
                return result
            time.sleep(.03)
        raise TimeoutError('No reply. Check status before retrying edits.')
    finally:
        for f in (path,tmp,out,out.with_suffix('.done')):
            f.unlink(missing_ok=True)

def respond(msg):
    method=msg['method']
    if method=='initialize':
        version=msg['params']['protocolVersion']
        return dict(protocolVersion=version if version in ('2024-11-05','2025-03-26','2025-06-18','2025-11-25') else '2025-06-18',
                    capabilities={'tools':{}},serverInfo=dict(name='pixelorama',version='1.0.0'))
    if method=='ping':
        return {}
    if method=='tools/list':
        return {'tools':list(TOOLS.values())}
    if method=='tools/call':
        try:
            params=msg['params']
            key=params['name'].removeprefix('pixelorama_')
            data=invoke(key,params.get('arguments',{}))
            if key=='preview':
                return dict(content=[dict(type='image',mimeType='image/png',data=data['png'])])
            return dict(content=[dict(type='text',text=json.dumps(data,ensure_ascii=False))])
        except Exception as exc:
            return dict(isError=True,content=[dict(type='text',text=str(exc))])
    raise LookupError(method)

if __name__=='__main__':
    for line in sys.stdin.buffer:
        reply={'jsonrpc':'2.0','id':None}
        try:
            msg=json.loads(line)
            if 'id' not in msg:
                continue
            reply['id']=msg['id']
            reply['result']=respond(msg)
        except Exception as exc:
            reply['error']=dict(code=-32601 if isinstance(exc,LookupError) else -32603,message=str(exc))
        sys.stdout.buffer.write((json.dumps(reply)+'\n').encode())
        sys.stdout.buffer.flush()
