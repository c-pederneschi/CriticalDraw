// Servidor do CriticalDraw: liga os jogadores de uma sala e entrega a versão de navegador.
// Ele não conhece as regras do jogo. Quem criou a sala é o juiz, e o servidor só repassa as mensagens.
//   node servidor/servidor.js        e depois http://127.0.0.1:8060
// Só o banco das contas precisa de instalação. Opções, por variáveis de ambiente:
//   PORT (8060), ESCUTA (127.0.0.1: só este computador; 0.0.0.0: outros aparelhos também),
//   PROXY (1 se houver um intermediário da hospedagem),
//   PASTA (build/web), ESPERA (300 segundos para voltar depois de cair), SILENCIO (60 segundos
//   sem sinal, como em um jogo em segundo plano, até contar como queda),
//   DATABASE_URL (o endereço do banco Postgres das contas e dos erros, como o do Neon; é secreto),
//   CONTAS (um arquivo, como build/contas.json, para testar as contas neste computador). Sem as duas,
//   as contas ficam desligadas e todos jogam como convidados.
//
// Mensagens de texto (JSON) falam com o servidor; mensagens binárias vão de jogador para jogador:
//   convidado -> juiz: o servidor troca o primeiro byte pelo lugar do convidado
//   juiz -> convidado: o primeiro byte é o lugar de destino, ou 255 para guardar a partida
const http=require('http'),fs=require('fs'),path=require('path'),crypto=require('crypto'),zlib=require('zlib');
const porta=+process.env.PORT||8060,escuta=process.env.ESCUTA||'127.0.0.1';
const pasta=path.resolve(process.env.PASTA||path.join(__dirname,'..','build','web'));
const ESPERA=(+process.env.ESPERA||300)*1000,SILENCIO=(+process.env.SILENCIO||60)*1000;
const LETRAS='23456789ABCDEFGHJKMNPQRSTVWXYZ'; // sem 0, 1, I, L, O e U, que confundem
const MAIOR=65536,MAX_SALAS=500,MAX_CONEXOES=2000,CONEXOES_POR_IP=40,SALAS_POR_IP=10,GUARDAR=255;
const PROXY=process.env.PROXY==='1'; // hospedagens põem o endereço da pessoa em X-Forwarded-For
const salas=new Map(),conexoes=new Set();
const {criarContas,bancoEmArquivo}=require('./contas.js'),{criarErros}=require('./erros.js');
function escolherBanco(){
	if(process.env.CONTAS)return bancoEmArquivo(process.env.CONTAS);
	if(!process.env.DATABASE_URL)return null;
	try{return require('./banco.js').bancoPostgres(process.env.DATABASE_URL);}
	catch(erro){ // o jogo continua, só sem contas. O erro inteiro mostraria o endereço secreto: fica só o código.
		console.error('As contas ficaram desligadas. Confira DATABASE_URL e o npm install da pasta servidor:',erro.code||'erro');
		return null;
	}
}
const banco=escolherBanco(),atenderConta=criarContas(banco),atenderErro=criarErros(banco);
const lerIp=(pedido,tomada)=>(PROXY&&String(pedido.headers['x-forwarded-for']||'').split(',')[0].trim())||tomada.remoteAddress;

