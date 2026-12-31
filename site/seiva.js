'use strict';
const parado = matchMedia('(prefers-reduced-motion: reduce)');
const $ = id => document.getElementById(id);

// A seiva do alto: calda, fios e a gota que cai quando a página rola.
// Sem WebGL, ficam no lugar o desenho em SVG e o ícone.
{
  const tela = $('liquido'), topo = $('topo'), lugar = $('gota');
  const gl = tela.getContext('webgl', { alpha: true, antialias: false, powerPreference: 'low-power' });
  const vs = 'attribute vec2 a;void main(){gl_Position=vec4(a,0.,1.);}';
  const fs = `precision highp float;
uniform vec2 R;uniform float T,Q,B,S,W;uniform vec2 G,M;
float sm(float a,float b,float k){float h=max(k-abs(a-b),0.)/k;return min(a,b)-h*h*k*.25;}
float cone(vec3 p,float r1,float r2,float h){vec2 q=vec2(length(p.xz),p.y);float b=(r1-r2)/h,a=sqrt(max(0.,1.-b*b)),k=dot(q,vec2(-b,a));
 if(k<0.)return length(q)-r1;if(k>a*h)return length(q-vec2(0.,h))-r2;return dot(q,vec2(a,b))-r1;}
float fio(vec3 p,float x,float l,float r){p.x-=x;float y=B-l;p.y-=y;return cone(p,r,r*.62,l+.2);}
float map(vec3 p){
 float d=max(B+.045*sin(p.x*2.1+T*.35)+.025*sin(p.x*5.3-T*.5)-p.y,abs(p.z)-.3);
 float w=.035*sin(T*.7);
 d=sm(d,fio(p,W*.06,.17+w,.05),.2);
 if(W>1.4){d=sm(d,fio(p,W*.31,.10-w,.036),.2);
 d=sm(d,fio(p,W*.56,.21+w*.8,.045),.2);}
 d=sm(d,fio(p,W*.955,.26-w,.055),.2);
 float cai=smoothstep(.12,1.,Q);
 vec3 c=vec3(G.x+M.x*.10*(1.-cai),G.y-cai*1.55+.018*sin(T*.9)+M.y*.05,0.);
 float s=1.+.035*sin(T*.9+1.);
 float h=max(B-c.y,.1);
 vec3 q=p-c;q.x-=(-M.x*.10*(1.-cai))*clamp(q.y/h,0.,1.);
 q.y/=s;
 float corpo=cone(q,S,S*.13,S*1.75);
 d=sm(d,corpo,.12);
 float solta=smoothstep(.08,.3,Q);
 float ate=mix(h,.12,solta);
 vec3 f=p-vec3(G.x,B-ate,0.);f.x-=M.x*.10*(1.-solta)*clamp(1.-f.y/max(ate,.01),0.,1.);
 float grosso=S*.15*mix(1.,.55,solta);
 d=sm(d,cone(f,grosso,grosso*1.5,ate+.2),.24);
 return d;}
vec3 nor(vec3 p){vec2 e=vec2(.004,0.);return normalize(vec3(map(p+e.xyy)-map(p-e.xyy),map(p+e.yxy)-map(p-e.yxy),map(p+e.yyx)-map(p-e.yyx)));}
float caixa(vec2 p,vec2 b,float r){vec2 q=abs(p)-b+r;return length(max(q,0.))+min(max(q.x,q.y),0.)-r;}
void main(){
 vec2 u=vec2(gl_FragCoord.x/R.y*2.,gl_FragCoord.y/R.y*2.-1.);
 vec3 p=vec3(u,1.);float d=0.,m=9.;
 for(int i=0;i<44;i++){d=map(p);m=min(m,d);if(d<.003||p.z<-.5)break;p.z-=d*.9;}
 if(d>.01){
  float a=1.-smoothstep(0.,2.4/R.y,m);
  float som=0.;vec3 o=vec3(u+vec2(-.05,.07),0.);som=.20*(1.-smoothstep(-.02,.12,map(o)));
  vec4 c=vec4(vec3(.36,0.,.09)*som,som);
  gl_FragColor=mix(c,vec4(.40,0.,.09,1.),a);return;}
 vec3 n=nor(p),r=reflect(vec3(0.,0.,-1.),n);
 float borda=pow(1.-clamp(n.z,0.,1.),2.2);
 float alto=clamp(n.y*.5+.5,0.,1.);
 vec3 c=mix(vec3(.62,.0,.12),vec3(.93,.075,.15),alto);
 vec2 e=(u-(G+vec2(0.,-smoothstep(.12,1.,Q)*1.55)))/S;
 float dentro=smoothstep(1.35,.0,length(e-vec2(.32,-.42)));
 c=mix(c,vec3(1.,.36,.13),dentro*.85);
 c=mix(c,vec3(1.,.78,.30),dentro*dentro*.8);
 c=mix(c,vec3(.34,0.,.08),borda*.9);
 vec2 z=r.xy/(1.+max(r.z,-.6));
 float j=smoothstep(.05,-.03,caixa(z-vec2(-.42,.40),vec2(.13,.24),.1));
 float j2=smoothstep(.04,-.02,caixa(z-vec2(.52,.05),vec2(.03,.34),.03));
 c+=j*vec3(.95,.85,.82)+j2*vec3(.38,.16,.13);
 c+=vec3(1.,.35,.2)*pow(clamp(dot(n,normalize(vec3(.5,-.75,.35))),0.,1.),3.)*.28;
 gl_FragColor=vec4(min(c,1.),1.);}`;
  const peca = (tipo, texto) => { const s = gl.createShader(tipo); gl.shaderSource(s, texto); gl.compileShader(s); return s; };
  let prog = null;
  if (gl) {
    prog = gl.createProgram();
    gl.attachShader(prog, peca(gl.VERTEX_SHADER, vs));
    gl.attachShader(prog, peca(gl.FRAGMENT_SHADER, fs));
    gl.linkProgram(prog);
    if (!gl.getProgramParameter(prog, gl.LINK_STATUS)) prog = null;
  }
  if (prog) {
    gl.useProgram(prog);
    gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
    gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
    gl.enableVertexAttribArray(0);
    gl.bindAttribLocation(prog, 0, 'a');
    gl.vertexAttribPointer(gl.getAttribLocation(prog, 'a'), 2, gl.FLOAT, false, 0, 0);
    const u = {};
    for (const n of ['R', 'T', 'Q', 'B', 'S', 'W', 'G', 'M']) u[n] = gl.getUniformLocation(prog, n);
    let escala = Math.min(devicePixelRatio || 1, 1.5), visivel = true, pedido = 0, antes = 0, soma = 0, conta = 0;
    let L = 1, A = 1, gx = 0, gy = 0, gs = .3, base = .8, lento = false;
    const mouse = [0, 0], alvo = [0, 0];
    const medir = () => {
      L = topo.clientWidth; A = topo.clientHeight;
      const t = topo.getBoundingClientRect(), g = lugar.getBoundingClientRect(), px = 2 / A;
      gx = (g.left - t.left + g.width / 2) * px;
      gy = 1 - (g.top - t.top + g.height * .6) * px;
      gs = Math.min(g.width * .36, g.height * .30, 210) * px;
      base = 1 - Math.min(100, 76 + L * .02) * px;
      tela.width = Math.round(L * escala); tela.height = Math.round(A * escala);
      gl.viewport(0, 0, tela.width, tela.height);
    };
    const desenhar = t => {
      gl.uniform2f(u.R, tela.width, tela.height);
      gl.uniform1f(u.T, t / 1000);
      gl.uniform1f(u.Q, parado.matches ? 0 : Math.min(1, Math.max(0, scrollY / (A * .75))));
      gl.uniform1f(u.B, base); gl.uniform1f(u.S, gs); gl.uniform1f(u.W, L / A * 2);
      gl.uniform2f(u.G, gx, gy); gl.uniform2f(u.M, mouse[0], mouse[1]);
      gl.drawArrays(gl.TRIANGLES, 0, 3);
    };
    const quadro = t => {
      pedido = 0;
      if (antes) {
        // Se a placa não acompanha, menos pontos; se nem assim, só redesenha ao rolar.
        soma += Math.min(t - antes, 200);
        if (++conta === 24) {
          if (soma / conta > 26) { if (escala > .55) { escala *= .7; medir(); } else lento = true; }
          soma = conta = 0;
        }
      }
      antes = t;
      for (const i of [0, 1]) mouse[i] += (alvo[i] - mouse[i]) * .06;
      desenhar(t);
      if (visivel && !lento && !parado.matches && !document.hidden) pedir(); else antes = 0;
    };
    const pedir = () => { if (!pedido) pedido = requestAnimationFrame(quadro); };
    new ResizeObserver(() => { medir(); pedir(); }).observe(topo);
    new IntersectionObserver(e => { visivel = e[0].isIntersecting; if (visivel) pedir(); }).observe(topo);
    document.addEventListener('visibilitychange', pedir);
    document.fonts.ready.then(() => { medir(); pedir(); });
    addEventListener('scroll', () => { if (visivel) pedir(); }, { passive: true });
    topo.addEventListener('pointermove', e => {
      if (e.pointerType !== 'mouse') return;
      alvo[0] = e.clientX / L * 2 - 1; alvo[1] = 1 - e.clientY / innerHeight * 2;
    });
    tela.addEventListener('webglcontextlost', () => { visivel = false; document.documentElement.classList.remove('vivo'); });
    medir(); desenhar(0);
    document.documentElement.classList.add('vivo');
  }
}

