// Testes do servidor das salas. Uso: node testes/teste_servidor.js
const {spawn}=require('child_process'),path=require('path'),net=require('net'),fs=require('fs'),os=require('os'),zlib=require('zlib');
const PORTA=8071,ESPERA=2;
const PASTA=fs.mkdtempSync(path.join(os.tmpdir(),'criticaldraw-site-'));
fs.writeFileSync(path.join(PASTA,'index.html'),'<p>jogo</p>');fs.writeFileSync(path.join(PASTA,'a.js'),'original');fs.writeFileSync(path.join(PASTA,'a.js.gz'),zlib.gzipSync('já comprimido'));
const s=spawn(process.execPath,[path.join(__dirname,'..','servidor','servidor.js')],{env:{...process.env,CONTAS:path.join(PASTA,'..',path.basename(PASTA)+'.json'),PORT:PORTA,PASTA,ESPERA,SILENCIO:2},stdio:['ignore','pipe','inherit']});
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
	{ // versão do jogo
		const ver=async()=>(await fetch('http://127.0.0.1:'+PORTA+'/versao')).text(),pagina=path.join(PASTA,'index.html'),antes=fs.readFileSync(pagina);
		conferir(await ver()==='','página sem versão: não confere nada');
		const publicar=(v,n)=>{fs.writeFileSync(pagina,'<meta name="versao" content="'+v+'">');fs.utimesSync(pagina,new Date(),new Date(Date.now()+n));};
		publicar('0.2.0',120000);conferir(await ver()==='0.2.0','diz a versão publicada');
		const j=await novo();j.f({t:'criar',vagas:2,versao:1,jogo:'0.1.0'});
		conferir((await j.espera('atualize'))?.versao==='0.2.0'&&!j.u('dentro'),'página antiga é avisada, sem criar a sala');
		j.f({t:'criar',vagas:2,versao:1,jogo:'0.2.0'});const {codigo}=await j.espera('dentro');
		conferir(codigo,'página certa cria a sala');
		const a=await novo();a.f({t:'entrar',codigo,versao:1,jogo:'0.1.0'});
		conferir(await a.espera('atualize')&&!a.u('dentro'),'página antiga é avisada ao entrar');
		a.f({t:'entrar',codigo,versao:1});conferir(await a.espera('dentro'),'sem dizer a versão, como no Windows, entra normalmente');
		publicar('0.3.0',240000);conferir(await ver()==='0.3.0','percebe uma publicação nova');
		j.f({t:'sair'});a.w.close();j.w.close();fs.writeFileSync(pagina,antes);
	}
	{ // erros dos jogadores
		const {criarErros,urgencia,ler,novidade,situacao}=require('../servidor/erros.js'),guardados=[];
		const abrir=async banco=>{const a=criarErros(banco),h=require('http').createServer((p,q)=>a(p,q,p.headers['x-quem']||'a')).listen(0,'127.0.0.1');await new Promise(r=>h.once('listening',r));
			return {fechar:()=>h.close(),mandar:async(corpo,topo={})=>(await fetch('http://127.0.0.1:'+h.address().port,{method:'POST',headers:{'content-type':'application/json',...topo},body:typeof corpo==='string'?corpo:JSON.stringify(corpo)})).status};};
		const t=await abrir({async anotarErro(e){if(e.texto==='quebra')throw new Error('banco fora');guardados.push(e);},async apagarErrosVelhos(){}}),um={tipo:'jogo',texto:'Erro\nres://scripts/barras.gd:10',versao:'0.24.0',navegador:'N',placa:'P',tela:'1x1',apelido:'Ana'};
		conferir(await t.mandar(um)===204&&guardados[0].aparelho.placa==='P'&&!JSON.stringify(guardados).includes('Ana'),'guarda o erro, e nada além do combinado');
		for(const ruim of ['{','null','[]',{tipo:'outro',texto:'x'},{tipo:'constructor',texto:'x'},{tipo:'jogo'},{tipo:'jogo',texto:5}])conferir(await t.mandar(ruim)===400,'recusa: '+JSON.stringify(ruim));
		conferir(await t.mandar(um,{'content-type':'text/plain'})===404,'só aceita JSON');
		conferir(await t.mandar({...um,texto:'x'.repeat(5000)}).catch(()=>413)===413,'recusa um pedido grande');
		conferir(await t.mandar({...um,texto:'quebra'})===500&&await t.mandar(um)===204,'com o banco fora do ar, o servidor continua');
		let ultimo;for(let i=0;i<20;i++)ultimo=await t.mandar(um);
		conferir(ultimo===429&&await t.mandar(um,{'x-quem':'b'})===204,'limite por pessoa a cada hora');
		t.fechar();
		const sem=await abrir(null);conferir(await sem.mandar(um)===503,'sem banco, o envio fica desligado');sem.fechar();
		conferir((await fetch('http://127.0.0.1:'+PORTA+'/erro',{method:'POST',headers:{'content-type':'application/json'},body:JSON.stringify(um)})).status===503,'o servidor atende em /erro');
		const limpo=ler({tipo:'pagina',texto:'em https://x.com/?sala=AB2C e C:\\Users\\Fulano\\a.js ou /home/fulano/b',versao:'<x>'});
		conferir(!/AB2C|ulano/.test(limpo.texto)&&limpo.versao==='','tira o código da sala e o nome da pasta: '+limpo.texto);
		const e={nivel:'media',visto:'',resolvido:'',voltou:0};
		conferir(novidade(e)&&!novidade({...e,visto:'media'})&&novidade({...e,visto:'baixa'})&&!novidade({...e,resolvido:'0.24.1'})&&novidade({...e,voltou:1}),'é novo o erro nunca visto, o que voltou e o que ficou mais urgente');
		conferir([e,{...e,visto:'media'},{...e,resolvido:'0.24.1'},{...e,voltou:2}].map(situacao).join()==='NOVO,já visto,RESOLVIDO na 0.24.1,VOLTOU 2x depois de corrigido','cada erro diz a situação');
		conferir(ler({...um,versao:'1..2'}).versao==='','versão estranha não entra');
		const id=texto=>ler({tipo:'jogo',texto}).id;
		conferir(id('objeto 123456 em a.gd:10')===id('objeto 987654 em a.gd:10')&&id('a.gd:10 _abrir')===id('a.gd:11 _abrir')&&id('a.gd:10 _abrir')!==id('a.gd:10 _fechar'),'o mesmo erro em outra linha, ou com outro número comprido, é um só');
		conferir(['abertura','travou','placa'].every(x=>urgencia(x,'',1)==='alta')&&urgencia('jogo','res://scripts/regras.gd:5',1)==='alta','urgência alta: não abre, trava ou pode parar a partida');
		conferir(urgencia('jogo','res://scripts/barras.gd:5',9)==='media'&&urgencia('jogo','res://scripts/barras.gd:5',10)==='alta','urgência média, que sobe quando se repete');
		conferir(urgencia('visual','',19)==='baixa'&&urgencia('visual','',20)==='media'&&urgencia('internet','',999)==='baixa','urgência baixa; a internet da pessoa nunca sobe');
	}
	{ // contas
		const pedir=async(acao,corpo,extra={})=>{const p=await fetch('http://127.0.0.1:'+PORTA+'/conta/'+acao,{method:'POST',headers:{'content-type':'application/json'},body:typeof corpo==='string'?corpo:JSON.stringify(acao==='criar'?{maior:true,...corpo}:corpo),...extra});return {codigo:p.status,...await p.json()};};
		const arquivo=path.join(PASTA,'..',path.basename(PASTA)+'.json'),guardado=()=>fs.readFileSync(arquivo,'utf8');
		for(const maior of [undefined,false,'true'])conferir((await pedir('criar',{nome:'Menor',maior})).motivo==='IDADE','sem confirmar 18 anos, não cria');
		const ana=await pedir('criar',{nome:'  João  Zé '});
		conferir(ana.nome==='João Zé'&&/^[2-9A-HJKMNP-TV-Z]{16}$/.test(ana.chave),'cria a conta e sorteia a chave');
		conferir(!guardado().includes(ana.chave)&&JSON.parse(guardado())[0].id,'a chave não fica guardada');
		for(const nome of ['joao ze','JOÃO-ZÉ','Joãozé'])conferir((await pedir('criar',{nome})).motivo==='NOME_USADO','nome único: '+nome);
		for(const nome of ['ab','a'.repeat(13),'Jоão','{nome}','a\nb c','','Jogador 1','admin','🙂🙂🙂',7,null,['abc']])conferir((await pedir('criar',{nome})).motivo==='NOME_RUIM','nome que não serve: '+nome);
		const solta=ana.chave.toLowerCase().replace(/(.{4})/g,'$1- ');
		conferir((await pedir('entrar',{chave:solta})).nome==='João Zé','entra com a chave, com traços e letras pequenas');
		for(const chave of ['','2'.repeat(16),ana.chave.slice(1),ana.chave+'2',null,{}])conferir((await pedir('entrar',{chave})).motivo==='NAO_ACHEI','chave que não existe');
		conferir((await pedir('excluir',{chave:'3'.repeat(16)})).motivo==='NAO_ACHEI'&&guardado().includes('João'),'só a chave certa exclui');
		conferir((await pedir('entrar','x')).codigo===400&&(await pedir('entrar','null')).codigo===400&&(await pedir('entrar','x'.repeat(5000))).codigo===413,'pedido estranho não atrapalha');
		conferir((await pedir('toString',{})).codigo===404&&(await pedir('criar',{nome:'Intruso'},{headers:{'content-type':'text/plain'}})).codigo===404,'só atende pedidos do jogo');
		conferir((await pedir('excluir',{chave:ana.chave})).nome==='João Zé'&&guardado()==='[]','excluir apaga tudo');
		conferir((await pedir('entrar',{chave:ana.chave})).motivo==='NAO_ACHEI','a chave da conta excluída não vale mais');
		conferir((await pedir('criar',{nome:'joao ze'})).chave,'o nome fica livre de novo');
		const juntas=await Promise.all([1,2].map(()=>pedir('criar',{nome:'Gêmeos'})));
		conferir(juntas.filter(x=>x.chave).length===1,'dois pedidos ao mesmo tempo: só um fica com o nome');
		await pedir('criar',{nome:'Quarta'});await pedir('criar',{nome:'Quinta'});
		conferir((await pedir('criar',{nome:'Sexta'})).motivo==='MUITAS','limite de contas por hora');
		let ultimo;for(let i=0;i<30;i++)ultimo=await pedir('entrar',{chave:'4'.repeat(16)});
		conferir(ultimo.motivo==='MUITAS','limite de chaves erradas');
		const d=require('../servidor/contas.js'),sem=require('http').createServer((p,q)=>d.criarContas(null)(p,q,'criar','x')).listen(0,'127.0.0.1');
		await new Promise(ok=>sem.once('listening',ok));
		conferir((await(await fetch('http://127.0.0.1:'+sem.address().port,{method:'POST',headers:{'content-type':'application/json'},body:'{}'})).json()).motivo==='DESLIGADO','sem banco, as contas ficam desligadas');
		sem.closeAllConnections();sem.close();fs.writeFileSync(arquivo+'.x','{estragado');
		let parou=false;try{d.bancoEmArquivo(arquivo+'.x');}catch{parou=true;}
		conferir(parou,'arquivo estragado não é trocado por um vazio');fs.unlinkSync(arquivo+'.x');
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
	{ // mesa
		const {codigo,c:[j,a,b]}=await sala(3,3);const mesa=async(x,valor)=>{x.f({t:'mesa',valor});await dormir(70);return j.u('sala').pessoas;};
		let p=await mesa(a,true);conferir(p.length===4&&p[1].mesa&&p[3]===null,'a mesa libera o lugar de jogar');
		p=await mesa(b,true);conferir(p.length===5&&p[2].mesa,'cabe mais de uma mesa');p=await mesa(b,false);conferir(p.length===4&&!p[2].mesa,'e dá para desfazer');
		const d=await novo();d.f({t:'entrar',codigo,versao:1});conferir((await d.espera('dentro')).lugar===3,'outra pessoa ocupa o lugar');
		p=await mesa(a,false);conferir(p[1].mesa,'sem lugar livre, continua mesa');
		const e=await novo();e.f({t:'entrar',codigo,versao:1});conferir((await e.espera('recusa')).motivo==='CHEIA','com a mesa, a sala enche no mesmo número');
		e.f({t:'entrar',codigo,versao:1,mesa:true,nome:'Ana'});conferir(await ate(()=>j.u('sala').pessoas.length===5)&&j.u('sala').pessoas[4].mesa,'uma mesa que caiu volta como mesa, mesmo com a sala cheia');
		b.f({t:'nome',valor:'Ana'});await dormir(70);conferir(j.u('sala').pessoas[2].nome==='Ana','o nome de uma mesa fica livre para quem joga');
		b.f({t:'nome',valor:''});e.f({t:'sair'});await dormir(70);
		a.w.close();conferir(await ate(()=>j.u('sala').pessoas.length===3)&&await ate(()=>b.u('dentro').lugar===1),'a mesa sai e o lugar extra some');
		j.f({t:'ajustar',vagas:4,ajustes:{}});await dormir(70);
		p=await mesa(j,true);conferir(p.length===5&&p[0].mesa,'quem criou pode ser a mesa');
		j.f({t:'ajustar',vagas:2,ajustes:{a:1}});await dormir(70);p=j.u('sala').pessoas;conferir(p.length===3&&p.every(x=>x),'mudar o total não conta a mesa');
		await prontos([j,b]);d.f({t:'pronto',valor:true});await ate(()=>j.u('sala').comecou);
		p=await mesa(j,false);conferir(p[0].mesa,'na partida, a mesa não muda');
		d.f({t:'sair'});await dormir(70);conferir(j.u('sala').pessoas.length===3,'na partida, ninguém muda de lugar');
		j.f({t:'fim'});await dormir(70);conferir(j.u('sala').pessoas.length===3&&j.u('sala').pessoas[0].mesa,'depois da partida, a mesa continua');
	}
	{ // sala grande
		const {codigo,c}=await sala(8,8);const j=c[0];conferir(j.u('sala').pessoas.length===8&&j.u('sala').pessoas.every(x=>x),'cabem 8 jogadores');
		const n=await novo();n.f({t:'entrar',codigo,versao:1});conferir((await n.espera('recusa')).motivo==='CHEIA','o nono não entra');
		for(let i=0;i<5;i++){c[i].f({t:'mesa',valor:true});await dormir(40);}
		let p=j.u('sala').pessoas;conferir(p.filter(x=>x&&x.mesa).length===4&&p.length===12,'até 4 mesas, além dos 8 lugares');
		await prontos(c);conferir(j.u('sala').comecou,'começa com 4 mesas');
		const m=await novo();m.f({t:'criar',vagas:9,versao:1});await dormir(60);conferir(!m.u('dentro'),'9 lugares não vale');
		const {c:[x,y]}=await sala(2,2);for(const z of [x,y]){z.f({t:'mesa',valor:true});await dormir(40);z.f({t:'pronto',valor:true});}
		await dormir(80);conferir(x.u('sala').comecou,'só com mesas, começa');
		for(const mesa of [true,false]){const {c:[s]}=await sala(4,1);if(mesa){s.f({t:'mesa',valor:true});await dormir(40);}await prontos([s]);conferir(s.u('sala').comecou,mesa?'uma mesa sozinha começa':'uma pessoa sozinha começa');}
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
	{ // o leitor de QR Code só aceita o que é de uma sala
		const window={};new Function('window','navigator',fs.readFileSync(path.join(__dirname,'..','leitor','leitor.js'),'utf8'))(window,{maxTouchPoints:0});
		const casos={'https://criticaldraw.onrender.com/?sala=2DR5':'2DR5',' ab23 ':'AB23','https://example.com/':'','https://x.y/?sala=AB2':'','https://x.y/?sala=AB10':'','javascript:alert(1)':'','':''};
		for(const [lido,certo] of Object.entries(casos))conferir(window.codigoDoQR(lido)===certo,'QR Code lido: '+lido);
		conferir(!window.temLeitorQR(),'sem toque ou câmera, o leitor não aparece');
	}
	console.log(`SERVIDOR: ${certos} certos, ${falhas} falhas`);s.kill();fs.rmSync(PASTA,{recursive:true,force:true});fs.rmSync(PASTA+'.json',{force:true});process.exit(falhas?1:0);
})();
