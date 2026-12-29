// Monta o jogo para o navegador, sem precisar do Godot instalado. Uso:
//   node testes/montar.js . build/CriticalDraw.html
//   node testes/montar.js . build/teste.html testes/teste_regras.tscn,testes/teste_tela.tscn
// Troca os arquivos do jogo dentro de build/base.html, uma exportação web pronta do Godot 4.8.
// Se o ícone ou o project.godot mudarem, é preciso uma exportação nova.
const fs=require('fs'),z=require('zlib'),path=require('path'),crypto=require('crypto');
const [,,proj,saida,testes]=process.argv;
let t=fs.readFileSync(path.join(__dirname,'..','build','base.html'),'latin1');
const tag='id="game.pck">',a=t.indexOf(tag)+tag.length,b=t.indexOf('</script>',a);
const p=z.gunzipSync(Buffer.from(t.slice(a,b),'base64'));
const base=Number(p.readBigUInt64LE(24));let o=Number(p.readBigUInt64LE(32));let n=p.readUInt32LE(o);o+=4;
const arq=new Map();
for(let i=0;i<n;i++){const l=p.readUInt32LE(o);o+=4;const nm=p.slice(o,o+l).toString().replace(/\0/g,'');o+=l;
 const of=Number(p.readBigUInt64LE(o)),sz=Number(p.readBigUInt64LE(o+8));o+=36;arq.set(nm,p.slice(base+of,base+of+sz));}
for(const k of [...arq.keys()])if(/^(scripts|testes|idiomas)\//.test(k)||k==='main.tscn.remap'||k.startsWith('.godot/exported')||k==='.godot/uid_cache.bin')arq.delete(k);
const ler=f=>Buffer.from(fs.readFileSync(path.join(proj,f),'utf8').replace(/\r\n/g,'\n'));
if(ler('icon.svg').toString()!==arq.get('icon.svg').toString())throw 'icone mudou: precisa de exportacao nova';
arq.set('main.tscn',ler('main.tscn'));
for(const d of testes?['scripts','idiomas','testes']:['scripts','idiomas'])for(const f of fs.readdirSync(path.join(proj,d)))if(/\.(gd|tscn)$/.test(f))arq.set(d+'/'+f,ler(d+'/'+f));
if(testes){const l=testes.split(',');
 arq.set('todo.tscn',Buffer.from(`[gd_scene load_steps=${l.length+1} format=3]\n\n`+l.map((s,i)=>`[ext_resource type="PackedScene" path="res://${s}" id="${i+1}"]\n`).join('')+`\n[node name="Todos" type="Node"]\n`+l.map((s,i)=>`\n[node name="T${i}" parent="." instance=ExtResource("${i+1}")]\n`).join('')));
 const pb=Buffer.from(arq.get('project.binary')),i=pb.indexOf('res://main.tscn');if(i<0)throw 'cena principal';pb.write('res://todo.tscn',i);arq.set('project.binary',pb);}
const al=(x,m)=>Math.ceil(x/m)*m;let dados=[],pos=0,dir=[];
for(const [k,d] of [...arq].sort((x,y)=>x[0]<y[0]?-1:1)){const cheio=al(d.length,16);dados.push(d,Buffer.alloc(cheio-d.length));
 const nb=Buffer.from(k),l=al(nb.length,4),e=Buffer.alloc(4+l+36);e.writeUInt32LE(l,0);nb.copy(e,4);e.writeBigUInt64LE(BigInt(pos),4+l);e.writeBigUInt64LE(BigInt(d.length),12+l);crypto.createHash('md5').update(d).digest().copy(e,20+l);dir.push(e);pos+=cheio;}
const cab=Buffer.from(p.slice(0,base));cab.writeBigUInt64LE(BigInt(base+pos),32);const q=Buffer.alloc(4);q.writeUInt32LE(dir.length);
const novo=Buffer.concat([cab,...dados,q,...dir]);
t=t.slice(0,a)+z.gzipSync(novo,{level:9}).toString('base64')+t.slice(b);
const velho=`"game.pck": ${p.length}`;if(t.split(velho).length!==2)throw 'tamanho';t=t.replace(velho,`"game.pck": ${novo.length}`);
fs.writeFileSync(saida,t,'latin1');console.log('ok',saida,dir.length,'arquivos',novo.length);
