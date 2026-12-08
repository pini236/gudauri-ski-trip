/* the earlier proposal (design/games-yaniv/cards-wheels/board.html), copied for the before column */
const SU={S:'M12 2C9 6.5 3.5 9.5 3.5 14a4.2 4.2 0 0 0 7.3 2.8L9.5 21h5l-1.3-4.2A4.2 4.2 0 0 0 20.5 14C20.5 9.5 15 6.5 12 2z',H:'M12 21C7 16.5 2.5 13 2.5 8.2A4.7 4.7 0 0 1 12 6a4.7 4.7 0 0 1 9.5 2.2C21.5 13 17 16.5 12 21z',D:'M12 2l7.5 10L12 22 4.5 12z',C:'M12 2.5a4.3 4.3 0 0 0-3.6 6.7A4.3 4.3 0 1 0 10.6 16L9.5 21h5l-1.1-5a4.3 4.3 0 1 0 2.2-6.8A4.3 4.3 0 0 0 12 2.5z'};
const COL={S:'#1A1B25',H:'#D63A2B',D:'#2456C9',C:'#17824F',X:'#B8770B'};
const PAPER='#FBF5E6',INK='#1A1B25',RED='#E2472F',CREAM='#F7EFD9';
const W=100,H=147;
function pip(s,x,y,sz,flip,col){const k=sz/24;return `<path d="${SU[s]}" fill="${col||COL[s]}" transform="translate(${x-sz/2} ${y-sz/2}) ${flip?`rotate(180 ${sz/2} ${sz/2})`:''} scale(${k})"/>`;}
function star(cx,cy,r,col){let d='';for(let i=0;i<16;i++){const a=-Math.PI/2+i*Math.PI/8,rr=i%2?r*.55:r;d+=(i?'L':'M')+(cx+rr*Math.cos(a)).toFixed(1)+' '+(cy+rr*Math.sin(a)).toFixed(1);}return `<path d="${d}Z" fill="${col}"/>`;}
const rk=c=>c[0]==='T'?'10':c[0];
function shell(inner){return `<svg viewBox="0 0 ${W} ${H}"><rect x="0" y="0" width="${W}" height="${H}" rx="11" fill="${PAPER}" stroke="#EFE5CC"/>${inner}</svg>`;}
/* today: the Android drawing as it is (Cards.kt) */
function oldFace(c){
  const s=c[1],col=COL[s]||COL.X;let g=`<rect x="4.5" y="4.5" width="91" height="138" rx="8" fill="none" stroke="rgba(26,27,37,.14)" stroke-width=".8"/>`;
  if(c[0]==='X') return shell(g+star(50,62,32,COL.X)+`<text x="50" y="132" text-anchor="middle" font-family="Rubik" font-weight="800" font-size="40" fill="${COL.X}">0</text>`);
  g+=`<text x="10" y="${c[0]==='T'?36:42}" font-family="Rubik" font-weight="800" font-size="${c[0]==='T'?32:40}" fill="${col}">${rk(c)}</text>`;
  const court='JQK'.indexOf(c[0])+1;
  if(court){for(let i=0;i<court;i++)g+=`<path d="M${50+i*13} ${20.6-9.5} l4.5 9.5 -4.5 9.5 -4.5 -9.5z" fill="${col}"/>`;
    g+=`<rect x="8" y="56" width="84" height="79" rx="7" fill="${col}"/><rect x="13" y="61" width="74" height="69" rx="4" fill="none" stroke="rgba(251,245,230,.85)"/>`+pip(s,50,95,32,false,PAPER);}
  else{g+=pip(s,22,62,18);g+=c[0]==='A'?pip(s,50,91,44):pip(s,64,107,42);}
  return shell(g);
}
function oldBack(){let g=`<rect width="100" height="147" rx="12" fill="${RED}" stroke="${CREAM}"/><rect x="10" y="10" width="80" height="127" rx="5" fill="none" stroke="rgba(247,239,217,.85)" stroke-width="2.8"/><clipPath id="ob"><rect x="10" y="10" width="80" height="127"/></clipPath><g clip-path="url(#ob)" stroke="rgba(247,239,217,.3)" stroke-width="1.4">`;
  for(let x=-137;x<=247;x+=20)g+=`<line x1="${x}" y1="10" x2="${x+147}" y2="157"/><line x1="${x}" y1="157" x2="${x+147}" y2="10"/>`;
  g+=`</g><circle cx="50" cy="73.5" r="20" fill="${RED}"/>`+star(50,73.5,17,CREAM)+`<circle cx="50" cy="73.5" r="4" fill="${RED}"/>`;return `<svg viewBox="0 0 100 147">${g}</svg>`;}
