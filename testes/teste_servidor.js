// Testes do servidor das salas. Uso: node testes/teste_servidor.js
const {spawn}=require('child_process'),path=require('path'),net=require('net'),fs=require('fs'),os=require('os'),zlib=require('zlib');
const PORTA=8071,ESPERA=2;
const PASTA=fs.mkdtempSync(path.join(os.tmpdir(),'criticaldraw-site-'));
fs.writeFileSync(path.join(PASTA,'index.html'),'<p>jogo</p>');fs.writeFileSync(path.join(PASTA,'a.js'),'original');fs.writeFileSync(path.join(PASTA,'a.js.gz'),zlib.gzipSync('já comprimido'));
const s=spawn(process.execPath,[path.join(__dirname,'..','servidor','servidor.js')],{env:{...process.env,PORT:PORTA,PASTA,ESPERA,SILENCIO:2},stdio:['ignore','pipe','inherit']});
let certos=0,falhas=0;
const conferir=(ok,nome)=>{if(ok)certos++;else{falhas++;console.log('FALHOU:',nome);}};
const dormir=ms=>new Promise(r=>setTimeout(r,ms));
async function ate(f,ms=1500){const fim=Date.now()+ms;while(Date.now()<fim){if(f())return true;await dormir(10);}return !!f();}
class C{
	constructor(vivo=true){this.m=[];this.b=[];this.fechada=false;this.w=new WebSocket('ws://127.0.0.1:'+PORTA+'/sala');this.w.binaryType='arraybuffer';
		this.w.onmessage=e=>typeof e.data==='string'?this.m.push(JSON.parse(e.data)):this.b.push(Buffer.from(e.data));this.w.onclose=()=>{this.fechada=true;clearInterval(this.r);};this.w.onerror=()=>{};
		if(vivo)this.r=setInterval(()=>this.w.readyState===1&&this.f({t:'oi'}),500);}
	async abrir(){await ate(()=>this.w.readyState===1);return this;}
	f(o){this.w.send(JSON.stringify(o));}
	u(t){return this.m.filter(x=>x.t===t).at(-1);}
	async espera(t,f=()=>true){await ate(()=>this.u(t)&&f(this.u(t)));return this.u(t);}
}
const novo=async v=>new C(v).abrir();
async function sala(vagas,gente){
	const j=await novo();j.f({t:'criar',vagas,versao:1});const {codigo}=await j.espera('dentro');const c=[j];
	for(let i=1;i<gente;i++){const x=await novo();x.f({t:'entrar',codigo,versao:1});await x.espera('dentro');c.push(x);}
	return {codigo,c};
}
const prontos=async c=>{c.forEach(x=>x.f({t:'pronto',valor:true}));await c[0].espera('comecar');};
(async()=>{
	await new Promise(r=>s.stdout.once('data',r));
	{ // páginas
		const site='http://127.0.0.1:'+PORTA,p=await fetch(site+'/');
		conferir(p.status===200&&await p.text()==='<p>jogo</p>'&&p.headers.get('content-encoding')==='gzip','entrega a página comprimida');
		conferir(await(await fetch(site+'/',{headers:{'accept-encoding':'identity'}})).text()==='<p>jogo</p>','entrega sem comprimir a quem não aceita');
		conferir(await(await fetch(site+'/a.js')).text()==='já comprimido','usa o arquivo comprimido na publicação');
		const marca=p.headers.get('etag');fs.utimesSync(path.join(PASTA,'index.html'),new Date(),new Date(Date.now()+60000));
		conferir((await fetch(site+'/',{headers:{'if-none-match':'W/'+marca}})).status===304,'publicar de novo sem mudar não baixa outra vez');
	}
	{ // sala de espera
		const {codigo,c:[j,a]}=await sala(3,2);
		conferir(/^[2-9A-HJKMNP-TV-Z]{4}$/.test(codigo),'código de 4 letras');
		conferir(a.u('dentro').lugar===1,'lugar do convidado');
		j.f({t:'pronto',valor:true});await j.espera('sala',x=>x.pessoas[0].pronto);await dormir(80);
		conferir(!j.u('comecar'),'espera todos marcarem Pronto');
		j.f({t:'pronto',valor:false});a.f({t:'pronto',valor:true});await dormir(80);
		conferir(!j.u('comecar'),'dá para desmarcar');
		const b=await novo();b.f({t:'entrar',codigo,versao:1});await b.espera('dentro');
		j.f({t:'pronto',valor:true});await dormir(80);
		conferir(!j.u('comecar'),'quem acabou de entrar também precisa marcar');
		const d=await novo();d.f({t:'entrar',codigo,versao:1});conferir((await d.espera('recusa')).motivo==='CHEIA','sala cheia');
		const e=await novo();e.f({t:'entrar',codigo,versao:9});conferir((await e.espera('recusa')).motivo==='VERSAO','versão diferente');
		e.f({t:'entrar',codigo:'0000',versao:1});conferir(await ate(()=>e.u('recusa').motivo==='FALHOU'),'sala que não existe');
		b.w.close();conferir(await ate(()=>j.u('comecar')),'quem sai da espera libera o lugar, e os prontos começam');
		d.f({t:'entrar',codigo,versao:1});conferir(await ate(()=>d.u('recusa').motivo==='COMECOU'),'partida começada');
	}
	{ // apelidos
		const {c:[j,a]}=await sala(2,2);const nome=async(x,v,i)=>{x.f({t:'nome',valor:v});await dormir(60);return j.u('sala').pessoas[i].nome;};
		conferir(await nome(j,' Ana\u202e\n Maria ',0)==='Ana Maria','limpa o apelido');
		conferir(await nome(a,'ana maria',1)==='ana maria 2','apelido repetido ganha um número');
		conferir((await nome(a,'x'.repeat(5000),1)).length===12&&await nome(a,{},1)==='','apelido grande ou inválido não atrapalha');
	}
	{ // configurações
		const {c:[j,a,b]}=await sala(4,3);const aj=async(x,vagas,ajustes)=>{x.f({t:'ajustar',vagas,ajustes});await dormir(70);return j.u('sala');};
		b.f({t:'pronto',valor:true});await j.espera('sala',x=>x.pessoas[2].pronto);
		let v=await aj(a,2,{modo:'x'});conferir(v.pessoas.length===4&&!v.ajustes.modo,'convidado não muda as configurações');
		v=await aj(j,2,{modo:'x'});conferir(v.pessoas.length===3&&v.ajustes.modo==='x'&&!v.pessoas[2].pronto,'quem criou muda, e os outros marcam Pronto de novo');
		a.w.close();await ate(()=>j.u('sala').pessoas[1]===null);await aj(j,2,{modo:'x'});
		conferir(b.u('dentro').lugar===1&&j.u('sala').pessoas.length===2,'quem fica chega para a frente');
		for(const [n,x] of [[9,{}],[3,null],[3,[]],[3,{a:'x'.repeat(400)}],['3',{}]])await aj(j,n,x);
		conferir(j.u('sala').pessoas.length===2,'configurações inválidas não mudam nada');
		j.f({t:'pronto',valor:true});v=await aj(j,4,{});conferir(v.pessoas.length===2,'depois de Pronto não muda');
	}
	{ // mensagens
		const {c}=await sala(3,3);const [j,a,b]=c;
		a.w.send(Buffer.from([0,7]));await dormir(80);conferir(j.b.length===0,'pedidos antes do começo não passam');
		await prontos(c);
		a.w.send(Buffer.from([2,7,8]));await ate(()=>j.b.length);
		conferir(j.b[0]?.equals(Buffer.from([1,7,8])),'o lugar não pode ser falsificado');
		j.w.send(Buffer.from([2,5]));await ate(()=>b.b.length);await dormir(50);
		conferir(b.b.length===1&&a.b.length===0,'só o destino recebe');
		a.w.send(Buffer.from([255,1]));a.f({t:'fim'});await dormir(80);
		conferir(a.u('sala').comecou,'convidado não termina a partida');
		const grande=Buffer.alloc(40000,3);grande[0]=1;j.w.send(grande);await ate(()=>a.b.length);
		conferir(a.b[0]?.equals(grande),'mensagem grande chega inteira');
	}
	{ // cair e voltar
		const {codigo,c}=await sala(3,3);const [j,a,b]=c;await prontos(c);
		const ficha=a.u('dentro').ficha;a.w.close();
		let x=await j.espera('sala',v=>v.pessoas[1]&&v.pessoas[1].falta>=0);
		conferir(x.pessoas[1].falta>0&&x.pessoas[1].falta<=ESPERA,'o lugar fica guardado, com o tempo que falta');
		const falso=await novo();falso.f({t:'entrar',codigo,versao:1,ficha:'x',voltar:true});conferir((await falso.espera('recusa')).motivo==='PASSOU','sem a ficha certa ninguém pega o lugar');
		const a2=await novo();a2.f({t:'entrar',codigo,versao:1,ficha,voltar:true});
		conferir((await a2.espera('dentro')).lugar===1,'volta ao mesmo lugar');
		conferir((await j.espera('sala',v=>v.pessoas[1].falta===-1)).pessoas[1].falta===-1,'todos ficam sabendo');
		const a3=await novo();a3.f({t:'entrar',codigo,versao:1,ficha,voltar:true});await a3.espera('dentro');
		conferir(await ate(()=>a2.u('trocou')&&a2.fechada,3000)&&j.u('sala').pessoas[1].falta===-1,'a conexão nova substitui a antiga');
		b.w.close();conferir(await ate(()=>j.u('sala').pessoas[2]===null,ESPERA*1000+800),'sem voltar, perde o lugar');
		const guardada=Buffer.from([255,1,2,3]);j.w.send(guardada);await dormir(50);const fj=j.u('dentro').ficha;j.w.close();
		conferir((await a3.espera('sala',v=>v.pessoas[0].falta>=0)).pessoas[0].falta>=0,'quem criou também pode cair');
		const j2=await novo();j2.f({t:'entrar',codigo,versao:1,ficha:fj,voltar:true});await ate(()=>j2.b.length);
		conferir(j2.b[0]?.equals(guardada)&&j2.u('dentro').lugar===0,'quem criou recebe a partida de volta');
		j2.f({t:'fim'});conferir(await ate(()=>!a3.u('sala').comecou),'a partida termina para todos');
		j2.w.close();conferir(await ate(()=>a3.u('fechou'),ESPERA*1000+800),'sem quem criou, a sala fecha');
	}
	{ // silêncio e lixo
		const {codigo,c:[j]}=await sala(2,1);const m=await novo(false);m.f({t:'entrar',codigo,versao:1});await m.espera('dentro');
		conferir(await ate(()=>m.fechada,4000),'quem fica em silêncio cai');
		for(const lixo of ['{','null','[]','3','{"t":"criar","vagas":"x"}','{"t":"entrar","codigo":{}}','{"t":"pronto"}']){const l=await novo();l.w.send(lixo);}
		const t=net.connect(PORTA,'127.0.0.1');t.on('error',()=>{});t.write('GET /sala HTTP/1.1\r\nUpgrade: websocket\r\nSec-WebSocket-Key: x\r\n\r\n');await dormir(50);t.write(Buffer.from([0xff,0xff,1,2,3,4,5,6,7,8,9]));
		const enorme=await novo();enorme.w.send(Buffer.alloc(70000));conferir(await ate(()=>enorme.fechada),'mensagem grande demais derruba só quem mandou');
		const f=await fetch('http://127.0.0.1:'+PORTA+'/..%2f..%2fCLAUDE.md');conferir(f.status===404,'não entrega arquivos de fora da pasta');
		for(const ruim of ['/%00','/%','/%E0%A4%A','//','/a'.repeat(3000)])await fetch('http://127.0.0.1:'+PORTA+ruim).catch(()=>{});
		const g=await novo();for(let i=0;i<12;i++){const x=await novo();x.f({t:'criar',vagas:2,versao:1});await ate(()=>x.m.length);if(x.u('recusa'))g.lotado=true;}
		conferir(g.lotado,'uma pessoa só não ocupa todas as salas');
		conferir(!j.fechada&&s.exitCode===null,'o servidor continua de pé');
	}
	console.log(`SERVIDOR: ${certos} certos, ${falhas} falhas`);s.kill();fs.rmSync(PASTA,{recursive:true,force:true});process.exit(falhas?1:0);
})();
