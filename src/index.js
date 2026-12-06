const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET,POST,OPTIONS",
  "Access-Control-Allow-Headers": "Content-Type,Authorization",
  "Content-Type": "application/json; charset=utf-8"
};

function json(data, status = 200) {
  return new Response(JSON.stringify(data), { status, headers: corsHeaders });
}
function unauthorized() { return json({ ok: false, error: "Unauthorized" }, 401); }
async function sha256(value) {
  const bytes = new TextEncoder().encode(value);
  const digest = await crypto.subtle.digest("SHA-256", bytes);
  return [...new Uint8Array(digest)].map(b => b.toString(16).padStart(2, "0")).join("");
}
function makeKey() {
  const bytes = crypto.getRandomValues(new Uint8Array(18));
  const raw = [...bytes].map(b => b.toString(16).padStart(2, "0")).join("").toUpperCase();
  return "IOSVIP-" + raw.match(/.{1,6}/g).join("-");
}
function isAdmin(request, env) {
  const auth = request.headers.get("Authorization") || "";
  return Boolean(env.ADMIN_TOKEN) && auth === `Bearer ${env.ADMIN_TOKEN}`;
}
function validDevice(value) {
  return typeof value === "string" && value.length >= 8 && value.length <= 128;
}

export default {
  async fetch(request, env) {
    if (request.method === "OPTIONS") return new Response(null, { headers: corsHeaders });
    const url = new URL(request.url);
    const path = url.pathname;

    if (path === "/health" && request.method === "GET") {
      return json({ ok: true, service: "IOSVIP Key API", version: "1.0.0" });
    }

    if (path === "/api/verify" && request.method === "POST") {
      try {
        const body = await request.json();
        const key = String(body.key || "").trim().toUpperCase();
        const deviceId = String(body.deviceId || "");
        if (!key || !validDevice(deviceId)) {
          return json({ ok: false, status: "invalid_request", message: "Thiếu key hoặc deviceId không hợp lệ." }, 400);
        }
        const keyHash = await sha256(key);
        const row = await env.DB.prepare(
          "SELECT id, expires_at, revoked, device_id FROM keys WHERE key_hash = ?"
        ).bind(keyHash).first();

        if (!row) return json({ ok: true, valid: false, status: "not_found", message: "Key không tồn tại." });
        if (row.revoked) return json({ ok: true, valid: false, status: "revoked", message: "Key đã bị thu hồi." });
        if (row.expires_at !== null && row.expires_at <= Math.floor(Date.now() / 1000)) {
          return json({ ok: true, valid: false, status: "expired", message: "Key đã hết hạn." });
        }
        if (row.device_id && row.device_id !== deviceId) {
          return json({ ok: true, valid: false, status: "device_mismatch", message: "Key đã được kích hoạt trên thiết bị khác." });
        }
        if (!row.device_id) {
          await env.DB.prepare(
            "UPDATE keys SET device_id = ?, activated_at = ? WHERE id = ? AND device_id IS NULL"
          ).bind(deviceId, Math.floor(Date.now() / 1000), row.id).run();
          const latest = await env.DB.prepare("SELECT device_id FROM keys WHERE id = ?").bind(row.id).first();
          if (latest.device_id !== deviceId) {
            return json({ ok: true, valid: false, status: "device_mismatch", message: "Key vừa được kích hoạt trên thiết bị khác." });
          }
        }
        return json({
          ok: true, valid: true, status: "active",
          expiresAt: row.expires_at,
          message: "Kích hoạt thành công."
        });
      } catch {
        return json({ ok: false, error: "Bad request" }, 400);
      }
    }

    if (path.startsWith("/api/admin/")) {
      if (!isAdmin(request, env)) return unauthorized();

      if (path === "/api/admin/keys" && request.method === "GET") {
        const { results } = await env.DB.prepare(
          "SELECT id, label, key_hint, created_at, expires_at, activated_at, device_id, revoked FROM keys ORDER BY created_at DESC LIMIT 200"
        ).all();
        return json({ ok: true, keys: results });
      }

      if (path === "/api/admin/keys" && request.method === "POST") {
        try {
          const body = await request.json();
          const days = body.days === "permanent" ? null : Number(body.days);
          const label = String(body.label || "IOSVIP").slice(0, 60);
          if (days !== null && (!Number.isInteger(days) || days < 1 || days > 3650)) {
            return json({ ok: false, error: "days phải từ 1 đến 3650 hoặc 'permanent'." }, 400);
          }
          const key = makeKey();
          const keyHash = await sha256(key);
          const now = Math.floor(Date.now() / 1000);
          const expiresAt = days === null ? null : now + days * 86400;
          const hint = key.slice(-9);
          await env.DB.prepare(
            "INSERT INTO keys (key_hash, key_hint, label, created_at, expires_at, revoked) VALUES (?, ?, ?, ?, ?, 0)"
          ).bind(keyHash, hint, label, now, expiresAt).run();
          return json({ ok: true, key, expiresAt, message: "Hãy sao chép key ngay; server chỉ lưu hash." }, 201);
        } catch {
          return json({ ok: false, error: "Không thể tạo key." }, 500);
        }
      }

      const revokeMatch = path.match(/^\/api\/admin\/keys\/(\d+)\/revoke$/);
      if (revokeMatch && request.method === "POST") {
        await env.DB.prepare("UPDATE keys SET revoked = 1 WHERE id = ?").bind(Number(revokeMatch[1])).run();
        return json({ ok: true, message: "Đã thu hồi key." });
      }
      return json({ ok: false, error: "Admin route not found" }, 404);
    }

    if (path === "/" && request.method === "GET") return new Response(ADMIN_HTML, {
      headers: { "Content-Type": "text/html; charset=utf-8" }
    });
    return json({ ok: false, error: "Not found" }, 404);
  }
};

