/// Compact, zero-dependency HTML/JS Computer Browser Counter Desk served directly
/// by the Host Vyavahaar device over local Wi-Fi / Mobile Hotspot.
/// Connects live over WebSocket so entries made on any laptop/PC browser
/// immediately appear on all paired Android/Desktop devices.
String buildBrowserDeskHtml({required String pin}) {
  return '''<!DOCTYPE html>
<html lang="hi">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>Vyavahaar • Live Counter</title>
  <style>
    :root { --bg:#F4EFE7; --card:#FFFFFF; --text:#1F3352; --muted:#64748B; --pri:#C05A2B; --mila:#15803D; --diya:#B91C1C; --bdr:#E2E8F0; }
    * { box-sizing:border-box; font-family: system-ui, -apple-system, sans-serif; }
    body { margin:0; background:var(--bg); color:var(--text); }
    .wrap { max-width:960px; margin:0 auto; padding:16px; display:grid; grid-template-columns:1fr 1fr; gap:16px; }
    @media (max-width:720px) { .wrap { grid-template-columns:1fr; } }
    .hdr { background:#1F3352; color:#fff; padding:14px 18px; display:flex; justify-content:space-between; align-items:center; }
    .badge { background:rgba(255,255,255,0.16); padding:4px 10px; border-radius:14px; font-size:12px; font-weight:700; }
    .card { background:var(--card); border:1px solid var(--bdr); border-radius:16px; padding:16px; }
    h2 { margin:0 0 12px; font-size:17px; }
    label { display:block; font-size:12px; font-weight:700; color:var(--muted); margin:10px 0 4px; }
    input, select { width:100%; padding:10px 12px; border:1px solid var(--bdr); border-radius:10px; font-size:15px; background:#F8FAFC; color:var(--text); }
    .dir { display:flex; gap:8px; margin-bottom:6px; }
    .dir button { flex:1; padding:10px; border-radius:10px; border:1px solid var(--bdr); background:#F8FAFC; font-weight:800; cursor:pointer; }
    .dir button.active-mila { background:#E2F5EB; color:var(--mila); border-color:var(--mila); }
    .dir button.active-diya { background:#FCE9E7; color:var(--diya); border-color:var(--diya); }
    .chips { display:flex; flex-wrap:wrap; gap:6px; margin-top:8px; }
    .chip { padding:6px 11px; border-radius:14px; border:1px solid #F2D2C3; background:#FDF3EE; color:var(--pri); font-weight:800; cursor:pointer; font-size:13px; }
    .save { width:100%; margin-top:14px; padding:13px; border:none; border-radius:12px; background:var(--pri); color:#fff; font-size:16px; font-weight:800; cursor:pointer; }
    .feed-item { padding:10px 0; border-bottom:1px solid var(--bdr); display:flex; justify-content:space-between; align-items:center; }
    .feed-item:last-child { border-bottom:none; }
    .amt-mila { color:var(--mila); font-weight:800; }
    .amt-diya { color:var(--diya); font-weight:800; }
    .msg { font-size:12.5px; font-weight:700; color:var(--mila); margin-top:8px; min-height:18px; }
  </style>
</head>
<body>
  <div class="hdr">
    <strong>व्यवहार • Vyavahaar Counter</strong>
    <span class="badge" id="status">Connecting...</span>
  </div>
  <div class="wrap">
    <div class="card">
      <h2>शगुन एंट्री / Shagun Entry</h2>
      <div class="dir">
        <button id="btnMila" class="active-mila" onclick="setDir('received')">मिला (Received)</button>
        <button id="btnDiya" onclick="setDir('given')">दिया (Given)</button>
      </div>
      <label>कार्यक्रम / Event</label>
      <select id="eventId"><option value="">-- All / General --</option></select>
      <label>पूरा नाम / Name *</label>
      <input id="name" placeholder="उदा. रमेश शर्मा" />
      <label>गाँव / शहर (Village / City)</label>
      <input id="village" placeholder="उदा. सीकर" />
      <label>राशि / Amount (₹) *</label>
      <input id="amount" type="number" placeholder="501" />
      <div class="chips">
        <button class="chip" onclick="setAmt(101)">₹101</button>
        <button class="chip" onclick="setAmt(201)">₹201</button>
        <button class="chip" onclick="setAmt(251)">₹251</button>
        <button class="chip" onclick="setAmt(501)">₹501</button>
        <button class="chip" onclick="setAmt(1100)">₹1,100</button>
        <button class="chip" onclick="setAmt(2100)">₹2,100</button>
      </div>
      <label>मोबाइल (Mobile - Optional)</label>
      <input id="phone" type="tel" placeholder="9876543210" />
      <button class="save" onclick="submitEntry()">सेव करें व सिंक / Save</button>
      <div class="msg" id="msg"></div>
    </div>

    <div class="card">
      <h2>लाइव बही / Live Feed</h2>
      <div id="feed">Loading...</div>
    </div>
  </div>
  <script>
    const PIN = ${pin == '' ? "''" : "'$pin'"};
    let dir = 'received';
    let ws = null;

    function setDir(d) {
      dir = d;
      document.getElementById('btnMila').className = d === 'received' ? 'active-mila' : '';
      document.getElementById('btnDiya').className = d === 'given' ? 'active-diya' : '';
    }
    function setAmt(a) { document.getElementById('amount').value = a; }

    async function refreshFeed() {
      try {
        const res = await fetch('/api/feed?pin=' + encodeURIComponent(PIN));
        const data = await res.json();
        const sel = document.getElementById('eventId');
        const cur = sel.value;
        sel.innerHTML = '<option value="">-- General --</option>' +
          (data.events || []).map(e => `<option value="\${e.id}">\${e.title} (\${e.event_date})</option>`).join('');
        sel.value = cur;
        const feed = document.getElementById('feed');
        if (!data.recentEntries || data.recentEntries.length === 0) {
          feed.innerHTML = '<div style="color:#64748B;font-size:13px">No entries yet</div>';
        } else {
          feed.innerHTML = data.recentEntries.map(r => {
            const isMila = r.direction === 'received' || r.direction === 'mila';
            const rs = Math.round((r.amount_paise || 0) / 100);
            const sub = [r.person_village, r.event_title, r.transaction_date].filter(Boolean).join(' • ');
            return `<div class="feed-item">
              <div><strong>\${r.person_name || '—'}</strong><div style="font-size:11.5px;color:#64748B">\${sub}</div></div>
              <span class="\${isMila ? 'amt-mila' : 'amt-diya'}">\${isMila ? '+' : '-'}₹\${rs}</span>
            </div>`;
          }).join('');
        }
      } catch (e) {}
    }

    function connectWs() {
      const proto = location.protocol === 'https:' ? 'wss://' : 'ws://';
      const url = proto + location.host + '/ws?pin=' + encodeURIComponent(PIN) + '&deviceName=Computer+Browser&deviceId=browser_' + Math.random().toString(36).slice(2,8);
      ws = new WebSocket(url);
      ws.onopen = () => {
        document.getElementById('status').textContent = 'Live Connected';
        refreshFeed();
      };
      ws.onmessage = () => refreshFeed();
      ws.onclose = () => {
        document.getElementById('status').textContent = 'Reconnecting...';
        setTimeout(connectWs, 2500);
      };
    }

    async function submitEntry() {
      const name = document.getElementById('name').value.trim();
      const amount = parseInt(document.getElementById('amount').value.trim(), 10) || 0;
      if (!name || amount <= 0) {
        document.getElementById('msg').textContent = 'Enter name & amount';
        return;
      }
      const res = await fetch('/api/entry?pin=' + encodeURIComponent(PIN), {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          personName: name,
          village: document.getElementById('village').value.trim(),
          phone: document.getElementById('phone').value.trim(),
          eventId: document.getElementById('eventId').value,
          direction: dir,
          amountRupees: amount
        })
      });
      if (res.ok) {
        document.getElementById('name').value = '';
        document.getElementById('village').value = '';
        document.getElementById('amount').value = '';
        document.getElementById('phone').value = '';
        document.getElementById('msg').textContent = 'Saved & Synced!';
        document.getElementById('name').focus();
        refreshFeed();
      } else {
        document.getElementById('msg').textContent = 'Save failed';
      }
    }

    connectWs();
    refreshFeed();
  </script>
</body>
</html>''';
}
