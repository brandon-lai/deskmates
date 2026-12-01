"use strict";(()=>{var xt=0,_="translate(66 96.5) scale(1.3)",Z=()=>`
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
</g>`,J=`
<g class="dm-body">
  <g class="dm-arm dm-arm-l"><path class="dm-limb" d="M-7 -27V-16"/><circle class="dm-hand" cx="-7" cy="-15" r="2.3"/></g>
  <g class="dm-arm dm-arm-r"><path class="dm-limb" d="M7 -27V-16"/><circle class="dm-hand" cx="7" cy="-15" r="2.3"/></g>
</g>`,Mt=`<g class="dm-bot">${Z()}${J}</g>`,wt=Array.from({length:11},(t,e)=>`<rect x="${3+e*14}" y="0" width="6" height="109"/>`).join("");function q(){let t=++xt,e=`dm-screen-${t}`;return`<svg class="dm-room" viewBox="0 0 150 132" aria-hidden="true" focusable="false">
<defs><clipPath id="${e}"><rect x="91.5" y="50.5" width="33" height="20" rx="1.2"/></clipPath><filter id="dm-soft-${t}" x="-30%" y="-30%" width="160%" height="160%"><feGaussianBlur stdDeviation="2.2"/></filter></defs>
<rect class="dm-wall" width="150" height="112"/>
<g class="dm-stripes">${wt}</g>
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
  <path class="dm-cone" filter="url(#dm-soft-${t})" d="M37.5 58L47 56.5L64 78H24Z"/>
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
  <g clip-path="url(#${e})">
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

<g class="dm-bot dm-me" transform="${_}">${Z()}</g>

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

<g class="dm-bot dm-me" transform="${_}">${J}</g>

<g class="dm-helper" transform="translate(138.4 111.6) scale(.6)"><g class="dm-hop">${Mt}</g></g>

<g class="dm-bubble dm-b-alert"><path class="dm-bubble-shape" d="M88 5.5h12a4 4 0 0 1 4 4v8a4 4 0 0 1-4 4h-8.5l-5 4.5l1-4.6a4 4 0 0 1-3.5-3.9v-8a4 4 0 0 1 4-4z"/><path class="dm-bang" d="M94 9.6v5.4M94 18.2h.01"/></g>
<g class="dm-bubble dm-b-done"><path class="dm-bubble-shape" d="M88 5.5h12a4 4 0 0 1 4 4v8a4 4 0 0 1-4 4h-8.5l-5 4.5l1-4.6a4 4 0 0 1-3.5-3.9v-8a4 4 0 0 1 4-4z"/><path class="dm-bubble-tick" d="M89.6 13.6l3 3 5.6-5.8"/></g>
<g class="dm-bubble dm-b-think"><circle class="dm-bubble-shape" cx="85.5" cy="27.5" r="1.5"/><circle class="dm-bubble-shape" cx="89" cy="23" r="2.2"/><rect class="dm-bubble-shape" x="88" y="4.5" width="24" height="14" rx="7"/><path class="dm-dots" d="M94.5 11.5h.01M100 11.5h.01M105.5 11.5h.01"/></g>
<g class="dm-bubble dm-b-sleep"><text class="dm-z dm-z1" x="84" y="29">z</text><text class="dm-z dm-z2" x="91" y="20">z</text><text class="dm-z dm-z3" x="99" y="10">z</text></g>
</svg>`}function O(t){return t>=10?4:t>=6?3:t>=3?2:t>=1?1:0}var vt=[5,11,18,25,29],P=[[[4,-1,.55],[4,1,.55]],[[6,-1,.8],[9,1,.8]],[[6,-1,.85],[9,1,.85],[14,-1,.8],[16,1,.7]],[[6,-1,.9],[9,1,.9],[14,-1,.85],[17,1,.85],[21,-1,.75],[23,1,.7]],[[6,-1,.9],[9,1,.9],[14,-1,.85],[17,1,.85],[21,-1,.8],[24,1,.75]]];function V(t,e){let a=vt[t],s=99-a,m=e>=0?P[e].length:P[t].length,p=P[t].map(([b,g,c],$)=>{let E=99-b;return`<path class="dm-leaf${$>=m&&e>=0&&t>e?" dm-new":""}" style="--i:${$};transform-origin:${g<0?"100%":"0%"} 100%" d="M12 ${E}c${3*g*c} ${-.6*c} ${7*g*c} ${-3*c} ${8.4*g*c} ${-7.4*c}c${-4.6*g*c} ${-.6*c} ${-7.4*g*c} ${2.6*c} ${-8.4*g*c} ${7.4*c}z"/>`}).join(""),C=t===4?`<g class="dm-flower${e>=0&&e<4?" dm-new":""}">${[0,72,144,216,288].map(b=>`<circle cx="${12+2.6*Math.sin(b*Math.PI/180)}" cy="${s-2.6*Math.cos(b*Math.PI/180)}" r="2.2"/>`).join("")}<circle class="dm-flower-heart" cx="12" cy="${s}" r="1.5"/></g>`:"";return`<path class="dm-stem" d="M12 99.5Q13.4 ${99-a/2} 12 ${s}"/>${p}${C}
<path class="dm-pot" d="M5.4 101.6h13.2l-1.7 10.4h-9.8z"/><rect class="dm-pot-rim" x="4" y="99" width="16" height="3.4" rx="1"/>`}var D={claude:"Claude Code",codex:"Codex",copilot:"Copilot CLI"},w=["yellow","green","blue","red","violet","orange"];function v(t){let e=Math.max(0,Math.round(t/1e3));if(e<60)return`${e}s`;let a=Math.floor(e/60);if(a<60)return`${a}m`;let s=Math.floor(a/60);return a%60?`${s}h ${a%60}m`:`${s}h`}function kt(t,e){return t.phase==="needsYou"?t.reason==="question"?"has a question":"needs your OK":t.phase==="working"?(e?t.activity||t.activityPlain:t.activityPlain||t.activity)||(t.kind==="thinking"?"thinking":"working"):t.phase==="done"?"finished a task":t.phase==="idle"?"waiting for a task":"asleep"}function Q(t,e){let a=kt(t,e);if(t.phase==="needsYou"){if(t.reason==="question")return"Asking you a question in its terminal.";let s=e?t.activity||t.activityPlain:t.activityPlain||t.activity;return s?`Waiting for your OK to ${s}.`:"Waiting for your OK in its terminal."}return t.phase==="asleep"?"Asleep. It wakes up when you give it a task.":t.phase==="idle"?"Waiting for its next task.":t.phase==="done"?"Finished a task.":a.charAt(0).toUpperCase()+a.slice(1)+"."}function z(t,e){if((t.phase==="working"||t.phase==="needsYou")&&t.workingSince)return`Working ${v(e-t.workingSince)}`;let a=v(e-t.phaseSince);return t.phase==="done"?e-t.phaseSince<5e3?"Done just now":`Done ${a} ago`:t.phase==="idle"?`Idle ${a}`:t.phase==="asleep"?`Asleep ${a}`:`Working ${a}`}function X(t,e){t.style.setProperty("--hat",`var(--dm-hat-${w[e%w.length]})`),t.style.setProperty("--hat2",`var(--dm-hat-${w[(e+2)%w.length]})`)}var $t=7,St=5,At=0;function Ct(t){return t<5e3?"now":v(t)}function Et(t,e=$t){if(t.length<=e)return{items:t,before:0,after:0};let a=t.findIndex(p=>p.status!=="done"),s=a<0?t.length-e:Math.max(0,Math.min(a-2,t.length-e)),m=t.slice(s,s+e);return{items:m,before:s,after:t.length-s-m.length}}var tt={typing:'<path d="M3 5.5h10v6H3zM5 8h.01M7 8h.01M9 8h.01M11 8h.01M6 10h4"/>',reading:'<path d="M4 2.5h6l2.5 2.5v8.5H4zM6.5 7h4M6.5 9.5h4M6.5 12h2.5"/>',running:'<path d="M2.5 3.5h11v9h-11zM5 6.5l2 1.5-2 1.5M8.5 10h2.5"/>',thinking:'<path d="M4.5 8h.01M8 8h.01M11.5 8h.01"/>',delegating:'<path d="M4 6.5a2 2 0 1 0 4 0a2 2 0 1 0-4 0M9.5 7.5a1.5 1.5 0 1 0 3 0a1.5 1.5 0 1 0-3 0M2.5 13c.5-2 2-3 3.5-3s3 1 3.5 3M9.5 12.5c.3-1.3 1.2-2 2-2s1.7.7 2 2"/>'},Lt='<svg viewBox="0 0 16 16" aria-hidden="true"><path d="M4 4l8 8M12 4l-8 8"/></svg>';function nt(t){let e=`dm-note-${++At}`,a=document.createElement("article");a.className="dm-note",a.tabIndex=-1,a.setAttribute("aria-labelledby",`${e}-title`),a.innerHTML=`
<header class="dm-n-head">
  <div class="dm-n-frame" aria-hidden="true"><div class="dm-cubby dm-n-portrait"><span class="dm-recess">${q()}</span></div></div>
  <div class="dm-n-id">
    <h2 class="dm-tape dm-n-tape" id="${e}-title"></h2>
    <p class="dm-n-title"></p>
    <p class="dm-n-meta"><span class="dm-n-who"></span><span class="dm-n-path"></span></p>
    <p class="dm-n-stats"></p>
  </div>
  <button type="button" class="dm-n-close" aria-label="Close">${Lt}</button>
</header>
<div class="dm-n-body">
  <section class="dm-n-now" aria-labelledby="${e}-now">
    <h3 id="${e}-now">Now</h3>
    <p class="dm-n-summary"></p>
    <p class="dm-n-by" hidden>Summarized on this Mac</p>
  </section>
  <section class="dm-n-ask" aria-labelledby="${e}-ask">
    <h3 id="${e}-ask">You asked</h3>
    <div class="dm-n-quote"><p class="dm-n-task dm-n-clamp" id="${e}-task"></p></div>
    <button type="button" class="dm-n-more" aria-expanded="false" aria-controls="${e}-task">Show more</button>
    <p class="dm-n-follow"></p>
  </section>
  <section class="dm-n-plan-s" aria-labelledby="${e}-plan">
    <h3 id="${e}-plan">Plan <span class="dm-n-count"></span></h3>
    <ol class="dm-n-plan"></ol>
  </section>
  <section class="dm-n-think" aria-labelledby="${e}-think">
    <h3 id="${e}-think"><span class="dm-n-think-label">Thinking</span> <span class="dm-n-ago"></span></h3>
    <p class="dm-n-thought dm-n-clamp" id="${e}-thought"></p>
    <button type="button" class="dm-n-more" aria-expanded="false" aria-controls="${e}-thought">Show more</button>
  </section>
  <section class="dm-n-recent" aria-labelledby="${e}-recent">
    <h3 id="${e}-recent">Recent steps</h3>
    <ol class="dm-n-steps"></ol>
  </section>
  <p class="dm-n-private" hidden>File names are off, so the request, the plan and its thinking stay hidden.</p>
</div>
<footer class="dm-n-actions">${t.host==="mac"?'<button type="button" class="dm-act" data-act="open">Open folder</button>':""}<button type="button" class="dm-act" data-act="hide">Hide from shelf</button></footer>`;let s=i=>a.querySelector(i),m=s(".dm-n-portrait"),p=s(".dm-plant"),C=s(".dm-n-tape"),b=s(".dm-n-title"),g=s(".dm-n-who"),c=s(".dm-n-path"),$=s(".dm-n-stats"),E=s(".dm-n-summary"),I=s(".dm-n-by"),ot=s(".dm-n-now"),F=s(".dm-n-ask"),rt=s(".dm-n-task"),B=s(".dm-n-follow"),R=s(".dm-n-plan-s"),dt=s(".dm-n-count"),S=s(".dm-n-plan"),j=s(".dm-n-think"),lt=s(".dm-n-think-label"),ct=s(".dm-n-ago"),mt=et(rt,s(".dm-n-ask .dm-n-more")),ht=et(s(".dm-n-thought"),s(".dm-n-think .dm-n-more")),pt=s(".dm-n-recent"),L=s(".dm-n-steps"),gt=s(".dm-n-private"),G=a.querySelector("[data-act='open']"),u=null,A=null,T={theme:"day",showFileNames:!0},H=-1,K="",W="",h=(i,n)=>{i.textContent!==n&&(i.textContent=n)};s(".dm-n-close").addEventListener("click",()=>t.onClose?.()),a.addEventListener("click",i=>{let n=i.target.closest("[data-act]");!n||!u||(t.onAction?.({type:n.dataset.act,id:u.id}),n.dataset.act==="hide"&&t.onClose?.())});function Y(){if(!u)return;let i=Date.now(),n=u.tasksDone;h($,n?`${z(u,i)} \xB7 ${n===1?"1 task":`${n} tasks`} done today`:z(u,i));let o=A?.thoughtAt?i-A.thoughtAt:null;h(ct,o===null?"":o<5e3?"just now":`${v(o)} ago`),L.querySelectorAll("time").forEach(d=>{h(d,Ct(i-Number(d.dataset.at)))})}function ut(i){let n=JSON.stringify(i);if(n===K)return;K=n;let o=i.filter(r=>r.status==="done").length;h(dt,`${o} of ${i.length} done`);let d=Et(i);S.replaceChildren(),d.before&&S.append(U("dm-n-fold",`${d.before} earlier ${d.before===1?"step":"steps"} done`));for(let r of d.items){let l=document.createElement("li");l.dataset.status=r.status,r.status==="active"&&l.setAttribute("aria-current","step");let M=r.status==="done"?"Done: ":r.status==="active"?"In progress: ":"To do: ";l.innerHTML='<span class="dm-n-check" aria-hidden="true"></span><span><span class="dm-sr"></span><span class="dm-n-p-text"></span></span>',l.querySelector(".dm-sr").textContent=M,l.querySelector(".dm-n-p-text").textContent=r.text,S.append(l)}d.after&&S.append(U("dm-n-fold",`${d.after} more to do`))}function U(i,n){let o=document.createElement("li");return o.className=i,o.textContent=n,o}function ft(i,n){let o=i.slice(0,St),d=JSON.stringify([n,o]);if(d!==W){W=d,L.replaceChildren();for(let r of o){let l=document.createElement("li"),M=n?r.intent||r.text:r.plain,f=n&&r.intent?r.text:"";l.innerHTML=`<svg class="dm-n-glyph" viewBox="0 0 16 16" aria-hidden="true">${tt[r.kind]??tt.running}</svg><span class="dm-n-s"><span class="dm-n-s-main"></span>${f?'<span class="dm-n-s-sub"></span>':""}</span><time></time>`,l.querySelector(".dm-n-s-main").textContent=Tt(M),f&&(l.querySelector(".dm-n-s-sub").textContent=f);let x=l.querySelector("time");x.dataset.at=String(r.at),x.dateTime=new Date(r.at).toISOString(),l.dataset.kind=r.kind,L.append(l)}}}function yt(){if(!u)return;let i=u,n=A,o=T.showFileNames;a.dataset.theme=T.theme,a.dataset.phase=i.phase,m.dataset.phase=i.phase,m.dataset.kind=i.phase==="working"?i.kind??"thinking":"";let d=O(i.tasksDone);d!==H&&(p.innerHTML=V(d,H),H=d),h(C,i.project);let r=o&&n?.title&&n.title.toLowerCase()!==i.project.toLowerCase()?n.title:"";h(b,r),b.hidden=!r,h(g,D[i.provider]);let l=o&&i.path?i.path:"";h(c,l),c.hidden=!l,c.title=l;let M=o&&n?.summary?n.summary:Q(i,o);h(E,M),I.hidden=!(o&&n?.summaryBy==="model"),ot.toggleAttribute("data-attention",i.phase==="needsYou");let f=!o;gt.hidden=!f||!n||!(n.task||n.thought||n.plan.length),F.hidden=f||!n?.task,!F.hidden&&n?.task&&(mt.set(n.task),h(B,n.followUp?`Then: \u201C${n.followUp}\u201D`:""),B.hidden=!n.followUp),R.hidden=f||!n?.plan.length,!R.hidden&&n&&ut(n.plan),j.hidden=f||!n?.thought,!j.hidden&&n?.thought&&(h(lt,n.thoughtKind==="reasoning"?"Thinking":"Last said"),ht.set(n.thought));let x=n?.steps??[];pt.hidden=!x.length,x.length&&ft(x,o),G&&(G.hidden=!i.path),Y()}let bt=window.setInterval(Y,1e3);return{element:a,titleId:`${e}-title`,set(i,n,o,d){u=i,A=n,T=d,X(m,o),yt()},destroy(){window.clearInterval(bt),a.remove()}}}function et(t,e){let a=!1,s="",m=()=>{t.toggleAttribute("data-open",a),e.setAttribute("aria-expanded",String(a)),e.textContent=a?"Show less":"Show more",a||(e.hidden=t.scrollHeight<=t.clientHeight+1)};return e.addEventListener("click",()=>{a=!a,m()}),{set(p){p!==s&&(s=p,t.textContent=p,a=!1),m(),requestAnimationFrame(m)}}}function Tt(t){return t&&t.charAt(0).toUpperCase()+t.slice(1)}var Ht=window.webkit?.messageHandlers?.deskmatesCard,k=t=>Ht?.postMessage(t),y=nt({host:"mac",onAction:t=>k({type:"action",action:t.type,id:t.id}),onClose:()=>k({type:"close"})});y.element.dataset.host="mac";document.getElementById("stage").append(y.element);window.deskmatesCard={set(t){document.documentElement.dataset.theme=t.theme,y.set(t.agent,t.detail,t.hat,{theme:t.theme,showFileNames:t.showFileNames})},focus(){y.element.focus({preventScroll:!0})}};document.addEventListener("keydown",t=>{t.key==="Escape"&&(t.preventDefault(),k({type:"close"}))});var st=y.element.querySelector(".dm-n-body"),at=0,N=!1;function Pt(){N=!1;let t=Math.ceil(y.element.offsetHeight-st.clientHeight+st.scrollHeight);t!==at&&(at=t,k({type:"size",height:t}))}var it=()=>{N||(N=!0,requestAnimationFrame(Pt))};new ResizeObserver(it).observe(y.element);new MutationObserver(it).observe(y.element,{subtree:!0,childList:!0,characterData:!0,attributes:!0});k({type:"ready"});})();
