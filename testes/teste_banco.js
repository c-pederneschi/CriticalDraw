// Testes das contas em um banco Postgres. Antes, uma vez só: npm install --prefix servidor
//   node testes/teste_banco.js                                  usa um Postgres de mentira, só na memória
//   node --env-file=servidor/.env testes/teste_banco.js         usa o banco de DATABASE_URL, como o Neon:
//                                                               cria contas de teste e apaga só elas
const {spawn}=require('child_process'),{createRequire}=require('module'),path=require('path'),net=require('net');
const raiz=path.join(__dirname,'..'),pacote=createRequire(path.join(raiz,'servidor','x.js'));
let certos=0,falhas=0;
const conferir=(ok,nome)=>{if(ok)certos++;else{falhas++;console.error('FALHOU:',nome);}};
const dormir=ms=>new Promise(r=>setTimeout(r,ms));
const livre=()=>new Promise(r=>{const s=net.createServer().listen(0,'127.0.0.1',()=>{const p=s.address().port;s.close(()=>r(p));});});

async function ligarBanco(porta,dados){
	const {PGlite}=await import('file://'+pacote.resolve('@electric-sql/pglite').replace(/\\/g,'/').replace(/\.cjs$/,'.js'));
	const {PGLiteSocketServer}=await import('file://'+pacote.resolve('@electric-sql/pglite-socket').replace(/\\/g,'/').replace(/\.cjs$/,'.js'));
	const db=dados||await PGlite.create(),tomada=new PGLiteSocketServer({db,port:porta,host:'127.0.0.1',maxConnections:10});
	await tomada.start();
	return {db,parar:()=>tomada.stop()};
}

async function ligarServidor(endereco){
	const porta=await livre(),env={...process.env,DATABASE_URL:endereco,PORT:porta};delete env.CONTAS;
	const s=spawn(process.execPath,[path.join(raiz,'servidor','servidor.js')],{env,stdio:['ignore','pipe','pipe']});
	let registro='';s.stderr.on('data',d=>registro+=d);
	await new Promise(r=>{s.stdout.once('data',r);s.once('exit',r);});
	const pedir=async(acao,corpo)=>{const p=await fetch(`http://127.0.0.1:${porta}/conta/${acao}`,{method:'POST',headers:{'content-type':'application/json'},body:JSON.stringify({maior:true,...corpo})});return {codigo:p.status,...await p.json()};};
	const errar=async corpo=>(await fetch(`http://127.0.0.1:${porta}/erro`,{method:'POST',headers:{'content-type':'application/json'},body:JSON.stringify(corpo)})).status;
	return {pedir,errar,registro:()=>registro,vivo:()=>s.exitCode===null,parar:()=>new Promise(r=>{s.once('exit',r);s.kill();})};
}

