/* ======== #95 review console proposals ========
   #95a  window, two sections: GitHub (⌘1) and Agents (⌘2); opens on GitHub's Needs-check inbox
   #95b  window, Review home: Review (⌘1) merges what waits on Martin, then GitHub (⌘2) and Agents (⌘3)
   #95c  window, 95a plus a read-only Activity group in the section panel (click opens the chat in the popover)
   #95d  popover chat page with the icon-only Open in Hermes Desktop button (tooltip shown)
   #95d-states  the conversation row's context menu with Open in Hermes Desktop; the header's window button
   Real data read 2026-12-07 09:20 (-03): Work board via gh (no item in Needs check), caduceus run list (no run
   running or failed), ~/.hermes/state.db titles (V2 is the only conversation with a live run). */
P.desk = '<path d="M13 4h7v7"/><path d="m20 4-9 9"/><path d="M18 14v6H4V6h6"/>';
P.window = '<rect x="3" y="5" width="18" height="14"/><path d="M3 9h18"/>';
P.review = '<path d="M5 4h14v16H5z"/><path d="m8.5 12 2.5 2.5 4.5-5"/>';
P.chevl = '<path d="m15 6-6 6 6 6"/>';
P.trash = '<path d="M5 7h14M10 7V4h4v3M7 7l1 13h8l1-13"/>';
P.tag = '<path d="M4 4h8l8 8-8 8-8-8z"/><circle cx="8.5" cy="8.5" r="1.3"/>';
P.pinoff = '<path d="M9 4h6l-1 6 3 3H7l3-3zM12 13v7M4 4l16 16"/>';

const RC = {
  /* Work board, 2026-12-07: 0 Needs check; open = 60 Todo, 3 Ready, 4 In progress */
  open: 67, todo: 60, ready: 3, prog: 4,
  /* what waits on Martin today, newest first (local times, -03) */
  review: [
    {id:'v2', kind:'chat', title:'V2', time:'09:20', l2:'App · 401 messages · run in progress', tag:'run'},
    {id:'r48', kind:'run', title:'hermes-relay#48 Remove the terminal route, the term helper and the jobs routes', time:'Sun', l2:'run_hermes-relay-issue-48 · opus · 5 min', tag:'done'},
    {id:'r91', kind:'run', title:'#91 Remove the terminal drawer (Hermes Desktop has a terminal)', time:'Sun', l2:'run_trismegistus-mac-issue-91 · opus · 14 min', tag:'done'},
    {id:'i95', kind:'issue', title:'Window becomes the review console (GitHub, Agents); chat stays in the popover with Open in Hermes Desktop', time:'Sun', l2:'trismegistus-mac#95 · P1', tag:'design'},
    {id:'i80', kind:'issue', title:'GitHub view: Releases (read and confirm release PRs)', time:'21 Nov', l2:'trismegistus-mac#80 · P1', tag:'design'},
    {id:'h5', kind:'issue', title:'Optional: router DHCP DNS -> AdGuard (192.168.100.76), 1.1.1.1 secondary', time:'26 Oct', l2:'homelab#5 · P2', tag:'decision'},
  ],
  run91: {
    run:'run_trismegistus-mac-issue-91', issue:91,
    sub:'success · delegate · opus · finished Sun 20:45 · 138 turns · 14 min · optiplex',
    result:'The terminal drawer, Jobs, Commands, the model and effort menus, the context meter and the handoff sheet are all removed, and every gate passes. Nothing is committed; that’s yours.',
    steps:['Remove the terminal drawer, Jobs, Commands, model/effort menus, context meter, handoff sheet; SPEC and README: Kit 312 tests on the Mac (304 Linux) pass, UI 140 tests, 0 failures, mac-build 0 warnings, check-tokens ok.',
      'Unpairing and Settings no longer mention the terminal: verified, no further edit.'],
  },
  /* popover: App tab, real titles from state.db (api_server), ages from 2026-12-07 09:20 */
  pinned: [
    {t:'Workflow refiner', a:'15 h'}, {t:'Mac os app', a:'11 d'}, {t:'lab maintenance', a:'13 d'}, {t:'Trismegistus', a:'16 d'},
  ],
  convs: [
    {t:'V2', a:'now', run:true}, {t:'y-gamma', a:'13 h'}, {t:'Relay latency between two devices', a:'4 d'},
  ],
};

