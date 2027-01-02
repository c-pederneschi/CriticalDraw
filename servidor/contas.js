// Contas do CriticalDraw: criar, entrar e excluir, com uma chave única em vez de e-mail e senha.
// "Sair" acontece só no aparelho, que esquece a chave.
//
// O jogo pede por POST, em JSON: /conta/criar {nome, maior}, /conta/entrar {chave} e /conta/excluir {chave}.
// A resposta é {nome, ...} ou {motivo}: IDADE, NOME_RUIM, NOME_USADO, NAO_ACHEI, MUITAS, DESLIGADO ou ERRO.
//
// A chave é sorteada aqui e nunca é guardada: fica só o resumo SHA-256 dela. Como a chave é longa e
// sorteada, não dá para voltar do resumo para a chave. Nunca escreva uma chave no registro do servidor.
const crypto=require('crypto'),fs=require('fs');
const LETRAS='23456789ABCDEFGHJKMNPQRSTVWXYZ',TAMANHO=16; // as mesmas letras dos códigos de sala
const MENOR_NOME=3,MAIOR_NOME=12;
const RESERVADOS=/^(jogador|player|jugador|convidado|guest|invitado)\d*$|^(voce|you|tu|admin|criticaldraw|suporte|support)$/;
const HORA=3600e3;
const resumir=chave=>crypto.createHash('sha256').update('criticaldraw:'+chave).digest('hex');

// Só letras latinas, números, espaço, _ e -. Assim ninguém imita um nome com letras de outro alfabeto.
function lerNome(nome){
	if(typeof nome!=='string'||nome.length>100)return null;
	nome=nome.normalize('NFC').trim().replace(/ +/g,' ');
	if(!/^[\p{Script=Latin}0-9 _-]+$/u.test(nome)||[...nome].length>MAIOR_NOME)return null;
	// "João", "joao" e "Jo-ão" contam como o mesmo nome.
	const unico=nome.normalize('NFKD').replace(/[\p{M} _-]/gu,'').toLowerCase();
	return unico.length<MENOR_NOME||RESERVADOS.test(unico)?null:{nome,unico};
}
function lerChave(chave){
	if(typeof chave!=='string'||chave.length>100)return null;
	chave=chave.toUpperCase().replace(/[\s-]/g,'');
	return chave.length===TAMANHO&&[...chave].every(l=>LETRAS.includes(l))?chave:null;
}

// Banco em um arquivo, para testar neste computador. O da internet, em banco.js, tem as mesmas três funções.
//   criar(conta) devolve false se o nome já existe; achar(resumo) devolve a conta ou null;
//   excluir(resumo) apaga a conta inteira e devolve se ela existia.
// Cada conta tem um id próprio e uma lista de entradas: a chave agora, e depois Google e Steam.
function bancoEmArquivo(arquivo){
	// Um arquivo estragado para o servidor aqui, em vez de ser trocado por um vazio.
	let contas=fs.existsSync(arquivo)?JSON.parse(fs.readFileSync(arquivo,'utf8')):[];
	const gravar=novas=>{
		fs.writeFileSync(arquivo+'.novo',JSON.stringify(novas,null,'\t'));
		fs.renameSync(arquivo+'.novo',arquivo);
		contas=novas; // só vale depois de gravada
	};
	const tem=resumo=>c=>c.entradas.some(e=>e.tipo==='chave'&&e.valor===resumo);
	return {
		async criar(conta){
			if(contas.some(c=>c.unico===conta.unico))return false;
			gravar([...contas,conta]);
			return true;
		},
		async achar(resumo){return contas.find(tem(resumo))||null;},
		async excluir(resumo){
			const resto=contas.filter(c=>!tem(resumo)(c)),existia=resto.length<contas.length;
			if(existia)gravar(resto);
			return existia;
		},
	};
}

// Conta quantas vezes algo aconteceu na última hora. Devolve false quando passou do limite.
function limite(maximo){
	const vezes=new Map();
	setInterval(()=>{for(const [quem,v] of vezes)if(v.ate<Date.now())vezes.delete(quem);},60e3).unref();
	return {
		livre(quem){const v=vezes.get(quem);return !v||v.ate<Date.now()||v.total<maximo;},
		somar(quem){
			const v=vezes.get(quem);
			if(!v||v.ate<Date.now())vezes.set(quem,{total:1,ate:Date.now()+HORA});else v.total++;
		},
	};
}

// "banco" null: as contas estão desligadas, e todos jogam como convidados.
function criarContas(banco){
	const criadas=limite(5),erradas=limite(30),todas=limite(300);
	const acoes={
		async criar(m,ip){
			if(m.maior!==true)return [403,{motivo:'IDADE'}]; // só com 18 anos ou mais. A idade não é guardada
			const lido=lerNome(m.nome);
			if(!lido)return [400,{motivo:'NOME_RUIM'}];
			if(!criadas.livre(ip)||!todas.livre('todas'))return [429,{motivo:'MUITAS'}];
			const chave=Array.from({length:TAMANHO},()=>LETRAS[crypto.randomInt(LETRAS.length)]).join('');
			const conta={id:crypto.randomUUID(),...lido,criada:new Date().toISOString().slice(0,10),entradas:[{tipo:'chave',valor:resumir(chave)}]};
			if(!await banco.criar(conta))return [409,{motivo:'NOME_USADO'}];
			criadas.somar(ip);todas.somar('todas');
			return [200,{nome:conta.nome,chave}];
		},
		async entrar(m,ip){
			const conta=await procurar(m,ip);
			return Array.isArray(conta)?conta:[200,{nome:conta.nome}];
		},
		async excluir(m,ip){
			const conta=await procurar(m,ip);
			if(Array.isArray(conta))return conta;
			await banco.excluir(resumir(lerChave(m.chave)));
			return [200,{nome:conta.nome}];
		},
	};
	async function procurar(m,ip){
		if(!erradas.livre(ip))return [429,{motivo:'MUITAS'}];
		const chave=lerChave(m.chave),conta=chave&&await banco.achar(resumir(chave));
		if(conta)return conta;
		erradas.somar(ip);
		return [404,{motivo:'NAO_ACHEI'}];
	}
	return function atender(pedido,resposta,nome,ip){
		const responder=(codigo,dados)=>{
			if(resposta.writableEnded)return;
			const corpo=Buffer.from(JSON.stringify(dados));
			resposta.writeHead(codigo,{'Content-Type':'application/json','Cache-Control':'no-store','Content-Length':corpo.length,...(codigo===413?{Connection:'close'}:{})});
			resposta.end(corpo);
		};
		const acao=Object.hasOwn(acoes,nome)&&acoes[nome];
		// Exigir JSON impede que a página de outro site faça pedidos pelo navegador da pessoa.
		if(!acao||pedido.method!=='POST'||!/^application\/json\b/.test(pedido.headers['content-type']||''))return responder(404,{motivo:'ERRO'});
		if(!banco)return responder(503,{motivo:'DESLIGADO'});
		const partes=[];let total=0;
		pedido.on('error',()=>{}).on('data',parte=>{
			total+=parte.length;
			if(total>1024)responder(413,{motivo:'ERRO'});else partes.push(parte);
		}).on('end',async()=>{
			if(total>1024)return;
			let m;
			try{m=JSON.parse(Buffer.concat(partes).toString());}catch{m=null;}
			if(m===null||typeof m!=='object')return responder(400,{motivo:'ERRO'});
			try{responder(...await acao(m,ip));}
			catch(erro){console.error('Erro nas contas:',erro.message);responder(500,{motivo:'ERRO'});}
		});
	};
}
module.exports={criarContas,bancoEmArquivo,limite};