(async()=>{
	const real=process.env.DATABASE_URL,porta=await livre(),segredo='senha-secreta';
	let banco=real?null:await ligarBanco(porta);
	const endereco=real||`postgres://postgres:${segredo}@127.0.0.1:${porta}/postgres?sslmode=require&channel_binding=require`;
	let s=await ligarServidor(endereco);
	const fim=Math.random().toString(36).slice(2,8),nome='Zé '+fim;
	const chaves=[];
	try{
		const varios=await Promise.all([0,1,2].map(()=>s.pedir('criar',{nome}))); // ao mesmo tempo, e com as tabelas ainda por criar
		const conta=varios.find(r=>r.chave)||{};if(conta.chave)chaves.push(conta.chave);
		conferir(varios.filter(r=>r.codigo===200).length===1&&varios.filter(r=>r.motivo==='NOME_USADO').length===2,'três pedidos iguais criam uma conta só: '+JSON.stringify(varios.map(r=>r.codigo)));
		conferir((await s.pedir('criar',{nome:'ze-'+fim})).motivo==='NOME_USADO','nome parecido também está usado');
		conferir((await s.pedir('entrar',{chave:conta.chave})).nome===nome,'entra com a chave, e o acento continua');
		conferir((await s.pedir('entrar',{chave:'2'.repeat(16)})).motivo==='NAO_ACHEI','chave errada não entra');
		conferir((await s.pedir('entrar',{chave:"' or 1=1 --"})).motivo==='NAO_ACHEI','texto malicioso não entra');
		if(banco){
			const tudo=JSON.stringify([(await banco.db.query('select * from contas')).rows,(await banco.db.query('select * from entradas')).rows]);
			conferir(!tudo.includes(conta.chave)&&/[0-9a-f]{64}/.test(tudo),'o banco guarda só a chave embaralhada');
		}
		if(banco){ // os erros dos jogadores: só no banco de mentira, para não sujar a lista de verdade
			const erro={tipo:'jogo',texto:'Erro em res://scripts/barras.gd:1',versao:'0.24.0',navegador:'N1',placa:'P',tela:'1x1'};
			const codigos=await Promise.all([erro,erro,{...erro,navegador:'N2',versao:'0.24.1'},{...erro,texto:'Outro'}].map(s.errar));
			await banco.db.query("insert into erros(id,tipo,texto,versao,aparelhos,ultima) values('velho','jogo','velho','','[]',now()-interval '31 days')");
			const {bancoPostgres}=require('../servidor/banco.js'),direto=bancoPostgres(endereco);
			await direto.apagarErrosVelhos();
			const lista=(await direto.listarErros()).sort((a,b)=>b.vezes-a.vezes),id=lista[0].id,ver=async()=>{const e=(await direto.listarErros()).find(x=>x.id===id);return [e.visto,e.resolvido,e.voltou].join('|');};
			await direto.verErro(id,'media');
			conferir(!await direto.resolverErro('','0.24.2')&&await direto.resolverErro(id.slice(0,8),'0.24.10')&&await ver()==='media|0.24.10|0','marca só um erro como resolvido');
			await s.errar({...erro,versao:'0.24.9'});await s.errar({...erro,versao:''});
			conferir(await ver()==='media|0.24.10|0','uma página antiga, sem a correção, não conta como volta');
			await s.errar({...erro,versao:'0.24.10'});
			conferir(await ver()==='||1','o erro que acontece depois de corrigido volta como novo');
			await direto.fechar();
			conferir(codigos.every(c=>c===204)&&lista.length===2&&lista[0].vezes===3&&lista[0].aparelhos.length===2&&lista[1].vezes===1,'erros iguais viram um só, com as vezes e os aparelhos: '+JSON.stringify([codigos,lista.map(e=>[e.texto,e.vezes,e.aparelhos.length])]));
			conferir((await banco.db.query("select 1 from erros where id='velho'")).rows.length===0,'depois de 30 dias, o erro some');
		}
		await s.parar();s=await ligarServidor(endereco);
		conferir((await s.pedir('entrar',{chave:conta.chave})).nome===nome,'a conta continua depois de reiniciar o servidor');
		if(banco){
			await banco.parar();await dormir(300);
			const caido=await s.pedir('entrar',{chave:conta.chave});
			conferir(caido.codigo===500&&caido.motivo==='ERRO'&&s.vivo(),'com o banco fora do ar, avisa e o jogo continua');
			banco=await ligarBanco(porta,banco.db);
			conferir((await s.pedir('entrar',{chave:conta.chave})).nome===nome,'quando o banco volta, as contas voltam');
			conferir(!s.registro().includes(segredo),'a senha do banco não vai para o registro');
		}
		conferir((await s.pedir('excluir',{chave:conta.chave})).nome===nome&&(await s.pedir('entrar',{chave:conta.chave})).motivo==='NAO_ACHEI','excluir apaga a conta');
		if(banco)conferir((await banco.db.query('select * from entradas')).rows.length===0,'excluir apaga também as chaves');
		const outra=await s.pedir('criar',{nome});if(outra.chave)chaves.push(outra.chave);
		conferir(outra.codigo===200,'o nome fica livre de novo');
	}finally{
		for(const chave of chaves)await s.pedir('excluir',{chave}).catch(()=>{}); // não deixa nada no banco
		await s.parar();
	}
	if(!real){
		const ruim=await ligarServidor('isto:nao é um endereço '+segredo);
		conferir((await ruim.pedir('criar',{nome:'Teste'})).motivo==='DESLIGADO'&&!ruim.registro().includes(segredo),'endereço errado só desliga as contas, sem mostrar o segredo');
		await ruim.parar();await banco.parar();await banco.db.close();
	}
	console.log(`BANCO: ${certos} certos, ${falhas} falhas`);
	process.exit(falhas?1:0);
})().catch(erro=>{console.error('FALHOU:',erro.message);process.exit(1);});