// O veio que desce entre os recursos, com o pingo na ponta.
{
  const secao = $('folhas'), svg = $('veio'), pingo = $('pingo');
  const [leito, corre] = svg.querySelectorAll('path');
  let total = 0, topoV = 0, fimV = 0;
  const tracar = () => {
    const s = secao.getBoundingClientRect();
    const pts = [...secao.querySelectorAll('article')].map(a => {
      const [x, y] = [...a.children].map(c => c.getBoundingClientRect()).sort((m, n) => m.left - n.left);
      return [(x.right + y.left) / 2 - s.left, (y.top + y.bottom) / 2 - s.top];
    });
    const mais = secao.querySelector('.mais').getBoundingClientRect();
    let [x, y] = pts[0], d = `M${x} ${y - 190}L${x} ${y}`;
    topoV = y - 190;
    for (const [a, b] of [...pts.slice(1), [s.width / 2, mais.top - s.top - 50]]) {
      const m = (y + b) / 2;
      d += `C${x} ${m + 60} ${a} ${m - 60} ${a} ${b}`; x = a; y = b;
    }
    fimV = y;
    leito.setAttribute('d', d); corre.setAttribute('d', d);
    total = corre.getTotalLength();
    corre.style.strokeDasharray = total;
    correr();
  };
  const correr = () => {
    const alvo = parado.matches ? fimV : Math.min(fimV, Math.max(topoV, innerHeight * .6 - secao.getBoundingClientRect().top));
    // O comprimento em que o veio chega à altura pedida.
    let a = 0, b = total;
    for (let i = 0; i < 14; i++) { const m = (a + b) / 2; if (corre.getPointAtLength(m).y < alvo) a = m; else b = m; }
    const p = corre.getPointAtLength(a);
    corre.style.strokeDashoffset = total - a;
    pingo.setAttribute('transform', `translate(${p.x} ${p.y + 8})`);
  };
  new ResizeObserver(tracar).observe(secao);
  let marcado = false;
  addEventListener('scroll', () => {
    if (marcado || !total || !svg.clientWidth) return;
    marcado = true;
    requestAnimationFrame(() => { marcado = false; correr(); });
  }, { passive: true });
}