// --- Páginas ---
const tipos={'.html':'text/html; charset=utf-8','.js':'text/javascript','.wasm':'application/wasm','.png':'image/png'};
// Cada arquivo é lido e comprimido uma vez só: a versão de navegador cai de 32 para cerca de 10 MB.
// Se já existir o arquivo com .gz ao lado, feito na publicação, usa ele.
const prontos=new Map();
const ler=arquivo=>fs.promises.readFile(arquivo);
function preparar(arquivo,info){
	const chave=arquivo+info.mtimeMs;
	if(!prontos.has(chave)){
		const pronto=(async()=>{
			const dados=await ler(arquivo),marca='"'+crypto.createHash('sha1').update(dados).digest('hex')+'"';
			if(arquivo.endsWith('.png'))return {marca,menor:null};
			const feito=await fs.promises.stat(arquivo+'.gz').then(g=>g.mtimeMs>=info.mtimeMs,()=>false);
			return {marca,menor:feito?await ler(arquivo+'.gz'):await new Promise((ok,nao)=>zlib.gzip(dados,(e,m)=>e?nao(e):ok(m)))};
		})();
		prontos.set(chave,pronto);
		pronto.catch(()=>prontos.delete(chave));
	}
	return prontos.get(chave);
}
// A versão do jogo que está publicada, escrita na própria página por testes/gerar.js: é a que alguém recebe ao recarregar.
let paginaLida=-1,versaoDoJogo='';
function lerVersao(){
	try{
		const pagina=path.join(pasta,'index.html'),{mtimeMs}=fs.statSync(pagina);
		if(mtimeMs!==paginaLida){versaoDoJogo=(fs.readFileSync(pagina,'utf8').match(/<meta name="versao" content="([\d.]+)">/)||[])[1]||'';paginaLida=mtimeMs;}
	}catch{versaoDoJogo='';}
	return versaoDoJogo;
}
const site=http.createServer((pedido,resposta)=>{
	let nome;
	try{nome=decodeURIComponent(new URL(pedido.url,'http://x').pathname);}catch{nome='\0';}
	if(nome.includes('\0')){resposta.writeHead(400);return resposta.end();}
	if(nome.startsWith('/conta/'))return atenderConta(pedido,resposta,nome.slice(7),lerIp(pedido,pedido.socket));
	if(nome==='/erro')return atenderErro(pedido,resposta,lerIp(pedido,pedido.socket));
	if(nome==='/versao'){resposta.writeHead(200,{'Content-Type':'text/plain','Cache-Control':'no-store'});return resposta.end(lerVersao());}
	const arquivo=path.join(pasta,nome==='/'?'index.html':nome);
	fs.stat(arquivo,async(erro,info)=>{
		if(erro||!info.isFile()||!arquivo.startsWith(pasta+path.sep)){resposta.writeHead(404);return resposta.end();}
		try{
			// A marca vem do conteúdo: publicar de novo não faz ninguém baixar o que não mudou.
			const {marca,menor}=await preparar(arquivo,info);
			const topo={'Content-Type':tipos[path.extname(arquivo)]||'application/octet-stream','Cache-Control':'no-cache',ETag:marca,Vary:'Accept-Encoding'};
			if(String(pedido.headers['if-none-match']||'').includes(marca)){resposta.writeHead(304,topo);return resposta.end();}
			const comprimido=menor&&/\bgzip\b/.test(pedido.headers['accept-encoding']||'');
			const dados=comprimido?menor:await ler(arquivo);
			if(comprimido)topo['Content-Encoding']='gzip';
			resposta.writeHead(200,{...topo,'Content-Length':dados.length});
			resposta.end(pedido.method==='HEAD'?undefined:dados);
		}catch(falha){
			console.error(falha);
			if(!resposta.headersSent)resposta.writeHead(500);
			resposta.end();
		}
	});
});

