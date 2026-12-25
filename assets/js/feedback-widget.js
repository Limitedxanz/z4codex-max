
(function () {
  const panel = document.getElementById('easyDonateLeaderboard');
  const close = document.getElementById('easyDonateLeaderboardClose');
  const list = document.getElementById('easyDonateLeaderboardList');
  const updated = document.getElementById('easyDonateLeaderboardUpdated');
  if (!panel || !list) return;

  if (close) {
    const dismissLeaderboard = function (event) {
      if (event) { event.preventDefault(); event.stopPropagation(); }
      panel.classList.add('is-closed');
      panel.setAttribute('hidden', '');
      close.setAttribute('aria-expanded', 'false');
    };
    close.addEventListener('click', dismissLeaderboard);
    close.addEventListener('touchend', function (event) {
      /* Some mobile browsers fail to synthesize click when overlays intercept touch. */
      dismissLeaderboard(event);
    }, { passive: false });
  }

  const money = new Intl.NumberFormat('th-TH', { maximumFractionDigits: 0 });

  function extractPayload(json) {
    if (json && json.data && Array.isArray(json.data.histories)) return json.data;
    if (json && Array.isArray(json.histories)) return json;
    return null;
  }

  async function fetchPage(page) {
    const response = await fetch('/api/easydonate?page=' + page, {
      method: 'GET',
      headers: { 'Accept': 'application/json' },
      cache: 'no-store'
    });
    const json = await response.json().catch(function () { return {}; });
    if (!response.ok) {
      throw new Error((json && json.error) || ('โหลดข้อมูลไม่สำเร็จ (' + response.status + ')'));
    }
    const payload = extractPayload(json);
    if (!payload) throw new Error('รูปแบบข้อมูลจาก EasyDonate ไม่ตรงตามที่คาดไว้');
    return payload;
  }

  async function loadLeaderboard() {
    list.innerHTML = '<div class="ed-state">กำลังโหลดอันดับผู้สนับสนุน...</div>';
    try {
      const first = await fetchPage(1);
      const totalPages = Math.max(1, Math.min(20, Number(first.totalPage) || 1));
      let histories = Array.isArray(first.histories) ? first.histories.slice() : [];
      for (let page = 2; page <= totalPages; page++) {
        const next = await fetchPage(page);
        if (Array.isArray(next.histories)) histories = histories.concat(next.histories);
      }

      const donors = new Map();
      histories.forEach(function (item) {
        if (!item || String(item.status || '').toUpperCase() !== 'SUCCESS') return;
        const name = String(item.donatorName || '').trim();
        const amount = Number(item.amount);
        if (!name || !Number.isFinite(amount) || amount <= 0) return;
        const key = name.toLocaleLowerCase();
        const donor = donors.get(key) || {name:name, amount:0};
        donor.amount += amount;
        donors.set(key, donor);
      });

      const ranked = Array.from(donors.values())
        .sort(function(a,b){return b.amount-a.amount || a.name.localeCompare(b.name);})
        .slice(0,4);

      if (!ranked.length) {
        list.innerHTML = '<div class="ed-state">ยังไม่มีรายการบริจาคที่สำเร็จ</div>';
        updated.textContent = 'อัปเดตล่าสุด: ' + new Date().toLocaleTimeString('th-TH');
        return;
      }

      const leaderAmount = ranked[0].amount;
      list.replaceChildren();
      ranked.forEach(function(donor,index) {
        const rank=index+1;
        const card=document.createElement('article');
        card.className='ed-card ed-rank-'+rank;
        const top=document.createElement('div');top.className='ed-topline';
        const badge=document.createElement('span');badge.className='ed-rank';badge.textContent=String(rank);
        const name=document.createElement('span');name.className='ed-name';name.textContent=donor.name;name.title=donor.name;
        const amount=document.createElement('span');amount.className='ed-amount';amount.textContent='฿'+money.format(donor.amount);
        top.append(badge,name,amount);
        const track=document.createElement('div');track.className='ed-track';
        const bar=document.createElement('div');bar.className='ed-bar';
        bar.style.width=Math.max(0,Math.min(100,donor.amount/leaderAmount*100))+'%';
        track.appendChild(bar);
        const note=document.createElement('div');note.className='ed-note';
        note.textContent=rank===1?'ผู้สนับสนุนอันดับ 1':'ห่างกับอันดับ 1 อยู่ ฿'+money.format(Math.max(0,leaderAmount-donor.amount));
        card.append(top,track,note);list.appendChild(card);
      });
      updated.textContent='อัปเดตล่าสุด: '+new Date().toLocaleTimeString('th-TH');
    } catch(error) {
      list.innerHTML='';
      const state=document.createElement('div');state.className='ed-state';
      state.textContent=error && error.message ? error.message : 'ไม่สามารถโหลดอันดับผู้สนับสนุนได้';
      list.appendChild(state);
      updated.textContent='จะลองใหม่อัตโนมัติ';
    }
  }

  loadLeaderboard();
  window.setInterval(loadLeaderboard,60000);
})();
