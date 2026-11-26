"use strict";(()=>{var p=(e,n,a,o)=>({ms:e,phase:"working",kind:n,act:a,plain:o}),E=[{provider:"claude",project:"storefront",path:"~/code/storefront",tasks:2,steps:[p(5200,"typing","editing cart.tsx","editing a file"),p(3400,"reading","reading checkout.ts","reading a file"),p(4200,"typing","editing checkout.ts","editing a file"),p(3800,"running","running npm test","running a command"),{ms:7e3,phase:"needsYou",reason:"permission",act:"run git push",plain:"run a command"},p(2400,"running","running git push","running a command"),{ms:6e3,phase:"done"},{ms:6e3,phase:"idle"}]},{provider:"codex",project:"tidepool",path:"~/code/tidepool",tasks:9,steps:[p(4200,"thinking","thinking","thinking"),p(5200,"running","running cargo build","running a command"),p(3600,"reading","searching for retry_after","searching the code"),p(4600,"typing","patching sync.rs","editing a file"),{ms:7e3,phase:"done"},{ms:5e3,phase:"idle"},{ms:9e3,phase:"asleep"}]},{provider:"copilot",project:"field-notes",path:"~/code/field-notes",tasks:5,steps:[p(6e3,"delegating","running 2 helpers","running helpers"),p(3200,"reading","reading README.md","reading a file"),p(5e3,"typing","editing post.md","editing a file"),{ms:6500,phase:"needsYou",reason:"question"},p(3200,"typing","editing post.md","editing a file"),{ms:6e3,phase:"done"},p(3e3,"thinking","thinking","thinking")]},{provider:"claude",project:"atlas",path:"~/code/atlas",tasks:0,steps:[p(3600,"reading","reading map.ts","reading a file"),p(4800,"typing","editing tiles.ts","editing a file"),p(4e3,"thinking","thinking","thinking"),{ms:6e3,phase:"done"},{ms:8e3,phase:"idle"}]},{provider:"codex",project:"pocket-api",path:"~/code/pocket-api",tasks:1,steps:[p(4600,"running","running pytest","running a command"),p(4200,"typing","patching auth.py","editing a file"),{ms:6e3,phase:"needsYou",reason:"permission",act:"run pytest",plain:"run a command"},p(3e3,"running","running pytest","running a command"),{ms:6e3,phase:"done"}]},{provider:"copilot",project:"dotfiles",path:"~/dotfiles",tasks:3,steps:[p(4e3,"reading","reading .zshrc","reading a file"),p(3600,"typing","editing .zshrc","editing a file"),{ms:6e3,phase:"done"},{ms:6e3,phase:"idle"},{ms:9e3,phase:"asleep"}]}];function I(e,n=3,a="demo"){let o=[],g=!1,M=[0,0,3,0,0,0];function u(r,c){let x=E[r.script],y=x.steps[r.step],v=r.view,T=v&&(v.phase==="working"||v.phase==="needsYou"),L=y.phase==="working"||y.phase==="needsYou";r.view={id:`${a}-${r.script}`,provider:x.provider,project:x.project,path:x.path,phase:y.phase,kind:y.kind,activity:y.act,activityPlain:y.plain,reason:y.reason,phaseSince:c,workingSince:L?T&&v.workingSince?v.workingSince:c:void 0,tasksDone:(v?.tasksDone??x.tasks)+(y.phase==="done"&&v?1:0),hat:r.script}}function b(r){let c=E[r.script].steps[r.step];r.timer=window.setTimeout(()=>{r.step=(r.step+1)%E[r.script].steps.length,u(r,Date.now()),f(),g&&b(r)},c.ms)}let f=()=>e(o.map(r=>r.view));function h(r){let c={script:r,step:M[r]??0,view:void 0};u(c,Date.now()),o.push(c),g&&b(c)}let S=typeof n=="number"?E.map((r,c)=>c).slice(0,n):n;for(let r of S)r<E.length&&h(r);return{start(){if(!g){g=!0;for(let r of o)b(r);f()}},stop(){g=!1;for(let r of o)window.clearTimeout(r.timer)},add(){let r=new Set(o.map(x=>x.script)),c=E.findIndex((x,y)=>!r.has(y));return c<0?!1:(h(c),f(),!0)},remove(r){let c=o.findIndex(x=>x.view.id===r);c<0||(window.clearTimeout(o[c].timer),o.splice(c,1),f())},count:()=>o.length,agents:()=>o.map(r=>r.view)}}var ee=0,B="translate(66 96.5) scale(1.3)",_=()=>`
<g class="dm-body">
  <g class="dm-leg dm-leg-l"><path class="dm-limb" d="M-4 -16V-3"/><rect class="dm-foot" x="-8.5" y="-3.2" width="7" height="3.2" rx="1.6"/></g>
  <g class="dm-leg dm-leg-r"><path class="dm-limb" d="M4 -16V-3"/><rect class="dm-foot" x="1.5" y="-3.2" width="7" height="3.2" rx="1.6"/></g>
  <rect class="dm-torso" x="-7.5" y="-31" width="15" height="17" rx="4.5"/>
  <path class="dm-strap" d="M-4 -31v7M4 -31v7"/>
  <rect class="dm-pocket" x="-3" y="-24" width="6" height="4" rx="1.2"/>
  <g class="dm-head">
    <rect class="dm-face" x="-11.5" y="-50" width="23" height="19.5" rx="5.5"/>
    <g class="dm-gaze"><g class="dm-eyes"><circle cx="-4.2" cy="-40" r="1.8"/><circle cx="4.2" cy="-40" r="1.8"/></g></g>
    <path class="dm-eyes-shut" d="M-6 -39.6q1.8 1.3 3.6 0M2.4 -39.6q1.8 1.3 3.6 0"/>
    <path class="dm-eyes-happy" d="M-6 -39.2q1.8 -2.6 3.6 0M2.4 -39.2q1.8 -2.6 3.6 0"/>
    <path class="dm-cheek" d="M-8.6 -36.4h2.4M6.2 -36.4h2.4"/>
    <path class="dm-hat" d="M-11 -48.6C-11 -57.8 11 -57.8 11 -48.6Z"/>
    <rect class="dm-hat" x="-14" y="-50.2" width="28" height="2.8" rx="1.4"/>
  </g>
</g>`,R=`
<g class="dm-body">
  <g class="dm-arm dm-arm-l"><path class="dm-limb" d="M-7 -27V-16"/><circle class="dm-hand" cx="-7" cy="-15" r="2.3"/></g>
  <g class="dm-arm dm-arm-r"><path class="dm-limb" d="M7 -27V-16"/><circle class="dm-hand" cx="7" cy="-15" r="2.3"/></g>
</g>`,te=`<g class="dm-bot">${_()}${R}</g>`,se=Array.from({length:11},(e,n)=>`<rect x="${3+n*14}" y="0" width="6" height="109"/>`).join("");function H(){let e=++ee,n=`dm-screen-${e}`;return`<svg class="dm-room" viewBox="0 0 150 132" aria-hidden="true" focusable="false">
<defs><clipPath id="${n}"><rect x="91.5" y="50.5" width="33" height="20" rx="1.2"/></clipPath><filter id="dm-soft-${e}" x="-30%" y="-30%" width="160%" height="160%"><feGaussianBlur stdDeviation="2.2"/></filter></defs>
<rect class="dm-wall" width="150" height="112"/>
<g class="dm-stripes">${se}</g>
<rect class="dm-skirting" x="0" y="108.5" width="150" height="3.5"/>
<rect class="dm-floor" x="0" y="112" width="150" height="20"/>
<path class="dm-boards" d="M0 118.5h150M0 125.5h150M38 112v6.5M96 118.5v7M60 125.5v6.5M128 112v6.5"/>

<g class="dm-window">
  <rect class="dm-frame" x="9" y="13" width="28" height="28" rx="2.5"/>
  <rect class="dm-glass" x="11.5" y="15.5" width="23" height="23" rx="1"/>
  <path class="dm-cloud" d="M14.5 25.5a2.4 2.4 0 0 1 2.6-3.1a3.2 3.2 0 0 1 6 .5a2.3 2.3 0 0 1 1.4 2.6z"/>
  <g class="dm-night-sky"><circle class="dm-moon" cx="28" cy="21.5" r="3.2"/><circle class="dm-moon-bite" cx="29.6" cy="20.4" r="2.6"/><path class="dm-star" d="M16 20.5h.01M19.5 32h.01M30.5 33.5h.01M14.5 35h.01"/></g>
  <path class="dm-mullion" d="M23 15.5v23M11.5 27h23"/>
</g>

<g class="dm-plant"></g>

<g class="dm-stool"><rect x="65" y="86" width="2" height="24"/><ellipse cx="66" cy="110.4" rx="7" ry="1.6"/></g>

<g class="dm-lamp">
  <path class="dm-cone" filter="url(#dm-soft-${e})" d="M37.5 58L47 56.5L64 78H24Z"/>
  <path class="dm-lamp-arm" d="M33 75.6L30.4 61.5L40.5 54.2"/>
  <circle class="dm-lamp-joint" cx="30.4" cy="61.5" r="1.3"/>
  <path class="dm-shade" d="M35.6 51.2L43 49.4L47.6 56.6L37 58.6Z"/>
  <ellipse class="dm-bulb" cx="42.3" cy="57.7" rx="3.4" ry="1.1" transform="rotate(-11 42.3 57.7)"/>
  <rect class="dm-lamp-base" x="27" y="75.4" width="12" height="2.4" rx="1.2"/>
</g>

<g class="dm-mug">
  <path class="dm-steam" d="M44.2 69q-1.2-2 0-4t0-4M47.2 69q-1.2-2 0-4t0-4"/>
  <path class="dm-mug-handle" d="M42.2 72.6h-1.4a1.8 1.8 0 0 0 0 3.6h1.4"/>
  <rect class="dm-mug-body" x="42" y="70.6" width="7.6" height="7.2" rx="1.4"/>
  <path class="dm-mug-band" d="M42 73.4h7.6"/>
</g>

<g class="dm-monitor">
  <rect class="dm-neck" x="106" y="72" width="4" height="5.8"/>
  <rect class="dm-foot-plate" x="101" y="76.6" width="14" height="1.6" rx=".8"/>
  <rect class="dm-bezel" x="89" y="48" width="38" height="25" rx="2.6"/>
  <rect class="dm-screen" x="91.5" y="50.5" width="33" height="20" rx="1.2"/>
  <g clip-path="url(#${n})">
    <g class="dm-g dm-g-typing">
      <path class="dm-code dm-c1" pathLength="1" d="M95 54.5h13"/>
      <path class="dm-code dm-c2" pathLength="1" d="M99 58.5h17"/>
      <path class="dm-code dm-c3" pathLength="1" d="M99 62.5h10"/>
      <path class="dm-code dm-c4" pathLength="1" d="M95 66.5h15"/>
    </g>
    <g class="dm-g dm-g-reading">
      <g class="dm-scroll"><path class="dm-text" d="M95 54h26M95 58h21M95 62h24M95 66h16M95 70h26M95 74h21M95 78h24M95 82h16"/></g>
      <rect class="dm-highlight" x="94" y="60.4" width="29" height="3.2" rx="1"/>
    </g>
    <g class="dm-g dm-g-running">
      <g class="dm-scroll dm-scroll-fast"><path class="dm-out" d="M95 55h20M95 59h12M95 63h22M95 67h15M95 71h20M95 75h12M95 79h22M95 83h15"/></g>
      <rect class="dm-screen-mask" x="91.5" y="62.6" width="33" height="8"/>
      <path class="dm-prompt" d="M94.6 64.8l2.4 1.9-2.4 1.9"/>
      <rect class="dm-block" x="99" y="64.9" width="2.6" height="3.6" rx=".4"/>
    </g>
    <g class="dm-g dm-g-thinking"><circle cx="102" cy="60.5" r="1.7"/><circle cx="108" cy="60.5" r="1.7"/><circle cx="114" cy="60.5" r="1.7"/></g>
    <g class="dm-g dm-g-delegating">
      <rect class="dm-mini-face" x="96" y="55.5" width="9" height="8" rx="2.2"/><path class="dm-mini-eyes" d="M98.6 59.4h.01M102.4 59.4h.01"/>
      <rect class="dm-mini-face dm-mini-2" x="111" y="55.5" width="9" height="8" rx="2.2"/><path class="dm-mini-eyes" d="M113.6 59.4h.01M117.4 59.4h.01"/>
      <path class="dm-link" d="M106.4 59.5h3.2"/>
    </g>
    <g class="dm-g dm-g-needs"><rect class="dm-fill-attention" x="91.5" y="50.5" width="33" height="20"/><path class="dm-qmark" d="M104.6 56.6a3.4 3.4 0 1 1 4.6 3.2c-1 .4-1.2 1-1.2 2.2M108 65.6h.01"/></g>
    <g class="dm-g dm-g-done"><rect class="dm-fill-success" x="91.5" y="50.5" width="33" height="20"/><path class="dm-tick" d="M102 60.8l4 4 8-8"/></g>
    <g class="dm-g dm-g-idle"><circle class="dm-saver" cx="100" cy="56" r="1.5"/></g>
  </g>
  <circle class="dm-led" cx="108" cy="71.7" r=".7"/>
</g>

<g class="dm-bot dm-me" transform="${B}">${_()}</g>

<g class="dm-desk">
  <rect class="dm-desk-top" x="18" y="77.6" width="114" height="5.4" rx="1.6"/>
  <rect class="dm-apron" x="21" y="83" width="80" height="5"/>
  <rect class="dm-desk-leg" x="23" y="88" width="4" height="24"/>
  <rect class="dm-pedestal" x="100" y="83" width="28" height="29"/>
  <path class="dm-drawer" d="M103 86h22v10.5h-22zM103 99h22v10.5h-22z"/>
  <path class="dm-knob" d="M112.5 91.2h3M112.5 104.2h3"/>
</g>

<g class="dm-keyboard">
  <rect x="53.5" y="74.4" width="25" height="3.4" rx="1"/>
  <path class="dm-keys" d="M56 76.1h20"/>
</g>

<g class="dm-bot dm-me" transform="${B}">${R}</g>

<g class="dm-helper" transform="translate(138.4 111.6) scale(.6)"><g class="dm-hop">${te}</g></g>

<g class="dm-bubble dm-b-alert"><path class="dm-bubble-shape" d="M88 5.5h12a4 4 0 0 1 4 4v8a4 4 0 0 1-4 4h-8.5l-5 4.5l1-4.6a4 4 0 0 1-3.5-3.9v-8a4 4 0 0 1 4-4z"/><path class="dm-bang" d="M94 9.6v5.4M94 18.2h.01"/></g>
<g class="dm-bubble dm-b-done"><path class="dm-bubble-shape" d="M88 5.5h12a4 4 0 0 1 4 4v8a4 4 0 0 1-4 4h-8.5l-5 4.5l1-4.6a4 4 0 0 1-3.5-3.9v-8a4 4 0 0 1 4-4z"/><path class="dm-bubble-tick" d="M89.6 13.6l3 3 5.6-5.8"/></g>
<g class="dm-bubble dm-b-think"><circle class="dm-bubble-shape" cx="85.5" cy="27.5" r="1.5"/><circle class="dm-bubble-shape" cx="89" cy="23" r="2.2"/><rect class="dm-bubble-shape" x="88" y="4.5" width="24" height="14" rx="7"/><path class="dm-dots" d="M94.5 11.5h.01M100 11.5h.01M105.5 11.5h.01"/></g>
<g class="dm-bubble dm-b-sleep"><text class="dm-z dm-z1" x="84" y="29">z</text><text class="dm-z dm-z2" x="91" y="20">z</text><text class="dm-z dm-z3" x="99" y="10">z</text></g>
</svg>`}function Y(e){return e>=10?4:e>=6?3:e>=3?2:e>=1?1:0}var ne=[5,11,18,25,29],C=[[[4,-1,.55],[4,1,.55]],[[6,-1,.8],[9,1,.8]],[[6,-1,.85],[9,1,.85],[14,-1,.8],[16,1,.7]],[[6,-1,.9],[9,1,.9],[14,-1,.85],[17,1,.85],[21,-1,.75],[23,1,.7]],[[6,-1,.9],[9,1,.9],[14,-1,.85],[17,1,.85],[21,-1,.8],[24,1,.75]]];function V(e,n){let a=ne[e],o=99-a,g=n>=0?C[n].length:C[e].length,M=C[e].map(([b,f,h],S)=>{let r=99-b;return`<path class="dm-leaf${S>=g&&n>=0&&e>n?" dm-new":""}" style="--i:${S};transform-origin:${f<0?"100%":"0%"} 100%" d="M12 ${r}c${3*f*h} ${-.6*h} ${7*f*h} ${-3*h} ${8.4*f*h} ${-7.4*h}c${-4.6*f*h} ${-.6*h} ${-7.4*f*h} ${2.6*h} ${-8.4*f*h} ${7.4*h}z"/>`}).join(""),u=e===4?`<g class="dm-flower${n>=0&&n<4?" dm-new":""}">${[0,72,144,216,288].map(b=>`<circle cx="${12+2.6*Math.sin(b*Math.PI/180)}" cy="${o-2.6*Math.cos(b*Math.PI/180)}" r="2.2"/>`).join("")}<circle class="dm-flower-heart" cx="12" cy="${o}" r="1.5"/></g>`:"";return`<path class="dm-stem" d="M12 99.5Q13.4 ${99-a/2} 12 ${o}"/>${M}${u}
<path class="dm-pot" d="M5.4 101.6h13.2l-1.7 10.4h-9.8z"/><rect class="dm-pot-rim" x="4" y="99" width="16" height="3.4" rx="1"/>`}var P={claude:"Claude Code",codex:"Codex",copilot:"Copilot CLI"},$=["yellow","green","blue","red","violet","orange"];var ie={theme:"day",showFileNames:!0,paused:!1,maxCubbies:6,emptyCaption:"Start Claude Code, Codex or Copilot CLI"},ae=12e3;function K(e){let n=Math.max(0,Math.round(e/1e3));if(n<60)return`${n}s`;let a=Math.floor(n/60);if(a<60)return`${a}m`;let o=Math.floor(a/60);return a%60?`${o}h ${a%60}m`:`${o}h`}function G(e,n){return e.phase==="needsYou"?e.reason==="question"?"has a question":"needs your OK":e.phase==="working"?(n?e.activity||e.activityPlain:e.activityPlain||e.activity)||(e.kind==="thinking"?"thinking":"working"):e.phase==="done"?"finished a task":e.phase==="idle"?"waiting for a task":"asleep"}function re(e,n,a){if(e.phase==="needsYou"){if(e.reason==="question")return"Asking you a question in its terminal.";let o=a?e.activity||e.activityPlain:e.activityPlain||e.activity;return o?`Waiting for your OK to ${o}.`:"Waiting for your OK in its terminal."}return e.phase==="asleep"?"Asleep. It wakes up when you give it a task.":e.phase==="idle"?"Waiting for its next task.":e.phase==="done"?"Finished a task.":n.charAt(0).toUpperCase()+n.slice(1)+"."}function oe(e,n){if((e.phase==="working"||e.phase==="needsYou")&&e.workingSince)return`Working ${K(n-e.workingSince)}`;let a=K(n-e.phaseSince);return e.phase==="done"?`Done ${a} ago`:e.phase==="idle"?`Idle ${a}`:e.phase==="asleep"?`Asleep ${a}`:`Working ${a}`}function de(e){let n=2166136261;for(let a=0;a<e.length;a++)n=Math.imul(n^e.charCodeAt(a),16777619);return n>>>0}function W(e,n){let a={...ie},o=[],g=new Map,M=new Map,u=document.createElement("div");u.className="dm-shelf",u.dataset.host=n.host,u.dataset.theme=a.theme,u.setAttribute("role","group"),u.setAttribute("aria-label",n.label??"Agent shelf");let b=document.createElement("div");b.className="dm-row",u.append(b),e.append(u);let f=document.createElement("div");f.className="dm-more";let h=document.createElement("div");h.className="dm-cubby dm-empty",h.dataset.phase="asleep",h.innerHTML=`<div class="dm-card"><div class="dm-front"><span class="dm-recess">${H()}</span><span class="dm-tape">Empty desk</span><span class="dm-caption"></span></div></div>`,h.querySelector(".dm-plant").innerHTML=V(0,-1);let S=h.querySelector(".dm-caption");function r(t){if(typeof t.hat=="number")return t.hat%$.length;let s=M.get(t.id);if(s!==void 0)return s;let d=new Set(o.filter(l=>M.has(l.id)).map(l=>M.get(l.id))),i=0;for(;d.has(i)&&i<$.length;)i++;return i>=$.length&&(i=M.size%$.length),M.set(t.id,i),i}function c(t,s,d=!0){if(s)for(let l of g.values())l!==t&&c(l,!1,!1);t.root.dataset.flipped==="true"!==s&&(t.root.dataset.flipped=String(s),t.front.inert=s,t.back.inert=!s,t.front.setAttribute("aria-expanded",String(s)),window.clearTimeout(t.flipTimer),s?(y(t),d&&t.back.querySelector(".dm-close")?.focus({preventScroll:!0}),t.flipTimer=window.setTimeout(()=>{(!t.back.contains(document.activeElement)||n.host==="mac")&&c(t,!1,!1)},ae)):d&&t.front.focus({preventScroll:!0}))}function x(t){let s=document.createElement("div");s.className="dm-cubby",s.dataset.flipped="false",s.style.setProperty("--tilt",`${(de(t.id)%30-15)/10}deg`),s.innerHTML=`<div class="dm-card">
<button type="button" class="dm-front" aria-expanded="false"><span class="dm-recess">${H()}</span><span class="dm-tape"></span><span class="dm-caption"></span></button>
<div class="dm-back" role="group" inert>
  <button type="button" class="dm-close" aria-label="Flip back"><svg viewBox="0 0 16 16" aria-hidden="true"><path d="M4 4l8 8M12 4l-8 8"/></svg></button>
  <p class="dm-b-who"></p>
  <p class="dm-b-path"></p>
  <p class="dm-b-status"></p>
  <p class="dm-b-stats"><span class="dm-b-time"></span><span class="dm-b-tasks"></span></p>
  <div class="dm-b-actions">${n.host==="mac"?'<button type="button" class="dm-act" data-act="open" aria-label="Open folder in Finder" title="Open folder in Finder">Open</button>':""}<button type="button" class="dm-act" data-act="hide" aria-label="Hide from the shelf">Hide</button></div>
</div></div>`;let d=l=>s.querySelector(l),i={root:s,front:d(".dm-front"),back:d(".dm-back"),tape:d(".dm-tape"),caption:d(".dm-caption"),plant:d(".dm-plant"),who:d(".dm-b-who"),path:d(".dm-b-path"),status:d(".dm-b-status"),time:d(".dm-b-time"),tasks:d(".dm-b-tasks"),stage:-1};return i.front.addEventListener("click",()=>c(i,!0)),i.back.addEventListener("click",l=>{let k=l.target.closest("[data-act]");k&&i.agent&&(n.onAction?.({type:k.dataset.act,id:i.agent.id}),k.dataset.act==="hide")||c(i,!1,l.detail===0)}),i.back.addEventListener("keydown",l=>{l.key==="Escape"&&(l.stopPropagation(),c(i,!1))}),i}function y(t){let s=t.agent;if(!s)return;let d=G(s,a.showFileNames);t.who.textContent=P[s.provider],t.path.textContent=a.showFileNames&&s.path||s.project,t.status.textContent=re(s,d,a.showFileNames),t.time.textContent=oe(s,Date.now()),t.tasks.textContent=s.tasksDone===1?"1 task done":`${s.tasksDone} tasks done`}function v(t,s){let d=t.agent;t.agent=s;let i=t.root;i.dataset.phase=s.phase,i.dataset.kind=s.phase==="working"?s.kind??"thinking":"",i.dataset.provider=s.provider;let l=r(s);i.style.setProperty("--hat",`var(--dm-hat-${$[l]})`),i.style.setProperty("--hat2",`var(--dm-hat-${$[(l+2)%$.length]})`),(!d||d.project!==s.project)&&(t.tape.textContent=s.project);let k=G(s,a.showFileNames);t.caption.textContent!==k&&(t.caption.textContent=k),t.front.setAttribute("aria-label",`${s.project}, ${P[s.provider]}: ${k}. Show details`),t.back.setAttribute("aria-label",`${s.project} details`);let m=Y(s.tasksDone);m!==t.stage&&(t.plant.innerHTML=V(m,t.stage),t.stage=m),i.dataset.flipped==="true"&&y(t)}function T(t){if(o.length<=t)return o;let s=new Set,d=i=>{for(let l of i)s.size<t&&s.add(l.id)};return d(o.filter(i=>i.phase==="needsYou")),d(o.filter(i=>g.has(i.id))),d(o),o.filter(i=>s.has(i.id))}function L(){let t=T(Math.max(1,a.maxCubbies)),s=o.length-t.length,d=new Set(t.map(m=>m.id));for(let[m,w]of g)d.has(m)||(window.clearTimeout(w.flipTimer),w.root.remove(),g.delete(m),o.some(X=>X.id===m)||M.delete(m));let i=[];for(let m of t){let w=g.get(m.id);w||(w=x(m),g.set(m.id,w)),v(w,m),i.push(w.root)}t.length||(S.textContent=a.emptyCaption,i.push(h)),s>0&&(f.textContent=`+${s}`,f.setAttribute("aria-label",`${s} more ${s===1?"agent":"agents"} not shown`),i.push(f));let l=Array.from(b.children);if(!(l.length===i.length&&l.every((m,w)=>m===i[w]))){for(let m of l)i.includes(m)||m.remove();i.forEach((m,w)=>{b.children[w]!==m&&b.insertBefore(m,b.children[w]??null)})}}let F=t=>{(!(t.target instanceof Node)||!u.contains(t.target))&&N.closeCards()};document.addEventListener("click",F);let J=window.setInterval(()=>{for(let t of g.values())t.root.dataset.flipped==="true"&&y(t)},5e3),N={element:u,setAgents(t){o=t,L()},setOptions(t){a={...a,...t},u.dataset.theme=a.theme,u.toggleAttribute("data-paused",a.paused),L()},closeCards(){for(let t of g.values())c(t,!1,!1)},destroy(){document.removeEventListener("click",F),window.clearInterval(J);for(let t of g.values())window.clearTimeout(t.flipTimer);u.remove()}};return L(),N}var Z=window.webkit?.messageHandlers?.deskmates,q=e=>Z?.postMessage(e),O=document.getElementById("stage"),Q=[],z=[],A=null,D=W(O,{host:"mac",label:"deskmates",onAction(e){if(e.id.startsWith("demo-")){e.type==="hide"&&A?.remove(e.id);return}q({type:"action",action:e.type,id:e.id})}}),j=()=>D.setAgents([...Q,...z]);function ce(e){e&&!A?(A=I(n=>{z=n,j()}),A.start()):!e&&A&&(A.stop(),A=null,z=[],j())}window.deskmates={setAgents(e){Q=e,j()},setOptions(e){e.demo!==void 0&&ce(e.demo),D.setOptions(e)},clickAt(e,n){let o=document.elementFromPoint(e,n)?.closest("button:not([inert] *)");o?o.click():D.closeCards()}};var U="";new ResizeObserver(()=>{let e=O.getBoundingClientRect(),n={width:Math.ceil(e.width),height:Math.ceil(e.height)},a=`${n.width}x${n.height}`;a!==U&&(U=a,q({type:"size",...n}))}).observe(O);if(!Z){let e=new URLSearchParams(location.search);window.deskmates.setOptions({demo:e.get("demo")!=="0",theme:e.get("theme")==="night"?"night":"day"})}q({type:"ready"});})();