const ADMIN_HTML = `<!doctype html>
<html lang="vi"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>IOSVIP Key Admin</title>
<style>
*{box-sizing:border-box}body{margin:0;padding:22px;background:#090817;color:#f5f1ff;font:15px Arial}
main{max-width:900px;margin:auto}.card{background:#17132b;border:1px solid #7046c9;border-radius:18px;padding:18px;margin:14px 0;box-shadow:0 0 24px #6938a522}
h1{color:#c5a4ff;margin:0 0 6px}small,.muted{color:#aaa}input,select,button{font:inherit;border-radius:10px;padding:12px;border:1px solid #57417f;background:#0d0b1b;color:white}
input{width:100%;margin:6px 0 12px}button{background:linear-gradient(90deg,#6335e9,#9b45f5);border:0;font-weight:bold;cursor:pointer;margin:4px 4px 4px 0}
.row{display:flex;gap:10px;flex-wrap:wrap}.row>*{flex:1;min-width:130px}.key{word-break:break-all;color:#ffe17a;font-weight:bold}
table{width:100%;border-collapse:collapse;font-size:13px}td,th{text-align:left;padding:10px 6px;border-bottom:1px solid #33284d}th{color:#c5a4ff}
.bad{color:#ff8b8b}.good{color:#6ee7a2}.scroll{overflow:auto}
</style></head><body><main>
<h1>👑 IOSVIP KEY SERVER</h1><small>Admin dashboard · Quản lý key kích hoạt ứng dụng</small>
<section class="card"><h3>Đăng nhập Admin</h3><label>Admin token</label><input id="token" type="password" placeholder="Nhập ADMIN_TOKEN đã cấu hình trên Cloudflare"><button onclick="loadKeys()">Đăng nhập / tải danh sách</button><p id="status" class="muted">Chưa kết nối.</p></section>
<section class="card"><h3>Tạo key mới</h3><div class="row"><div><label>Thời hạn</label><select id="days"><option value="1">1 ngày</option><option value="7">7 ngày</option><option value="30" selected>30 ngày</option><option value="90">90 ngày</option><option value="365">365 ngày</option><option value="permanent">Vĩnh viễn</option></select></div><div><label>Ghi chú</label><input id="label" value="IOSVIP" /></div></div><button onclick="createKey()">＋ Tạo key</button><p id="newkey" class="key"></p></section>
<section class="card"><div class="row"><h3>Danh sách key</h3><button onclick="loadKeys()">↻ Làm mới</button></div><div class="scroll"><table><thead><tr><th>ID / Ghi chú</th><th>Đuôi key</th><th>Trạng thái</th><th>Thiết bị</th><th>Thao tác</th></tr></thead><tbody id="keys"><tr><td colspan="5" class="muted">Đăng nhập để xem key.</td></tr></tbody></table></div></section>
</main><script>
const $=id=>document.getElementById(id);
function auth(){return {Authorization:'Bearer '+$('token').value,'Content-Type':'application/json'}}
async function loadKeys(){try{let r=await fetch('/api/admin/keys',{headers:auth()});let d=await r.json();if(!r.ok)throw Error(d.error||'Lỗi đăng nhập');$('status').textContent='Kết nối thành công · '+d.keys.length+' key';$('keys').innerHTML=d.keys.map(k=>{let s=k.revoked?'Đã thu hồi':(k.expires_at&&k.expires_at<Date.now()/1000?'Hết hạn':(k.device_id?'Đã kích hoạt':'Chưa kích hoạt'));return '<tr><td>#'+k.id+'<br>'+esc(k.label)+'</td><td>'+esc(k.key_hint)+'</td><td class="'+(k.revoked?'bad':'good')+'">'+s+'</td><td>'+ (k.device_id?'Đã liên kết':'Chưa liên kết')+'</td><td>'+(k.revoked?'—':'<button onclick="revokeKey('+k.id+')">Thu hồi</button>')+'</td></tr>'}).join('')||'<tr><td colspan="5">Chưa có key</td></tr>'}catch(e){$('status').textContent=e.message}}
async function createKey(){try{let r=await fetch('/api/admin/keys',{method:'POST',headers:auth(),body:JSON.stringify({days:$('days').value==='permanent'?'permanent':Number($('days').value),label:$('label').value})});let d=await r.json();if(!r.ok)throw Error(d.error);$('newkey').textContent=d.key+'  (hãy lưu lại ngay)';await loadKeys()}catch(e){$('status').textContent=e.message}}
async function revokeKey(id){if(!confirm('Thu hồi key #'+id+'?'))return;try{let r=await fetch('/api/admin/keys/'+id+'/revoke',{method:'POST',headers:auth()});let d=await r.json();if(!r.ok)throw Error(d.error);await loadKeys()}catch(e){$('status').textContent=e.message}}
function esc(s){return String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]))}
</script></body></html>`;