// O vídeo toca sozinho quando aparece, a não ser que a pessoa o pause ou prefira menos movimento.
{
  const v = $('filme'), b = $('toca');
  let quis = !parado.matches;
  const nome = () => { b.textContent = v.paused ? 'Ver o vídeo' : 'Pausar'; };
  v.addEventListener('play', nome); v.addEventListener('pause', nome);
  b.addEventListener('click', () => { quis = v.paused; if (quis) v.play().catch(nome); else v.pause(); });
  new IntersectionObserver(e => {
    if (e[0].isIntersecting) { if (quis) v.play().catch(nome); } else v.pause();
  }, { threshold: .35 }).observe(v);
}

// Os botões seguem a versão mais nova publicada; sem resposta, ficam na que está escrita na página.
fetch('https://api.github.com/repos/TheoOliveira/blood-browser/releases/latest')
  .then(r => r.ok ? r.json() : Promise.reject())
  .then(({ tag_name, assets }) => {
    if (!/^v\d+\.\d+\.\d+$/.test(tag_name)) return;
    for (const a of document.querySelectorAll('[data-pacote]')) {
      const f = assets.find(f => f.name.endsWith(a.dataset.pacote));
      if (f && f.browser_download_url.startsWith('https://github.com/TheoOliveira/')) a.href = f.browser_download_url;
    }
    document.querySelector('[data-versao]').textContent = tag_name.slice(1);
  }).catch(() => {});