function rcTag(kind) {
  const T = {
    run: ['run', 'ring', 'Run'], done: ['done', 'check', 'Done'], approval: ['approval', 'diamond', 'Approval'],
    failed: ['failed', 'cross', 'Failed'], design: ['wait', 'eye', 'Design'], decision: ['wait', 'eye', 'Decision'],
  }[kind];
  return `<span class="stk stk-${T[0]}"><span class="g">${ic(T[1])}</span><span class="w">${T[2]}</span></span>`;
}
const RC_FR = '<span class="fr" aria-hidden="true"><i class="nd tl"></i><i class="nd tr"></i><i class="nd bl"></i><i class="nd br"></i></span>';
function rcRow(it, sel) {
  const av = it.kind === 'chat' ? '<span class="av av-app" aria-hidden="true">T</span>'
    : `<span class="av av-app" aria-hidden="true">${ic(it.kind === 'run' ? 'agents' : 'pr')}</span>`;
  return `<button class="row is-strong ${sel ? 'is-sel on-dark' : ''}" type="button">${av}
    <span class="row-body"><span class="hatch" aria-hidden="true"></span>
      <span class="row-l1"><span class="row-title od-truncate">${esc(it.title)}</span><span class="row-time num">${esc(it.time)}</span></span>
      <span class="row-l2"><span class="row-prev od-truncate num">${esc(it.l2)}</span>${rcTag(it.tag)}</span></span>${RC_FR}</button>`;
}
function rcDetailHead(icon, t, sub, acts) {
  return `<header class="dt-head">
      <span class="av av-app" aria-hidden="true">${ic(icon)}</span>
      <div class="dt-ttl"><span class="t1"><span class="od-truncate">${esc(t)}</span></span><span class="t2 od-truncate num">${esc(sub)}</span></div>
      <div class="dt-acts">${acts}</div>
      <div class="dt-tools">
        <button class="ib" type="button" aria-label="Settings">${ic('sliders')}</button>
        <button class="ib" type="button" aria-label="More actions">${ic('more')}</button>
      </div>
    </header>
    <div class="dt-rule" aria-hidden="true"><i class="m"></i><i class="y"></i><i class="g"></i><i class="hz"></i></div>`;
}
function rcPanel(sections, activity) {
  const srow = s => `<button class="srow ${s.cur ? 'is-kind' : ''}" type="button" ${s.cur ? 'aria-current="page"' : ''}>${ic(s.icon)}<span class="lbl">${s.label}</span>${s.count != null ? `<span class="cnt num">${s.count}</span>` : ''}<span class="rc-key num">${s.key}</span></button>`;
  const act = activity ? `<div class="rc-act">
      <div class="sp-lbl"><span>// Activity</span><i class="ln"></i><span class="num">01</span></div>
      <button class="srow rc-arow" type="button" data-tip="Opens the chat in the popover">${ic('app')}<span class="lbl">V2</span><span class="stk go stk-run" role="img" aria-label="Run in progress"><span class="g">${ic('ring')}</span></span><span class="rc-age num">now</span></button>
    </div>` : '';
  return `
    <div class="sp-top"><div class="lights" aria-hidden="true"><i></i><i></i><i></i></div>
      <button class="ib" type="button" aria-label="Hide sidebar">${ic('sidebar')}</button></div>
    <div class="sp-lbl"><span>// Trismegistus</span><i class="ln"></i><span class="num">v0.9</span></div>
    <nav class="sp-tree" aria-label="Sections">${sections.map(srow).join('')}${act}</nav>
    <div class="sp-id">
      <span class="dev-av" aria-hidden="true">${ic('laptop')}</span>
      <div class="idw"><span class="name">macbook</span><span class="link"><span class="dot" aria-hidden="true"></span><span class="od-truncate num">linked · hermes.lab.x-muramasa.dev · 38 ms</span></span></div>
      <button class="ib" type="button" aria-label="Device menu">${ic('more')}</button>
    </div>`;
}