// --- WebSocket ---
function quadro(tipo,dados){
	const n=dados.length;
	const topo=n<126?Buffer.from([128|tipo,n]):n<65536?Buffer.from([128|tipo,126,n>>8,n&255]):Buffer.alloc(10);
	if(n>=65536){topo[0]=128|tipo;topo[1]=127;topo.writeBigUInt64BE(BigInt(n),2);}
	return Buffer.concat([topo,dados]);
}
class Conexao{
	constructor(tomada,ip){
		this.tomada=tomada;this.ip=ip;this.resto=Buffer.alloc(0);this.partes=[];this.tipo=0;this.visto=Date.now();this.erros=0;this.sala=null;this.lugar=-1;this.aberta=true;
		conexoes.add(this);
		tomada.setNoDelay(true);
		tomada.on('data',d=>this.ler(d)).on('error',()=>this.fechar()).on('close',()=>this.fechar()).on('end',()=>this.fechar());
	}
	mandar(tipo,dados){
		if(!this.aberta)return;
		if(this.tomada.writableLength>MAIOR*16)return this.fechar(); // não está recebendo nada
		this.tomada.write(quadro(tipo,dados));
	}
	falar(objeto){this.mandar(1,Buffer.from(JSON.stringify(objeto)));}
	ler(dados){
		this.resto=Buffer.concat([this.resto,dados]);
		while(this.aberta&&this.resto.length>=2){
			const b=this.resto,tipo=b[0]&15,fim=b[0]&128;let n=b[1]&127,i=2;
			if(b[0]&112||!(b[1]&128))return this.fechar();
			if(n===126){if(b.length<4)return;n=b.readUInt16BE(2);i=4;}
			else if(n===127){if(b.length<10)return;n=Number(b.readBigUInt64BE(2));i=10;}
			if(n>MAIOR||(tipo>7&&(n>125||!fim)))return this.fechar();
			if(b.length<i+4+n)return;
			const mascara=b.subarray(i,i+4),corpo=Buffer.from(b.subarray(i+4,i+4+n));
			for(let k=0;k<n;k++)corpo[k]^=mascara[k&3];
			this.resto=b.subarray(i+4+n);
			this.visto=Date.now();
			if(tipo===8){this.mandar(8,corpo.subarray(0,2));return this.fechar();}
			if(tipo===9){this.mandar(10,corpo);continue;}
			if(tipo===10)continue;
			if(tipo>2||(tipo===0)!==(this.partes.length>0))return this.fechar();
			if(tipo)this.tipo=tipo;
			this.partes.push(corpo);
			if(this.partes.length>64||this.partes.reduce((a,p)=>a+p.length,0)>MAIOR)return this.fechar();
			if(!fim)continue;
			const inteira=Buffer.concat(this.partes);this.partes=[];
			// Um erro aqui derruba só esta conexão, nunca o servidor.
			try{
				if(this.tipo===2)repassar(this,inteira);
				else{
					const m=JSON.parse(inteira.toString());
					if(m===null||typeof m!=='object')return this.fechar();
					atender(this,m);
				}
			}catch(erro){if(!(erro instanceof SyntaxError))console.error(erro);return this.fechar();}
		}
	}
	fechar(){
		if(!this.aberta)return;
		this.aberta=false;conexoes.delete(this);
		this.tomada.end();setTimeout(()=>this.tomada.destroy(),1000).unref();
		caiu(this);
	}
}
site.on('upgrade',(pedido,tomada)=>{
	const chave=pedido.headers['sec-websocket-key'];
	if(!chave||String(pedido.headers.upgrade).toLowerCase()!=='websocket'||pedido.url.split('?')[0]!=='/sala'||conexoes.size>=MAX_CONEXOES)return tomada.destroy();
	const ip=lerIp(pedido,tomada);
	if([...conexoes].filter(c=>c.ip===ip).length>=CONEXOES_POR_IP)return tomada.destroy();
	tomada.on('error',()=>{});
	const aceite=crypto.createHash('sha1').update(chave+'258EAFA5-E914-47DA-95CA-C5AB0DC85B11').digest('base64');
	tomada.write('HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: '+aceite+'\r\n\r\n');
	new Conexao(tomada,ip);
});
// O jogo manda um sinal de vida a cada poucos segundos. Quem fica em silêncio caiu.
setInterval(()=>{for(const c of [...conexoes])if(Date.now()-c.visto>SILENCIO)c.fechar();},1000).unref();

