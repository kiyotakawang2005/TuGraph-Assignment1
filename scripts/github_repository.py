"""通过本机 Git Credential Manager 创建本作业仓库；不打印或保存令牌。"""
import json
import subprocess
import urllib.request
import urllib.error

OWNER = 'kiyotakawang2005'
NAME = 'TuGraph-Assignment1'
credential = subprocess.run(['git', 'credential-manager', 'get'],
    input=f'protocol=https\nhost=github.com\nusername={OWNER}\n\n',
    text=True, capture_output=True, check=True)
fields = dict(line.split('=',1) for line in credential.stdout.splitlines() if '=' in line)
# 使用本机已配置代理；未将凭据传入命令行或URL。
opener = urllib.request.build_opener(urllib.request.ProxyHandler({'https':'http://127.0.0.1:7890'}))
def api(path, body=None):
    request = urllib.request.Request('https://api.github.com'+path,
        data=None if body is None else json.dumps(body).encode(),
        headers={'Authorization':'Bearer '+fields['password'], 'User-Agent':NAME,
                 'Accept':'application/vnd.github+json','Content-Type':'application/json'})
    with opener.open(request, timeout=60) as response:
        return json.load(response)
user = api('/user')
if user['login'] != OWNER:
    raise RuntimeError('Authenticated GitHub account differs from authorized owner')
try:
    repo = api(f'/repos/{OWNER}/{NAME}')
except urllib.error.HTTPError as error:
    if error.code != 404:
        raise
    repo = api('/user/repos', {'name':NAME,'private':False,
        'description':'TuGraph 图数据库实践作业：Windows部署、CSV导入、CRUD、聚合查询及真实截图',
        'auto_init':False})
if repo['owner']['login'] != OWNER or repo['private']:
    raise RuntimeError('Repository owner or visibility differs from authorization')
print(json.dumps({'html_url':repo['html_url'],'private':repo['private'],
                  'size':repo['size'],'default_branch':repo['default_branch']},ensure_ascii=False))
