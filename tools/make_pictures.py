"""Makes the main mod's poster.png (512 x 512, the whole picture) and icon.png (64 x 64, the mosquito cut out on light green: the game draws it
at 28 pixels, where the dark original can't be read) from source/KnoxInsects/pictures/mosquito.png. Uses Edge without a window."""
import base64, json, pathlib, re, subprocess, tempfile
P = pathlib.Path(__file__).parent.parent / "source/KnoxInsects/pictures"
JS = """(async()=>{const im=new Image;im.src=SRC;await im.decode();const N=im.width,cv=(w,h=w)=>{const c=document.createElement("canvas");c.width=w;c.height=h;return c};
// cut the insect out: warm or bright pixels, plus the black outline next to them
const a=cv(N),g=a.getContext("2d",{willReadFrequently:true});g.drawImage(im,0,0);const d=g.getImageData(0,0,N,N),p=d.data,core=new Uint8Array(N*N),K=N/1024;
for(let i=0;i<N*N;i++){const r=p[4*i],G=p[4*i+1],b=p[4*i+2],l=(r+G+b)/3;if(r-b>6&&r>=G-1||l>95)core[i]=1}
// drop specks: keep the largest connected piece
const lab=new Int32Array(N*N);let best=0,bn=0,n=0;const st=[];for(let s=0;s<N*N;s++)if(core[s]&&!lab[s]){n++;let c=0;st.push(s);lab[s]=n;while(st.length){const i=st.pop();c++;const x=i%N,y=i/N|0;for(let dy=-7;dy<=7;dy++)for(let dx=-7;dx<=7;dx++){const X=x+dx,Y=y+dy,j=Y*N+X;if(X>=0&&Y>=0&&X<N&&Y<N&&core[j]&&!lab[j]){lab[j]=n;st.push(j)}}}if(c>bn){bn=c;best=n}}
const R=Math.round(5*K),m=new Uint8Array(N*N);let x0=N,y0=N,x1=0,y1=0;for(let i=0;i<N*N;i++)if(lab[i]==best){const x=i%N,y=i/N|0;x0=Math.min(x0,x);x1=Math.max(x1,x);y0=Math.min(y0,y);y1=Math.max(y1,y);for(let dy=-R;dy<=R;dy++)for(let dx=-R;dx<=R;dx++)if(dx*dx+dy*dy<=R*R){const j=(y+dy)*N+x+dx;if(core[j]||(p[4*j]+p[4*j+1]+p[4*j+2])/3<30)m[j]=1}}
for(let i=0;i<N*N;i++)p[4*i+3]=m[i]?255:0;const cut=cv(N);cut.getContext("2d").putImageData(d,0,0);
const down=(c,s)=>{let w=c.width;while(w>s*2){const t=cv(w/2|0);const h=t.getContext("2d");h.imageSmoothingQuality="high";h.drawImage(c,0,0,t.width,t.height);c=t;w=t.width}const t=cv(s),h=t.getContext("2d");h.imageSmoothingQuality="high";h.drawImage(c,0,0,s,s);return t};
const mk=(src,x,y,w,bg,f,halo)=>{const c=cv(512),h=c.getContext("2d");if(bg){const r=h.createRadialGradient(256,256,40,256,256,300);r.addColorStop(0,bg[0]);r.addColorStop(1,bg[1]);h.fillStyle=r;h.beginPath();h.roundRect(0,0,512,512,bg[2]);h.fill();h.clip()}
 if(halo){const t=cv(512),q=t.getContext("2d");q.drawImage(src,x*K,y*K,w*K,w*K,0,0,512,512);q.globalCompositeOperation="source-in";q.fillStyle=halo[0];q.fillRect(0,0,512,512);for(let k=0;k<32;k++)h.drawImage(t,Math.cos(k/16*Math.PI)*halo[1],Math.sin(k/16*Math.PI)*halo[1])}
 h.filter=f||"none";h.drawImage(src,x*K,y*K,w*K,w*K,0,0,512,512);return c};
const icon=mk(cut,225,215,600,["#d3dcbd","#869878",70],"brightness(1.15)",["#1a140c",2.5]);
document.body.textContent="@@"+JSON.stringify({poster:down(im,512).toDataURL(),icon:down(icon,64).toDataURL()})+"@@"})().catch(e=>document.body.textContent="@@"+JSON.stringify({error:""+e.stack})+"@@")"""
src = "data:image/png;base64," + base64.b64encode((P / "mosquito.png").read_bytes()).decode()
with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as d:
    page = pathlib.Path(d) / "page.html"; page.write_text("<meta charset=utf-8><body><script>const SRC=" + json.dumps(src) + ";" + JS + "</script>", "utf8")
    r = subprocess.run([r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe", "--headless=new", "--user-data-dir=" + d + r"\edge", "--virtual-time-budget=20000", "--dump-dom", page.as_uri()], capture_output=True, text=True, encoding="utf-8", timeout=60)
m = re.search(r"@@(\{.*?\})@@", r.stdout.split("</script>")[-1], re.S)
v = json.loads(m[1]) if m else {"error": "no answer from Edge"}
if "error" in v: raise SystemExit(v["error"])
for n in v: b = base64.b64decode(v[n].split(",")[1]); (P / f"{n}.png").write_bytes(b); print(n, len(b), "bytes")
