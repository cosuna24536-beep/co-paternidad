import base64
import subprocess
import urllib.request
import json

script = """
import { Pool } from 'pg';
import bcrypt from 'bcryptjs';

async function main() {
  const pool = new Pool({ connectionString: process.env.DATABASE_URL });
  const hash = await bcrypt.hash('REDACTED!', 10);
  const sql = `UPDATE users SET password_hash = '${hash}' WHERE email IN ('google.reviewer@coparenting.mx', 'reviewer@coparentingmx.test') RETURNING email, password_hash;`;
  const res = await pool.query(sql);
  console.log('SUCCESS_UPDATE:', JSON.stringify(res.rows, null, 2));
  await pool.end();
}
main().catch(err => { console.error('FAIL:', err); process.exit(1); });
"""

b64 = base64.b64encode(script.encode('utf-8')).decode('ascii')
remote_cmd = f"echo '{b64}' | base64 -d | docker exec -i coparenting-api node --input-type=module"
p = subprocess.run(['ssh', 'codex-servidor', remote_cmd], capture_output=True, text=True)
print('STDOUT:', p.stdout)
print('STDERR:', p.stderr)

# Validar login
url = 'https://coparenting-api.caalisolutions.com/auth/login'
headers = {
    'Content-Type': 'application/json',
    'User-Agent': 'Dart/3.5 (dart:io)'
}
data = json.dumps({'email': 'google.reviewer@coparenting.mx', 'password': 'REDACTED!'}).encode('utf-8')
req = urllib.request.Request(url, data=data, headers=headers)
try:
    with urllib.request.urlopen(req) as resp:
        res = json.loads(resp.read().decode('utf-8'))
        print('LOGIN SUCCESS! User:', res['user']['email'], 'Token len:', len(res['token']))
except Exception as e:
    print('LOGIN FAILED:', e)