// --- Salas ---
// Cada lugar é null (vazio) ou {ficha, nome, con, pronto, ate, relogio, mesa}. O lugar 0 é de quem criou.
// "mesa" é o aparelho que só mostra o jogo. O lugar dele é extra: não conta nas "vagas".
// A ficha é o segredo que prova que é a mesma pessoa voltando.
const MAIOR_NOME=12,MAX_VAGAS=8,MAX_MESAS=4;
// Tira o que não se vê e as chaves, que o jogo usa nas frases. Nome repetido ganha um número.
function limparNome(sala,lugar,nome){
	if(typeof nome!=='string')return '';
	const cortar=(texto,n)=>[...texto].slice(0,n).join('').trim();
	nome=cortar(nome.slice(0,200).normalize('NFC').replace(/\s+/g,' ').replace(/[\p{C}{}]/gu,'').trim(),MAIOR_NOME);
	const usado=x=>sala.lugares.some((l,i)=>l&&!l.mesa&&i!==lugar&&l.nome.toLowerCase()===x.toLowerCase());
	let livre=nome;
	for(let n=2;livre&&usado(livre);n++)livre=cortar(nome,MAIOR_NOME-2)+' '+n;
	return livre;
}
function contar(sala){
	const agora=Date.now();
	const pessoas=sala.lugares.map(l=>l&&{nome:l.nome,mesa:l.mesa,pronto:l.pronto,falta:l.con?-1:Math.max(0,Math.ceil((l.ate-agora)/1000))});
	for(const l of sala.lugares)if(l&&l.con)l.con.falar({t:'sala',comecou:sala.comecou,ajustes:sala.ajustes,pessoas});
}
function sentar(con,sala,lugar,ficha,nome,mesa=false){
	sala.lugares[lugar]={ficha,nome:limparNome(sala,lugar,nome),con,pronto:false,ate:0,relogio:null,mesa};
	con.sala=sala;con.lugar=lugar;
	con.falar({t:'dentro',codigo:sala.codigo,lugar,ficha,comecou:sala.comecou});
	contar(sala);
}
function liberar(sala,lugar){
	const l=sala.lugares[lugar];
	if(!l)return;
	clearTimeout(l.relogio);
	if(l.con)l.con.sala=null;
	sala.lugares[lugar]=null;
	if(lugar===0)return fecharSala(sala);
	arrumar(sala);
	contar(sala);
	conferirProntos(sala);
}
function fecharSala(sala){
	salas.delete(sala.codigo);
	for(const l of sala.lugares)if(l){
		clearTimeout(l.relogio);
		if(l.con){l.con.sala=null;l.con.falar({t:'fechou'});}
	}
}
// Começa quando todos marcaram "Pronto", mesmo com uma pessoa ou só com mesas: o computador ocupa os lugares vazios.
function conferirProntos(sala){
	const gente=sala.lugares.filter(l=>l);
	if(sala.comecou||!gente.length||!gente.every(l=>l.con&&l.pronto))return;
	sala.comecou=true;
	contar(sala);
	sala.lugares[0]?.con?.falar({t:'comecar'}); // se caiu agora, começa quando voltar
}
// Na partida, o lugar fica guardado. Na sala de espera, só o de quem criou.
function caiu(con){
	const sala=con.sala,l=sala&&sala.lugares[con.lugar];
	if(!l||l.con!==con)return;
	con.sala=null;l.con=null;
	if(con.lugar!==0&&!sala.comecou)return liberar(sala,con.lugar);
	l.ate=Date.now()+ESPERA;l.pronto=false;
	l.relogio=setTimeout(()=>liberar(sala,con.lugar),ESPERA);
	contar(sala);
}
// As configurações são só um recado para o jogo: o servidor guarda e mostra a todos.
const lerAjustes=a=>a&&typeof a==='object'&&!Array.isArray(a)&&JSON.stringify(a).length<=300?a:null;
// Quem criou muda a sala enquanto não marcou "Pronto". Os outros precisam marcar de novo, já sabendo da mudança.
function ajustar(sala,m){
	const gente=sala.lugares.filter(l=>l),ajustes=lerAjustes(m.ajustes);
	if(!ajustes||!Number.isInteger(m.vagas)||m.vagas<2||m.vagas>MAX_VAGAS)return;
	const vagas=Math.max(m.vagas,gente.filter(l=>!l.mesa).length);
	if(vagas===sala.vagas&&JSON.stringify(ajustes)===JSON.stringify(sala.ajustes))return contar(sala);
	// Com menos lugares, as pessoas chegam para a frente: ninguém sai da sala.
	if(vagas<sala.vagas)sala.lugares=gente;
	sala.vagas=vagas;sala.ajustes=ajustes;
	for(const l of gente)l.pronto=false;
	arrumar(sala);
	contar(sala);
}
// Na sala de espera, sobram lugares vazios ou faltam quando alguém vira mesa, deixa de ser ou sai.
// Na partida nada muda de lugar.
function arrumar(sala){
	if(sala.comecou)return;
	const total=sala.vagas+sala.lugares.filter(l=>l&&l.mesa).length;
	while(sala.lugares.length<total)sala.lugares.push(null);
	while(sala.lugares.length>total&&sala.lugares.includes(null))sala.lugares.splice(sala.lugares.lastIndexOf(null),1);
	sala.lugares.forEach((l,i)=>{
		if(l&&l.con&&l.con.lugar!==i){l.con.lugar=i;l.con.falar({t:'dentro',codigo:sala.codigo,lugar:i,ficha:l.ficha,comecou:false});}
	});
}
function virarMesa(sala,lugar,valor){
	const eu=sala.lugares[lugar],jogando=sala.lugares.filter(l=>l&&!l.mesa).length;
	// Para voltar a jogar, precisa haver um lugar livre.
	if(eu.mesa!==valor&&(valor?sala.lugares.filter(l=>l&&l.mesa).length<MAX_MESAS:jogando<sala.vagas)){
		eu.mesa=valor;
		if(!valor)eu.nome=limparNome(sala,lugar,eu.nome); // enquanto era mesa, outra pessoa pode ter usado o nome
		arrumar(sala);
	}
	contar(sala);
}
const recusar=(con,motivo)=>con.falar({t:'recusa',motivo});
function atender(con,m){
	const sala=con.sala;
	if(m.t==='oi')return con.falar({t:'oi'});
	// Só a página do navegador diz a versão do jogo ao criar ou entrar. Se for outra, ela se atualiza antes.
	if((m.t==='criar'||m.t==='entrar')&&typeof m.jogo==='string'&&lerVersao()&&m.jogo!==lerVersao())return con.falar({t:'atualize',versao:lerVersao()});
	if(m.t==='criar'){
		if(sala||!Number.isInteger(m.vagas)||m.vagas<2||m.vagas>MAX_VAGAS)return;
		if(salas.size>=MAX_SALAS||[...salas.values()].filter(s=>s.ip===con.ip).length>=SALAS_POR_IP)return recusar(con,'LOTADO');
		let codigo;
		do codigo=Array.from({length:4},()=>LETRAS[crypto.randomInt(LETRAS.length)]).join('');while(salas.has(codigo));
		const nova={codigo,ip:con.ip,versao:m.versao,comecou:false,vagas:m.vagas,ajustes:lerAjustes(m.ajustes)||{},lugares:Array(m.vagas).fill(null),guardada:null};
		salas.set(codigo,nova);
		return sentar(con,nova,0,crypto.randomBytes(16).toString('hex'),m.nome);
	}
	if(m.t==='entrar'){
		if(sala)return;
		const achada=salas.get(m.codigo);
		if(!achada){
			if(++con.erros>=20)return con.fechar();
			return recusar(con,m.voltar?'PASSOU':'FALHOU');
		}
		if(achada.versao!==m.versao)return recusar(con,'VERSAO');
		const meu=typeof m.ficha==='string'&&m.ficha?achada.lugares.findIndex(l=>l&&l.ficha===m.ficha):-1;
		if(meu>=0){
			const l=achada.lugares[meu],antiga=l.con;
			clearTimeout(l.relogio);
			if(!achada.comecou)l.nome=limparNome(achada,meu,m.nome);
			l.con=con;con.sala=achada;con.lugar=meu;
			if(antiga){antiga.sala=null;antiga.falar({t:'trocou'});setTimeout(()=>antiga.fechar(),2000).unref();}
			con.falar({t:'dentro',codigo:achada.codigo,lugar:meu,ficha:l.ficha,comecou:achada.comecou});
			contar(achada);
			if(meu===0&&achada.guardada)con.mandar(2,achada.guardada);
			return;
		}
		if(m.voltar)return recusar(con,'PASSOU');
		if(achada.comecou)return recusar(con,'COMECOU');
		// Uma mesa que perdeu a conexão volta como mesa, em um lugar extra, e não como jogador.
		if(m.mesa===true&&achada.lugares.filter(l=>l&&l.mesa).length<MAX_MESAS)return sentar(con,achada,achada.lugares.push(null)-1,crypto.randomBytes(16).toString('hex'),m.nome,true);
		const livre=achada.lugares.indexOf(null);
		return livre<0?recusar(con,'CHEIA'):sentar(con,achada,livre,crypto.randomBytes(16).toString('hex'),m.nome);
	}
	if(!sala)return;
	if(m.t==='sair')return liberar(sala,con.lugar);
	if(m.t==='ajustar'&&con.lugar===0&&!sala.comecou&&!sala.lugares[0].pronto)return ajustar(sala,m);
	if(m.t==='nome'&&!sala.comecou){sala.lugares[con.lugar].nome=limparNome(sala,con.lugar,m.valor);return contar(sala);}
	if(m.t==='mesa'&&!sala.comecou&&!sala.lugares[con.lugar].pronto)return virarMesa(sala,con.lugar,m.valor===true);
	if(m.t==='pronto'&&!sala.comecou){sala.lugares[con.lugar].pronto=m.valor===true;contar(sala);return conferirProntos(sala);}
	// Fim da partida: todos voltam a marcar "Pronto", e quem estava fora perde o lugar.
	if(m.t==='fim'&&con.lugar===0&&sala.comecou){
		sala.comecou=false;
		sala.lugares.forEach((l,i)=>{
			if(!l)return;
			l.pronto=false;
			if(!l.con&&i){clearTimeout(l.relogio);sala.lugares[i]=null;}
		});
		arrumar(sala);
		contar(sala);
	}
}
function repassar(con,dados){
	const sala=con.sala;
	if(!sala||!dados.length)return;
	const mensagem=Buffer.from(dados);
	if(con.lugar!==0){
		mensagem[0]=con.lugar;
		const juiz=sala.lugares[0];
		if(juiz.con&&sala.comecou)juiz.con.mandar(2,mensagem);
	}else if(dados[0]===GUARDAR)sala.guardada=mensagem;
	else{const l=sala.lugares[dados[0]];if(dados[0]&&l&&l.con)l.con.mandar(2,mensagem);}
}
site.listen(porta,escuta,()=>console.log('CriticalDraw em http://'+escuta+':'+porta));
