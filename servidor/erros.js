// Os erros que acontecem nos aparelhos dos jogadores. Não recebe nada que diga quem é a pessoa.
// O jogo manda por POST, em JSON: /erro {tipo, texto, versao, navegador, placa, tela}.
// Erros iguais viram uma linha só, com o número de vezes. Cada um some 30 dias depois da última vez.
//
// Para ver a lista, da urgência mais alta para a mais baixa:
//   node --env-file=servidor/.env servidor/erros.js
const crypto=require('crypto');
const {limite}=require('./contas.js');
const MAIOR=4096,DIA=86400e3;
// Quanto cada tipo atrapalha quem joga, e o que ele quer dizer:
const TIPOS={
	abertura:'alta',  // o jogo não abriu
	travou:'alta',    // o motor do jogo parou no meio
	placa:'alta',     // a placa de vídeo soltou o jogo: a tela para
	jogo:'media',     // erro em um arquivo do jogo; nos essenciais, é alta (veja urgencia)
	pagina:'media',   // erro na página do navegador
	lento:'baixa',    // demorou, mas abriu
	internet:'baixa', // a conexão caiu enquanto baixava
	aparelho:'baixa', // o aparelho ou o navegador é antigo demais
	visual:'baixa',   // um enfeite não apareceu
	motor:'baixa',    // aviso do Godot que não para o jogo
};
// Um erro nestes arquivos pode parar a partida.
const ESSENCIAIS=/res:\/\/scripts\/(main|regras|ondas|robo|rede|salas|visao|janelas|leque|avisos)\.gd/;
const NIVEIS=['baixa','media','alta'];
// O que se repete muito sobe um nível: 20 vezes para a baixa, 10 para a média.
function urgencia(tipo,texto,vezes){
	let nivel=NIVEIS.indexOf(TIPOS[tipo]||'media');
	if(tipo==='jogo'&&ESSENCIAIS.test(texto))nivel=2;
	if(['internet','aparelho','lento'].includes(tipo))return NIVEIS[nivel]; // não há o que corrigir no jogo, por mais que se repita
	if(vezes>=(nivel===0?20:10))nivel=Math.min(2,nivel+1);
	return NIVEIS[nivel];
}

// Tira o que poderia dizer quem é a pessoa: o código da sala no endereço e o nome do usuário em uma pasta.
function limpar(valor,maximo){
	if(typeof valor!=='string')return '';
	return valor.replace(/(https?:\/\/[^\s?#"')]+)[?#][^\s"')]*/g,'$1').replace(/([\\/](?:Users|home)[\\/])[^\\/\s"']+/gi,'$1…').replace(/[^\P{C}\n]/gu,' ').trim().slice(0,maximo);
}
function ler(m){
	if(m===null||typeof m!=='object')return null;
	const tipo=Object.hasOwn(TIPOS,m.tipo)?m.tipo:null,texto=limpar(m.texto,1000);
	if(!tipo||!texto)return null;
	// Números compridos mudam a cada vez (endereços de memória, horas): não contam para dizer que o erro é outro.
	const id=crypto.createHash('sha1').update(tipo+'|'+texto.replace(/0x[0-9a-f]+|\d{5,}/gi,'#')).digest('hex');
	return {id,tipo,texto,versao:/^[\d.]{1,12}$/.test(m.versao)?m.versao:'',aparelho:{navegador:limpar(m.navegador,250),placa:limpar(m.placa,150),tela:limpar(m.tela,40)}};
}

// "banco" sem anotarErro: o envio fica desligado, e o jogo segue igual.
function criarErros(banco){
	const ligado=!!(banco&&banco.anotarErro),porPessoa=limite(20),todos=limite(500);
	const faxina=()=>banco.apagarErrosVelhos().catch(erro=>console.error('Erros antigos não apagados:',erro.message));
	if(ligado){faxina();setInterval(faxina,DIA).unref();}
	return function atender(pedido,resposta,ip){
		const responder=codigo=>{if(!resposta.writableEnded){resposta.writeHead(codigo,{'Cache-Control':'no-store',...(codigo===413?{Connection:'close'}:{})});resposta.end();}};
		// Exigir JSON impede que a página de outro site mande erros pelo navegador da pessoa.
		if(pedido.method!=='POST'||!/^application\/json\b/.test(pedido.headers['content-type']||''))return responder(404);
		if(!ligado)return responder(503);
		if(!porPessoa.livre(ip)||!todos.livre('todos'))return responder(429);
		porPessoa.somar(ip);todos.somar('todos');
		const partes=[];let total=0;
		pedido.on('error',()=>{}).on('data',parte=>{
			total+=parte.length;
			if(total>MAIOR)responder(413);else partes.push(parte);
		}).on('end',async()=>{
			if(total>MAIOR)return;
			let erro;
			try{erro=ler(JSON.parse(Buffer.concat(partes).toString()));}catch{erro=null;}
			if(!erro)return responder(400);
			try{await banco.anotarErro(erro);responder(204);}
			catch(falha){console.error('Um erro de jogador não foi guardado:',falha.message);responder(500);}
		});
	};
}
module.exports={criarErros,urgencia,ler};

if(require.main===module)(async()=>{
	if(!process.env.DATABASE_URL)throw new Error('falta o endereço do banco: use --env-file=servidor/.env');
	const banco=require('./banco.js').bancoPostgres(process.env.DATABASE_URL);
	try{
		const lista=(await banco.listarErros()).map(e=>({...e,nivel:urgencia(e.tipo,e.texto,e.vezes)}));
		lista.sort((a,b)=>NIVEIS.indexOf(b.nivel)-NIVEIS.indexOf(a.nivel)||b.vezes-a.vezes);
		if(!lista.length)console.log('Nenhum erro nos últimos 30 dias.');
		for(const e of lista){
			console.log(`\n[${e.nivel.toUpperCase()}] ${e.tipo}, ${e.vezes}x, última em ${e.ultima.toISOString().slice(0,16).replace('T',' ')}, versão ${e.versao||'?'}\n  ${e.texto.replace(/\n/g,'\n  ')}`);
			for(const a of e.aparelhos)console.log('  -',[a.placa,a.tela,a.navegador].filter(Boolean).join(' | '));
		}
	}finally{await banco.fechar();}
})().catch(erro=>{console.error('Não consegui ler os erros:',erro.code||erro.message);process.exit(1);});