function rcWin(v) {
  const review = v === '95b';
  const win = createWin('a3', false, review ? 'agents' : 'github-check');
  const $ = s => win.querySelector(s);
  const sp = $('.sp');
  sp.innerHTML = review
    ? rcPanel([{icon:'review', label:'Review', count:6, key:'⌘1', cur:true}, {icon:'pr', label:'GitHub', count:0, key:'⌘2'}, {icon:'agents', label:'Agents', count:0, key:'⌘3'}], false)
    : rcPanel([{icon:'pr', label:'GitHub', count:0, key:'⌘1', cur:true}, {icon:'agents', label:'Agents', count:0, key:'⌘2'}], v === '95c');
  const title = $('.lc-title'), tools = $('.lc-tools'), scroll = $('.lc-scroll'), dt = $('.dt');
  const input = $('.lc-search input');
  if (review) {
    title.innerHTML = '<span class="lbl3">// Review</span><span class="big">6</span>';
    tools.hidden = true; tools.innerHTML = '';
    input.placeholder = 'Filter';
    scroll.innerHTML = `<div class="lsh" role="presentation"><span>// Waiting on you</span><i class="ln"></i><span class="n num">06</span></div>` +
      RC.review.map(it => rcRow(it, it.id === 'r91')).join('');
    const r = RC.run91;
    const acts = `<button class="btn btn-line" type="button">Open issue #${r.issue} ${ic('ext')}</button>
      <button class="ib" type="button" aria-label="Transcript">${ic('lines')}</button>`;
    dt.innerHTML = rcDetailHead('agents', r.run, r.sub, acts) + `<div class="dt-scroll"><div class="col">
      <div class="card result"><div class="cp-head"><span>Result</span><span class="rtag">Success</span><span class="cp-from num">138 turns · 14 min · Sun 20:45</span></div>
        <p>${esc(r.result)}</p></div>
      <div class="card steps"><button class="steps-h" type="button" aria-expanded="true"><span class="num">${r.steps.length} steps · 0 failed</span>${ic('chev', 'chev')}</button>
        <div>${r.steps.map((s, i) => `<div class="step"><button class="step-h" type="button" aria-expanded="false"><span class="n num">${i + 1}</span><span class="st">${esc(s)}</span><span class="step-ok">${ic('tick')}ok</span>${ic('chev', 'chev')}</button></div>`).join('')}</div></div>
    </div></div>`;
  } else {
    title.innerHTML = '<span class="lbl3">// Needs check</span><span class="big">0</span>';
    const seg = tools.querySelector('[data-v="check"] span');
    if (seg) seg.textContent = 'Needs check 0';
    scroll.innerHTML = `<div class="rc-empty-list"><b>Nothing needs your check</b>An issue lands here when its merge comment lists “On screen for Martin”. The Work board has ${RC.open} open issues: ${RC.todo} Todo, ${RC.ready} Ready, ${RC.prog} In progress.</div>`;
    dt.innerHTML = rcDetailHead('eye', 'Needs check', 'Work board · nothing waiting for your check · refreshed 09:20', '') +
      `<div class="dt-scroll"><div class="rc-dt-empty"><span class="rc-emark">${ic('eye')}</span><b>Nothing to check</b>
        <span>Issues Hermes merges with an “On screen for Martin” list wait here until you confirm them or say what isn’t right.</span>
        <button class="btn btn-line" type="button">Board ${ic('board')}</button></div></div>`;
  }
  return win;
}