/* the proposal: corner indices at both ends, printed pip layouts, a two-way court panel, a finer back */
const L=[[],[[50,.5]],[[50,0],[50,1]],[[50,0],[50,.5],[50,1]],[[30,0],[70,0],[30,1],[70,1]],[[30,0],[70,0],[50,.5],[30,1],[70,1]],[[30,0],[70,0],[30,.5],[70,.5],[30,1],[70,1]],[[30,0],[70,0],[50,.25],[30,.5],[70,.5],[30,1],[70,1]],[[30,0],[70,0],[50,.25],[30,.5],[70,.5],[50,.75],[30,1],[70,1]],[[30,0],[70,0],[30,1/3],[70,1/3],[50,.5],[30,2/3],[70,2/3],[30,1],[70,1]],[[30,0],[70,0],[50,1/6],[30,1/3],[70,1/3],[30,2/3],[70,2/3],[50,5/6],[30,1],[70,1]]];
function idx(c,col,s){const t=rk(c),big=t==='10';return `<g><text x="13" y="29" text-anchor="middle" font-family="Rubik" font-weight="900" font-size="${big?24:30}" letter-spacing="${big?-2:0}" fill="${col}">${t}</text>${s?pip(s,13,42,14):''}</g>`;}
function corners(c,col,s){const i=idx(c,col,s);return i+`<g transform="rotate(180 50 73.5)">${i}</g>`;}
function newFace(c){
  const s=c[1],col=COL[s]||COL.X;let g=`<rect x="3.5" y="3.5" width="93" height="140" rx="8.5" fill="none" stroke="rgba(26,27,37,.16)" stroke-width=".8"/>`;
  if(c[0]==='X'){const j=`<text x="11" y="25" text-anchor="middle" font-family="Rubik" font-weight="900" font-size="22" fill="${COL.X}">0</text>`+star(11,36,6,COL.X);
    return shell(g+j+`<g transform="rotate(180 50 73.5)">${j}</g><circle cx="50" cy="73.5" r="30" fill="none" stroke="${COL.X}" stroke-width="1.2" stroke-dasharray="2 3"/>`+star(50,73.5,25,COL.X)+`<circle cx="50" cy="73.5" r="7" fill="${PAPER}"/>`);}
  g+=corners(c,col,s);
  const court='JQK'.indexOf(c[0])+1;
  if(court){const half=`<text x="50" y="66" text-anchor="middle" font-family="Suez One" font-size="40" fill="${col}">${c[0]}</text>`+pip(s,33,43,12)+pip(s,67,43,12)+
      `<g fill="${col}">${Array.from({length:court},(_,i)=>`<circle cx="${50+(i-(court-1)/2)*8}" cy="30" r="2.4"/>`).join('')}</g>`;
    g+=`<rect x="21" y="16" width="58" height="115" rx="4" fill="color-mix(in srgb,${col} 9%,${PAPER})" stroke="${col}" stroke-width="1.6"/><rect x="24.5" y="19.5" width="51" height="108" rx="2" fill="none" stroke="${col}" stroke-width=".7"/>`+
      `<line x1="24.5" y1="73.5" x2="75.5" y2="73.5" stroke="${col}" stroke-width=".9"/>`+half+`<g transform="rotate(180 50 73.5)">${half}</g>`;}
  else if(c[0]==='A'){g+=`<circle cx="50" cy="73.5" r="26" fill="none" stroke="${col}" stroke-width=".9"/>`+pip(s,50,73.5,36);}
  else{const n=+rk(c);L[n].forEach(([x,f])=>{const y=30+f*87;g+=pip(s,x<50?x+6:x>50?x-6:x,y,n>8?14:16,f>.5);});}
  return shell(g);
}
function newBack(){let g=`<rect width="100" height="147" rx="11" fill="${PAPER}"/><rect x="5" y="5" width="90" height="137" rx="7" fill="${RED}"/><rect x="9" y="9" width="82" height="129" rx="4" fill="none" stroke="${CREAM}" stroke-width="1.1"/><clipPath id="nb"><rect x="11.5" y="11.5" width="77" height="124" rx="2.5"/></clipPath><g clip-path="url(#nb)"><g stroke="rgba(247,239,217,.42)" stroke-width=".8">`;
  for(let x=-140;x<=240;x+=7)g+=`<line x1="${x}" y1="0" x2="${x+147}" y2="147"/><line x1="${x}" y1="147" x2="${x+147}" y2="0"/>`;
  g+=`</g></g><rect x="11.5" y="11.5" width="77" height="124" rx="2.5" fill="none" stroke="${CREAM}" stroke-width=".6"/>`;
  [[18,18],[82,18],[18,129],[82,129]].forEach(([x,y])=>g+=`<circle cx="${x}" cy="${y}" r="4.2" fill="${RED}" stroke="${CREAM}" stroke-width=".8"/><circle cx="${x}" cy="${y}" r="1.4" fill="${CREAM}"/>`);
  g+=`<ellipse cx="50" cy="73.5" rx="22" ry="27" fill="${RED}" stroke="${CREAM}" stroke-width="1.1"/><ellipse cx="50" cy="73.5" rx="18.5" ry="23.5" fill="none" stroke="${CREAM}" stroke-width=".6"/>`+star(50,73.5,15,CREAM)+`<circle cx="50" cy="73.5" r="4" fill="${RED}"/>`;
  return `<svg viewBox="0 0 100 147">${g}</svg>`;}