/* ---------- popover ---------- */
function rcHomeHeader(tip) {
  return `<div class="rc-ph">
      <span class="rc-tm" aria-hidden="true">T</span>
      <div class="rc-trule"><span class="t">Trismegistus</span><span class="r"><i class="m"></i><i class="y"></i><i class="g"></i></span></div>
      <span class="rc-sp"></span>
      <span class="rc-link"><span class="d"></span>Linked<span class="h num">38 ms</span></span>
      <span class="rc-ib ${tip ? 'hover' : ''}" aria-label="Open review console">${ic('window')}${tip ? '<span class="rc-tip" style="right:-34px;top:34px">Open review console</span>' : ''}</span>
      <span class="rc-ib" aria-label="Settings">${ic('sliders')}</span>
    </div>`;
}
function rcPopRow(c, o = {}) {
  const tag = c.run ? `<span class="stk stk-run"><span class="g">${ic('ring')}</span><span class="w">Run</span></span>` : '';
  return `<div class="rc-row ${c.run || o.sel ? 'strong' : ''} ${o.sel ? 'sel' : ''} ${o.hl ? 'hl' : ''}">
      <div class="l1"><span class="ti">${esc(c.t)}</span>${tag}</div>
      <div class="l2"><span class="rc-tm" style="width:12px;height:12px;font-size:8px;border-radius:2px;background:var(--secondary)">T</span><span class="num">${esc(c.a)}</span>${o.pin ? ic('pin') : ''}</div>
    </div>`;
}
function rcPopHome(menu) {
  const rows = RC.pinned.map(c => rcPopRow(c, {pin:true, sel: menu && c.t === 'lab maintenance', hl: menu && c.t === 'lab maintenance'})).join('');
  const conv = RC.convs.map(c => rcPopRow(c)).join('');
  const m = menu ? `<div class="rc-menu" style="left:128px;top:262px">
      <div class="rc-mi on">${ic('desk')}<span>Open in Hermes Desktop</span></div>
      <div class="rc-msep"></div>
      <div class="rc-mi">${ic('pinoff')}<span>Unpin</span></div>
      <div class="rc-mi">${ic('edit')}<span>Rename</span></div>
      <div class="rc-mi">${ic('tag')}<span>Tags</span></div>
      <div class="rc-msep"></div>
      <div class="rc-mi red">${ic('trash')}<span>Delete</span></div>
    </div>` : '';
  return `<div class="rc-pop">${rcHomeHeader(false)}
      <div class="rc-lh">App // 22<span class="rc-ib" aria-label="New session">${ic('plus')}</span></div>
      <div class="rc-tabs">
        <span class="rc-tab on">${ic('app')}<span class="num">22</span></span>
        <span class="rc-tab">${ic('telegram')}<span class="num">4</span></span>
        <span class="rc-tab">${ic('terminal')}<span class="num">9</span></span>
        <span class="rc-tab">${ic('more')}${ic('chev')}</span>
      </div>
      <div class="rc-rows"><div class="rc-lbl">Pinned<i class="ln"></i></div>${rows}<div class="rc-lbl">Conversations<i class="ln"></i></div>${conv}</div>
      <div class="rc-hints"><span><kbd>↑↓</kbd>move</span><span><kbd>↩</kbd>open</span><span><kbd>⌘N</kbd>new</span><span><kbd>⌘,</kbd>settings</span></div>
      ${m}</div>`;
}
function rcPopChat() {
  return `<div class="rc-pop">
      <div class="rc-ch">
        <span class="rc-ib" aria-label="Back">${ic('chevl')}</span>
        <div class="rc-trule"><span class="t nc">lab maintenance</span><span class="r"><i class="m"></i><i class="y"></i><i class="g"></i><i class="z"></i></span><span class="sub num">App · 162 messages</span></div>
        <span class="rc-ib hover" aria-label="Open in Hermes Desktop">${ic('desk')}<span class="rc-tip" style="right:0;top:34px">Open in Hermes Desktop</span></span>
      </div>
      <div class="rc-tx">
        <div class="rc-who num">You // 24 Nov 13:07</div>
        <div class="rc-you">what is onlook?</div>
        <div class="rc-who num">Hermes // 13:08</div>
        <div class="rc-her">
          <p>Onlook is an open-source visual editor for building web UI in real code. It describes itself as “the developer tool for designers” and pitches itself as an open-source alternative to Figma, v0 and Webflow. It’s Apache-2.0, about 28k stars, and actively developed.</p>
          <p>Version 2.0 shipped Nov 19 and changed the product. It’s now a local desktop app (Electron) that works like this:</p>
          <ul><li>You point it at a Git repo on your machine, or start a new draft. It works in a separate worktree copy, so your own folder isn’t touched.</li>
          <li>It runs your own dev server and shows the live app in frames on an infinite canvas.</li></ul>
        </div>
      </div>
      <div class="rc-comp"><span class="rc-ib" aria-label="Attach">${ic('clip')}</span><span class="f">Message Hermes</span><span class="rc-send" aria-label="Send">${ic('up')}</span></div>
      <div class="rc-hints"><span><kbd>⌘↩</kbd>send</span><span><kbd>esc</kbd>back</span></div>
    </div>`;
}
function rcPopStates() {
  return `<div class="rc-sheet">
      <div class="rc-cell"><h3>Row context menu<i class="ln"></i></h3>${rcPopHome(true)}
        <p>Right-click a conversation (or its … button): Open in Hermes Desktop comes first and opens hermes://open/&lt;session id&gt;; Desktop comes forward on that chat. Pin, Rename, Tags and Delete stay as they are.</p></div>
      <div class="rc-cell"><h3>Popover header<i class="ln"></i></h3><div class="rc-strip"><div class="rc-pop">${rcHomeHeader(true)}</div></div>
        <p>The window button keeps its place and glyph; it now opens the review console (the window without chat). Its tooltip and accessibility label say so.</p></div>
    </div>`;
}

function rcRoute(h) {
  WINS.length = 0;
  stage.innerHTML = '';
  let w = 1560, hgt = 1122;
  if (h === '95d') {
    const s = document.createElement('div'); s.className = 'rc-stage'; s.innerHTML = rcPopChat(); stage.appendChild(s.firstElementChild);
    w = 380; hgt = 560;
  } else if (h === '95d-states') {
    const s = document.createElement('div'); s.innerHTML = rcPopStates(); stage.appendChild(s.firstElementChild);
    w = 1000; hgt = 760;
  } else {
    stage.appendChild(rcWin(h));
  }
  document.documentElement.style.width = document.body.style.width = w + 'px';
  document.documentElement.style.height = document.body.style.height = hgt + 'px';
}
